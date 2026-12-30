# Mats bar header and "Taught by": design

Issues [#7](https://github.com/tusharsaxena/TradeCraft/issues/7) and
[#8](https://github.com/tusharsaxena/TradeCraft/issues/8). Approved by the owner on 2026-12-30.
Mockups: <https://claude.ai/artifact/HA3DWLci8M4rWjymE1dxVr>.

## Intent

- #7: switch the mats bar between this character and the whole account without opening the settings.
- #8: a recipe not learned yet says who teaches it, and where.

## Rulings (the owner, 2026-12-30)

| Question | Ruling |
|---|---|
| Header look | Mockup A: a thin title bar inside the bar, "Mats" at the left, the switch at the right. Today's shared drag strip still docks above it while unlocked |
| On by default | Yes, with a **Show header** setting |
| Trainers on the card | Mockup B: one line with the nearest, the rest in its tooltip |
| Which recipes | Only recipes not learned, trainer recipes and pattern recipes alike |

Also agreed: the switch works while locked and in combat; the header fades with the bar and stays on
top whichever way the bar grows; flyouts get none; with neither Loot History nor Syndicator the Account
side is disabled and says why; the other faction's trainers are hidden; nearest first; a click sets a
waypoint; a trainer recipe with no recorded trainer says so.

## Approaches

- **Header.** A (chosen) keeps the shared drag strip. B (switch only) has no title and reads least like
  the other windows. C (one strip that gains the marks when unlocked) would replace the shared
  DragHandle with one of our own.
- **Trainers.** A, a section listing three; B (chosen), one line and a tooltip, costs the card least room.
- **Where the lookup lives.** LibKa0s' `Trains(npcID)` answers what a trainer teaches, not who teaches a
  recipe. Inverting it here covers 122 recipes; ForeverDB's `recipe[spell].t` covers 434 and only the
  library may read that table. So LibKa0s gains one member, and TradeCraft re-vendors.

## #7: the header

- New setting `bar.header` (boolean, default true), **Show header**. The switch writes the existing
  `bar.account` through the one write seam, so the panel's checkbox follows it.
- 24 px high, at the top inside the bar's frame, in both layouts. The layouts start under it. The hint
  line of an empty bar sits under it too.
- The skin's own title bar tokens, HUD font rules (Ignore fonts covers it).
- The lit side is what the bar does now: Account only while `bar.account` is on and a source answers.
- **Too narrow:** the title goes first; when the words do not fit either, the switch shows the `person`
  and `people` icons, each with its word as its tooltip title. The bar is never narrower than those.
- Header off: the bar is laid out exactly as before this change.
- Left click only. A drag that starts on the header (not on the switch) moves an unlocked bar.
- Whether a source is installed is asked with `NS.Holdings:Source()`, never by walking the account.

## #8: "Taught by"

- New LibKa0s member `RecipeTaught(spellID)` on `LibKa0s-ForeverDB-1.0`.
- A recipe the player knows shows nothing. Otherwise the card opens with a **Taught by** section of one
  row, above Skill, and the header's sub-line starts with "Not learned".
- **A trainer recipe:** the nearest trainer's name, and at the right its zone and "+N more".
- **A pattern recipe:** the pattern item's name, and at the right its best source and zone (a vendor
  before a drop), with "+N more".
- **Both:** the trainer row, and the tooltip lists the pattern too.
- **Trainer recipe, no trainer recorded:** "A trainer", "none recorded".
- **ForeverDB not loaded:** the pattern's name when there is one, else "A trainer", with the existing
  "Loading sources…" / "Source needs ForeverDB" note.
- **The tooltip:** titled "Taught by", the profession and skill needed ("Engineering 105"), then up to
  8 names with their zones, nearest first, then "and N more".
- A click sets a waypoint on the row's nearest source; nothing when there is none.
- No training price: ForeverDB knows it for about 3 in 10 of these recipes.

## Non-goals

A trainer browser, the recipe list's rows and tooltips, the reagent card, Retail, and any change to what
the account mode counts.

## Data (ForeverDB 2026.12.29.365, measured 2026-12-30)

2255 recipes: 434 with trainers (199 trainers, 1 to 25 a recipe, all with a map position, 94 Alliance,
90 Horde, 14 both, 1 unknown), about 1780 taught by an item, 27 by both, 64 with neither.
