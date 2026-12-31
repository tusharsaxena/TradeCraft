# Ka0s TradeCraft: debug coverage, coverage and counts, 2026-12-31 (third)

## Could I say what happened, and why?

| Flow | From the log and the report today |
|---|---|
| Addon turned off, profile changed, setting changed | Yes, with the values |
| Recipe marks and learned recipes | Yes, a hook the client refuses at an enable too |
| Reagent tags | Yes |
| ForeverDB | Yes, from the ask to the answer |
| Recipe tree | Yes: why it opened or not, and what it built |
| Shopping list | Yes: adds, removals, vendors and purchases |
| Tracker and its message | Yes, a list hidden by a fight too |
| Mats bar | Yes, with the setting that hides it |
| Window scales, the toast's time and place, the tooltip's lines | Yes: each is a setting with its `[Set]` line, and the report lists those not at their default |
| Test mode | Yes |
| A category of the player's own | Yes, added or refused |

## Five likely bug reports

The same six as the last bundle. The addon's GitHub repo has no issue labeled bug, and the CurseForge journal holds no comment
for it, so they are the likely ones and not reports that came in.

| Report | Can the log explain it? |
|---|---|
| "My recipes show no numbers" | Yes: `[Known]` and `[List]` |
| "The tree does not open with my profession" | Yes: `[Tree] stays closed: closed by the player` |
| "The shopping window did not open at the vendor", or "Buy did nothing" | Yes: `[Shop] vendor: ...`, `[Shop] buy: ...` |
| "The mats bar disappeared" | Yes: `[Bar] hidden: in combat` |
| "My bank and alts are not counted" | Yes: `[Holdings] <source> <read> failed: ...` |
| "My tracked recipes disappeared in a fight" | Yes: `[Track] list hidden: in combat`, and the reason in the report |

## Counts

Counts come from fakes, not from the game: the last bundle's session on the same invented recipe. One
thing in the script changed: step 7b now takes the form's event away inside its table, as a patch would. The old way, dropping the
whole table, left the fake form taking the callback, so the reagent tags' half never failed.

| Logging on | Lines |
|---|---|
| Normal session (steps 1 to 3) | 85 |
| Steady state (step 4, 100 passes of each) | 200, all from 4d |
| Diagnostics report | 65 of at most 1200; 61 while stood down; one more while a fight hides the tracked recipes |

Step 4d is a real change, not a repeat: by then the session has set the bar to be seen out of combat only, so it hides and comes
back 100 times, a line each. With the default setting the same 100 pulls write nothing (6a).

| Step | Lines |
|---|---|
| 1 login, enable, debug on | 7 |
| 2a Professions window's addon loads | 3 |
| 2b Professions window opens | 2 |
| 2c a recipe picked (badges, tree) | 7 |
| 2d ForeverDB load answered | 0 |
| 2e another recipe, its reagent slots unreadable | 3 |
| 2f list updated, nothing new learned | 0 |
| 2g a linked profession: set not recorded, filter refused | 2 |
| 2h Have mats on | 2 |
| 2i herbs picked up | 2 |
| 2j Have mats off | 1 |
| 2k add to shopping list | 2 |
| 2l the ore arrives: entry leaves the list | 1 |
| 2m add again: bags already hold it | 1 |
| 2n and once more with empty bags | 3 |
| 2o a vendor that sells it: window opens | 2 |
| 2p Buy in combat (refused) | 1 |
| 2q Buy without the money | 1 |
| 2r Buy, and nothing arrives | 1 |
| 2s Buy, and it arrives | 2 |
| 2t vendor closed | 0 |
| 2u a vendor that sells none of it: nothing opens | 1 |
| 2v entry removed by the player | 1 |
| 2w list cleared | 1 |
| 2x recipe tracked | 2 |
| 2y it becomes craftable (toast) | 4 |
| 2z craftable again, toast off | 2 |
| 2A recipe untracked | 1 |
| 2B /tc track with nothing tracked | 0 |
| 2C Alt+click an item link | 2 |
| 2D waypoint to a source with no spot | 1 |
| 2E a holdings addon appears, and raises on every read | 2 |
| 2F and goes | 1 |
| 3a /tc tree <item> | 1 |
| 3b /tc tree with no item | 1 |
| 3c tree hidden | 1 |
| 3d /tc shop | 1 |
| 3e shopping window closed | 0 |
| 3f a setting changed | 1 |
| 3g a mat hidden from the bar | 2 |
| 3h a category moved | 1 |
| 3i mats bar off | 2 |
| 3j mats bar on | 2 |
| 3k combat entered: the bar hides | 1 |
| 3l test mode in combat (refused) | 1 |
| 3m combat left | 1 |
| 3n Professions window closed | 1 |
| 3o stand-down | 2 |
| 3p /tc show while disabled | 1 |
| 3q stand-up | 3 |
| 3r Professions opens, the tree comes up docked: true | 1 |
| 3s Professions opens with the tree left closed: false | 1 |
| 4a 100 bag updates, nothing changed | 0 |
| 4b 100 recipe list updates, nothing changed | 0 |
| 4c 100 repaints of the same recipe | 0 |
| 4d 100 pulls | 200 |
| 6a 100 pulls, the bar at its default | 0 |
| 6b 100 repaints, the reagent slots unreadable | 2 |
| 6c tracker hidden for a fight: false | 2 |
| 6d and back: true | 2 |
| 4e 100 bag updates with Have mats on, nothing changed | 0 |
| 4f 100 merchant updates | 0 |
| 4g 100 zone changes | 0 |
| 5 test mode on and off (apart) | 6 |
| 7a window first opened while disabled, then enabled | 3, then 5 |
| 7b the same, the row hook and the form's event gone | 3, then 7: one line for the rows, one for the tags, and no count of marked rows |

