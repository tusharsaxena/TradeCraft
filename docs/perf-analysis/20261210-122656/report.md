# Capture — 20261210-122656

What the client printed, copied out of the debug console after `/tc perf finish`. The report, the
run log and the dump line are unedited. The JSON record the summary was built from is beside it in
[`dump.json`](dump.json).

## The report

```
12:26:56 | [Perf] capture: 2026-12-10 12:25  (TradeCraft, schema 2, v0.2.0)
12:26:56 | [Perf] who:       Traxex-, level 48 Hunter Hunter
12:26:56 | [Perf] where:     Desolace
12:26:56 | [Perf] group:     solo
12:26:56 | [Perf] active:       42.1s    8270 frames   196.3 fps    5.09 ms/frame
12:26:56 | [Perf] suspended:    40.3s    8032 frames   199.3 fps    5.02 ms/frame
12:26:56 | [Perf] delta:                                                   +0.08 ms/frame
12:26:56 | [Perf]
12:26:56 | [Perf] bucket            calls   total ms       ms/s    max ms
12:26:56 | [Perf] bar                   4       6.02      0.143     1.954
12:26:56 | [Perf] bags                  3       5.90      0.140     2.014
12:26:56 | [Perf] tooltip              11       0.03      0.001     0.007
12:26:56 | [Perf] shop                  6       0.03      0.001     0.007
12:26:56 | [Perf] (buckets nest: bar observed inside bags and at top level, bags observed at top level, shop observed inside bags and at top level — do not sum)
```

## The run log

The capture's provenance (`performance-§7`): both arms combat-gated, arm B genuinely suspended, no
`/reload` between them. Kept with the client's own `HH:MM:SS | [Tag]` prefixes. Every line in the run
is `[Perf]`; debug logging was off while it ran.

```
12:25:03 | [Perf] run started — 2026-12-10 12:25
12:25:03 | [Perf] who:       Traxex-, level 48 Hunter Hunter
12:25:03 | [Perf] where:     Desolace
12:25:03 | [Perf] group:     solo
12:25:03 | [Perf] perf run STARTED — 2026-12-10 12:25
12:25:03 | [Perf] experiment A armed (addon active) — waiting for combat
12:25:09 | [Perf] Experiment A RECORDING — combat started
12:25:52 | [Perf] Experiment A ENDED — 42.1s, 8270 frames, 196.3 fps
12:26:01 | [Perf] addon SUSPENDED — inert
12:26:01 | [Perf] experiment B armed (addon SUSPENDED) — waiting for combat
12:26:02 | [Perf] Experiment B RECORDING — combat started
12:26:42 | [Perf] Experiment B ENDED — 40.3s, 8032 frames, 199.3 fps
12:26:55 | [Perf] run finished — A 42.1s / 8270 frames, B 40.3s / 8032 frames
12:26:55 | [Perf] addon RESUMED — events and frames restored
12:26:55 | [Perf] perf run FINISHED — saved; `Report` or `Dump` in the panel to read it, `/reload` to flush it to SavedVariables
```

## The dump line

```
12:26:56 | [Perf] {"addon":"TradeCraft","buckets":{"bags":{"calls":3,"maxMs":2.0143,"observedWithin":false,"totalMs":5.8962},"bar":{"calls":4,"maxMs":1.9536,"observedMixed":true,"observedSecond":false,"observedWithin":"bags","totalMs":6.0201},"shop":{"calls":6,"maxMs":0.0066,"observedMixed":true,"observedSecond":false,"observedWithin":"bags","totalMs":0.0287},"tooltip":{"calls":11,"maxMs":0.0071,"totalMs":0.0336}},"context":{"character":"Traxex","class":"Hunter","group":"solo","level":48,"realm":"","spec":"Hunter","subZone":"","zone":"Desolace"},"fps":{"active":{"avgFps":196.2972,"frames":8270,"msPerFrame":5.0943,"seconds":42.1300},"deltaMsPerFrame":0.0780,"suspended":{"avgFps":199.3497,"frames":8032,"msPerFrame":5.0163,"seconds":40.2910}},"interface":16001,"label":"2026-12-10 12:25","schema":2,"source":"ingame","timestamp":1796885816,"version":"0.2.0"}
```
