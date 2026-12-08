# Execution plan

Each adoption: the characterization or red test first, then the change, then
`~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` (0/0) and `ka0s-bounded lua tests/run.lua` (the Forever profile,
pinned by `tests/client_pin.lua`) green, then its own commit. When the case count moves, `docs/test-cases.md` is
regenerated (`lua tests/run.lua --list`) and the README badge follows.

| Adoption | Files | Test written first | The assertion that proves it | Commit |
|---|---|---|---|---|
| `Skin.Escape` | `core/SkinSetup.lua`; `tests/test_skinsetup.lua`, `test_recipe_card.lua`, `test_tree_view.lua` | every `tc.*` token under both skins against the old body (characterization, green before and after) | `NS.SkinEscape` returns the facade's `S.Escape` answer, one call, token and text passed through (red before) | `e240a27` |
| Footer `pixelStopAt` | `core/WidgetsSetup.lua`, `modules/TreeChrome.lua`; `tests/test_tree_chrome.lua`, `test_shopping_window.lua` | UIParent's hook state cleared, then the tree (docked and floating) and the shopping window built | `Core.__pxStops[window] == true`, and no `SetScale` key or recorded hook on UIParent (red before) | `7dc5285` |
| Function tooltip | `settings/Pages.lua`, `locales/enUS.lua`; `tests/test_holdings.lua`, `test_schema.lua` | five cases: Loot History, Syndicator, neither, a late-ready Syndicator, no bump on hover | the exact sentence per state; no timer and no generation bump on hover (seen red against `H:Source()`) | `6b17736` |
| `TextRow{gapBelow}` | `settings/PageMatsBar.lua`; `tests/test_matsbar_items.lua` | `Kit.flushNotes` over the page's four tabs | no flush note on any tab (seen red on the Order note) | `734fa31` |
| Slash `isPerfHeld` | `settings/Slash.lua`, `core/LifecycleSetup.lua`; `tests/test_disabled.lua`, `test_surface_parity.lua` | every feature verb under the perf hold alone | one line, the library's `PERF_HELD_LINE` (pinned with `T.assertLibraryConstant`), no write, no frame shown (red: six verbs ran) | `376bebd` |

The decisions and the declines are in `03_DECISIONS.md`.
