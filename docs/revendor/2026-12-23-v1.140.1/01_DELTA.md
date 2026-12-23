Delta: LibKa0s v1.140.0 -> v1.140.1

Item LN-RV2-TradeCraft of Ka0sAddonsCommonTasks `docs/2026-12-23-LOAD_NOTICES/`: the re-vendor that carries
LN-LK-02 (the load-time notice is the end line alone, the owner's request of 2026-12-23) into this addon.
A non-interactive run: no interview, no issue filed.

## Step 0: the newest bundle's base

`docs/revendor/2026-12-23-v1.140.0/01_DELTA.md` line 1 states `v1.139.1 -> v1.140.0`; the provenance
line at the parent of the v1.140.0 re-vendor (`3bd8479`) named v1.139.1. Result: `ok`. No base correction.

## 3a. Claimed version, and the base

    grep -n '[Bb]undles' CLAUDE.md
    -> 51:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.140.0 (MIT).

The last payload commit is `3bd8479` (LN-RV-TradeCraft: re-vendor LibKa0s v1.140.0), and its CLAUDE.md
names v1.140.0. Before the copy `diff -rq --strip-trailing-cr` of both payloads against
`git archive v1.140.0 LibKa0s testkit` showed only the `Only in <extract>` lines the declarations prune.
Base: **v1.140.0**.

    git -C ../LibKa0s log --oneline v1.140.0..v1.140.1
    -> 7f201247 LN-LK-REC2: v1.140.1's release record (...)
       b5490300 LN-LK-REL2: v1.140.1
       3283712e LN-LK-02: the load-time notice is the end line alone (Stepper 3)
    diff -rq <v1.140.0 extract> <v1.140.1 extract>   # LibKa0s and testkit
    -> LibKa0s/Stepper.lua differs (nothing else; testkit identical)

The tag is local only (`git -C ../LibKa0s ls-remote --tags origin v1.140.1` prints nothing; commit
`7f201247`).

## 3b. Actual version

The vendored Stepper before the copy was `local MAJOR, MINOR = "LibKa0s-Stepper-1.0", 2`, v1.140.0's.
Line and bytes agreed.

## 3c. Per-file minor delta

| File | old | new |
|---|---|---|
| `Stepper.lua` | `MINOR = 2` | `MINOR = 3` |

Every other file in `LibKa0s.xml` and `LibKa0sForever.xml` is byte-identical. No cross-major skew.

## 3d. Diffs

After the copy, before the prune, `diff -rq --strip-trailing-cr` of both payloads against the extract,
and the byte diff: empty. The prune (`lua <extract>/tools/prune-icons.lua .`) removed the 362 sound files
the copy brought back (no sounds line) and the undeclared icon files, as at v1.140.0; the only tracked
change under `libs/` is `Stepper.lua`.

## 3e. Consumption

TradeCraft looks up LibKa0s-Stepper-1.0 (`modules/Tooltip.lua`, the recipe warm through `WhenIdle`, and
`core/AnnounceSetup.lua`, the Announce host), so the moved major is consumed.

## 3f. Kit revision

81 at both tags; the payloads move together.

## 3g. Contract delta

`docs/api/Stepper/version-3-docs.md` and the new *Moving to version 3* section of `version-2-docs.md`:
the announcer prints only the end line, `Indexing done: ...`. `ANNOUNCE_STRINGS.ANNOUNCE_START`, the
next-frame flush timer and the private `__announceFlush`, `armFlush` and `startLine` are deleted; the
member list is unchanged (members-3.json lists the same members as members-2). The host descriptor
TradeCraft passes (`label`, `enabled`, `print`, `shared`) is read as before. **Blockers: none.**

## 3h. Unrecorded tags

None: every tag the addon vendored has a bundle.

## 3i / 3j. Declarations and whole-folder tests

`LibKa0s icons:` (23 names) and `LibKa0s forever: yes.` kept. No suite pins Stepper 2 or its MODULES set
(`grep -rnE 'Stepper[ "-]*2|MODULES' tests --include='*.lua'`, outside `_kit`): nothing to re-pin.
`tests/test_announce.lua:39-40` passes a start-line string through the host printer; it passes either
way and was moved to an `Indexing done: ...` string, cosmetically.
