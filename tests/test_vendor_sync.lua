-- tests/test_vendor_sync.lua — the vendored-payload gate (testing-§11), delegated to the kit.
--
-- libs/LibKa0s/ and tests/_kit/ must be byte-identical to what LibKa0s published at the ref the
-- root CLAUDE.md provenance line names, and the runner must be recorded 100755 in the git index.
-- The comparison is the kit's; nothing is reimplemented here. The icon folder is held to the
-- `LibKa0s icons:` declaration directly under the provenance line.
--
-- PRE-RELEASE PROVENANCE. TradeCraft is built against LibKa0s commit 46b24638, ahead of v1.125.0
-- (LibKa0s-ForeverDB-1.0 minor 5, LibKa0s-Recipes-1.0 and the kit's mock_recipes.lua are not in any
-- tag yet), so the provenance line reads "v1.125.0 + 46b24638" and this pattern captures the
-- commit, which resolves in ../LibKa0s. The kit's default pattern would compare against v1.125.0
-- and fail on files the tag does not have. At the re-vendor from the release tag (the plan's M10)
-- the line names the tag alone and this file goes back to `VendorSync.register(_G.TC_TEST, {})`.

local VendorSync = dofile("tests/_kit/vendor_sync.lua")

VendorSync.register(_G.TC_TEST, {
    provenancePattern = "[Bb]undles %[LibKa0s%]%b() v[%d%.]+ %+ (%x+)",
})
