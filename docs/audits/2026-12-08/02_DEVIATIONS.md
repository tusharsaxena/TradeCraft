# 02 — Deviations: Ka0s TradeCraft at `8457237` (2026-12-08, standard v2.127.0)

Prefix `TC-`, carried from the earlier bundles. New findings start at `TC-23`. Each row is graded by
**impact**, not rule strength (AUDIT.md step 5); where the rule is a MUST the row says so even when the
grade is Low.

## Tally

- **Headline (roots only): 5.** High 0, Medium 1, Low 4, Info 0.
- **Total including dependents: 6.** The one dependent is TC-23a (Low).
- **MUST failures: 5 roots** (TC-23, TC-24, TC-25, TC-26, TC-27) and **6 including dependents** (TC-23a
  fails testing-§12's MUST too).
- **Basis.** Roots are counted once; a `derived from` row is excluded from the headline and the root MUST
  count and included in the totals. Register rows (below) are accepted and counted in neither.
- **Recorded deviations (register rows):** the same eight rows as 2026-12-07 (skinning-§1/§9 side button;
  standalone-windows tooltip side; frame-layering-§1 tracker at HIGH; frame-layering-§1 docked strata;
  library-stack-§7 `__tip`; options-ui-§16 Mats bar border block; skinning-§6 skill-bar gloss;
  localization-§1 shell lines). Each cites a real rule, a dated decision and an unfired trigger; none
  counts toward the tally.
- **Player-reachable:** one Medium (TC-23): with the addon disabled and the Professions window open, two
  Blizzard callback-registry registrations keep dispatching into TradeCraft's Lua. No High: no Lua error,
  no SavedVariables write and no chat line from a game event while disabled was found.
- **Where the new findings come from.** Four of the five roots are v2.127.0 rules that name this addon
  (or its template) directly: the callback bullet of slash-commands-§7 (TC-23), `docs/forever-probes.md`
  (TC-24), lint's top-level `ignore` ban (TC-25) and packaging's two doc lines (TC-26). TC-27 is an older
  rule (toc-file-§5) met by the C05 split adding `core/CompatMerchant.lua`, and by a line the 2026-12-07
  audit did not read closely enough.

## Roots

| ID | Section violated | Grade | Rule | Description | Fix direction |
|---|---|---|---|---|---|
| TC-23 | slash-commands-§7 (*What MUST stand down*: every callback registration on a registry that offers an unregister is unregistered, v2.127.0; the carve-out MUST NOT be generalized), anti-pattern #85 | Medium | MUST | **New under v2.127.0.** Two registrations on Blizzard `CallbackRegistry` objects stay registered while stood down, and the code says so on purpose. (1) The SchematicForm's `AllocationsModified` callback: `Compat.OnAllocationsModified(f, onAllocations, RB)` (`modules/ReagentBadges.lua:420`) calls `form:RegisterCallback(event, fn, owner)` (`core/Compat.lua:269-275`); the module header says "Both stay registered by choice: while the addon is stood down they return at once" (`modules/ReagentBadges.lua:12-13`), and the stand-down step only hides (`:484-488`). (2) The recipe list's row initializer: `NS.Compat.AddRowInitializer(sb, onRowInit, RL)` (`modules/RecipeList.lua:899`) → `ScrollUtil.AddInitializedFrameCallback(scrollBox, fn, owner, false)` (`core/Compat.lua:183-190`); the stand-down comment says "the row initializer stays registered and no-ops" (`modules/RecipeList.lua:1005`). The addon's own citation of Blizzard's source records that this one "registers through `RegisterCallback(…, owner)`, so it could be removed by owner" (`docs/forever-quirks.md:335-336`). Both registries offer `UnregisterCallback(event, owner)`, so neither is a one-way registration and the v2.127.0 carve-out does not reach them: gating the body is the draw-gate shape the rule names. Cost while disabled: a Lua dispatch per allocation change and per row laid out whenever the Professions window is open; no write, print or show follows (the bodies gate on `running()`, `modules/ReagentBadges.lua:389-390`). | In ReagentBadges, keep the `Init` post-hook (one-way, gated) but move the `AllocationsModified` registration into the stand-up and unregister it in the stand-down: add `Compat.OffAllocationsModified(form, owner)` beside `OnAllocationsModified`, pcall-guarded, calling `form:UnregisterCallback(event, owner)`; track a `allocHooked` flag so the stand-up re-registers. Same for RecipeList: `Compat.RemoveRowInitializer(scrollBox, owner)` calling `scrollBox:UnregisterCallback(ScrollBoxListMixin.Event.OnInitializedFrame, owner)` (verify the event constant against `wow-ui-source` and the Forever client with `/tc probe` before relying on it; if Forever lacks the event constant, record the probe answer and fall back to the gate with a comment). Update both module headers and `docs/data-flow.md`'s stand-down list. |
| TC-24 | documentation-§3 (Tier 2: `docs/forever-probes.md` while Clients includes Forever **and** a probe is unanswered, v2.127.0; the own section cites the sheet rather than carrying probes inline) | Low | MUST | **New under v2.127.0.** Clients is `Forever` (`standards/ADDONS.md:38`) and the addon carries many unanswered owner-run probes: `docs/forever-quirks.md`'s own section opens "None measured yet … the facts it rests on are open probes until someone reads them in game with `/tc probe`" (`:322-324`) and lists fourteen bullets each ending "*Measured:* not yet" (`:351` to `:476`, counted by the awk in 03). The trigger has fired. There is no `docs/forever-probes.md`, the probes sit inline in the own section (which the rule forbids), and the map's `### Conditional` table has no `forever-probes.md` row at all, present or *Not applicable* (`docs/ARCHITECTURE.md:198-211`). Doc-only, so Low; it still fails the MUST. | Create `docs/forever-probes.md` in the shape documentation-§3 gives: one entry per probe — the verb (`/tc probe`, or the smoke row's steps), what to read, the code's safe default until the answer lands, and an empty `Result:` line only the owner fills, with date and build. Move the probe content out of the own section and leave a one-line pointer there plus any measured findings. Add a `### Conditional` row: `` `forever-probes.md` \| Present \| Clients is `Forever` and N probes are unanswered (2026-12-08) ``. Never fill a `Result:` line as an agent. |
| TC-25 | lint (MUST NOT carry a top-level `ignore` at all, v2.127.0) | Low | MUST | **New under v2.127.0** (the standard names Ka0s TradeCraft as one of the three template-scaffolded addons carrying it). `.luacheckrc:7` is `ignore = { "212/self", "212/event" }`, top level, reaching every linted file. Measured with that one line removed (03): **88 W212 warnings in 21 files** (86 `unused argument 'self'`, 2 `'event'`), all hidden from today's `0/0`. Config-only, so Low. | Delete the top-level `ignore`. For each of the 21 files decide: a receiver forced by a calling convention (AceAddon/AceEvent methods, `Compat` colon methods) gets a per-file stanza `files["<path>"] = { ignore = { "212/self" } }`; a `self` that is simply unused in a function that need not be a method is fixed by a `.` definition or a `_` name. Re-run `luacheck .` to 0/0. Optionally pin it with a `tests/test_lintconfig.lua` case (no kit suite yet; open-evolutions records it library-first). |
| TC-26 | packaging (MUST ignore every root doc that is not for players — `CLAUDE.md` and `DEPENDENCIES.md`, v2.127.0, unconditional) | Low | MUST | **New under v2.127.0** (the standard names Ka0s TradeCraft). `.pkgmeta`'s `ignore:` list (`.pkgmeta:5-17`) has no `CLAUDE.md` and no `DEPENDENCIES.md` line, so a packaged zip would carry the agent brief and the toolchain contract into a player's AddOns folder. The addon is not published yet (`TradeCraft.toc:15`), so no player has the zip today: Low. AUDIT.md's (a) prints exactly these two; (b) and (c) print nothing. | Add the two template lines to `.pkgmeta`'s `ignore:` list: `  - CLAUDE.md        # contributor brief (documentation-§2): developer documentation, not for players` and `  - DEPENDENCIES.md  # toolchain contract (documentation-§7): developer documentation, not for players`. If `tests/test_pkgmeta*.lua` enumerates the list, extend it. |
| TC-27 | toc-file-§5 (a load-bearing position MUST carry a comment naming what resolves at load; test (a), a file-scope read of a same-section producer) | Low | MUST | **New.** Two `# Core` lines are labeled `Conventional` while their position is load-bearing: `core\CompatMerchant.lua` (TOC `:57-58`, "Conventional: the compat family's merchant file, extending NS.Compat; directly after its root") does `local Compat = NS.Compat` and then `function Compat.MerchantOpen()` at file scope (`core/CompatMerchant.lua:11`, `:15`), with no `or {}`, so above `core\Compat.lua` it raises at load; `core\WaypointSetup.lua` (TOC `:82-84`, "Conventional: … called … at call time") reads `NS.Compat` and indexes `Compat.MapWorldPos` / `Compat.PlayerWorldPos` at file scope (`core/WaypointSetup.lua:28`, `:32-33`). Both producers sit in the same `# Core` section, so the section order does not pin them. The producer's own line is wrong too: `core\Compat.lua`'s comment says NS.Compat is "called inside functions only" (TOC `:55`). Nothing breaks today (the order is right); the comment is the guard, and it says the opposite. | Relabel the two lines `# LOAD-BEARING: reads NS.Compat at FILE SCOPE (core\Compat.lua above)`, the WaypointSetup one also naming `Compat.MapWorldPos` / `Compat.PlayerWorldPos`; change `core\Compat.lua`'s comment to `# LOAD-BEARING: NS.Compat, read at FILE SCOPE by core\CompatMerchant.lua and core\WaypointSetup.lua below`. Re-read every `# Core` file for other file-scope reads while there. `test_toc_paths` stays green (the paths named exist). |

## Dependents

| ID | Derived from | Section | Grade | Rule | Description |
|---|---|---|---|---|---|
| TC-23a | TC-23 | testing-§12 (a conformance assertion that cannot go red), slash-commands-§7 (*The conformance test*, steps 1, 3 and 6; v2.127.0: `R_on` includes callbacks) | Low | MUST | `tests/test_disabled.lua` step 11 builds the SchematicForm and ScrollBox mocks with a `RegisterCallback` / `AddInitializedFrameCallback` that only appends to `P.alloc` / `P.inits` and offers no unregister (`:402`, `:406`), and after the stand-down drives both callbacks expecting a gated no-op (`:477`, `:480`). The registration set it checks after the stand-down holds only the data addons' callbacks (`:546`). So a stand-down that leaves both Blizzard callbacks registered — today's code — is green. It closes with TC-23's fix plus mocks that record and remove by owner and an assertion that both are gone after the stand-down and back after the stand-up. It does not graduate: same cause, same or lower grade, nothing a player reaches on its own. |

## Owed at adoption (no severity, not graded)

None open. `LibKa0s-Tooltip-1.0` (LibKa0s#92), listed here on 2026-12-07, is adopted:
`Tip.PlaceBeside` (`modules/Tooltip.lua:447`), the `ANCHOR_RIGHT` line being its library-absent fallback
(`:435`). The v2.113.0 adoption surfaces are all adopted (`D:Report` in `modules/Probe.lua`,
`HeaderButtons(` in `modules/TreeChrome.lua`, `extraEntries` in `core/LauncherSetup.lua`).

## Adoption declines, collated for the owner's review (not filed as issues)

Per the owner's instruction of this sweep, an adoption decline is collected here for later review
rather than filed as an issue. None of these is a deviation; each is either a ratified register row or
a library surface no rule requires yet.

| What is declined or deferred | Where it is recorded | Status |
|---|---|---|
| `O.BorderGroup` for the Mats bar Look tab's border block (options-ui-§16) | Register row, 2026-12-05 (`docs/ARCHITECTURE.md`, `## Documented deviations`) | Ratified; trigger: a re-vendor whose composer drops the style picker and class color |
| `S.BarGloss` for the recipe card's skill bar (skinning-§6) | Register row, 2026-12-05 | Ratified; trigger: a re-vendor where `S.BarGloss` can be forced on |
| The Ka0s skin on the Recipe tree's side button (skinning-§1/§9) | Register row, 2026-12-06 | Ratified owner ruling |
| A public header-mark tip setter (the `__tip` writes, library-stack-§7) | Register row, 2026-12-04/05 | Ratified; trigger is every re-vendor. LibKa0s `v1.128.0` exists and has not been checked for a `SetTip`; check it at the next re-vendor |
| Re-vendor `v1.127.0` → `v1.128.0` (kit revision 71) | Not recorded anywhere | Scheduling, not a decline; no rule requires the newest tag |
| `LibKa0s-Sim-1.0` / `LibKa0s-Glow-1.0` | Not adopted; the addon has no simulator and no glow | Required of none (library-stack-§7); nothing owed |
| A library color-escape helper | `NS.SkinEscape` is host-built (`core/SkinSetup.lua:155-167`) because v1.127.0 publishes none | Not a decline; a library-first candidate if a second addon needs one |

## Closed since the 2026-12-07 audit (evidence in 03)

| ID | Closed by | How |
|---|---|---|
| TC-16 | `7dfa59a` (G1: C02) | Holdings' stand-down calls `H:Unhook()` (`modules/Holdings.lua:233-237`), which unregisters Loot History's `HoldingsChanged` and Syndicator's `BagCacheUpdate` / `MailCacheUpdate` (`:218-227`); `H:Changed` refuses while stood down (`:188-192`) |
| TC-16a | `7dfa59a`, `1258202` | `tests/test_disabled.lua` installs recording registries (`:7-37`), asserts the callbacks are in `R_on` (`:120-121`) and gone after the stand-down (`:546`); `holdings: the stand-down unregisters both sources' callbacks…` passes |
| TC-17 | `6ae880f` (G6: C07) | `docs/message-bus.md` exists; the map row reads `Present \| 11 messages, more than ten (2026-12-07)` (`docs/ARCHITECTURE.md:211`) |
| TC-18 | `6ae880f` (G6: C08) | The hub's tracker prose points at the register row and `NS.Constants.LAYERS` (`docs/ARCHITECTURE.md` *Surface classification*); no `MEDIUM` claim for the tracker remains outside the register |
| TC-19 | `458a876` (G5: C06) | `settings = function() NS.OpenOptionsPanel("shop") end` (`modules/ShoppingWindow.lua:458`); no `companion = true` in host code |
| TC-20 | `4e11144` and after | Gate green today (772/0/1); stray counter 0; the plan is linked from the hub (`docs/ARCHITECTURE.md:46`) |
| TC-21 | `e70f9d7`, `f641b93`, `13933eb` (G4/G8: C05) | Complexity at HEAD: 0 warnings, max CCN 15; the one band file carries a disposition (`docs/automated-tests/RESULTS.md`, *Files by `layout-§1` band*) |
| TC-22 | `6ae880f` (G6: C09) | `.pkgmeta:10` ignores `.superpowers`; under v2.127.0 the untracked, git-ignored directory owes no line anyway |

## Checked and not filed (Info)

- **Record age.** The newest bundle `20261207-095823` is 7 commits behind HEAD; complexity and band
  figures are unchanged in kind. The release checkpoint, not a commit, owes the next record.
- **`docs/superpowers/plans/2026-12-07-review-sweep.md`** has no matching spec topic, but it is dated the
  previous audit's day, not after it, so AUDIT.md step 4(g) does not read it.
- **AceDB profile callbacks** (`core/TradeCraft.lua:187-198`) survive the stand-down by slash-commands-§7's
  *What MUST survive*; not callbacks the v2.127.0 bullet reaches.
- **One-way registrations** (`hooksecurefunc` on `HandleModifiedItemClick` and the form's `Init`,
  `HookScript` on recipe rows, the list, `GameTooltip`, `AddTooltipPostCall`) gate on the latch and are
  covered by step 11; compliant under the widened carve-out.
- **`/tc probe`** is a top-level verb, reports through `D:Report`, writes nothing: compliant with
  v2.127.0's slash-commands-§2 probe rule.
- **events-frames-taint-§11**: no sender (no `SendChatMessage`, no `macrotext`); `ChatEdit_InsertLink`
  inserts a link into the player's edit box and sends nothing.
- **`C_Timer.After`**: none in the load list; the skin picker has no retry timer.
- **`lock` / `unlock`** verbs: a MAY, present. Not filed.
