-- Prose-gate waivers (localization-§5), per file AND per word, each with its reason.
-- Read by tests/_kit/test_prose.lua; nothing loads this file in the client.
return {
    waived = {
        -- The library's icon is `libs/LibKa0s/media/icons/minimise.tga`, cataloged as `minimise`: the
        -- CLAUDE.md `LibKa0s icons:` line must name the catalog key so the prune keeps the file (the
        -- debug console's minimize mark from LibKa0s v1.133.0, and the windows' from MIN-TC). The
        -- library's spelling, not ours.
        ["CLAUDE.md"] = { minimis = true },
        -- The minimize mark's face is the library's art name (`btn:GetArt()` answers `minimise`);
        -- the suite asserts it by that name.
        ["tests/test_minimize.lua"] = { minimis = true },
    },
}
