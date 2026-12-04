# Analysis — mat categories, 2026-12-04 (WoW Forever 1.60.1.71139)

The first run of `tools/seeds/matcats.py` (Ka0s TradeCraft, the plan's M2). Hand-written; the rest of
this bundle is generated and frozen.

## What the build has

664 trade goods (item class 7), 611 of them named. By subclass: 0 (4), 1 Parts (53), 2 Explosives
(5), 5 Cloth (25), 6 Leather (68), 7 Metal & Stone (63), 8 Meat (81), 9 Herb (45), 10 Elemental (16),
11 Other (262), 12 Enchanting (42). Subclass 11 is mostly quest supply crates (`Waylaid Supplies`,
`Supply Shipment`), deprecated rows and mob parts.

## The rulings this run made

All in `tools/seeds/matcats_rulings.json`, each with its `why`:

- **Fish out of Meat.** Every `Raw ` name in subclass 8, plus Darkclaw Lobster and Seasonal Fish
  Steaks; and from subclass 11 the fish caught for oil or alchemy (Stonescale Eel, Lightning Eel,
  Oily Blackmouth, Firefin Snapper, Whimsyfin).
- **Egg out of Meat.** Raptor Egg, Small Egg, Giant Egg.
- **Spice.** Mild, Hot and Soothing Spices (11), Exquisite Spices, Holy Salts and Simple Flour (8).
- **Metal & Stone split.** Ore by name (` Ore`, plus Pyrite, Bauxite and Pitchblende, which carry no
  such word); Bar (` Bar`, ` Ingot`, `Plates`); Elemental Flux to Parts; the rest Stone.
- **Parts.** Subclasses 1 to 3, and the bought supplies in 11: vials, flux, dyes, bleach, blank
  parchment, simple wood, star wood, thick logs.
- **Stone from 11.** The gems and crystals mined from veins (Malachite through Azerothian Diamond,
  Arcane Crystal, Souldarite, Torbernite, Fel Crystal).
- **Elemental from 11.** Blood of the Mountain, Fiery Core, Lava Core, Righteous Orb.
- **Skipped.** Deprecated, OLD, NYI, quest crates, emblems: written as nothing (Other).

## Result

412 trade goods written: Bar 19, Cloth 23, Egg 3, Elemental 20, Enchant 42, Fish 25, Herb 43,
Leather 63, Meat 48, Ore 15, Parts 73, Spice 6, Stone 32. The rest fall to Other at run time. The
mob parts left in Other (venom sacs, claws, fangs, mojo, pearls) are a deliberate non-ruling: they are
drops, and Other is where the mats bar keeps miscellany.

## What a later run re-checks

- The names a new build adds to subclasses 8 and 11 (the two the subclass cannot place).
- Whether the gems keep their subclass-11 filing.
