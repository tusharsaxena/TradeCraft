# Dependencies — Ka0s TradeCraft

What you need installed to build, run, test or release this addon. Commands are for
**WSL2 / Ubuntu** (the collection's development environment). How to *verify* the addon once
you are set up is `docs/testing.md`; this file only covers *what to install*.

Every entry says what needs it and how that is known. Anything only plausibly required is
marked as such rather than listed as a requirement.

## Runtime (in-game) — what a player needs

- **World of Warcraft: WoW Forever** (client 1.60.x). `TradeCraft.toc` carries one `## Interface: 16001`
  line plus the Forever load-gating pair (`## AllowLoadGameType: camelot`, `## ExcludeLoadGameType: standard`),
  so Retail does not list the addon (toc-file-§3, clients-§9).
- **Nothing else.** Every library is vendored under `libs/` and committed (library-stack), so the
  player installs no separate library addon. `## OptionalDeps:` names the vendored libs for load
  ordering, not as things to download. LibKa0s is vendored from its v1.142.0 tag (the root
  `CLAUDE.md` provenance line).
- **Optional: EllesmereUI.** A third-party addon, not required and not vendored. `## OptionalDeps:`
  also names it so it loads first when installed; with it present, the General page's Skin source
  can take this addon's look from EllesmereUI instead of a Ka0s skin (`core/SkinSetup.lua`). When
  its profession restyle (the EllesmereUIBlizzardSkin addon) is loaded, TradeCraft asks which of the
  two styles the recipe rows and writes EllesmereUI's Profession Tabs option
  (`EllesmereUIDB.professionTabs`) from that choice (R9-TC4, `core/Compat.lua`'s
  `EllesmereProfessionsAvailable` and `SetEllesmereTabs`, `modules/ProfessionChoice.lua`).

- **Optional: ForeverDB.** The WoW Forever data addon TradeCraft reads drop sources and vendors
  from, through LibKa0s-ForeverDB-1.0 (`core/ForeverDBSetup.lua`). Without it the badges fall back
  to the recipe table and the item class, the tree shows recipes and counts with "Source needs
  ForeverDB", and nothing errors. When it loads is the *Large data* row below.
- **Optional: ForeverDB_Full.** ForeverDB's uncapped companion: drop rates and map spots. When it
  loads is the *Large data* row below.
- **Large data** (performance-§14). Both load through LibKa0s-ForeverDB-1.0's scheduler alone
  (`modules/Classify.lua`: `ScheduleLoad` at every stand-up, `RequestLoad` where the player asked),
  never in combat, never in the frame of an open, a hover, a key or a tooltip, never by
  TradeCraft's own `LoadAddOn` (the kit's `test_foreverdb_loads` and `tests/test_classify.lua` hold
  it). Each load's ms and MB are in `/tc diagnostics` (the `ForeverDB load:` line).

  | Data | Size on disk | Memory once loaded | Load moment (setting) | Combat |
  |---|---|---|---|---|
  | ForeverDB | about 17.5 MB | about 128 MB (the owner's 2026-12-18 read) | idle, about five seconds after the loading screen, once a session, shared with every addon; sooner, on the next safe frame, when a recipe is shown, the Recipe tree opens on a root or a shopping-list add is made first (no setting) | waits for the fight's end, loads on a frame after it |
  | ForeverDB_Full | about 34 MB of Lua | about 210 MB (the library's 2026-12-18 figure) | asked for by the Recipe tree's first open on a root, loaded on a later frame than the base's and the open's; Load ForeverDB_Full (`tree.fullDB`: When the Recipe tree first opens, or Never) | waits for the fight's end, loads on a frame after it |
- **Optional: Auctionator.** A third-party addon, not required and not vendored. The recipe card
  (v0.2.0) reads its auction prices only through its public API, `Auctionator.API.v1`
  (`GetAuctionPriceByItemID`, `core/Compat.lua`), when the card paints, and stores nothing. Without
  it, or with no scan of an item, the card says "No auction data" and prices reagents from vendors
  alone.
- **Optional: Ka0s Loot History (`LootHistory`) or Syndicator.** Third-party bag addons, not
  required and not vendored. With one installed, the bank and the player's other characters count
  too: `modules/Holdings.lua` reads Loot History's public API v1 (`LootHistory.API.v1`) first, else
  Syndicator's (`Syndicator.API`), through `core/Compat.lua`'s `LootHistoryAPI` and `SyndicatorAPI`,
  and stores nothing itself; the Count the bank and alts setting (`list.elsewhere`) turns it off.
  Without either, every count is the bags alone.

- **Optional: TomTom.** A third-party waypoint addon, not required and not vendored. While it is
  loaded, a source's waypoint in the Recipe tree goes to TomTom's `AddWaypoint` (LibKa0s#141,
  LibKa0s-WaypointArrow-1.0's provider surface, `TomTomLoaded` and `AddTomTomWaypoint`, under pcall)
  unless Show waypoints with says otherwise; without it, TradeCraft's own arrow
  (LibKa0s-WaypointArrow-1.0) shows it.

All seven (EllesmereUI, ForeverDB, ForeverDB_Full, Auctionator, LootHistory, Syndicator, TomTom) are
`## OptionalDeps:` names (load order only); none is a `## Dependencies` line, and each is read only
behind a presence check. The recipe data itself is LibKa0s-Recipes-1.0's, vendored.

The addon's CurseForge project is 1864888: the TOC carries it as `X-Curse-Project-ID` (toc-file-§1), and
the README's published-version badge reads it.

## Development — the contributor toolchain

| Tool | Version | Needed for | Evidence |
|---|---|---|---|
| `lua5.1` (+ `luac`) | **5.1 exactly** | the headless suite, `KA0S_KIT_CLIENT=forever lua tests/run.lua` | `tests/_kit/loader.lua` uses `setfenv` |
| `luacheck` | any recent | `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .`, part of the green gate | `.luacheckrc` at the repo root |
| `lizard` | any recent | the `complexity` suite of `tests/_kit/run-automated-tests.sh`, which runs it over a sanitized shadow (automated-tests-§3) | `lizard --version` |
| `git` | any recent | vendoring; the kit's eol, prose, layout-cap, skin-values, client-globals, toc-paths and vendor-sync suites read `git ls-files` or the LibKa0s checkout's tags | `tests/_kit/test_eol.lua`, `tests/_kit/vendor_sync.lua` |
| `ka0s-bounded` (dev-copilot plugin, `~/.claude/dev-copilot/bin/`) | the plugin's | runs `luacheck .` and `tests/_kit/run-automated-tests.sh` with bounds, as the green gate requires (testing-§15) | the CLAUDE.md gate line; `docs/testing.md` |
| `python3` | 3.7 or later (standard library only; `from __future__ import annotations`) | the category seed's gate `python3 tools/seeds/test_matcats.py`, part of the green gate in `docs/testing.md`; regenerating the seed with `tools/seeds/matcats.py` (which also needs network access to wago.tools) | `tools/seeds/matcats.py`'s import block takes only the standard library (`from __future__ import annotations`, `urllib.request`, `gzip`, `csv`) and its docstring states the same 3.7 floor; `tools/seeds/test_matcats.py` uses `unittest` |
| POSIX shell | any | the commands in this file and in `docs/testing.md` | — |

**Lua 5.1 is a requirement, not a preference.** The harness sandboxes each source file with
`setfenv`, which was removed in 5.2.

```sh
# Lua 5.1 and luacheck
sudo apt-get update
sudo apt-get install -y lua5.1 luarocks
sudo luarocks install luacheck

# lizard — via pipx, NOT pip (Ubuntu 24.04 marks its Python EXTERNALLY-MANAGED, PEP 668)
sudo apt-get install -y pipx
pipx ensurepath          # then open a new shell
pipx install lizard

# Python 3, for the seed gate (Ubuntu ships it; standard library only, nothing to pip install)
sudo apt-get install -y python3

# verify — each of these must print a version
python3 --version
lua5.1 -v
luacheck --version
lizard --version
git --version
```

## Release / assets

**One entry: Pillow**, and only for **regenerating** the logos — `media/logos/tradecraft.logo.tga`
(300x300) and `tradecraft.logo.128.tga` (128x128, uncompressed 32-bit) are committed, generated
from `tradecraft.logo.png` (2000x2000, a placeholder until the owner's art) with layout-§4's recipe
(`Image.open(src).convert("RGBA").resize((128, 128), Image.LANCZOS).save(out, format="TGA")`).
**None of this group is required to build, run or test the addon.**

```sh
sudo apt-get install -y python3-pil
python3 -c "import PIL; print(PIL.__version__)"
```

## Am I set up correctly?

```sh
KA0S_KIT_CLIENT=forever lua tests/run.lua             # the suite — must be green (Forever profile only)
KA0S_KIT_CLIENT=forever lua tests/run.lua --jobs auto # the same suite sharded — must be green too
# every run above is bounded by the vendored kit on load (testing-§15); KA0S_KIT_GUARD=off only under a debugger
~/.claude/dev-copilot/bin/ka0s-bounded luacheck .     # must be 0 warnings / 0 errors
python3 tools/seeds/test_matcats.py                   # the category seed's gate (offline)
~/.claude/dev-copilot/bin/ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle
                                                      # the sighted complexity report (release-time); never raw
                                                      # `lizard`, which is blind in Lua (automated-tests-§3)
```

See `docs/testing.md` for what those commands mean and when each is run.
