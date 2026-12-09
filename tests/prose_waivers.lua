-- tests/prose_waivers.lua — what the kit's US-English gate MUST NOT correct here.
--
-- Read by `tests/_kit/test_prose.lua` (localization-§5). Nothing loads this file in the client.
-- Every entry carries its reason.

return {
    -- A FROZEN DATED STORE, like docs/audits/ and docs/reviews/ in the kit's own list. Each
    -- docs/test-sim/<date>/ bundle records what a /dev-copilot:wow-test-sim-mode-data run found on
    -- the day, and is never edited after the fact. The kit's SKIPPED_DIRS (tests/_kit/prose_lists.lua)
    -- does not name this store yet, so it is named here. .pkgmeta ignores docs, and no TOC loads it.
    skipDirs = { "docs/test-sim/" },
}
