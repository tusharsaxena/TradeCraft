local _, NS = ...
-- core/State.lua — session-only runtime state; nothing here is ever written to SavedVariables.
NS.State = NS.State or {}

-- The debug flag (debug-logging-§5): off at every login and /reload, never persisted.
NS.State.debug = false

-- Test mode (preview-mode): session-only, on until turned off, ended by combat.
NS.State.testMode = false

-- The Have mats filter (modules/RecipeList.lua, the plan's M3): a view toggle on Blizzard's recipe
-- list, as its own filters are; off at every login and /reload, and off while stood down.
NS.State.listFilter = false
