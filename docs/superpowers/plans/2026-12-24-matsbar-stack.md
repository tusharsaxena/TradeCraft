# Mats bar stacked counters — plan

**Spec:** docs/superpowers/specs/2026-12-24-matsbar-stack-design.md. Branch
`feat/2026-12-24-matsbar-stack`. Done = a commit whose subject starts `MS-NN: `.

- **MS-01 — stack layout + no gray 0** (modules/MatsBarSlot.lua, settings/PageMatsBar.lua,
  defaults/Profile.lua, locales/enUS.lua, tests). Tests first: default `bar.totalPoint` is "stack";
  at BOTTOMRIGHT the total sits in the corner and the count's BOTTOMRIGHT is on the total's TOPRIGHT;
  at TOPLEFT the total's TOPLEFT hangs on the count's BOTTOMLEFT; the total reads "/26" under stack
  and "26" under auto; with no total the count is back in its corner, and a recount that brings a
  total back re-stacks; a 0 held only elsewhere is in the count's color while `bar.awayGray` is off
  and gray while on; the icon shade is unchanged; the old auto/fixed tests set their point explicitly.
- **MS-02 — docs and smoke rows**: schema.md, settings-panel.md, data-flow.md, known-limitations if
  touched, README Look line, smoke rows (BAR-33/34/37/41/43 expectations + a new BAR-47), test-cases
  and the badge.
- **MS-REV — independent review** of the branch; fixes as `MS-REV:`.

Resume: `git log --oneline master..HEAD | grep ' MS-'`.
