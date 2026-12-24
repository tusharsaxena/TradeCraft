# Mats bar stacked counters — design (short)

Owner request, 2026-12-24 (after the account-wide and look rounds merged at 401b61a): show a cell's
two numbers as a stack, the bags count over "/total", the count in the larger font, both white by
default with no dimming at 0, keeping every counter setting.

## Rulings (owner, 2026-12-24)

- **Where:** bottom-right by default (the count's corner today): the count on top, "/total" on the
  icon's bottom edge.
- **No dimming:** the text only. A 0 bags count draws in the count's color, not gray; the icon keeps
  its darker shade for a mat held only elsewhere (and its desaturation for one held nowhere).
- **Equal counts:** "/total" always shows, "9" over "/9".

## Design

- `bar.totalPoint` gains `"stack"` ("Under the count"), the new default. Under it the pair hangs off
  the count's corner (`bar.countPoint`): at a bottom corner the total takes the corner and the count
  sits on it; at a top corner (or Center) the count takes its place and the total hangs under it.
  `bar.countX`/`countY` move the pair; `bar.totalX`/`totalY` nudge the second line off the first.
  With no total drawn (account mode off, Show counts off) the count sits in its corner alone.
- The total reads `/N` under "stack" only. "Opposite the count" (`"auto"`, the old default) and the
  fixed points stay, drawing the bare number as before.
- Sizes stay: count 12, total 10. Colors stay on the skin's `hud.text` for both.
- A new switch `bar.awayGray` (default **off**, Bags count block): "Gray a 0 held only elsewhere"
  brings back the `tc.matsAway` gray. The icon's away shade is unchanged.
- Profiles that never touched `bar.totalPoint` pick up "stack"; one that saved a value keeps it.

## Approaches

1. **One "stack" point on the existing Total position row (chosen):** smallest change, keeps every
   setting and the old layouts one pick away.
2. A single combined string "9\n/26": loses the two Font blocks (one face per string), so rejected.
3. A separate "Layout" switch beside Total position: two rows saying one thing; rejected.

## Left to the builder

Anchor math per corner, the re-anchor when a total appears or goes on a recount, locale keys,
schema checks, docs and smoke rows.
