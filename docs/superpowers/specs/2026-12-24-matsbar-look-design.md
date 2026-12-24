# Mats bar: counter and slot look settings (design)

Date: 2026-12-24. This is round 2 of the account-wide mats bar, on the same branch
(`feat/2026-12-24-matsbar-account`, which is not yet merged). The owner's request and rulings come from
the conversation on 2026-12-24.

## The owner's request

1. The account counter is drawn in the same color as the current character's (bags) counter, not gold.
2. Settings to change the size, color, font, position and so on of the counters.
3. Settings to change the look of the flyout buttons: button border, background color, text color.

## Rulings (AskUserQuestion, 2026-12-24)

- **Separate blocks.** The "Bags count" and the "Account total" each get the canonical Font block
  (`O.FontGroup`: font, size, color, Use class color, flags, shadow, and the three follow-the-skin
  companions) and their own position (anchor plus X and Y offset). Both colors default to following
  the skin, the same text color the count draws in today. That covers request 1.
- **Both.** A shared slot look styles every slot: the bar's category buttons, flyout slots and grid
  slots. It carries a slot border (`O.BorderGroup`: style, thickness, color, Use class color, follow
  the skin) and a slot background (a color with Use class color and Use the skin's color). On top of
  that, the flyout's panel gets its own backdrop and border, separate from the bar's.
- **Text color = the counters.** The counter Font blocks set the counters' color everywhere, the
  flyout included. No separate flyout text setting.

## Design

### Counters (Look tab, new subgroups "Bags count" and "Account total")

- `Show counts` (`bar.counts`) stays and governs both numbers.
- Bags count: an `O.FontGroup` over the paths `bar.count*` (for example `bar.countFont`,
  `bar.countFontSize`, `bar.countFontColor`, `bar.countUseClassColorFont`, `bar.countFontFlags`,
  `bar.countFontShadow`, `bar.countFontFromSkin`, `bar.countFontColorFromSkin`,
  `bar.countFontShadowFromSkin`; the exact suffixes are whatever the composer emits for a `bar.count`
  prefix). Default size 12 (today's `C.MATS_BAR.COUNT_SIZE`). Position: the existing
  `bar.countPoint`, plus `bar.countX` and `bar.countY` (−20..20 px, default 0) added to the current
  2 px inset.
- Account total: the same block over `bar.total*`, default size 10 (today's `TOTAL_SIZE`). Position:
  `bar.totalPoint`, which takes "auto" (default: the corner mirrored vertically from the count, today's
  rule) or BOTTOMRIGHT, BOTTOMLEFT, TOPRIGHT, TOPLEFT, CENTER, TOP, BOTTOM; plus `bar.totalX` and
  `bar.totalY`. Dimmed while account mode is inactive.
- **Request 1:** with defaults, the total resolves exactly like the count: the skin's HUD text color
  (`hud.text`). The `tc.matsTotal` gold token is retired, so nothing draws gold by default. The away
  slot's gray "0" (`tc.matsAway`) stays: it says "none here", not "a different counter".
- The face is the HUD font through LibSharedMedia when `…FontFromSkin` is off and a font is picked.
  Flags and shadow follow the skin unless they are set. Everything repaints on a skin switch and on a
  setting change. A face is set only when it changed (the perf rule PF-TC-01 and the bytes ceilings
  stand).

### Slots (Look tab, "Slots" subgroup, shared by every slot)

- `O.BorderGroup` over `bar.slotBorder*`: style, thickness (0 keeps today's 1 px HUD edge), color, Use
  class color, follow the skin. The existing `bar.slotBorder` pick (skin, quality, category) becomes the
  **color source**. "skin" means the group's color resolution (class color, then skin, then swatch).
  "quality" and "category" override the color as today. Rename its label to "Slot border color" and
  keep its key, so no migration is needed. If the composer's paths collide with the existing
  `bar.slotBorder` key, use the prefix `bar.slotEdge` instead.
- Slot background: `bar.slotBg` color plus `bar.slotBgClassColor` and `bar.slotBgFromSkin` (default
  true: the skin's slot or HUD background, today's look), drawn behind the icon. It shows at icon
  zoom and on transparent icon edges.
- These apply to the category buttons, flyout slots and grid slots alike.

### Flyout panel (Look tab, new "Flyout" subgroup)

- `bar.flyOwnLook` (bool, default false): "Give the flyout its own backdrop and border". While it is
  off, the flyout shares the bar's backdrop and border, as today, so nothing changes until the player
  opts in.
- While it is on: `bar.flyBackdrop`, `bar.flyBackdropColor` (+ClassColor, +FromSkin) and
  `bar.flyBorder`, `bar.flyBorderColor` (+ClassColor, +FromSkin) and `bar.flyBorderSize`. These mirror
  the bar's hand-written block and its documented deviation (no border style picker: thickness 0 follows
  `S.BarBorder`). Defaults copy the bar's defaults. Rows are dimmed while `bar.flyOwnLook` is off.

## Non-goals

No change to the bar's own backdrop and border block. No change to item tooltips or the model. No
new font files (the picker is `Ka0sMedia_Font` only).

## Constraints

The repo's CLAUDE.md gate. Schema rows through `NS.SetByPath`. enUS locale keys (the composer's own
words are English and allowed, as the existing deviation row records). The 1500-line cap, CCN ≤ 15,
and the perf budgets in `tests/perf_budgets.lua`: raise a bytes ceiling only with the measured numbers
in a comment, never an API-count ceiling. The `docs/ARCHITECTURE.md` deviation row for options-ui-§16
gains the flyout block.
