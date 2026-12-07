# 02 — Deviations: Ka0s TradeCraft at `20d397e` (2026-12-07, standard v2.126.0)

Prefix `TC-`, carried from the 2026-12-04 bundles. New findings start at `TC-16`. Each row is graded by
**impact**, not rule strength (AUDIT.md step 5); where the rule is a MUST the row says so even when the
grade is Low.

## Tally

- **Headline (roots only): 7.** High 0, Medium 1, Low 6, Info 0.
- **Total including dependents: 8.** The one dependent is TC-16a (Low).
- **MUST failures: 7 roots** (TC-16, TC-17, TC-18, TC-19, TC-20, TC-21, TC-22) and **8 including
  dependents** (TC-16a fails testing-§12's MUST too). TC-21's MUST is the release gate's: it binds at the
  next tag, and nothing has been tagged on this tree yet.
- **Recorded deviations (register rows):** eight rows (skinning-§1/§9 side button; standalone-windows
  tooltip side; frame-layering-§1 tracker at HIGH; frame-layering-§1 docked strata; library-stack-§7
  `__tip`; options-ui-§16 Mats bar border block; skinning-§6 skill-bar gloss; localization-§1 shell lines).
  Each cites a real rule, a dated decision and an unfired trigger, and each was checked as accepted;
  none counts toward the tally. TC-18 is about prose that contradicts one of them, not about the row.
- **Player-reachable:** one Medium (TC-16): with Loot History or Syndicator installed, a disabled
  TradeCraft keeps listening to their change callbacks and arms a timer on each. No High: no Lua error,
  no SavedVariables write and no chat line from a game event while disabled was found.

## Roots

| ID | Section violated | Grade | Rule | Description | Fix direction |
|---|---|---|---|---|---|
| TC-16 | slash-commands-§7 (*the disabled state is total*), anti-pattern #85 | Medium | MUST | **New (the bank and alt counts, #1/#3).** `H:Hook` registers `HoldingsChanged` on Loot History's API and `BagCacheUpdate` / `MailCacheUpdate` on Syndicator's registry (`modules/Holdings.lua:172-183`), run from every stand-up (`:192`). Nothing unregisters them: Holdings' stand-down step only clears `pending` (`:189`), and `NS.StandDown` (`core/TradeCraft.lua:143-154`) unregisters AceEvent events, timers and the bus, none of which reaches a third-party callback registry. While disabled, each callback runs `onChange` → `H:Changed` (`:163-166`), which arms an AceTimer **after** `CancelAllTimers` has run, and the timer's `bump` (`:155-160`) bumps the generation and sends `HOLDINGS_CHANGED`. Syndicator raises `BagCacheUpdate` on any character's bag change, so this is steady dispatch plus a timer per burst, which is what a player turning the addon off asked to stop paying. No SavedVariables write and no chat line follow (the bus is stood down, so nothing receives the message). | In Holdings' `NS.STAND_DOWN` step: `lh.UnregisterCallback(H, "HoldingsChanged")` and `reg:UnregisterCallback("BagCacheUpdate", H)` / `("MailCacheUpdate", H)` under `pcall`, then `hooked = {}` so the next stand-up re-hooks. Optionally gate `onChange` on `NS.IsStoodDown()` as a belt. Re-check Loot History's API v1 for the unregister call's exact shape before writing it. |
| TC-17 | documentation-§3 (Tier 2 trigger: `message-bus.md` when **more than ten** distinct messages) | Low | MUST | **New.** The catalog holds **11** messages (`core/Bus.lua:56-87`; `HOLDINGS_CHANGED` added for #1/#3), so the trigger has fired, but the map's Conditional row still answers `` `message-bus.md` \| Not applicable \| Ten messages, not more than ten `` (`docs/ARCHITECTURE.md:223`). An absent doc with a fired trigger **and** a *Not applicable* row asserts something false, which AUDIT.md grades above a bare omission; it is still doc-only, so Low. | Write `docs/message-bus.md` (move the hub's `## Message Bus` table into it, with the strict-catalog note and the subscriber list), leave a pointer under the hub heading, and flip the row to *Present* with the trigger "11 messages, more than ten (2026-12-07)". |
| TC-18 | frame-layering-§5 (`docs/ARCHITECTURE.md` points at the layers table in one line rather than copying it) | Low | MUST | **New (round 5b).** The hub copies tier facts, and the copy went stale when the tracker moved to `HIGH`: "The **tracker** … is a T1 HUD element, like the mats bar: HUD strata, no Escape close, not toplevel" (`docs/ARCHITECTURE.md:268-269`) and "The HUD pair (mats bar, tracker) stays `MEDIUM`" (`:294`). The code says `TRACKER = "HIGH"` (`core/Constants.lua:56`), `f:SetFrameStrata(LAYERS.STRATA.TRACKER)` and `f:SetToplevel(true)` (`modules/Tracker.lua:279-280`), and the hub's own register row (frame-layering-§1, tracker at HIGH, 2026-12-06) agrees with the code. The hub contradicts its own register. | Replace the strata prose in *Surface classification* and *Window strata* with one pointer to `NS.Constants.LAYERS`' header comment (`core/Constants.lua`, which already states the tracker's tier) and to the register row. |
| TC-19 | standalone-windows (*Settings is on every window but a companion*; *A companion window carries no settings mark*), anti-pattern #124 | Low | MUST | **New (round 5).** The shopping window is built `companion = true` (`modules/ShoppingWindow.lua:455`), so it draws close alone. It fails two of the three companion tests: **Owned** — it opens on `MERCHANT_SHOW` (`modules/Shopping.lua:233`, the auto-open) and from the `shop` verb directly (`settings/Slash.lua:42-43`), not only from a control on its owner; **Bound** — it keeps a saved position of its own, `char.shopPoint` (`modules/ShoppingWindow.lua:440`, read at `:483`) and opens away from any vendor. A window failing any test is not a companion and carries the gear; v1.127.0 is past the v1.112.0 binding tag, and the register has no waiver row. | Drop `companion = true` so `HeaderButtons` draws the settings mark (the shopping and tracker page is the natural target), and pin it in the shopping window's chrome test. If the owner wants it gear-less, add a `## Documented deviations` row naming the window and the mark instead. Either way, correct the hub's "a companion docked to MerchantFrame" wording. |
| TC-20 | testing-§4 (green gate before every commit), line-endings-§1 / line-endings-§7 | Low | MUST | **New (HEAD's commit).** HEAD `20d397e` is red: **752 passed, 2 failed, 1 skipped**. (1) `docs: the hub links every design spec and plan under docs/superpowers` — `superpowers/plans/2026-12-07-review-sweep.md` is not linked from `docs/ARCHITECTURE.md`'s Overview, which links every earlier plan (`:13`, `:17`, `:23`, `:30`, `:42`). (2) `eol: every tracked file carries the terminator .gitattributes declares` — the same file's working copy is bare LF (27 of 27) against `* text=auto eol=crlf`; the whole-tree stray counter reads **1**, that file. The file is being edited by a concurrent session while this audit runs, so (2) may be transient; (1) holds for the committed tree. | Link the plan from the hub's Overview beside the other plans, and repair the working copy through git's filter (`rm <path> && git checkout -- <path>`, or write it with CRLF). Re-run `KA0S_KIT_CLIENT=forever lua tests/run.lua` to 0 failed before the next commit. |
| TC-21 | automated-tests-§3 (*The release gate*: zero functions above CCN 15 at the tag), automated-tests-§4, performance-§10, anti-pattern #51 | Low | MUST (at the tag) | **New.** The record is 32 commits behind HEAD (newest bundle `20261205-144629` at `3f820d3`), and the tree has moved past what it says: at HEAD the sighted complexity suite warns on **2** functions — `TR.CountText` CCN 21 (`modules/TreeRows.lua:91-104`) and `rowEnter` CCN 24 (`modules/RecipeList.lua:409-451`) — and **4** files sit in the 1000-1500 band (`core/Compat.lua` 1002, `modules/RecipeList.lua` 1010, `tests/test_shopping.lua` 1079, `tests/test_recipe_list.lua` 1116), while `RESULTS.md`'s watch list reads "None." for both tables (`docs/automated-tests/RESULTS.md:108`, `:115`). `CountText` is dense defaulting (eight `or 0` defaults) plus one real chip branch; `rowEnter` is mostly guarding (three early-return guards, each a compound condition) plus the tooltip assembly. Neither is a player defect; both block the next tag. | Before the next release: split `rowEnter` (guards into one `rowTipContext(row)`, line building into a named `reagentTipLines`) and `CountText` (the chip into `elsewhereChip(bank, alts)`), each with a characterization test first (testing-§13); then produce the release record, which regenerates the watch list, and write a disposition for each band file. |
| TC-22 | packaging (agent-tooling directories ignored where the repo has them; the strong-form dot-entry check) | Low | MUST | **New.** A root `.superpowers/` directory exists (`.superpowers/sdd/.gitignore`, created 2026-12-06) and `.pkgmeta`'s `ignore:` list has no line for it. It is untracked and git-ignored (its nested `.gitignore`), so no packager checkout contains it today and nothing reaches a player; the self-ignoring-cache exemption does not apply because the `*` file is one level down, not at `.superpowers/.gitignore`. `.git` is the exempt entry; `.pytest_cache` is self-ignoring. | Add `  - .superpowers   # agent tooling: dev-only (packaging)` to `.pkgmeta`'s `ignore:` list. |

## Dependents

| ID | Derived from | Section | Grade | Rule | Description |
|---|---|---|---|---|---|
| TC-16a | TC-16 | testing-§12 (a conformance test that cannot go red), slash-commands-§7 (*The conformance test every addon ships*, steps 3 and 6) | Low | MUST | `tests/test_disabled.lua` installs no Loot History or Syndicator registry, so steps 3, 6 and 11 read a registration set that cannot contain TC-16's callbacks and stay green against it; `tests/test_holdings.lua`'s mocks carry an `UnregisterCallback` (`:37`, `:57`) that no case asserts is called. It closes with TC-16's fix plus a case. It does not graduate: same cause, lower grade, nothing a user reaches on its own. |

## Owed at adoption (no severity, not graded)

- **LibKa0s-Tooltip-1.0 adoption** (LibKa0s#92): the addon already places through `Tip.Own` /
  `Tip.ShowLines` with a library-absent `ANCHOR_RIGHT` fallback (`modules/Tooltip.lua:433-436`); nothing to grade.

## Closed since the v0.2.0 audit (evidence in 03)

| ID | Closed by | How |
|---|---|---|
| TC-04 | `80c68b9`, tag `v0.2.0` at `488d1a1` | Release record `20261204-212117` (`"release": "0.2.0"`, four suites `pass`, 0 CCN warnings) measured `b85f5d7`; `git diff --name-only b85f5d7 488d1a1` lists only `docs/` paths (the record and the plan) |
| TC-13 | v0.2.0 follow-up | The Taint row whose Rule cell named no rule is gone; all eight rows cite a `filename-§N` |
| TC-14, TC-14a | v0.2.0 follow-up | `docs/taint.md` and `docs/known-limitations.md` exist; hub sections are pointers (`docs/ARCHITECTURE.md:184-195`); map rows read *Present* (`:220-221`) |
| TC-15 | v0.2.0 follow-up | `overlay:SetFrameLevel((tonumber(b:GetFrameLevel()) or 0) + C.LAYERS.LEVEL.SLOT_TEXT)` (`modules/MatsBarSlot.lua:466`), `SLOT_TEXT = 2` in `LAYERS.LEVEL` (`core/Constants.lua:57`) |

## Checked and not filed (Info)

- **Re-vendor store.** The payload walk reads `v1.125.0` and `v1.127.0`; the store holds
  `2026-12-04-v1.127.0`, whose `01_DELTA.md` line 1 is `Delta: LibKa0s v1.125.0 -> v1.127.0`. `v1.125.0`
  is the birth scaffold's vendoring (`3095787`), the delta's base, not a re-vendor. Nothing unrecorded.
- **Flyout `GLOBAL_MOUSE_DOWN`** is a raw `fly:RegisterEvent` (`modules/MatsBarBar.lua:216`), not through
  `NS.SafeRegisterEvent`. It is one event frame-layering-§4 mandates for a popup's dismissal, registered
  only while open and released at `:225`; carried unfiled since v0.2.0's M7. A `pcall` wrapper would be
  belt-and-braces.
- **Declared icons drawn by library widgets.** `confirm`, `transfer` and `volume-high` have no host
  reference; the vendored library draws them in widgets the addon wires (`OptionsAppearance.lua`,
  `OptionsMedia.lua`, `WidgetsDropdown.lua`). Not undeclared drawing, so not #95.
- **clients-§11** does not bind Loot History or Syndicator (not data-only addons); both are in
  `## OptionalDeps` and read only through `Compat`.
- **Glyphs** in shipped strings are inside the kit guard's set.
- **`lock` / `unlock`** verbs: a MAY, present. Not filed.
