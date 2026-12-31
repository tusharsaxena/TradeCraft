# Seed validation — Ka0s TradeCraft

The seed-validation contract `/dev-copilot:wow-validate-seeds TradeCraft <flavor>` runs. The command
supplies the loop (clean tree, one date, status, derive, rule, apply, gate, hand-back) and its
standing rules; this file supplies TradeCraft's procedure. The headings below are the interface the
command reads, so keep their names.

TradeCraft carries one seed of its own: the **mat categories** (`defaults/MatCategories_Forever.lua`,
flavor `forever-matcats`). The recipe table and the gathering nodes are LibKa0s-Recipes-1.0's, and
their contract is LibKa0s's own `docs/validate-seeds.md` (flavor `forever-recipes`).

The mats bar groups trade goods into fourteen categories (Herb, Ore, Bar, Stone, Cloth, Leather,
Meat, Fish, Egg, Spice, Elemental, Enchant, Parts, Other; `core/Constants.lua` `C.CATEGORIES`).
WoW Forever's item classes cannot place them alone: fish, eggs, meat and spices share trade-goods
subclass 8 (Meat), and vials, flux, dyes, gems and some fish sit in subclass 11 (Other). So the seed
is generated from the client's own DB2 data and a small file of hand rulings.

## Flavors

| Flavor | Source | Seed files | Tools |
| --- | --- | --- | --- |
| `forever-matcats` | wago.tools product `wowf` (WoW Forever), always with `?build=` (clients-§10): `Item` (class 7 rows) and `ItemSparse` (their `Display_lang`) | `defaults/MatCategories_Forever.lua` (generated whole; `apply` writes it) | `tools/seeds/matcats.py`, rulings `tools/seeds/matcats_rulings.json`, gate `tools/seeds/test_matcats.py` |

## Rules

### The mat categories (`forever-matcats`)

- **Generated from rulings, never hand-edited.** `apply` writes the file whole from one frozen bundle
  and the rulings file; `tools/seeds/test_matcats.py`'s drift case regenerates it from the bundle its
  header names and fails on any difference.
- **The precedence**, first match wins: `items` (one item id, beats everything), `skip` (a name that
  is not a real trade good: `Deprecated`, `OLD`, `NYI`, quest supply crates, emblems), `names`
  (subclass plus a regular expression over the English name), then `subclass` (the subclass's
  category). Anything else is Other, and an item that comes out Other is not written, because Other
  is the runtime fallback anyway. A nameless row is not written.
- **The subclass map** is shipped too (`NS.MAT_SUBCLASS`): `modules/Classify.lua` falls back to it for
  a trade good the seed does not list (a later build's new item), through `C_Item.GetItemInfoInstant`.
- **A ruling's precedent.** Fish: every `Raw ` name in subclass 8, plus the fish caught for oil or
  alchemy filed under 11 (the eels, Oily Blackmouth, Firefin Snapper, Whimsyfin) and two named
  without `Raw`. Egg: a name ending ` Egg` in 8. Spice: the vendor spices (`Spices` in 8 or 11), the
  salts and Simple Flour. Parts: subclasses 1 to 3 (engineering parts, explosives, devices) and the
  bought supplies in 11 (vials, flux, dyes, bleach, parchment, wood) and Elemental Flux. Stone: the
  rest of Metal & Stone (stones, grinding stones, coal, obsidian) and the gems and crystals in 11.
  Ore and Bar split Metal & Stone by name (` Ore`, Pyrite, Bauxite, Pitchblende; ` Bar`, ` Ingot`,
  `Plates`). Elemental: subclass 10 plus four elemental reagents filed under 11. A new ruling follows
  the nearest precedent and carries its `why`.
- **No ForeverDB data.** The seed reads only the client's own DB2 tables; ForeverDB (GPL-3.0) is never
  an input or an evidence source here.
- **The bundle** keeps the extract only (about 10 KB gzipped): Item's class-7 rows with their header,
  and those items' ID and Display_lang. `docs/seed-research/2026-12-04-forever-matcats/` is the first
  run (1.60.1.71139), and `docs/seed-research/2026-12-30-forever-matcats/` the one the shipped file was
  generated from (1.60.1.71619).

## Flavor: forever-matcats

### Status

```sh
python3 tools/seeds/matcats.py status
```

Prints `CURRENT <build> (generated from <build>)` or `NEW <build> (generated from <build>)`, comparing
the live `wowf` build with the `Build:` line of the generated file's header.

### Freeze and derive

```sh
python3 tools/seeds/matcats.py derive --bundle docs/seed-research/<date>-forever-matcats --date <date> --build <build>
```

Downloads `Item` and `ItemSparse` whole into `${XDG_CACHE_HOME:-~/.cache}/ka0s-seeds/wago/`, freezes
the extract into the bundle's `raw/` (gzipped with no timestamp, so a re-run writes the same bytes)
and writes `MANIFEST.json` (each table's sha256 and rows as served, the extract digest, the
per-category counts) and `SOURCES.md`. `--replay` re-derives from `raw/` with no network.

### Rule

Read the bundle's per-category counts against the previous bundle's, and the names a new build added
to class 7 (`raw/ItemSparse.csv.gz`). A trade good landing in the wrong category gets a `names` rule
(a pattern) or an `items` ruling (one id) in `tools/seeds/matcats_rulings.json`, with its `why`.
Record the run's rulings in the bundle's `ANALYSIS.md`.

### Apply

```sh
python3 tools/seeds/matcats.py apply --bundle docs/seed-research/<date>-forever-matcats
python3 tools/seeds/matcats.py check
```

Regenerates `defaults/MatCategories_Forever.lua` whole (CRLF), its header naming the build, the date,
the extract's digest and the bundle.

### After

- Re-pin `tests/test_matcats.lua` if an item it names changed category.
- The gate below.

### Stage

`docs/seed-research/<date>-forever-matcats`, `defaults/MatCategories_Forever.lua` and, if they moved,
`tools/seeds/matcats_rulings.json` and `tests/test_matcats.lua`. Commit message:
`chore(seeds): forever-matcats regenerated from <build> (<date>)`.

## Gate

```sh
KA0S_KIT_CLIENT=forever lua tests/run.lua
~/.claude/dev-copilot/bin/ka0s-bounded luacheck .
python3 tools/seeds/test_matcats.py
```

luacheck must report 0 warnings and 0 errors, and every suite 0 failed. `python3 -m pytest -q
tools/seeds` runs the same Python cases.

## Notes

- **Names are English.** The rulings match `Display_lang` (enUS); the shipped file is keyed by item id,
  so a non-English client reads the same categories.
- **The 1500-line cap binds the file** (`layout-§1`): it ships in the TOC. One line per written trade
  good keeps it near 445 lines on 1.60.1.71619.
- **No shared helper.** The tool copies LibKa0s's seed-tool pattern (the build pin, the cache, the
  CRLF writer) and imports nothing from another repo.
