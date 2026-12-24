# Mats bar: account-wide mats Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The mats bar lists every mat the account holds (bags, bank, mail and auctions of this
character and of every alt). Each slot shows the bags count and the account total, and the mats are
ranked by a player-ordered, tickable Locations list.

**Architecture:** `NS.Holdings` gains an account-wide enumeration (Loot History API v1, else Syndicator)
cached per generation. `NS.MatsBar`'s model merges it with the live bags into ranked item entries. The
slot draws a second number in the mirrored corner. A ported SectionList draws the Locations list on the
Mats bar page's Items tab.

**Tech Stack:** Lua 5.1 (WoW Forever), Ace3, LibKa0s (vendored, v1.140.1, never edited), the repo's
headless harness.

**Spec:** `docs/superpowers/specs/2026-12-24-matsbar-account-design.md`

## Global Constraints

- Branch `feat/2026-12-24-matsbar-account`. Every commit subject starts `MA-NN: ` (git is the only
  state). Commits end with the session's attribution trailers.
- Green gate before every commit: `KA0S_KIT_CLIENT=forever lua tests/run.lua` (0 failed), the same
  with `--jobs auto`, `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` (0/0) and
  `python3 tools/seeds/test_matcats.py`. 1500-line cap per file. No function above CCN 15.
- Never edit `libs/` or `tests/_kit/`. Every WoW API goes through `NS.Compat`. Every setting is a schema
  row written through `NS.SetByPath`. Every player-facing string is an enUS locale key.
- New files land LF. If the eol test fails, run `git rm --cached` + `git checkout` after the commit (see
  memory: new files need a CRLF checkout).
- Location keys, in default order: `bags, bank, mail, auctions, altBags, altBank, altMail, altAuctions`.
  Labels: "Bags", "Bank", "Mail", "Auctions", "Alts' bags", "Alts' banks", "Alts' mail", "Alts' auctions".
- Do not modify item tooltips. Do not touch LootHistory.
- Do not push, merge, tag or bump. The lead does that.

## Review Focus

1. **No data source** (neither Loot History nor Syndicator): the bar must be byte-for-byte today's: one
   number, bags only, no dimming. Test in MA-03 (`account off/no source equals legacy model`).
2. **Loot History holder that is the current character**: its stored `bags` must never be added (the
   live bags are used), or bag mats count double. Test in MA-01.
3. **Bags row unticked**: bag mats still show (ranked last) and the slot's bags number is still the live
   bags count. Only the total excludes them. Test in MA-03.
