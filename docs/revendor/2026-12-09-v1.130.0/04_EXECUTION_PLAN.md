# Execution plan: LibKa0s v1.129.0 -> v1.130.0

One commit per adopted candidate, after the re-vendor commit and this bundle's decisions commit, in the order below.
Each commit is gated on `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` (0/0) and
`KA0S_KIT_CLIENT=forever ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua` (0 failed), with
`docs/test-cases.md` and the README badge regenerated whenever the count moves.

1. **Mats bar Defaults confirmation (G-26).** Test first: a new case in `tests/test_matsbar_items.lua` that the Mats
   bar page's `defaultsOnClick` writes nothing and shows `TRADECRAFT_RESET_MATSBAR_PAGE`; that the popup carries the
   house pair (`YES` / `NO`, `timeout = 0`, `whileDead`, `hideOnEscape`) and names the curated lists; that its accept
   resets the page (a curated entry gone); and that a press or an accept under the combat lock writes nothing. The
   other pages keep their direct reset. Code: `settings/Pages.lua` (the popup, the press and `OnAccept` through
   `H.RefuseInCombat`), `settings/OptionsSetup.lua` (the stub's `RefuseInCombat`, answering false),
   `tests/test_surface_parity.lua` (the member leaves the never-reached list), `locales/enUS.lua`,
   `docs/settings-panel.md`, `docs/smoke-tests.md`. Commit: `LG: G-26 ...`.
2. **Drop the Test mode default patch (G-11).** Test first: a case that `H.MasterControls{ testModePath = ... }`
   emits the row with `default == false` before any host touches it (red under OptionsComposeMaster 1). Then delete
   `settings/General.lua:99-102`; "test mode: Reset all settings ends it" must stay green. Commit: `LG: G-11 ...`.
3. **Prose waiver (G-23).** Delete the `docs/test-sim/` entry from `tests/prose_waivers.lua` (the file stays only if
   the kit requires it); put the Documentation map's out-of-scope sentence in documentation-§3's order. The prose
   disclosure case proves it: no repository narrowing left. Commit: `LG: G-23 ...`.
4. **`sampleStrip` (G-20).** Test first: the existing test-mode case gains the assertions that `W:Strip()` is the
   arrow's own `SampleStrip()`, that only one strip exists on the frame (never two), that it carries the host's text
   and `info` icon, and that the stand-down hides it. Code: `core/WaypointSetup.lua` passes
   `sampleStrip = { text = L[...], icon = NS.Icon("info") }`, `W:Strip()` returns `arrow:SampleStrip()`, and the host
   strip, its build and both hides go. Commit: `LG: G-20 ...`.
5. **Kit secrets threading (G-22).** `tests/run.lua` drops `secret = Kit.secret, isSecret = Kit.isSecret`; the three
   `T.kit.installSecretValue()` calls become `T.installSecretValue()`. The three secret cases stay green (same count).
   Commit: `LG: G-22 ...`.
