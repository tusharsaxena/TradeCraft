# Mats bar: account-wide mats (design)

Date: 2026-12-24. Owner approved it in conversation on 2026-12-24. The mockup was approved as variant A,
with every other recommendation accepted.

## Intent

The mats bar lists only the mats in this character's bags. The owner wants it to list every mat the
account holds: this character's bags, bank, mail and auctions, and every alt's bags, bank, mail and
auctions. Each slot carries two numbers: what this character's bags hold, and the account total. The
player can see at a glance what is at hand and what is waiting elsewhere, without opening another
addon.

## Goals

- Every mat held in any ticked location is on the bar (both layouts), filtered as today by
  `NS.MatsBarItems.Visible` (mode, Always show, Never show, category overrides).
- Every slot shows the **bags count** (this character's bags, today's number, at `bar.countPoint`) and
  the **account total** (the sum over the *ticked* locations), small and gold, in the corner mirrored
  vertically from the count (count BOTTOMRIGHT → total TOPRIGHT; TOPLEFT → BOTTOMLEFT, and so on).
  This is mockup variant A.
- A bar-layout category button shows the category's bags total and its account total (today it shows
  the category's bags total).
- **The priority order.** The ticked locations form an ordered list. Within a category, a mat ranks by
  the highest location in that list that holds any of it. Ties within one rank keep the bar's existing
  sort (grid `bar.gridSort`, flyout `bar.flySort`: count, name, quality), with "count" meaning the bags
  count first, then the account total.
- A mat held only elsewhere (0 in the bags, > 0 in the total) is drawn **dimmed**: partly desaturated,
  darker, its "0" gray. An Always show mat held nowhere stays fully gray with no total, as today.
- **On by default.** A new switch `bar.account` (default true) and a new **Locations** drag list with a
  checkbox per row (the Item Search Sections list, ported) set this up. All 8 locations are ticked by
  default, in this order: Bags, Bank, Mail, Auctions (this character), then Alts' bags, Alts' banks,
  Alts' mail, Alts' auctions.
- Without a data source (Loot History, then Syndicator), or with `bar.account` off, the bar is exactly
  today's: bags only, one number. The Locations list is dimmed, and its tooltip says why.

## Non-goals and anti-goals

- **Item tooltips are not touched.** Loot History's Holdings tooltip already lists per-holder and
  per-location counts. The slot keeps the game's item tooltip.
- No Loot History change. It already captures mail and auctions on Forever: the owner's Forever
  SavedVariables hold `auctions` counts and scan times for every character, and the tooltip, tab and
  tally all list Mail and Auctions.
- Guild bank, warband bank and equipped gear are never counted (equipped never matters for mats, and
  Forever has no warband bank).
- Anti-goal: a bag change must not get costlier. The account enumeration is cached per (holdings
  generation, bags generation). The PF-TC-01 recount-in-place path stays: totals join the shape and
  count comparison.

## Approaches considered

1. **Location priority list (picked).** The selector is the ordered list of locations: a tick includes
   the location, and its order ranks the mats. It fits the owner's drag-and-tick screenshot exactly.
2. Sort by account total, with the list as a filter only. Simpler, but bag mats get mixed in with mats
   that sit on an alt.
3. Two fixed groups, "On you" and "Elsewhere", with no order setting. Less control, and it does not use
   the selector the owner asked for.

## Data

`NS.Holdings` gains an account-wide read, independent of `list.elsewhere` (that switch is the recipe
list's):

- `H:AccountItems()` → `itemID -> { bags, bank, mail, auctions, altBags, altBank, altMail, altAuctions }`
  (integers, absent = 0), for every item any holder holds, cached per source, holdings generation and
  bags generation.
  - **Loot History:** `api.Holders()`, then `api.HolderInfo(h)` (skip warband, skip an unreadable
    holder), then `api.Holdings(h).items[id][container]`. The current holder (`isCurrent`) feeds
    bank, mail and auctions. The bags come from `NS.Compat.BagItems()` live, as today, never from Loot
    History's stored bags.
  - **Syndicator:** presence-guarded. Use `API.GetAllCharacters` and `API.GetByCharacterFullName`
    when both exist (bags, bank, mail, auctions per character, current character from
    `GetCurrentCharacter`). If either is missing, there is no enumeration and the bar falls back to
    bags only. Every call is pcall'd, as in the existing Holdings.
- Hooks: Loot History's `HoldingsChanged` and Syndicator's `BagCacheUpdate` and `MailCacheUpdate`
  already bump the Holdings generation and send `HOLDINGS_CHANGED`. The mats bar subscribes to
  `HOLDINGS_CHANGED` (today it only follows `BAGS_CHANGED`).
- Note: mail and auction counts are as of each character's last mailbox or auction house visit
  (Loot History's capture rule). The settings help says so.

## Model

`MB.Model()` (modules/MatsBar.lua) builds `held` as today when account mode is off. When it is on:

- For each item in bags ∪ AccountItems: `bags` = live bags count; `total` = sum of the ticked
  locations (bags included only when ticked); `rank` = index of the first ticked location (in the
  stored order) holding > 0; `away` = bags == 0 and total > 0.
- An item enters the model when total > 0 or bags > 0 (a bag mat whose Bags row is unticked still
  shows, at rank after all ticked locations), passed through `MI.Visible(itemID, n)` with
  n = max(bags, total) so "held" means held anywhere.
- Item entry: `{ itemID, n = bags, total, rank, away, grayed }`. Category: `total` (bags sum, as
  today), `account` (sum of item totals), `top` (first item after sort), `items`.
- Sort: rank first, then the existing comparator (count = bags desc, then total desc, then itemID).
  `MB.SortItems` keeps its signature and honours rank when it is present.
- The memo keys on the bags generation and the holdings generation together. The PF-TC-01 `laid`
  snapshot includes totals and away flags, so a holdings-only change recounts in place when the shape
  holds.

## Slot

modules/MatsBarSlot.lua: a second overlay font string `b.total` (same HUD font, smaller, gold
`#ffd36b`-like constant), placed at the mirrored corner of `look.countPoint`. `SL.Paint` and
`SL.Recount` take the total (nil = not shown). It shows while `look.counts`, account mode is active and
a total exists. Away: `SetDesaturated` is not enough (it means "none held"). Away uses a partial look:
vertex color about 0.6 and count text gray. Grayed (an Always show mat held nowhere) stays as today.

## Settings

- `bar.account` (bool, default true): "Count the whole account". Tooltip: what it adds and that it needs
  Loot History or Syndicator.
- `bar.where.<key>` (8 bools, default true) and `bar.whereOrder` (map row, default the order above,
  validated: known keys once each, all 8).
- Drawn on the Mats bar page's **Items** tab as a "Locations" section above the existing rows: the
  switch, the one-line help, then the drag list. The list is a port of Item Search's
  `settings/SectionList.lua` (ReorderPool plus one AceGUI CheckBox per row, combat refusal, host built
  once and parked). Rows are dimmed while `bar.account` is off or no source answers.

## Test mode

`TMODE.BarModel()` gains totals, ranks and away items: Herb gains two away mats, one bank-only and one
alt-only, so the flyout shows the ordering, dimmed slots and a top-corner total; Cloth's Linen gains an
account total above its 1208. The sample still passes through the same model shape.

## Left to the builder

The exact gold, the dim factor, the help copy, and whether `MB.SortItems` gets a rank-aware comparator
or a pre-pass. Each must follow the repo's standard (schema-driven rows, locales enUS, Compat for every
API, the 1500-line cap, CCN ≤ 15).
