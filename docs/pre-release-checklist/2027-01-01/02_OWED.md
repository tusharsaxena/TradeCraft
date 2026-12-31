# TradeCraft: owed before the release, 2027-01-01

## The owner, in game

26 smoke rows (B8), new or reworded since 2.2.0 and blank. Run each or rule it, and write the result on its line.

- TREE-38, `docs/smoke-tests.md:322`: the Recipe tree scale
- BAR-18, `docs/smoke-tests.md:416`: the Mats Bar page's six tabs (reworded, so its old result was cleared)
- BAR-55, `docs/smoke-tests.md:707`: the header's tooltips sit above their icons
- BAR-56, `docs/smoke-tests.md:710`: the Counts and names tab
- CARD-22, `docs/smoke-tests.md:914`: a gathering node's required skill, read from ForeverDB
- ROWS-24, `docs/smoke-tests.md:1132`: the profit and the name colors, each on its own switch
- CHOOSE-10, `docs/smoke-tests.md:1189`: disabled, EllesmereUI's option is left alone
- BADGES-11, `docs/smoke-tests.md:1258`: Show source badges
- PANEL-6, `docs/smoke-tests.md:1286`: the settings pages' words
- TEST-12, `docs/smoke-tests.md:1422`: the sample Bronze Tube reads Not learned everywhere
- TEST-13, `docs/smoke-tests.md:1427`: the toast is placed in test mode
- DIAG-6, `docs/smoke-tests.md:1460`: the diagnostics report in the console (reworded, so its old result was cleared)
- DIAG-8, `docs/smoke-tests.md:1472`: the Professions window's trace
- DIAG-9, `docs/smoke-tests.md:1479`: the shopping list's trace
- DIAG-10, `docs/smoke-tests.md:1483`: the tracker's and the mats bar's trace
- DIAG-11, `docs/smoke-tests.md:1487`: the report's lists
- DIAG-12, `docs/smoke-tests.md:1490`: the tracker hidden by a fight
- TOOLTIP-8, `docs/smoke-tests.md:1549`: each tooltip line on its own switch
- SHOP-19, `docs/smoke-tests.md:1656`: prices in coins everywhere
- SHOP-20, `docs/smoke-tests.md:1663`: the shopping list scale
- TRACK-14, `docs/smoke-tests.md:1736`: the tracker scale
- TRACK-15, `docs/smoke-tests.md:1740`: the tracker opacity
- TRACK-16, `docs/smoke-tests.md:1745`: Hide in combat
- TRACK-17, `docs/smoke-tests.md:1750`: the toast's duration and place
- FADE-10, `docs/smoke-tests.md:1840`: the windows Tool window scale names, each opened
- FADE-11, `docs/smoke-tests.md:1845`: the TradeCraft or EllesmereUI chooser fades

One capture (B11): the item tooltip's fill runs changed code (`modules/Tooltip.lua`, `modules/Classify.lua`, `core/Format.lua` and the vendored
source rules), and no capture is newer. Follow the steps of `/tc perf` while you point at mats in your bags, then record it with
`/dev-copilot:wow-perf-analysis`. You may waive it for this release instead, with a reason.

## The owner, a decision

Confirm version 2.3.0 and its release notes (03_VERSION.md).

One open question. It does not block by itself, but the verdict stays blocked until it is answered, and done if the answer is yes:

- `DOCS:core/ForeverDBSetup.lua:first-reader` (core/ForeverDBSetup.lua:8): May the header comment of core/ForeverDBSetup.lua be corrected, so that it says when ForeverDB really loads (comment text only)? Recommended: Yes. Nothing changes in game. It touches a Lua file, so the release battery (about a minute) has to run again after it. The answer `leave` also clears it for this release.

Warnings to read (01_CHECKLIST.md): 72 older smoke checks (W1), one low enhancement, #2 (W2), screenshots older than the look (W3), two debug
rows that wait for LibKa0s (W7).

## A command

- `docs/known-limitations.md:214` (B13): `/dev-copilot:sync-docs`, then commit. A change under docs/ keeps the battery valid.
- `core/ForeverDBSetup.lua:8` (B13), if the answer is yes: `/dev-copilot:wow-apply-fixes`, then `/dev-copilot:wow-automated-tests release=2.3.0 commit`, because a Lua file changes.
- The screenshots (W3), if you want them fresh: `/dev-copilot:wow-screenshot-showcase`.

## The bump

B12: `/dev-copilot:bump-version 2.3.0`, once this check says ready.

## After the bump is merged and pushed

B14: `/dev-copilot:wow-update-curseforge-project apply`, then this check again with `after-bump`.
