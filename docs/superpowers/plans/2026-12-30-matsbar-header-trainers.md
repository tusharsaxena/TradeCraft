# Mats Bar Header and "Taught by" Implementation Plan

> **For agentic workers:** executed by a dynamic workflow, one implementer per task and an independent
> reviewer per milestone. Steps are not ticked here: **git is the only state** (see Resuming).

**Goal:** a Character | Account switch in a header on the mats bar (#7), and who teaches an unlearned
recipe on the recipe card (#8).

**Architecture:** the header is one new module the bar's host lays out above both layouts. "Taught by" is
a pure model (new module) painted by the existing recipe card, fed by one new LibKa0s lookup.

**Tech Stack:** WoW Lua 5.1, LibKa0s, the headless kit.

**Spec:** `docs/superpowers/specs/2026-12-30-matsbar-header-trainers-design.md`

## Global Constraints

- Branch `feat/2026-12-30-matsbar-header-trainers` in LibKa0s and TradeCraft. Commit subjects start `<ID>: `.
- Never merge, bump TradeCraft's version, or push a tag. Subagents never push. The v1.150.0 tag stays local until the
  owner's go-ahead.
- Never edit `libs/` or `tests/_kit/` by hand; never touch the live AddOns folders or SavedVariables.
- Each repo's `CLAUDE.md` binds, and the Ka0s standard (`../WowAddonStandards/standards/`). A deviation is reported, not taken.
- Gate, TradeCraft: `KA0S_KIT_CLIENT=forever ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua --jobs auto`
  (0 failed), `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` (0/0), `python3 tools/seeds/test_matcats.py`. The three
  are independent: run them at the same time. While iterating, run the one suite. No function above CCN 15, no file over 1500 lines.
- Written files land LF: after a commit, `rm` and `git checkout --` each new file, then re-run the `eol:` test.
- Every string through `NS.L` / `locales/enUS.lua`; US English; no glyph the kit's guard refuses.
- An explained perf byte, API or frame ceiling may be re-pinned and reported; a time budget may not.
- Smoke rows are added with a blank Result. Never mark one passed.

## Review Focus

1. A bar one icon wide (icon size 24, 28 px of content): the switch fits and both sides can be clicked. (MH-01)
2. A data addon that goes away with `bar.account` on: Character lights, Account dims, the saved setting is untouched. (MH-01)
3. A click on the switch in combat with a flyout open: no error, and the flyout follows the new counts. (MH-01)
4. A recipe with 25 trainers on another continent: no hitch on repaint, and a row that still names one. (TB-02)
5. Learning the recipe while its card is open: the section goes without a reload. (TB-02)

## Resuming

`git log --format=%s master..HEAD` in LibKa0s and TradeCraft: a task is done when a commit starting with its
id exists. Order: LK-01, LK-REL, RV-01, MH-01, TB-01, TB-02, DOC-01, REV-FIX. On a dirty tree read it, then
finish that task or stash it; never reset it unread. Then the gate, push both branches, the owner's smoke, and merge on go-ahead.

## Tasks

### LK-01 (LibKa0s): `RecipeTaught`

**Files:** `LibKa0s/ForeverDBCreatures.lua` (its minor 5 to 6), its suite, the ForeverDB API document and manifest, `CHANGELOG.md`.

**Produces:** `lib.RecipeTaught(spellID) -> { skillLine, skill, trainers, items } | nil`, a new table each call.
From `recipe[spell] = { s, l, t = { npc, ... }, i = { item, ... } }`: `skillLine` = s, `skill` = l (nil unless above 0),
`trainers` = array of `{ id, name, subname, faction }` through `lib.NPC` in ForeverDB's order, each id once, bad ids and
creatures with no name skipped; `items` = array of item ids, each once. Nil when ForeverDB is unavailable, the id is bad or
there is no row. `t` and `i` may be a number, a table or absent (read as ForeverDB's own `list()` does). Same load behavior as `Trains`.

- [ ] Tests first: a trainer recipe, an item recipe, both, neither (`trainers` and `items` empty tables), a scalar `t`,
  a duplicate and an unknown creature, a bad id, ForeverDB absent, and that the answer is a fresh table.
- [ ] Implement, then LibKa0s' `docs/releasing.md` steps 2, 4, 5 and 6.
- [ ] LibKa0s gate green; commit `LK-01: ...`.

### LK-REL (LibKa0s): v1.150.0

- [ ] `docs/releasing.md` step 7 and the release evidence, as `25278716` and `0332dad9` did for v1.149.0, in two `LK-REL` commits.
  The zero-CCN-above-15 gate holds.
- [ ] Local annotated tag `v1.150.0`, in the last tag's style. Not pushed.

### RV-01 (TradeCraft): vendor v1.150.0

- [ ] Follow the installed `/dev-copilot:wow-revendor-libka0s` procedure, with one adoption (`RecipeTaught`, TB-01).
- [ ] CLAUDE.md's icons line gains `people` and `person`; the prune keeps both.
- [ ] `core/ForeverDBSetup.lua`'s stand-in gains `RecipeTaught = none`; surface parity green. Commit `RV-01: ...`.

### MH-01 (TradeCraft): the header

**Files:** create `modules/MatsBarHeader.lua`, `tests/test_matsbar_header.lua`; modify `modules/MatsBar.lua`, `core/Constants.lua`
(`C.MATS_BAR.HEADER_H = 24`), `defaults/Profile.lua` (`bar.header = true`), `settings/PageMatsBar.lua`, `locales/enUS.lua`, `TradeCraft.toc`, load lists.

**Produces:** `NS.MatsBarHeader` as `MH`: `MH.Height() -> number` (24 or 0), `MH.MinWidth() -> number`, `MH.Paint(frame, width)`
(builds on first need, places, picks title/words/icons, lights the sides; hides it when off), `MH.State() -> "character"|"account", accountAvailable`,
`MH.Pick(side)`, `MH.Frame()`.

- [ ] Tests first, both layouts:
  - header on: the first slot sits 24 px lower than with it off, and the bar is 24 px taller; off: size and places equal today's.
  - `MH.Pick("account")` / `("character")` write `bar.account` true / false through `NS.SetByPath`; picking the lit side writes nothing.
  - no source: State is `"character", false`, a pick of account writes nothing, its tooltip names Ka0s Loot History and Syndicator.
  - a source that comes or goes (HOLDINGS_CHANGED) relights the header even in character mode, with no account walk while `bar.account` is off.
  - wide: title and words; narrower: words alone; one 24 px icon: icons, and the frame at least `MH.MinWidth()`.
  - the hint line and an empty unlocked bar clear the header; it draws under every skin; test mode's switch flips the sample.
  - a recount in place does not rebuild it; stood down, a pick writes nothing; a pick in combat with a flyout open raises nothing.
- [ ] Implement. `MB.Place` adds `MH.Height()` to y, `lay()` adds it to the height and takes the wider of the two widths. The switch's two sides
  are plain Buttons whose OnEnter/OnLeave call `MB.UpdateFade`; the header strip itself takes no mouse, so the bar still drags by it.
- [ ] Show header on the Mats bar page beside the bar's other look rows, dimmed while the bar is off, with the page's row and parity tests.
- [ ] Gate; commit `MH-01: ...`.

### TB-01 (TradeCraft): the model

**Files:** create `modules/RecipeTaught.lua`, `tests/test_recipe_taught.lua`; modify `core/WaypointSetup.lua`, `core/Compat.lua` (the player's faction, if no read exists), TOC and load lists.

**Consumes:** `NS.ForeverDB.RecipeTaught`, `NS.Recipes.Get(id).taught / .taughtBy / .skillLine`, `NS.Classify:Sources`.

**Produces:** `NS.RecipeTaught.Get(recipeID) -> nil | { kind = "trainer"|"item", itemID, profession, skill, status, rows, others }`.
`rows` = `{ { name, zone, src, how } }`, nearest first, `src` a `W:Pick` source (`{ kind = "vendor"|"drop"|..., id, name }`; a trainer's is `kind = "trainer"`),
`how` "vendor", "drop" or nil; `others` = the pattern item ids when a trainer teaches it too; `status` "loading" (ForeverDB not readable), "none" (nothing recorded) or nil.
`NS.RecipeTaught.Forget()`. `W:Rank(srcs) -> { { src, spot } }`: on the player's continent by distance, then far ones, then unplaced, ties in given order.

- [ ] Tests first: a known recipe is nil; a trainer recipe hides the other faction, keeps both and unknown factions; nearest first; all of one faction's
  trainers filtered out reads "none"; a pattern sold and dropped lists vendors first; both kinds; `taught` nil with no FDB row reads trainer and "none"; ForeverDB unloaded reads "loading" and loads nothing.
- [ ] Implement, memoized per recipe; forgotten on KNOWN_CHANGED, FDB_LOADED, ZONE_CHANGED_NEW_AREA and the stand-down. Add `trainer = "npc"` to SPOT_KIND.
- [ ] Gate; commit `TB-01: ...`.

### TB-02 (TradeCraft): the card

**Files:** `modules/RecipeCard.lua` (`card.taught`), `modules/TreeCard.lua`, `modules/TestMode.lua`, `locales/enUS.lua`, their suites.

- [ ] Tests first, on `Card.RecipeLines`: the section is first and exact for each case of the spec ("Stormwind City · +5 more"; "A trainer" / "none recorded"; a pattern's vendor;
  loading); no section for a known recipe; the sub-line starts "Not learned · "; the tooltip's title, "Engineering 105", 8 rows then "and N more"; the row's `src` is the nearest; KNOWN_CHANGED drops the section from an open card;
  with 25 trainers a second paint makes no `Spots` read.
- [ ] Implement with the file's own `head`, `row` and `tip`. If it would pass 1500 lines or crowd TreeCard, the lines go in `modules/TreeCardTaught.lua`.
- [ ] Test mode's card carries a sample line of real trainers (Lilliam Sparkspindle, Springspindle Fizzlegear, Buzzek Bracketswing), read from no live source and not waypointed, as its other sources.
- [ ] Gate; commit `TB-02: ...`.

### DOC-01 (TradeCraft): docs and smoke

- [ ] README (Usage within its word budget), `docs/` topic pages (module map, schema, settings panel, data flow, known limitations, test cases), and ARCHITECTURE's map.
- [ ] Smoke rows with blank Results: the header in both layouts, one icon wide, unlocked, each skin, with and without a data addon, in combat, across `/reload`; the section for a trainer, a pattern, a known recipe and none recorded; the waypoint; test mode.
- [ ] Gate; commit `DOC-01: ...`.

### REV-FIX

- [ ] Independent review of each repo's diff against the spec; confirmed findings fixed in `REV-FIX: ...` commits, gate green.
