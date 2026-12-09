# Settings rework 2026-12-09: lead approval

**Decision: approve-amended.** The run lead's delegate made this decision on the owner's behalf, under
the owner ruling for the 2026-12-09 addon-polish run. It was checked against `02_PROPOSAL.md` and
`01_INVENTORY.md` in this bundle, against `settings/Pages.lua`, `settings/PageMatsBar.lua`,
`settings/PageMatsBarItems.lua` and `libs/LibKa0s/Options.lua`, and against standard v2.128.0
options-ui (§7, §13, §14, §17, §21, §22).

The proposal's diagnosis holds. D-3 is the real defect: the page's master switch sits on a first tab
named *Layout*, while every other tab goes gray with no word of why. D-10 is the dangerous one: one
click on the Mats bar's Defaults, with no confirmation, wipes the lists the player built. The layout is
approved with the five amendments below. Phase 2b may start once they are folded in.

## Open decisions

- **Q1. The Mats bar Defaults and the player's lists: (a).** The tooltip names the lists now, and the
  addon adopts the answer when it lands upstream. (b) adds an eighth page past options-ui-§4's
  threshold and splits one surface across two pages, all to work around a library limit, which is the
  wrong place to pay for it. (c) leaves a known data-loss path with no upstream follow-up. Restamping the
  lists to a page key that has no registered page would also dodge the reset, but it breaks
  options-ui-§14: no owning page would have a Defaults tooltip naming the rows. So it is refused. The
  gap is recorded as G-1 in the polish run's side findings so that P4 picks it up. See amendment 4 for
  the tooltip's wording.
- **Q2. The Mats bar *General* tab: (a).** The page has no picker, so options-ui-§14's band has no
  identity control to carry. A switch-only row is exactly what the `General` first-tab escape is for.
  options-ui-§13 names the first tab holding the entry's switch *General*. options-ui-§21, *Shared
  family names*, puts visibility and fade "under a *Visibility* subsection on the instance's General
  tab". Option (b) breaks both and keeps the switch on a tab named for something else.
- **Q3. Side finding S-1: fix it in 2b, as its own commit.** options-ui-§22 is a MUST, and the rows are
  already being touched. Amendment 3 sets the conditions.
- **Q4. The Shopping and tracker tab: (a), *General*, one tab with two headings.** A one-line *Tracker*
  tab buys nothing that a heading does not, and the two-line floor is a SHOULD worth keeping. Amendment
  1 extends the same name to every one-tab feature page, so this page is no longer the odd one out.

## Side findings

- **S-1:** fixed in 2b, as Q3 says.
- **S-2 (no class-color companion on the backdrop and border swatches): kept as a side finding.**
  options-ui-§17 is a MUST, and the register row (`docs/ARCHITECTURE.md:246`) explains why the block was
  not composed but does not ratify the missing companion. The fix adds stored paths, which a settings
  rework does not move. So it goes to the polish plan, not into 2b. Amendment 5 keeps 2b from making the
  fix harder.
- **S-3 (`bar.show` overlaps *General visibility*): kept as a side finding.** Aligning the values is a
  stored-value change and needs a migration. Amendment 2 handles the label collision that 2b would
  otherwise create.
- **S-4 (`list.filterMode` read by nothing): dropped.** It is documented in
  `docs/known-limitations.md:93`, and the row's own tooltip already says *Hide dims too until hiding
  rows is confirmed safe on WoW Forever* (`settings/Pages.lua:34`). The player is told the truth, and
  the fix waits on a Forever probe, not on settings work.