4. **Holdings-only change** (an alt's mail scanned): the bar refreshes through `HOLDINGS_CHANGED`, and
   recounts in place when the shape holds. Test in MA-03.
5. **Count point moved** (`bar.countPoint` TOPLEFT): the total goes BOTTOMLEFT, and the two never overlap.
   Test in MA-04.

---

### Task MA-01: Account-wide holdings read

**Files:**
- Modify: `modules/Holdings.lua` (or create `modules/HoldingsAccount.lua` and add it to the TOC after
  Holdings.lua if Holdings.lua would pass ~400 lines)
- Modify: `core/Constants.lua` (add `C.LOCATIONS` = the 8 keys in default order)
- Test: `tests/test_holdings.lua`

**Interfaces:**
- Produces: `NS.Holdings:AccountItems() -> table|nil`, mapping
  `itemID -> { bags=, bank=, mail=, auctions=, altBags=, altBank=, altMail=, altAuctions= }` (integers,
  missing = 0). Returns nil when no source answers or the source cannot enumerate (Syndicator without
  GetAllCharacters/GetByCharacterFullName). `bags` is the live `NS.Compat.BagItems()`.
  `NS.Holdings:Generation() -> integer` (add it if absent). `NS.Constants.LOCATIONS`.

- [ ] Step 1: Write failing tests: `AccountItems sums per location from Loot History` (two holders: the
  current one with bags=5, bank=3, mail=2, auctions=1 for item 2447, and an alt with bags=4, bank=1,
  mail=6, auctions=7. Expect bags = live BagItems (e.g. 9, never 5), bank=3, mail=2, auctions=1,
  altBags=4, altBank=1, altMail=6, altAuctions=7). Also: `warband and unreadable holders are skipped`,
  `nil with no source`, `Syndicator enumerates when both functions exist`, `Syndicator without enumeration
  answers nil`, `cache keyed on holdings and bags generation`.
- [ ] Step 2: Run `KA0S_KIT_CLIENT=forever lua tests/run.lua test_holdings`. Expect FAIL.
- [ ] Step 3: Implement it. Wrap every call in pcall, as in `fromLootHistory`. Do not gate on
  `list.elsewhere` (that switch belongs to the recipe list). Keep the hook and generation machinery as it
  is.
- [ ] Step 4: Run the full gate. Expect green.
- [ ] Step 5: Commit `MA-01: account-wide holdings read per location`.

### Task MA-02: Settings schema

**Files:**
- Modify: `defaults/Profile.lua` (`bar.account = true`, `bar.where = { <8 keys> = true }`,
  `bar.whereOrder = C.LOCATIONS copy`)
- Modify: `settings/PageMatsBarItems.lua` (the rows: `M.bool("bar.account", …)`, 8 `M.bool("bar.where.<key>")`
  marked skipRender, `M.map("bar.whereOrder", …, isWhereOrder)`)
- Modify: `locales/enUS.lua`
- Test: `tests/test_schema.lua`, `tests/test_matsbar_items.lua`

**Interfaces:**
- Produces: `NS.MatsBar.Locations() -> { {key, on} }` in the stored order (unknown keys dropped,
  missing keys appended in default order). Put it in modules/MatsBar.lua next to `MB.Order`.
  `MB.AccountActive() -> boolean` (`bar.account ~= false` and `NS.Holdings:AccountItems() ~= nil`).

- [ ] Step 1: Failing tests: defaults present; `isWhereOrder` rejects a duplicate, an unknown key or a
  missing key; `Locations()` repairs an old or partial list; `AccountActive` is false with the switch off
  or with no source.
- [ ] Step 2: Run them. Expect FAIL.
- [ ] Step 3: Implement it. Labels and tooltips: "Count the whole account" with "Show mats from your bank,
  mail, auctions and alts too, with the account total in each slot's corner. Needs Loot History or
  Syndicator."
- [ ] Step 4: Run the gate. Expect green.
- [ ] Step 5: Commit `MA-02: account and Locations settings`.

### Task MA-03: The ranked account model

**Files:**
- Modify: `modules/MatsBar.lua` (`scan`, `bucketize`, `consider`, `MB.SortItems`, `MB.Model` memo,
  `laid` comparison, a `HOLDINGS_CHANGED` listener beside the `BAGS_CHANGED` one at the file end)
- Test: `tests/test_matsbar.lua`

**Interfaces:**
- Consumes: MA-01's `AccountItems`, `Generation`. MA-02's `Locations`, `AccountActive`.
- Produces: item entry `{ itemID, n, total, rank, away, grayed }` (`total`, `rank`, `away` are nil when
  account mode is inactive); category `{ key, total, account, top, items }` (`account` nil when inactive).
  `MB.SortItems(items, how)` honours `rank` (ascending) before `how`.

- [ ] Step 1: Failing tests: `account off/no source equals legacy model`; `rank follows the Locations
  order` (bags item, bank-only, auctions-only, alt-only: in that order); `reordering Locations reorders
  ranks`; `unticked location excluded from total and rank`; `bags unticked: bag mat ranked last, n still
  live bags`; `away is true only at bags 0, total > 0`; `Never show still hides an account mat`; `Always
  show mat held nowhere stays grayed with no total`; `HOLDINGS_CHANGED rescans, recounts in place when
  shape holds`; `category account = sum of item totals`.
- [ ] Step 2: Run them. Expect FAIL.
- [ ] Step 3: Implement it as the spec's Model section says. `consider` gets n = max(bags, total) for
  `MI.Visible`. Keep CCN ≤ 15 (split helpers).
- [ ] Step 4: Run the gate, including `tests/perf.lua` budgets. Expect green.
- [ ] Step 5: Commit `MA-03: ranked account-wide mats bar model`.

### Task MA-04: The slot's total and the away look

**Files:**
- Modify: `modules/MatsBarSlot.lua` (`b.total` font string, placement mirror, `SL.Paint(b, itemID, n,
  look, slot, total, away)`, `SL.Recount(b, n, look, slot, total, away)`)
- Modify: `modules/MatsBarBar.lua`, `modules/MatsBarGrid.lua` (pass `it.total, it.away`; the category
  button passes `cat.account` and away = (cat.total == 0 and (cat.account or 0) > 0))
- Modify: `core/Constants.lua` (`MATS_BAR.TOTAL_SIZE`, `MATS_BAR.TOTAL_COLOR`, `MATS_BAR.AWAY_SHADE`)
- Test: `tests/test_matsbar_look.lua`, `tests/test_matsbar_layout.lua`

- [ ] Step 1: Failing tests: total shown at TOPRIGHT for countPoint BOTTOMRIGHT, and BOTTOMLEFT for
  TOPLEFT (all four corners); hidden when `bar.counts` is off or total is nil; away → icon vertex shade
  AWAY_SHADE, not desaturated, count text gray; grayed → desaturated, no total; category button shows
  the category's bags total and account; Recount rewrites both numbers.
- [ ] Step 2: Run them. Expect FAIL.
- [ ] Step 3: Implement it. Repaint on skin switch the same way `b.count` is repainted.
- [ ] Step 4: Run the gate. Expect green.
- [ ] Step 5: Commit `MA-04: slot account total and away look`.

### Task MA-05: Locations list on the Items tab

**Files:**
- Create: `settings/LocationList.lua` (a port of `../ItemSearch/settings/SectionList.lua`: ReorderPool
  plus one AceGUI CheckBox per row, combat refusal, host built once, Park), added to the TOC before
  `settings/Pages.lua`
- Modify: `settings/PageMatsBarItems.lua` (`Items.Render` draws a "Locations" section first: the
  `bar.account` switch, the help line, then the list). Modify `settings/PageMatsBar.lua` `Park` to park
  the list too.
- Modify: `locales/enUS.lua`
- Test: `tests/test_matsbar_items.lua` (or a new `tests/test_location_list.lua`)

- [ ] Step 1: Failing tests: `Moved` is pure and correct; `Move` stores the whole `bar.whereOrder`;
  `Toggle` writes `bar.where.<key>`; in combat both are refused and nothing is written; rows are dimmed
  when `AccountActive()` is false; the drawn labels follow the stored order. Help copy: "Tick a location
  to count the mats it holds. Drag a location by its handle to set the priority: each mat shows by the
  highest location that holds it. Mail and auctions count as of each character's last visit." Hint
  tooltips: Bags, Bank, Mail and Auctions say "This character", and Mail and Auctions add "as of the last
  mailbox visit" or "as of the last auction house visit".
- [ ] Step 2: Run them. Expect FAIL.
- [ ] Step 3: Implement it.
- [ ] Step 4: Run the gate. Expect green.
- [ ] Step 5: Commit `MA-05: Locations drag list on the Items tab`.

### Task MA-06: Test mode sample

**Files:**
- Modify: `modules/TestMode.lua` (`BAR` gains `total`, `rank`, `away`; Herb gains a bank-only and an
  alt-only mat; Linen Cloth gets total 1350; BarModel fills `account`)
- Test: `tests/test_test_mode.lua`

- [ ] Step 1: Failing tests: the sample carries a top-corner total, two away Herb mats ranked after the
  bag mats, and category `account` sums.
- [ ] Step 2-4: Implement it and run the gate.
- [ ] Step 5: Commit `MA-06: test mode sample shows account totals and away mats`.

### Task MA-07: Docs and smoke rows

**Files:**
- Modify: `docs/ARCHITECTURE.md` (module map, settings, message bus: the bar follows HOLDINGS_CHANGED),
  `docs/schema.md`, `docs/settings-panel.md`, `docs/data-flow.md`, `README.md` (the mats bar feature
  line), `CHANGELOG.md` (Unreleased), `docs/smoke-tests.md` (rows MA-S1.. with Result blank: two numbers
  per slot, away dimmed, priority order, Locations drag and tick, Count the whole account off, without
  Loot History, an alt's mail and auctions after a visit, countPoint corners, test mode)
- Test: `tests/test_docs.lua`, `tests/test_surface_parity.lua`

- [ ] Step 1: Write the docs. Run the gate, since the doc suites check citations and parity.
- [ ] Step 2: Commit `MA-07: docs and smoke rows for the account-wide mats bar`.

### MA-FIN (lead only)

Independent whole-branch review (a `refs/notes/ka0s-review` note), push the branch, owner smoke, then on
go-ahead `/dev-copilot:finalize` (merge `--no-ff`, push, delete the branch). No tag, no bump.

## Resume

State is git. `git log --oneline master..feat/2026-12-24-matsbar-account | grep -o '^[0-9a-f]* MA-[0-9]*'`
lists the finished tasks. On a dirty tree, read the diff and continue the task it belongs to. Never reset
work you haven't read. Dependencies: MA-03 needs MA-01 and MA-02. MA-04, MA-05 and MA-06 need MA-03. MA-07
comes last.