With no ForeverDB installed, adding a recipe to the list and picking one wrote 4 lines.

**Logging off.** The same session wrote 0 lines. The only texts built for the addon's own debug lines were the state lines held until logging
is on, which the library builds when it is handed them. Four lines of the
library's timer built one text per timed open (see For LibKa0s in `03_FIX_LIST.md`). All other text built was for windows,
chat and caches. `tests/test_debug_trace.lua` holds this in two cases, one that reads the source and one that plays a session.

**Secret values.** No debug line takes a combat value. Item counts, money and widths go through `Compat.PlainNumber` first,
and the console makes its arguments safe.

**Not measured:** a rejected bus message, TomTom refusing a waypoint and an Alt+click that raises were read in the code. The
fake Professions window has no rows, so the `[List]` marks line is pinned by its tests and not counted here. The two category
refusals are played by their test too, not by the script.

## The measuring script

Run it from the addon's root, once with `on` (add `verbose` to see the lines) and once with `off`.

```lua
-- measure.lua: one normal session of TradeCraft with debug logging on, then off (fakes throughout).
-- From the addon's root: KA0S_KIT_CLIENT=forever ka0s-bounded lua <this file> on|off [verbose]
local MODE, VERBOSE = arg[1] or "on", arg[2] == "verbose"
local out = print
arg = {}
local f = assert(io.open("tests/run.lua")); local src = f:read("*a"); f:close()
src = src:gsub("Kit%.run%s*[{(].*$", "")   -- the runner's set-up without its last call
assert(loadstring(src, "@tests/run.lua"))()
local T = _G.TC_TEST
local Env = dofile("tests/tree_env.lua")
local FDBK = dofile("tests/_kit/mock_foreverdb.lua")
local F, H = FDBK.IDS, dofile("tests/datacore_env.lua").IDS.herb
local KIT, CASING = 990950, 990952
local RECIPES = {
    [CASING] = { skillLine = 164, made = 990962, madeMin = 1, madeMax = 1, name = "Fixture Casing", reagents = { [F.ore] = 2 } },
    [KIT] = { skillLine = 164, made = 990960, madeMin = 1, madeMax = 1, name = "Fixture Kit", reagents = { [F.ore] = 3, [H] = 2 } },
}
local c, P = Env.setup(T, { recipes = RECIPES, noLoad = true })
local NS, m = c.NS, c.m
local D = NS.DebugLog
local combat = false
NS.Compat.BagItems = function() local t = {}; for id, n in pairs(c.bags) do if n > 0 then t[id] = n end end; return t end
m.InCombatLockdown = function() return combat end

-- the recipe list, the schematic and the merchant, over tree_env's Professions window
local list = m.CreateFrame("Frame", nil, P.pf); list.ScrollBox = m.CreateFrame("Frame", nil, list)
list.FilterDropdown = m.CreateFrame("Frame", nil, list)
function list.ScrollBox.ForEachFrame() end
local form = m.CreateFrame("Frame", nil, P.pf)
form.Reagents = m.CreateFrame("Frame", nil, form)
local slot = m.CreateFrame("Frame", nil, form.Reagents); slot.Name = slot:CreateFontString()
slot.GetReagentSlotSchematic = function() return { reagentType = 1, quantityRequired = 3, reagents = { { itemID = F.ore } } } end
local poolRaises = false
form.reagentSlotPool = { EnumerateActive = function()
    if poolRaises then error("pool gone") end
    local n = 0; return function() n = n + 1; return n == 1 and slot or nil end
end }
local cur; function form.Init() end; function form.GetRecipeInfo() return cur end; function form.RegisterCallback() end
m.ProfessionsRecipeSchematicFormMixin = { Event = { AllocationsModified = 2 } }
m.ScrollUtil = { AddInitializedFrameCallback = function() end }
local ids, linked = { CASING, KIT }, false
m.C_TradeSkillUI = {
    IsTradeSkillReady = function() return true end, IsTradeSkillLinked = function() return linked end,
    IsTradeSkillGuild = function() return false end, GetChildProfessionInfo = function() return { parentProfessionID = 164 } end,
    GetAllRecipeIDs = function() return ids end, GetRecipeInfo = function(id) return { recipeID = id, learned = true } end,
}
local shop, money, deliver = { { id = F.ore, price = 60 } }, 1000000, true
m.GetMerchantNumItems = function() return #shop end
m.GetMerchantItemID = function(i) return shop[i] and shop[i].id end
m.C_MerchantFrame = { GetItemInfo = function(i) local s = shop[i]
    return s and { name = "Fixture", price = s.price, stackCount = 1, numAvailable = -1, isPurchasable = true } end }
m.GetMerchantItemMaxStack = function() return 20 end
m.BuyMerchantItem = function(i, q) if deliver then c.bags[shop[i].id] = (c.bags[shop[i].id] or 0) + q end end
m.GetMoney = function() return money end
m.MerchantFrame = m.CreateFrame("Frame", "MerchantFrame", m.UIParent); m.MerchantFrame:Hide()
local function merchant(on)
    m.MerchantFrame:SetShown(on); m.__fireEvent(on and "MERCHANT_SHOW" or "MERCHANT_CLOSED")
end

-- string building by the addon's own files, by line (they read the mock's globals, and string and table
-- through it)
local real = { format = string.format, concat = table.concat, tostring = tostring }
local built
local function wrap(name)
    return function(...)
        if built then
            for level = 2, 3 do
                local i = debug.getinfo(level, "Sl")
                local s = i and i.source or ""
                if (s:find("core/", 1, true) or s:find("modules/", 1, true) or s:find("settings/", 1, true)
                    or s:find("DebugLogTiming", 1, true)) and not s:find("tests/", 1, true) then
                    local k = s:gsub("^@", "") .. ":" .. i.currentline
                    built[k] = (built[k] or 0) + 1
                    break
                end
            end
        end
        return real[name](...)
    end
end
string.format, table.concat = wrap("format"), wrap("concat")
_G.tostring = wrap("tostring"); rawset(m, "tostring", _G.tostring)

local seq, last, steps, lines = 0, 0, {}, {}   -- counted at the sink, so a folded repeat cannot hide a line
local add = D.Add
function D.Add(self, tag, msg, ...)
    seq = seq + 1; lines[seq] = "[" .. real.tostring(tag) .. "] " .. real.tostring(msg)
    return add(self, tag, msg, ...)
end
local chats = {}
local printer = NS.Print; NS.Print = function(l) chats[#chats + 1] = l; return printer(l) end
local function step(name)
    steps[#steps + 1] = { name = name, n = seq - last, from = last + 1, to = seq, chat = chats }; last = seq; chats = {}
end
local function tick(n) for _ = 1, n or 3 do m.__fireTimers() end end
local function bag(id, n) c.bags[id] = n; m.__fireEvent("BAG_UPDATE_DELAYED"); tick() end
local function slash(s) NS.Slash:OnSlash(s) end
local function select(id) cur = { recipeID = id }; form:Init(cur); P.select(id); tick() end

-- the login again, as OnEnable ran before the console was watched
D:Clear(); seq, last = 0, 0
if MODE == "on" then slash("debug on") else built = {} end
step("1 login, enable, debug on")
m.ProfessionsFrame.CraftingPage = { RecipeList = list, SchematicForm = form }
P.load(); tick(); step("2a Professions window's addon loads")
P.pf:Show(); m.__fireEvent("TRADE_SKILL_DATA_SOURCE_CHANGED"); tick(); step("2b Professions window opens")
select(KIT); step("2c a recipe picked (badges, tree)")
c.fdb = c.fdb; tick(5); step("2d ForeverDB load answered")
poolRaises = true; select(CASING); poolRaises = false; step("2e another recipe, its reagent slots unreadable")
m.__fireEvent("TRADE_SKILL_LIST_UPDATE"); tick(); step("2f list updated, nothing new learned")
linked = true; m.__fireEvent("TRADE_SKILL_LIST_UPDATE"); tick(); NS.RecipeList:SetFilter(true); step("2g a linked profession: set not recorded, filter refused")
linked = false; NS.RecipeList:SetFilter(true); tick(6); step("2h Have mats on")
bag(H, 2); tick(6); step("2i herbs picked up"); NS.RecipeList:SetFilter(false); step("2j Have mats off")
NS.bus:SendMessage(NS.MSG.SHOP_ADD, KIT, 1); tick(); step("2k add to shopping list")
bag(F.ore, 3); step("2l the ore arrives: entry leaves the list")
NS.bus:SendMessage(NS.MSG.SHOP_ADD, KIT, 1); tick(); step("2m add again: bags already hold it")
c.bags[F.ore] = 0; m.__fireEvent("BAG_UPDATE_DELAYED"); tick(); NS.bus:SendMessage(NS.MSG.SHOP_ADD, KIT, 1); NS.ShoppingWindow.Hide(); tick(); step("2n and once more with empty bags")
merchant(true); tick(); step("2o a vendor that sells it: window opens")
combat = true; NS.ShoppingWindow.BuyButton():__fire("OnClick", "LeftButton"); combat = false; step("2p Buy in combat (refused)")
money = 0; NS.ShoppingWindow.BuyButton():__fire("OnClick", "LeftButton"); tick(); money = 1000000; step("2q Buy without the money")
deliver = false; NS.ShoppingWindow.BuyButton():__fire("OnClick", "LeftButton"); tick(); deliver = true; step("2r Buy, and nothing arrives")
NS.ShoppingWindow.BuyButton():__fire("OnClick", "LeftButton"); m.__fireEvent("BAG_UPDATE_DELAYED"); tick(); step("2s Buy, and it arrives")
merchant(false); tick(); step("2t vendor closed")
c.bags[F.ore] = 0; m.__fireEvent("BAG_UPDATE_DELAYED"); tick(); NS.bus:SendMessage(NS.MSG.SHOP_ADD, KIT, 1); tick(); NS.ShoppingWindow.Hide(); last = seq
local was = shop; shop = { { id = 990999, price = 5 } }; merchant(true); tick(); merchant(false); tick(); shop = was; step("2u a vendor that sells none of it: nothing opens")
NS.Shopping:Remove(F.ore); step("2v entry removed by the player"); NS.bus:SendMessage(NS.MSG.SHOP_ADD, KIT, 1); tick(); last = seq
NS.Shopping:Clear(); NS.ShoppingWindow.Hide(); step("2w list cleared")
NS.bus:SendMessage(NS.MSG.TRACK_ADD, KIT, 1); tick(); step("2x recipe tracked")
bag(F.ore, 3); step("2y it becomes craftable (toast)")
NS.SetByPath("tracker.toast", false); last = seq; bag(F.ore, 0); bag(F.ore, 3); step("2z craftable again, toast off")
NS.SetByPath("tracker.toast", true); last = seq; NS.Tracker:Remove(KIT); step("2A recipe untracked")
slash("track"); step("2B /tc track with nothing tracked"); NS.Tracker.Toggle(false); last = seq
P.alt = true; m.HandleModifiedItemClick("|Hitem:" .. F.ore .. "|h[x]|h"); P.alt = false; tick(); step("2C Alt+click an item link")
NS.Waypoint:To({ kind = "container", id = 1, name = "Fixture Box" }); step("2D waypoint to a source with no spot")
m.LootHistory = { API = { v1 = { IsAvailable = function() return true end, HolderInfo = function() error("bad holder") end,
    ItemCount = function() error("reshaped") end, Holders = function() error("reshaped") end, Holdings = function() end } } }
bag(H, 4); tick(); step("2E a holdings addon appears, and raises on every read")
m.LootHistory = nil; bag(H, 2); tick(); step("2F and goes")
slash("tree " .. F.ore); step("3a /tc tree <item>"); slash("tree zzz"); step("3b /tc tree with no item"); slash("hide"); step("3c tree hidden")
slash("shop"); step("3d /tc shop"); NS.ShoppingWindow.Hide(); step("3e shopping window closed")
slash("set bar.labels true"); step("3f a setting changed"); NS.MatsBar.HideItem(H); step("3g a mat hidden from the bar")
NS.MatsBar.MoveCategoryTo(1, 2); step("3h a category moved"); slash("bar"); step("3i mats bar off"); slash("bar"); step("3j mats bar on")
NS.SetByPath("bar.show", "nocombat"); last = seq
combat = true; m.__fireEvent("PLAYER_REGEN_DISABLED"); tick(); step("3k combat entered: the bar hides"); slash("test"); step("3l test mode in combat (refused)")
combat = false; m.__fireEvent("PLAYER_REGEN_ENABLED"); tick(); step("3m combat left")
P.pf:Hide(); tick(); step("3n Professions window closed")
slash("disable"); tick(); step("3o stand-down"); slash("show"); step("3p /tc show while disabled"); slash("enable"); tick(); step("3q stand-up")
P.pf:Show(); tick(); step("3r Professions opens, the tree comes up docked: " .. real.tostring(NS.RecipeTree.IsShown())); P.pf:Hide(); tick()
NS.SetByPath("char.treeOpen", false); last = seq; P.pf:Show(); tick(); step("3s Professions opens with the tree left closed: " .. real.tostring(NS.RecipeTree.IsShown())); P.pf:Hide(); NS.SetByPath("char.treeOpen", true); last = seq
local normal = 0; for _, s in ipairs(steps) do normal = normal + s.n end
NS.bus:SendMessage(NS.MSG.TRACK_ADD, KIT, 2); NS.bus:SendMessage(NS.MSG.SHOP_ADD, CASING, 3); P.pf:Show(); select(KIT); tick(6); last = seq; chats = {}
for _ = 1, 100 do m.__fireEvent("BAG_UPDATE_DELAYED"); tick() end; step("4a 100 bag updates, nothing changed")
for _ = 1, 100 do m.__fireEvent("TRADE_SKILL_LIST_UPDATE"); tick() end; step("4b 100 recipe list updates, nothing changed")
for _ = 1, 100 do form:Init(cur); tick() end; step("4c 100 repaints of the same recipe")
for _ = 1, 100 do m.__fireEvent("PLAYER_REGEN_DISABLED"); m.__fireEvent("PLAYER_REGEN_ENABLED") end; step("4d 100 pulls")
NS.SetByPath("bar.show", "always"); m.__fireEvent("PLAYER_REGEN_ENABLED"); last = seq   -- the default
for _ = 1, 100 do m.__fireEvent("PLAYER_REGEN_DISABLED"); m.__fireEvent("PLAYER_REGEN_ENABLED") end; step("6a 100 pulls, the bar at its default")
NS.SetByPath("bar.show", "nocombat"); last = seq
poolRaises = true; for _ = 1, 100 do form:Init(cur); tick() end; poolRaises = false; step("6b 100 repaints, the reagent slots unreadable")
form:Init(cur); tick(); last = seq
NS.SetByPath("tracker.hideInCombat", true); tick(); last = seq
combat = true; m.__fireEvent("PLAYER_REGEN_DISABLED"); tick(); step("6c tracker hidden for a fight: " .. real.tostring(NS.Tracker.IsShown())); combat = false; m.__fireEvent("PLAYER_REGEN_ENABLED"); tick(); step("6d and back: " .. real.tostring(NS.Tracker.IsShown()))
NS.SetByPath("tracker.hideInCombat", false); last = seq
NS.RecipeList:SetFilter(true); tick(6); last = seq
for _ = 1, 100 do m.__fireEvent("BAG_UPDATE_DELAYED"); tick(6) end; step("4e 100 bag updates with Have mats on, nothing changed")
NS.RecipeList:SetFilter(false); last = seq
merchant(true); tick(); last = seq
for _ = 1, 100 do m.__fireEvent("MERCHANT_UPDATE"); tick() end; step("4f 100 merchant updates"); merchant(false); tick(); last = seq
for _ = 1, 100 do m.__fireEvent("ZONE_CHANGED_NEW_AREA"); tick() end; step("4g 100 zone changes")
slash("test"); tick(); slash("test"); tick(); step("5 test mode on and off (apart)")
local eager = built; built = nil
if MODE == "on" then   -- a client without ForeverDB, in an addon of its own
    local c2, P2 = Env.setup(T, { recipes = RECIPES, preset = "missing" })
    c2.NS.Slash:OnSlash("debug on"); local n = #c2.NS.DebugLog.buffer
    c2.NS.bus:SendMessage(c2.NS.MSG.SHOP_ADD, KIT, 1); P2.pf:Show(); P2.select(KIT); c2.m.__fireTimers()
    out("no ForeverDB: an add and a recipe picked write " .. (#c2.NS.DebugLog.buffer - n) .. " lines; shopping stored=" .. c2.NS.Shopping:StoredCount())
end
if MODE == "on" then   -- the window first opened while disabled, then enabled: the client's hooks there, and gone
    for _, gone in ipairs({ false, true }) do
        local c3, P3 = Env.setup(T, { recipes = RECIPES, noLoad = true })
        local n3, m3 = c3.NS, c3.m
        local l3 = m3.CreateFrame("Frame", nil, P3.pf); l3.ScrollBox = m3.CreateFrame("Frame", nil, l3)
        l3.FilterDropdown = m3.CreateFrame("Frame", nil, l3)
        local r3 = m3.CreateFrame("Button", nil, l3.ScrollBox); r3.Label = r3:CreateFontString()
        local node = { GetData = function() return { recipeInfo = { recipeID = KIT } } end }
        function l3.ScrollBox.ForEachFrame(_, fn) fn(r3, node) end
        local f3 = m3.CreateFrame("Frame", nil, P3.pf); f3.Reagents = m3.CreateFrame("Frame", nil, f3)
        function f3.Init() end; function f3.GetRecipeInfo() end; function f3.RegisterCallback() end
        m3.C_TradeSkillUI = m.C_TradeSkillUI
        m3.ProfessionsRecipeSchematicFormMixin = { Event = { AllocationsModified = not gone and 2 or nil } }
        m3.ScrollUtil = not gone and { AddInitializedFrameCallback = function() end } or nil
        m3.ProfessionsFrame.CraftingPage = { RecipeList = l3, SchematicForm = f3 }
        n3.Slash:OnSlash("debug on"); n3.Slash:OnSlash("disable"); m3.__fireTimers(); n3.DebugLog:Clear()
        P3.load(); P3.pf:Show(); m3.__fireTimers(); m3.__fireTimers()
        local a = #n3.DebugLog.buffer
        n3.Slash:OnSlash("enable"); for _ = 1, 3 do m3.__fireTimers() end
        out((gone and "7b client hooks gone" or "7a client hooks there") .. ": first opened while disabled " .. a
            .. " lines, then enabled " .. (#n3.DebugLog.buffer - a))
        if VERBOSE then for _, e in ipairs(n3.DebugLog.buffer) do out("         " .. real.tostring(type(e) == "table" and (e.text or e[1] or e.msg) or e)) end
            for _, l in ipairs(n3.DebugLog:BuildDiagnostics().lines) do if real.tostring(l[2]):find("probe:", 1, true) then out("         report: " .. real.tostring(l[2])) end end end
    end
end
out("== client forever, logging " .. MODE)
local steady = 0
for _, s in ipairs(steps) do
    if s.name:sub(1, 1) == "4" then steady = steady + s.n end
    if MODE == "on" then
        out(real.format("%5d  %s", s.n, s.name))
        if VERBOSE then
            for i = s.from, math.min(s.to, s.from + 9) do out("         " .. lines[i]) end
            for i = 1, math.min(#s.chat, 3) do out("         chat: " .. s.chat[i]) end
        end
    end
end
out("normal session " .. normal .. ", steady state " .. steady .. ", buffer " .. #D.buffer)
if MODE == "on" then
    for _, down in ipairs({ false, true }) do
        if down then slash("disable"); tick() end
        local r = D:BuildDiagnostics()
        out("report" .. (down and " stood down" or "") .. ": " .. #r.lines .. " lines of "
            .. real.tostring(m.LibStub("LibKa0s-DebugLog-1.0").DIAG_MAX_LINES))
        if VERBOSE then for _, l in ipairs(r.lines) do out("    " .. real.tostring(l[2])) end end
    end
else
    local keys = {}
    for k in pairs(eager) do keys[#keys + 1] = k end
    table.sort(keys)
    for _, k in ipairs(keys) do out(real.format("%6d  %s", eager[k], k)) end
end
```
