# Mats bar: counter and slot look settings Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Counters drawn in the count's color, with full Font and position settings for each counter.
Every slot gets a shared border and background look, and the flyout panel can have its own backdrop
and border.

**Architecture:** New schema rows on the Mats bar page's Look tab, built from LibKa0s composers
(`O.FontGroup`, `O.BorderGroup`, `O.ColorPair`, reached through `settings/OptionsSetup.lua`'s
helpers). `modules/MatsBarSlot.lua` reads the rows in its paint and backdrop.

**Tech Stack:** Lua 5.1, Ace3, LibKa0s v1.140.1 (vendored), the headless harness.

**Spec:** `docs/superpowers/specs/2026-12-24-matsbar-look-design.md` (round 2 of
`2026-12-24-matsbar-account-design.md`).

## Global Constraints

- Branch `feat/2026-12-24-matsbar-account`. Subjects start `ML-NN: `. Commits end with the session's
  trailers. Do not push, merge, tag or bump.
- The gate as in the round 1 plan: both test runs, bounded luacheck 0/0, and the matcats check. 1500-line
  cap, CCN ≤ 15. Perf: never raise an API-count ceiling. A bytes ceiling is raised only with the measured
  numbers in a comment.
- Defaults reproduce today's look exactly, except for request 1: the total's color becomes the count's.

## Review Focus

1. **Defaults:** a fresh profile looks identical to the current branch, except the total is white (`hud.text`). Test in ML-01 and ML-02.
2. **Skin switch:** the counters' faces and colors, the slot edge and background, and the flyout's own backdrop all repaint. Test per task.
3. **Account mode off:** the Account total rows are dimmed, and nothing is drawn. Test in ML-01.
4. **`bar.slotBorder` quality or category:** the color is still the item quality or category accent while the style and thickness come from the group. Test in ML-02.
5. **Flyout own look off:** the flyout reads the bar's backdrop and border byte for byte. Test in ML-03.

---

### Task ML-01: Counter styles

**Files:** `defaults/Profile.lua`, `settings/PageMatsBar.lua` (`slotRows` split: new subgroups "Bags
count" and "Account total"), `modules/MatsBarSlot.lua` (`hudFont` and the count and total placement
read the rows), `core/SkinSetup.lua` (retire `tc.matsTotal`), `core/Constants.lua`, `locales/enUS.lua`,
`tests/test_matsbar_look.lua`, `tests/test_schema.lua`.

- [ ] Failing tests:
  - defaults: count size 12, total size 10, both colors from the skin;
  - the total's color equals the count's (`hud.text`) at defaults;
  - a picked font, size, color, flags or shadow applies to the right string only;
  - `bar.countX` and `countY` move the count;
  - `bar.totalPoint` "auto" mirrors (all count corners), and a fixed point plus offsets places it;
  - the total rows are dimmed while `MB.AccountActive()` is false;
  - the face is set only when it changed (perf).
- [ ] Implement, run the gate, commit `ML-01: counter font and position settings, total in the count's color`.

### Task ML-02: Shared slot look

**Files:** `defaults/Profile.lua`, `settings/PageMatsBar.lua` ("Slots" subgroup: BorderGroup plus the
background ColorPair; relabel `bar.slotBorder` to "Slot border color"), `modules/MatsBarSlot.lua` (the
edge's style, thickness and color, the background texture), `locales/enUS.lua`,
`tests/test_matsbar_look.lua`.

- [ ] Failing tests:
  - defaults draw today's edge and background;
  - the style, thickness and color apply to category, flyout and grid slots;
  - quality and category still win the color;
  - Use class color and Use the skin's color resolve in the right order;
  - the background color shows;
  - a skin switch repaints it.
- [ ] Implement, run the gate, commit `ML-02: shared slot border and background settings`.

### Task ML-03: Flyout own backdrop and border

**Files:** `defaults/Profile.lua`, `settings/PageMatsBar.lua` (new "Flyout" subgroup on Look),
`modules/MatsBarSlot.lua` (the Backdrop for the flyout panel), `modules/MatsBarBar.lua` (the flyout's
backdrop call), `locales/enUS.lua`, `tests/test_matsbar_look.lua`, `tests/test_matsbar_layout.lua`.

- [ ] Failing tests:
  - off: the flyout's backdrop and border equal the bar's;
  - on: its own color, border, thickness, class color and skin companions apply, and the bar is unchanged;
  - the rows are dimmed while off;
  - a skin switch repaints it.
- [ ] Implement, run the gate, commit `ML-03: flyout's own backdrop and border`.

### Task ML-04: Test mode, docs and smoke rows

**Files:** `docs/ARCHITECTURE.md` (the options-ui-§16 deviation row gains the flyout block; link this
spec and plan), `docs/schema.md`, `docs/settings-panel.md`, `docs/smoke-tests.md` (next free BAR rows,
Result blank: counter font, size, color and position; total auto and fixed corner; slot border and
background; flyout own look; skin switch), README feature line, `docs/test-cases.md` and the test badge
if counts moved, and `docs/known-limitations.md` if needed.

- [ ] Write the docs, run the gate, commit `ML-04: docs and smoke rows for the mats bar look settings`.

## Resume

`git log --oneline master..HEAD | grep ' ML-'` lists the finished tasks. ML-02 and ML-03 depend on
ML-01 only through shared files, and the tasks run in order.

## Addendum: ML-05 (owner ruling, 2026-12-24, after ML-REV)

ML-REV found the slot background hidden behind opaque icons. The owner ruled: shrink the icon while a
fill shows, so the fill reads as a frame. `C.MATS_BAR.BG_INSET` (2 physical px) past any edge of ours,
capped at a quarter of the slot; a clear fill gives the icon its whole slot back. Test: "a slot
background insets the icon so it shows as a frame, past our own edge (ML-05)"; smoke BAR-44 reworded.
