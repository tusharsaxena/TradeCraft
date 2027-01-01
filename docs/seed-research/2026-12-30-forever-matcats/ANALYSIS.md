# Analysis — mat categories, 2026-12-30 (WoW Forever 1.60.1.71619)

Hand-written; the rest of this bundle is generated and frozen. Previous run:
`docs/seed-research/2026-12-04-forever-matcats/` (1.60.1.71139).

## What the build changed

Six trade goods were added, none removed, and none of the 664 earlier ones changed its name, subclass or
any other `Item` column. All six are in subclass 11 (Other) and match no rule in
`tools/seeds/matcats_rulings.json`, so they come out Other. The 412 written rows and every
per-category count are the same as the previous run's.

`ItemSparse` (whole table, same build) gives all six the same shape: epic, binds on pickup, unique,
item level 80, and usable only at profession rank 300. `SpellReagents` and `SpellName` (same build,
read for evidence and not frozen here) name each as the single special reagent of one recipe.

| Id | Name | Profession | Used by | Proposed |
| --- | --- | --- | --- | --- |
| 266138 | Peculiar Fungus | Alchemy | Blessed Moonwell Water (1277779) | Other |
| 266139 | Incendius' Fury | Blacksmithing | Dark Iron Brazier (1277780) | Elemental |
| 266140 | Scholomance Ritual Candle | Enchanting | Wisplight Lantern (1277781) | Other |
| 266141 | Radiant Power Crystal | Engineering | Moongazer's Lens (1277782) | Other |
| 266142 | Smoldering Hide of the Beast | Leatherworking | Drums of Glory (1277783) | Leather |
| 266143 | Hexxed Cloth | Tailoring | Shroud of Stars (1277784) | Cloth |

The category also feeds the source badge: `modules/Classify.lua` reads Herb, Ore, Stone, Leather and
Fish as gathered by that profession, ahead of a vendor or a drop. That is why the fungus and the
crystal are proposed as Other. The hide would read as skinned under Leather, which is unconfirmed.
Where the six come from is not in the tables read here, so no source is claimed.

## Rulings

No recorded precedent names any of these ids, so each was a question for the owner
(`docs/pre-release-checklist/attempt.json`). The owner answered all six on 2026-12-31, each as proposed in
the table above. They are `items` entries in `tools/seeds/matcats_rulings.json`, each with its `why`:

- **Elemental:** Incendius' Fury (266139).
- **Leather:** Smoldering Hide of the Beast (266142). The Leather category makes its source badge
  read as gathered by Skinning; that is likely for a hide, and not confirmed.
- **Cloth:** Hexxed Cloth (266143).
- **Other, as before:** Peculiar Fungus (266138), Scholomance Ritual Candle (266140) and Radiant Power
  Crystal (266141). Recorded so they are not asked again; an item ruled Other gets no row in the file.

## Result

Applied on 2026-12-31 from this bundle, without deriving again. The shipped file now holds 415 trade goods,
up from 412: Cloth 24, Elemental 21 and Leather 64, each one more than before, and the rest unchanged.
`MANIFEST.json` and `SOURCES.md` keep the counts of the derive on 2026-12-30, before these rulings (412).
