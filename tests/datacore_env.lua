-- tests/datacore_env.lua — the data core suites' shared fixture (the plan's M2): one enabled, isolated
-- addon (tests/loader.lua through T.enableAddon) with a bag the case fills, an invented recipe table
-- installed into LibKa0s-Recipes-1.0 (tests/_kit/mock_recipes.lua) and a known-recipe helper.
--
-- Every id a case invents is in 990000..990999, as the kit's fixtures are; no row is copied from the
-- client's tables or from any database addon.
--
--   local Core = dofile("tests/datacore_env.lua")
--   local c = Core.new(T, { recipes = {...} })   -- recipes optional: the kit's fixture by default
--   c.bags[itemID] = n                           -- what C_Item.GetItemCount answers (bags only)
--   c.learn(spellID, ...)                        -- known on the first recipe's skill line
--   c.bump()                                     -- one BAG_UPDATE_DELAYED, then the debounce fires
--   c.fake.restore()                             -- the major's own source back (each case's last line)

local MR = dofile("tests/_kit/mock_recipes.lua")

local Core = { IDS = MR.IDS }

--- A fresh instance. `opts.recipes` replaces the kit's fixture, `opts.none` installs no table,
--- `opts.inCombat` starts it in combat, `opts.mock(mock)` runs against the fresh mock before any
--- source loads (the recipe-list suite seeds the Professions window's globals there), `opts.skip`
--- leaves those files out (a library-absent load, testing-§8).
function Core.new(T, opts)
    opts = opts or {}
    local NS, _, m = T.enableAddon{ inCombat = opts.inCombat, mock = opts.mock, skip = opts.skip }
    local c = { NS = NS, m = m, bags = {}, countCalls = {} }
    -- The kit's AceDB fake (tests/_kit/mock_record.lua) models `global` and `profile` but no `char`;
    -- real AceDB hands every character its own `char` table, filled from defaults.char (a deep copy).
    if not NS.db.char then
        local function deep(t)
            local out = {}
            for k, v in pairs(t) do out[k] = type(v) == "table" and deep(v) or v end
            return out
        end
        NS.db.char = deep(NS.defaults.char)
    end
    m.C_Item = m.C_Item or {}
    m.C_Item.GetItemCount = function(id, includeBank)
        c.countCalls[#c.countCalls + 1] = { id = id, bank = includeBank }
        return c.bags[id]
    end
    c.fake = MR.install(m, { recipes = opts.recipes, none = opts.none })
    function c.learn(...)
        local known = NS.db.char.known
        for i = 1, select("#", ...) do
            local spell = select(i, ...)
            known[186] = known[186] or {}
            known[186][spell] = true
        end
        NS.Known:Touch()
    end
    function c.bump()
        m.__fireEvent("BAG_UPDATE_DELAYED")
        m.__fireTimers()
    end
    return c
end

return Core
