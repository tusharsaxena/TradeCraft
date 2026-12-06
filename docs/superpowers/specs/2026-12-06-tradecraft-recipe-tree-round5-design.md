# TradeCraft — Recipe Tree round 5 (the owner's in-game review of round 4)

Date: 2026-12-06. Branch `feat/2026-12-06-recipe-tree-round5`. A short design: the owner gave the
feedback with screenshots, ruled the two open questions (the side button's host look is an accepted
deviation; the icon is `Ability_Repair`, picked from an in-game preview of 25) and approved the rest.

## Intent

Round 4 shipped, and the owner's first session with it on WoW Forever found the side button out of
place among the profession tabs, the recipe row's tooltip silent, the shopping list stuck where it
opens, the tracker hard to reach and impossible to put away for good, and no way to change what
either list holds. Round 5 fixes those.

## The feedback and what gets built

| # | The owner said | Build |
|---|---|---|
| 1 | The side button's icon does not look good; it does not match the other tabs; account for EllesmereUI; look at how OutfitterReborn does it | The button is made from the client's own `LargeSideTabButtonTemplate` (a CheckButton, the strip's art), as ForeverCore's and SkillUp's profession tabs are, with `Interface\Icons\Ability_Repair` filling its interior (`SetFillToInterior`). It wears the host's look, not the skin: an accepted deviation (below). EllesmereUI leaves these tabs stock (its Blizzard skin names `LargeSideTabButtonTemplate` "deliberately 100% stock"), so the template matches with or without it. Without the template (a client that lacks it) the round 4 Ka0s look stays as the fallback |
| 1a | (overlap) | The button is a child of ProfessionsFrame, not UIParent, so ForeverCore's `ProfessionTabs` column walk (which inspects the window's children) sees it and stacks its own tabs under it; our slot scan (`Compat.EdgeColumn`) keeps finding the first free slot. Creating a child of the window writes no field on it, as the follower frame already does (docs/taint.md) |
| 2 | When the tree opens, the button goes away | The button stays while the Professions window shows; it is checked while the tree is shown (as a profession tab is for its page) and its click toggles the tree |
| 3 | The row tooltip does not show | Likely cause: the client's row initializer re-sets the row's OnEnter on each reuse, which drops a one-time `HookScript`. Each row init re-hooks only when the row's OnEnter is no longer the one we hooked. `/tc probe` notes whether a hook was re-applied, so the owner's next session can confirm the cause |
| 4 | The shopping list cannot be moved | It drags by its title bar always (no lock). Where it is dropped is remembered per character (`char.shopPoint`, a raw char field as the tracker's `char.trackerPoint` is) and used whenever it opens away from a vendor; at a vendor it still opens beside the merchant window, its job |
| 5 | `+ Shopping list` under the reagents should open the list | The reagent badges' button adds the recipe and opens the window (beside the merchant when one is open, else at `char.shopPoint`). The Recipe tree's `+ Shopping list` does the same |
| 6 | No way into the tracker | A tracker mark on the Recipe tree's title bar beside the shop mark (LibKa0s `task` icon), toggling the tracker as `/tc track` does |
| 7 | Add, remove and change quantities in both lists | Each shopping-list row and each tracker band shows `−` `+` `×` under the pointer: the shopping row's need moves by one item (`−` to what the bags hold takes it off), the tracker's crafts by one (1..`C.TREE.QTY_MAX`), and `×` removes the entry |
| 9 | The Recipe tree should open whenever a profession window opens | The tree opens with every Professions window show. Its close mark, Escape, `/tc hide` and the `Recipe tree ›` button hide it for that visit only and write nothing; `tree.open` becomes a drawn setting, `Open the Recipe tree with the Professions window` (default on), on the Recipe tree page. Replaces v0.2.0's remembered open state |
| 10 | Color the pip's number by the recipe's difficulty | The pip's text takes the recipe's band at the player's skill (`NS.RecipeCard.BandOf(Compat.ProfessionSkill(id), Compat.RecipeSkillThresholds(id))` → `RC.BAND_TOKEN`), the same tokens as the card's skill bar; its backing keeps the state's tint. With no skill or no thresholds the state's own color stays |
| 11 | Count the bank and same-server alts in the pip | Not this round: filed as issue #3 for investigation |
| 8 | The tracker shows on every /reload and cannot be turned off | Whether the tracker is open is remembered per character (`char.trackerOpen`, a row drawn by no control, as `tree.open` is): its close mark writes false, the tracker mark, `/tc track` and a new Track write true. It no longer comes back on a reload after a close |

## Approaches considered

- **The side button (1).** (a) Register through ForeverCore's `ProfessionTabs`; (b) our own button
  from the same template, a child of the window, in the column; (c) keep round 4's Ka0s-skinned
  button. (a) is a page API: selecting a tab hides the native pages and checks the tab, which is not
  a toggle for a separate window, and ForeverCore is an optional dependency. (c) is what the owner
  rejected. (b), the way OutfitterReborn joins the character window's strip on Forever. Owner's call
  on the look (an accepted deviation), builder's on the mechanism.
- **The icon.** The owner chose from 25 candidates drawn in the client's own side-tab frame:
  `Ability_Repair`.
- **The tooltip fix (3).** (a) Re-hook on every init only when the script changed; (b) a motion-only
  overlay of ours over the row. (b) takes the pointer from the row, so its own highlight and
  tooltip stop. (a).

## Accepted deviation (to record in docs/ARCHITECTURE.md)

`skinning-§1` / `skinning-§9`: the side button draws the host's side-tab art
(`LargeSideTabButtonTemplate`), not the Ka0s skin; no `NS.Skin` call paints it. Why: it sits in the
host's own tab column, and the owner ruled that matching the neighboring tabs is the point, as
OutfitterReborn's `DEV-SKIN-SHEET-BUTTON`. Decided 2026-12-06, owner ruling. Re-check when the
standard gains a host-matched ingress exception, or the client changes its side tabs.

## Constraints

- No field is written to ProfessionsFrame, a Blizzard row or another addon's tab; the button is a
  child of the window and the row hooks are post-hooks.
- New stored state: `char.trackerOpen` (a schema row drawn by no control, default true) and
  `char.shopPoint` (the shopping list's dropped position, a raw char field like `char.trackerPoint`,
  no row). Both are new keys, so no migration.
- The tracker mark and the row controls use LibKa0s `task`, `add` and `dash`: added to CLAUDE.md's
  `LibKa0s icons:` declaration, their files copied from the vendored tag (v1.127.0).
- Every window keeps opening and closing in combat as before; nothing new is protected.

## Left to the builder

- The row controls' size and art (LibKa0s `add`, `dash` and `close` glyphs, or text), and how they
  share the row with the existing need, price and bar.
- The tracker mark's tooltip text and its place among the title marks.
