Delta: LibKa0s v1.141.0 -> v1.142.0

Item `PRR2-LK` of the pre-release remediation round 2 (branch `feat/2026-12-25-pre-release-remediation-2`),
run non-interactively under the owner's pre-approval of the pre-release check's remediations. Payload
only: no new surface is adopted; candidates are deferred to TradeCraft's next settings coverage pass and
no GitHub issue is filed.

## Step 0 (this addon)

`2026-12-24-v1.141.0` states base v1.140.1; the provenance before `31b6130` (its re-vendor) was v1.140.1: ok.

## 3a. Claimed version and base

```
grep -n '[Bb]undles' CLAUDE.md
51:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.141.0 (MIT).
git log -1 --format='%h %s' -- libs/LibKa0s tests/_kit   -> 31b6130 PRR-LK: re-vendor LibKa0s v1.141.0
```

Both agree. Base v1.141.0. `git -C ../LibKa0s ls-remote --tags origin v1.142.0` -> `fbbd6953` (pushed tag).

```
git -C ../LibKa0s diff --stat v1.141.0 v1.142.0 -- LibKa0s testkit tools
 LibKa0s/Callout.lua               | 53 ++++++++++++++++++++++++++++-------
 LibKa0s/CalloutSettings.lua       | 22 ++++++++++++++-
 LibKa0s/Feed.lua                  |  8 +++++-
 LibKa0s/FeedInput.lua             | 12 ++++++--
 LibKa0s/FeedModel.lua             |  7 ++++-
 LibKa0s/Toast.lua                 | 59 +++++++++++++++++++++++++++++++++++----
 LibKa0s/WaypointArrow.lua         | 25 +++++++++++++++--
 LibKa0s/WaypointArrowSettings.lua | 17 +++++++++--
 8 files changed, 177 insertions(+), 26 deletions(-)
```

## 3b/3c. Minors

| File | old | new |
|---|---|---|
| Callout.lua | `LibKa0s-Callout-1.0` 8 | 9 |
| CalloutSettings.lua | 7 | 8 |
| Feed.lua | `LibKa0s-Feed-1.0` 5 | 6 |
| FeedModel.lua | 9 | 10 |
| FeedInput.lua | 3 | 4 |
| Toast.lua | `LibKa0s-Toast-1.0` 5 | 6 |
| WaypointArrow.lua | `LibKa0s-WaypointArrow-1.0` 5 | 6 |
| WaypointArrowSettings.lua | 3 | 4 |

Every other file unchanged. The vendored minors before the copy agreed with the v1.141.0 claim. No
cross-major skew, no new file, no `NEEDS_*` floor.

## 3d. Diffs

Before the copy, `diff -rq --strip-trailing-cr` against the tag's extract named exactly the eight files
above plus the declared prunes (`media/sounds`, undeclared `media/icons`); the kit was clean. After the
copy, before the prune: both directions empty.

## 3e. Consumption

- `LibKa0s-WaypointArrow-1.0`: consumed (`core/WaypointSetup.lua:45`, `core/Database.lua:74`,
  `settings/Pages.lua:33`). TradeCraft builds the arrow with `WA:New` and registers only `ProviderRow`;
  it does not register the library's `SETTINGS` rows, so no Arrow opacity row appears and `alpha` reads
  its default 1 (today's draw).
- `LibKa0s-Toast-1.0`: consumed (`modules/TrackerToast.lua:27`, `modules/Tracker.lua:66`). The tracker's
  toast passes neither `alpha` nor `channel` (and no sound), so it draws exactly as at minor 5.
- `LibKa0s-Callout-1.0`, `LibKa0s-Feed-1.0`: not consumed.

## 3f. Kit

`Kit.VERSION = 81` both sides (`testkit/framework.lua:20`); the kit is byte-identical. Payloads move together.

## 3g. Blockers

None. The release adds no member a host stub must mirror: TradeCraft has no library-absent stand-in for
Toast or WaypointArrow (`tests/test_surface_parity.lua` checks neither), and no suite pins Toast 5,
WaypointArrow 5 or WaypointArrowSettings 3. The CHANGELOG's *What a consumer owes* for both consumed
majors applies to adopters only.

## 3h. Span

Every vendored tag since the horizon is recorded (v1.125.0 is the scaffold base, as
`2026-12-13-v1.131.1-v1.131.1/01_DELTA.md` ruled). No span bundle.

## 3i/3j. Icons

`LibKa0s icons:` kept as is (23 names, `CLAUDE.md:52`). No new library-drawn name at this tag. No suite
assumes the whole icon folder.

## 3k. Forever

`forever: yes` (`CLAUDE.md:53`). The tag's `LibKa0sForever.xml` did not move. Nothing pruned;
`TradeCraft.toc:30-31` already lists `LibKa0sForever.xml` directly after `LibKa0s.xml`.
