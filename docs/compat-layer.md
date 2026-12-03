# Compat layer — Ka0s TradeCraft

Every client call this addon makes outside LibKa0s's majors goes through `NS.Compat`
(`core/Compat.lua`, compat). ForeverDB's reads are LibKa0s-ForeverDB-1.0's and the recipe data
LibKa0s-Recipes-1.0's; neither is repeated here.

## The rules

- Globals are read bare at call time, never cached at file load.
- A value that may be a 12.0 secret meets nothing but `Compat.IsSecret` first (the library's
  answer, else one `issecretvalue` rung: "the library is absent" is not "the client has no secrets").
- A missing API answers its documented absent value and never raises.
- WoW Forever only (clients-§9): nothing branches on the client. A read the kit's Forever API set
  does not list keeps a second rung where one exists, and `docs/forever-quirks.md` marks it assumed
  until probed.

## Members

| Member | Reads | Absent answer |
|---|---|---|
| `IsSecret(v)` | LibKa0s-Compat-1.0's `IsSecret`, else `issecretvalue` | `false` |
| `InCombatLockdown()` | `InCombatLockdown` | `false` |
| `ItemIcon(itemID)` | `C_Item.GetItemIconByID` (no item cache needed), secret-guarded | `nil` |
| `PathType(path)` | a dotted global path, by type, for `/tc probe` and the diagnostics; calls nothing | `"missing"` |

The plan's M2 adds the bag reads (`C_Container`), the trade-skill reads (`C_TradeSkillUI`) and the
item-data reads here, each secret-guarded.
