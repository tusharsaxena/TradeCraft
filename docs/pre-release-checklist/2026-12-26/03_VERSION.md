# TradeCraft: version proposal, 2026-12-26 (releasing-§3)

- Base: 2.1.0 (TOC `## Version:` at 2.1.0-release)
- Proposed: **2.2.0 (minor)**; written by c4787cd "Release 2.2.0" (TOC `## Version: 2.2.0` at HEAD)

## The owner's ruling

- The owner ruled 2.2.0 for every addon (2026-12-26, after the first bumps were pushed and synced): "for all of the addons, make them a minor version increase - so they should all be on 2.2.0 now" (Ka0sAddonsCommonTasks docs/2026-12-26-RELEASE/00_PLAN.md). The record names 2.2.0. Here releasing-§3's own proposal is also 2.2.0 (minor), so the ruling and the proposal agree; nothing was re-bumped.

## The commits that set the level (all minor: new settings or features)

- 8f34217 "ML-01: counter font and position settings, total in the count's color": new mats-bar counter settings (countFont*, totalFont*, countX/Y, totalX/Y)
- 1fc63e2 "ML-02: shared slot border and background settings": new slot look settings (slotBg, slotBorder*)
- f4bea0d "ML-03: flyout's own backdrop and border": new flyout look settings (flyOwnLook, flyBackdrop*, flyBorder*)
- 42cd28b "MA-02: account and Locations settings", with f9347b2, c49b7ed, 7edcd11, de458b4: an account-wide mats bar and a Locations drag list (account, where, whereOrder)
- 5200c8b "MS-01: stacked counters, the count over "/total", no gray 0 by default": a new counter layout (totalPoint "stack", awayGray)
- 82b3a1c "LN-AD-TradeCraft: announce load-time indexing in chat": a new setting (announceLoad)
- d5a33af "TA-1" and 8e408f6 "TA-2": Shift-click an item to search the open auction house; 1ab87f9 "TA-3": a Ready to craft toast that opens the recipe

## Raised or lowered from the helper

- TS3-1/2/3 (20ebfd0, test mode samples), the REL restamps and rulings, and the release battery's 2a2f238 refactor: patch or none; c4787cd "Release 2.2.0" is the bump itself.
- The helper also ranked c6542df "README: Usage in feature sub-sections" minor from its words. Lowered to wording: it is a README restructure. The level stays minor because of the commits above.

## Flags

- None. `waypoint.provider`'s default moves from "tomtom" to "auto" (07bfbb2, #141), and schema step 7 (sharedProvider, core/Database.lua) keeps every stored pick, so this is not breaking.