- **S-5 (doc drift on the *Fade* row's pairing): folded into 2b.** The Visibility move makes the docs'
  wording true. 2b rewrites `docs/settings-panel.md` (Look) and smoke BAR-18 against the new layout in
  the same change. It does not patch the old wording.
- **S-6 (the *Never show* editor stays live under *Only my Always show list*): kept as a side finding.**
  It is options-ui-§22 only by analogy, on a host-drawn editor, and it needs the Items tab to re-render
  when `bar.mode` changes. That is outside this rework's row moves.

G-1, S-2, S-3 and S-6 are written to
`Ka0sAddonsCommonTasks/docs/2026-12-09-ADDON_POLISH/plan-data/side-findings/TradeCraft.md`, under
ruling (b).

## Amendments

1. **Every feature page's first tab is *General*.** Rename the one tab of Recipe list (*Recipe list*),
   Recipe tree (*Recipe tree*) and Tooltips (*Item tooltip*) to *General*, as Mats bar and Shopping
   and tracker already are. The proposal reads options-ui-§13's "the first tab ..., holding the entry's
   switch, identity and acts, is *General*" as applying only to pages with a switch. That reading is
   wrong even on its own terms: Tooltips' only tab leads with *Add TradeCraft to item tooltips*, the
   page's switch. The reading would also leave the addon with three naming schemes across five feature
   pages. The proposal's §3 row cites "the gap row below", which does not exist. Drop that sentence:
   amendment 1 replaces it. Ripples:
   - WAY-3's path becomes *Recipe tree > General > Sources > Show the waypoint arrow*.
   - The dependent tail on *Hold Shift for detail* stays *Needs Add TradeCraft to item tooltips.* (same
     tab).
   - The *Recipe list* and *Item tooltip* group keys leave unless another reader remains. *Recipe tree*
     stays as the page title.
   - `test_locale`'s orphan case catches a leftover.

   The subsection names *Window*, *What it shows* and *Sources* stay.
2. **Rename `bar.show`'s label from *Show the bar* to *When the bar shows*.** On the new General tab it
   would sit directly under *Show the mats bar*: two labels one word apart, on one tab, doing different
   things. The values and the tooltip rewrite (naming *General visibility* on *the General page > Master
   controls*) stay as proposed. A label change is not a migration.
3. **S-1's commit is held to three checks:**
   - `shownWhen = { path = "bar.layout", equals = "bar" }` on the whole Flyout subsection and on
     *Buttons before wrap* and *Wrap grows*, and `equals = "grid"` on *Sort the grid*.
   - *Wrap grows* keeps its `disabledIf` at `bar.wrapAfter == 0`: that is a boolean-style dependency,
     and options-ui-§22 keeps `disabledIf` for it.
   - A test renders Layout under both layouts. It asserts that the hidden rows are absent, and that the
     *Scale* mirror (`afterSubgroup[Bar]`) still draws once, after the last visible row of *Bar*, in
     both. The renderer's hook rule was verified for `skipRender` rows, not for rows hidden by
     `shownWhen`.
4. **The Mats bar Defaults tooltip leads with the data loss.** Its first sentence names Always show,
   Never show, the mats moved to another category, My categories and the category order as reset with
   everything else. The cosmetic tabs and the *Scale* / *Opacity* note come after. A warning in a
   trailing clause is a warning nobody reads.
5. **Leave room for S-2 in the Backdrop and border block.** Keep each color companion solo-paired as
   proposed (D-4), but declare the rows so that a later *Use class color* can take the slot immediately
   right of each swatch, as options-ui-§17 requires. In that layout *Use the skin's color* moves to the
   next line. Do not add a test that pins *Use the skin's color* to the swatch's right-hand cell: it
   would turn that follow-up into a test rewrite.

Everything else in `02_PROPOSAL.md` is approved as written:

- the Recipe tree subsections and the `waypoint.arrow` move;
- the Mats bar General tab and the Visibility block;
- the merge of *Colors* into *Slots*;
- the one-tab Shopping and tracker page;
- the D-9 to D-12 wording;
- the dependent-row tails;
- the Master-multiplied tails;
- the Defaults tooltip rewrites (amended by 4);
- the test and smoke churn.

No change needs a deviation row. No schema path moves, so nothing migrates.
