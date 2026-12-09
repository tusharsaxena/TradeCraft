-- tests/test_docs.lua — the doc set kept in step with the code it describes (the window redo's R7):
-- the module map against the TOC, the smoke page's index and pending sign-off against its checks,
-- the hub's links to the designs and plans, and the README's word on the window redo's surfaces;
-- Recipe Tree round 3's R5 adds its sign-off row, the retired Mats tree checks and its README answers.
-- The 2026-12-07 review (C07, C08, C09, C16) adds message-bus.md against the bus catalog (and its
-- Subscribers cells against the RegisterMessage call sites), the hub's tracker strata prose,
-- .pkgmeta's agent-tooling ignore line and scope.md's bank and alt counts.
local T = _G.TC_TEST
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue
local Loader = dofile("tests/_kit/loader.lua")

local function read(path)
    local f = assert(io.open(path, "rb"))
    local s = f:read("*a")
    f:close()
    return (s:gsub("\r\n", "\n"))
end

local function lines(s)
    local out = {}
    for line in s:gmatch("[^\n]*") do out[#out + 1] = line end
    return out
end

-- the smoke page's checks: every `- **PFX-N.` row, numbered ones only (PROBE-YIELD is named)
local function smokeChecks(smoke)
    local maxOf, ids = {}, {}
    for _, line in ipairs(lines(smoke)) do
        local pfx, n = line:match("^%- %*%*(%u+)%-(%d+)%.")
        if pfx then
            n = tonumber(n)
            ids[pfx .. "-" .. n] = true
            if not maxOf[pfx] or n > maxOf[pfx] then maxOf[pfx] = n end
        end
    end
    return maxOf, ids
end

-- "TREE-14, TREE-22..25" -> { ["TREE-14"] = true, ["TREE-22"] = true, ... }
local function expandIds(cell)
    local out = {}
    for piece in cell:gmatch("[^,]+") do
        piece = piece:match("^%s*(.-)%s*$")
        local pfx, a, b = piece:match("^(%u+)%-(%d+)%.%.(%d+)$")
        if not pfx then
            pfx, a = piece:match("^(%u+)%-(%d+)$")
            b = a
        end
        if pfx then
            for n = tonumber(a), tonumber(b) do out[pfx .. "-" .. n] = true end
        end
    end
    return out
end

local function section(doc, heading)
    local at = doc:find("\n## " .. heading .. "\n", 1, true)
    assertTrue(at ~= nil, "the page has a ## " .. heading .. " section")
    local nextAt = doc:find("\n## ", at + 1, true)
    return doc:sub(at, nextAt and nextAt - 1 or #doc)
end

test("docs: the module map lists every file the TOC loads, in load order", function()
    local mapped = {}
    for _, line in ipairs(lines(read("docs/module-map.md"))) do
        local path = line:match("^| `([%w_/%.]+%.lua)` |")
        if path then mapped[#mapped + 1] = path end
    end
    local toc = {}
    for _, path in ipairs(Loader.tocFiles("TradeCraft.toc")) do
        if not path:find("^libs/") then toc[#toc + 1] = path end
    end
    -- red under: a new module in the TOC with no row, or a row for a file the TOC dropped or moved
    assertEqual(table.concat(mapped, ","), table.concat(toc, ","))
end)

test("docs: the smoke index's ID ranges match the checks the page defines", function()
    local smoke = read("docs/smoke-tests.md")
    local maxOf = smokeChecks(smoke)
    local indexed = {}
    for _, line in ipairs(lines(section(smoke, "Index"))) do
        local cell = line:match("^| ([%u%d%-%.,%s]+) |")
        if cell then
            for piece in cell:gmatch("[^,]+") do
                local pfx, top = piece:match("(%u+)%-%d+%.%.(%d+)")
                if not pfx then pfx, top = piece:match("(%u+)%-(%d+)") end
                if pfx then indexed[pfx] = math.max(indexed[pfx] or 0, tonumber(top)) end
            end
        end
    end
    -- red under: a theme that gained checks (BAR-23..26) while its index row still reads BAR-1..22
    local wrong = {}
    for pfx, top in pairs(maxOf) do
        if indexed[pfx] ~= top then
            wrong[#wrong + 1] = pfx .. ": index " .. tostring(indexed[pfx]) .. ", checks to " .. top
        end
    end
    table.sort(wrong)
    assertEqual(#wrong, 0, table.concat(wrong, "; "))
end)

-- every smoke check the window redo (R1..R6) added or rewrote, as the plan's milestones list them
local REDO_CHECKS = "TREE-14, TREE-17, TREE-22..25, NAV-1, CARD-2..8, TOOLTIP-1..3, BAR-7, BAR-9, "
    .. "BAR-10, BAR-15, BAR-16, BAR-18..26, TRACK-1..6, TEST-1"

-- the smoke checks a pending sign-off row owes: the row whose Origin starts with `origin`, its ID cell
-- expanded, checked against `checks` (every one a check on the page, every one owed)
local function assertOwed(origin, checks)
    local smoke = read("docs/smoke-tests.md")
    local _, defined = smokeChecks(smoke)
    local owed
    for _, line in ipairs(lines(section(smoke, "Pending sign-off"))) do
        local ids, from = line:match("^| ([^|]-) | ([^|]-) |")
        if from and from:find(origin, 1, true) == 1 then owed = expandIds(ids) end
    end
    -- red under: no round row, so the owner's one pre-merge pass has no list to walk
    assertTrue(owed ~= nil, "a pending sign-off row whose Origin reads `" .. origin .. "`")
    local missing = {}
    for id in pairs(expandIds(checks)) do
        assertTrue(defined[id], id .. " is a check on the page")
        if not owed[id] then missing[#missing + 1] = id end
    end
    table.sort(missing)
    assertEqual(#missing, 0, "not owed: " .. table.concat(missing, ", "))
end

test("docs: the pending sign-off owes every smoke check the window redo changed", function()
    assertOwed("the window redo round", REDO_CHECKS)
end)

-- every smoke check Recipe Tree round 3 added (R5) or rewrote (R1..R4), as the plan's milestones list them
local ROUND3_CHECKS = "TREE-14, TREE-17, TREE-18, TREE-22..25, TREE-27, TREE-28, NAV-1..4, NAV-7, "
    .. "CARD-2, CARD-3, CARD-7..12, BAR-8, BAR-12, BAR-16, BAR-27, TEST-1"

test("docs: the pending sign-off owes every smoke check round 3 added or rewrote", function()
    -- red under: the round's new rows (TREE-27, CARD-9..12, NAV-7, BAR-27) or its sign-off row missing
    assertOwed("Recipe Tree round 3", ROUND3_CHECKS)
end)

-- the smoke page's checks as blocks: { id = "PFX-N", text = <the check's lines>, retired = bool }, a
-- block running to the next check, heading, blank line or table row; retired only when its first line
-- opens `- **PFX-N.** Retired in`
local function smokeBlocks(smoke)
    local out, cur = {}, nil
    -- split here rather than with lines(): its gmatch also yields an empty match between lines, which
    -- would read as a blank line and end every block after its first line
    for line in (smoke .. "\n"):gmatch("(.-)\r?\n") do
        local id = line:match("^%- %*%*(%u+%-%d+)%.")
        if id then
            cur = { id = id, text = line, retired = line:find("^%- %*%*%u+%-%d+%.%*%* Retired in") ~= nil }
            out[#out + 1] = cur
        elseif line:find("^#") or line:find("^%s*$") or line:find("^|") then
            cur = nil
        elseif cur then
            cur.text = cur.text .. "\n" .. line
        end
    end
    return out
end

test("docs: the pending sign-off owes every unsigned smoke check a dated review added", function()
    -- red under: SHOP-15 (2026-12-07 review C01) added with a blank Result and the sweep's sign-off
    -- row owing SHOP-16 alone
    local smoke = read("docs/smoke-tests.md")
    local owed = {}
    for _, line in ipairs(lines(section(smoke, "Pending sign-off"))) do
        local ids = line:match("^| ([^|]-) | [^|]- |")
        if ids then for id in pairs(expandIds(ids)) do owed[id] = true end end
    end
    local missing = {}
    for _, b in ipairs(smokeBlocks(smoke)) do
        local first = b.text:match("^[^\n]*")
        local unsigned = b.text:find("Result:%s*$") or b.text:find("Result:%s*\n")
        if not b.retired and first:find("%(%d%d%d%d%-%d%d%-%d%d review") and unsigned and not owed[b.id] then
            missing[#missing + 1] = b.id
        end
    end
    assertEqual(#missing, 0, "unsigned review checks not owed: " .. table.concat(missing, ", "))
end)

test("docs: no live smoke check sends the tester to the Mats tree", function()
    local smoke = read("docs/smoke-tests.md")
    local _, defined = smokeChecks(smoke)
    local live, dangling = {}, {}
    for _, b in ipairs(smokeBlocks(smoke)) do
        -- red under: a check still walking the tester through the retired window
        if b.text:lower():find("mats tree", 1, true) and not b.retired then live[#live + 1] = b.id end
        if b.retired then
            -- red under: a retired row pointing at a check that does not exist (CARD-12, BAR-27), each
            -- ID of a range (`CARD-9..12`) checked, not only its first
            for token in b.text:gmatch("%u+%-%d+[%.%d]*") do
                for ref in pairs(expandIds((token:gsub("%.+$", "")))) do
                    if ref ~= b.id and not defined[ref] then dangling[#dangling + 1] = b.id .. " -> " .. ref end
                end
            end
        end
    end
    assertEqual(#live, 0, "live checks naming the Mats tree: " .. table.concat(live, ", "))
    assertEqual(#dangling, 0, "retired rows naming missing checks: " .. table.concat(dangling, ", "))
end)

-- the rounds' designs and plans, the floor of what the hub must link even where io.popen is missing
local KNOWN_DESIGNS = {
    "superpowers/specs/2026-12-04-tradecraft-design.md",
    "superpowers/specs/2026-12-04-tradecraft-v0.2.0-design.md",
    "superpowers/specs/2026-12-04-tradecraft-window-redo-design.md",
    "superpowers/plans/2026-12-04-tradecraft.md",
    "superpowers/plans/2026-12-04-tradecraft-v0.2.0.md",
    "superpowers/plans/2026-12-04-tradecraft-window-redo.md",
    "superpowers/specs/2026-12-05-tradecraft-recipe-tree-round3-design.md",
    "superpowers/plans/2026-12-05-tradecraft-recipe-tree-round3.md",
}

-- every .md under docs/superpowers/specs and plans, as "superpowers/<dir>/<file>", sorted; the known
-- list joins it, so a listing that fails (no io.popen) still checks the three rounds
local function designDocs()
    local seen, out = {}, {}
    local function add(rel)
        if not seen[rel] then seen[rel] = true; out[#out + 1] = rel end
    end
    for _, rel in ipairs(KNOWN_DESIGNS) do add(rel) end
    for _, dir in ipairs({ "specs", "plans" }) do
        local ok, p = pcall(io.popen, "ls docs/superpowers/" .. dir)
        if ok and p then
            for name in p:lines() do
                name = name:gsub("\r$", "")
                if name:find("%.md$") then add("superpowers/" .. dir .. "/" .. name) end
            end
            p:close()
        end
    end
    table.sort(out)
    return out
end

test("docs: the hub links every design spec and plan under docs/superpowers", function()
    local hub = read("docs/ARCHITECTURE.md")
    local missing = {}
    for _, rel in ipairs(designDocs()) do
        local f = io.open("docs/" .. rel, "rb")
        assertTrue(f ~= nil, rel .. " exists")
        if f then f:close() end
        -- red under: a round's design shipped with the overview still naming only the earlier ones
        if not hub:find("(" .. rel .. ")", 1, true) then missing[#missing + 1] = rel end
    end
    assertEqual(#missing, 0, "not linked: " .. table.concat(missing, ", "))
end)

test("docs: the README tells where the shopping list opens and how to keep, hide or move a mat", function()
    local readme = read("README.md")
    local faq = section(readme, "FAQ")
    -- red under: the window redo's ways in (the shop mark, the slot menu) and its Items tab left out
    -- and the mats bar's empty-bar answer naming the Items and Visibility causes (Visibility on the
    -- General tab since the settings rework, docs/settings-rework/2026-12-09/)
    for _, needle in ipairs({ "shop mark", "Open the shopping list", "`/tc shop`", "Always show",
        "Never show", "Move to category", "Bar shows", "When the bar shows" }) do
        assertTrue(faq:find(needle, 1, true) ~= nil, "the FAQ names " .. needle)
    end
    local usage = section(readme, "Usage")
    for _, needle in ipairs({ "shop mark", "band" }) do
        assertTrue(usage:find(needle, 1, true) ~= nil, "Usage names the " .. needle)
    end
end)

test("docs: the README tells where the Mats tree went and how the details pane folds", function()
    local readme = read("README.md")
    -- red under: round 3 shipped with the FAQ silent on the retired window and Usage silent on the fold
    assertTrue(section(readme, "FAQ"):find("Where did the Mats tree go?", 1, true) ~= nil,
        "the FAQ asks Where did the Mats tree go?")
    local usage = section(readme, "Usage")
    for _, needle in ipairs({ "fold mark", "Sources", "Used in" }) do
        assertTrue(usage:find(needle, 1, true) ~= nil, "Usage names " .. needle)
    end
    assertTrue(not usage:lower():find("mats tree", 1, true), "Usage no longer names the Mats tree")
end)

-- every name in the strict catalog (core/Bus.lua's NS.MSG), read off its source lines
local function busCatalog()
    local out = {}
    for _, line in ipairs(lines(read("core/Bus.lua"))) do
        local name, wire = line:match('^%s+([%u_]+)%s*=%s*"(Ka0s_TradeCraft_%w+)"')
        if name then out[#out + 1] = { name = name, wire = wire } end
    end
    return out
end

test("docs: message-bus.md holds a row per catalog message; the hub summarizes and links once", function()
    local catalog = busCatalog()
    assertTrue(#catalog > 10, "the catalog holds more than ten messages (the Tier 2 trigger)")
    local f = io.open("docs/message-bus.md", "rb")
    -- red under: no docs/message-bus.md, the 11 messages' table still in the hub alone (2026-12-07 C07)
    assertTrue(f ~= nil, "docs/message-bus.md exists")
    if not f then return end
    f:close()
    local page = read("docs/message-bus.md")
    local missing = {}
    for _, m in ipairs(catalog) do
        if not page:find("| `" .. m.name .. "` (`" .. m.wire .. "`) |", 1, true) then
            missing[#missing + 1] = m.name
        end
    end
    assertEqual(#missing, 0, "no row in message-bus.md: " .. table.concat(missing, ", "))
    local hub = read("docs/ARCHITECTURE.md")
    local bus = section(hub, "Message Bus")
    local _, links = bus:gsub("%(message%-bus%.md%)", "")
    assertEqual(links, 1, "the hub's Message Bus links message-bus.md exactly once")
    assertTrue(not bus:find("| Message | Sender | Payload |", 1, true), "the hub no longer copies the table")
    assertTrue(hub:find("| `message-bus.md` | Present |", 1, true) ~= nil, "the map's row reads Present")
    assertTrue(read("docs/common-tasks.md"):find("message-bus.md", 1, true) ~= nil,
        "common-tasks' add-a-message step names message-bus.md")
end)

test("docs: message-bus.md's Subscribers cell names every module that registers for the message", function()
    -- red under: a table of Sender and Payload alone, its subscriber notes partial (BAGS_CHANGED naming
    -- the trees and the mats bar only), while the hub says the page lists subscribers (2026-12-07 review)
    local page = read("docs/message-bus.md")
    assertTrue(page:find("| Message | Sender | Payload | Subscribers |", 1, true) ~= nil, "a Subscribers column")
    local cells = {}
    for _, line in ipairs(lines(page)) do
        local name, last = line:match("^| `([%u_]+)` %(`Ka0s_TradeCraft_%w+`%) |.*| ([^|]*) |$")
        if name then cells[name] = last end
    end
    local missing = {}
    for _, path in ipairs(Loader.tocFiles("TradeCraft.toc")) do
        if path:find("%.lua$") and not path:find("^libs/") then
            for name in read(path):gmatch("RegisterMessage%(NS%.MSG%.([%u_]+)") do
                if not (cells[name] or ""):find("`" .. path .. "`", 1, true) then
                    missing[#missing + 1] = name .. " <- " .. path
                end
            end
        end
    end
    assertEqual(#missing, 0, "subscribers not in message-bus.md: " .. table.concat(missing, ", "))
end)

test("docs: the hub's prose never says the tracker is MEDIUM or not toplevel (its register row rules)", function()
    local hub = read("docs/ARCHITECTURE.md")
    -- red under: Surface classification's "HUD strata, no Escape close, not toplevel" and Window
    -- strata's "The HUD pair (mats bar, tracker) stays `MEDIUM`" against STRATA.TRACKER = "HIGH"
    -- (2026-12-07 C08)
    assertTrue(not hub:find("not toplevel", 1, true), "no 'not toplevel' claim")
    assertTrue(not hub:find("(mats bar, tracker) stays", 1, true), "no 'HUD pair stays MEDIUM' claim")
    assertTrue(hub:find("NS.Constants.LAYERS", 1, true) ~= nil, "the prose points at NS.Constants.LAYERS")
end)

test("docs: .pkgmeta ignores the root .superpowers agent-tooling directory (packaging)", function()
    -- Unconditional: the packager builds from the git tree, so probing the working tree for the
    -- directory (untracked, holding only empty folders) made the case fail on a fresh clone.
    -- .claude/ is gitignored and never reaches the packager, so it needs no ignore line.
    local pkg = read(".pkgmeta")
    -- red under: no ignore line for the root .superpowers/ (2026-12-07 C09)
    assertTrue(pkg:find("\n  %- %.superpowers[%s\n]") ~= nil, ".pkgmeta lists .superpowers")
end)

test("docs: .pkgmeta ignores the root CLAUDE.md and DEPENDENCIES.md developer docs (packaging)", function()
    local pkg = read(".pkgmeta")
    -- red under: no ignore line for CLAUDE.md or DEPENDENCIES.md (2026-12-08 TC-26)
    assertTrue(pkg:find("\n  %- CLAUDE%.md[%s\n]") ~= nil, ".pkgmeta lists CLAUDE.md")
    assertTrue(pkg:find("\n  %- DEPENDENCIES%.md[%s\n]") ~= nil, ".pkgmeta lists DEPENDENCIES.md")
end)

test("docs: scope.md keeps bank and alt counts in scope through the two data addons' APIs", function()
    local scope = read("docs/scope.md")
    -- red under: "**Count the bank or alts.** Counts are the character's bags only" still out of
    -- scope, and the outside-data bullet naming Auctionator alone (2026-12-07 C16)
    assertTrue(not scope:find("Count the bank or alts.", 1, true), "no 'Count the bank or alts' exclusion")
    for _, needle in ipairs({ "LootHistory.API.v1", "Syndicator.API" }) do
        assertTrue(scope:find(needle, 1, true) ~= nil, "scope.md names " .. needle)
    end
    local readme = read("README.md")
    assertTrue(not readme:find("The bank and other characters are not counted", 1, true),
        "the README no longer says flatly that the bank and alts are not counted")
end)
