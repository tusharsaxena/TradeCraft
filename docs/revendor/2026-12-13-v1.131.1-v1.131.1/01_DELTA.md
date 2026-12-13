Delta: LibKa0s v1.131.1 -> v1.131.1 (span: v1.131.1)

A back-fill span, written by `RV-TC` (Step 3h of `/dev-copilot:wow-revendor-libka0s`) beside
`docs/revendor/2026-12-13-v1.132.0/`. v1.131.1 was a library hotfix (the sim panel's gear-over-close fix) that every
roster addon took in one sweep on 2026-12-12, and that sweep wrote no bundle here, so the audit's re-vendor walk reports
it as unrecorded.

## The listing

The vendored walk (from the store's horizon, 2026-12-04; payload commits plus `CLAUDE.md` commits that roll the
provenance line, each read for the tag its `CLAUDE.md` names):

```
git log --since="2026-12-04 00:00" --format=%H -- libs/LibKa0s tests/_kit
git log --since="2026-12-04 00:00" --format=%H -- CLAUDE.md   # kept where the provenance line rolled
```

```
vendored:   v1.125.0 v1.127.0 v1.129.0 v1.130.0 v1.130.1 v1.131.0 v1.131.1
recorded:   v1.127.0 v1.129.0 v1.130.0 v1.130.1 v1.131.0
unrecorded: v1.125.0 v1.131.1
```

`v1.125.0` is the scaffold's first adoption (`3095787`), the base on line 1 of `2026-12-04-v1.127.0/01_DELTA.md`, as
every later bundle ruled; it is not a span tag. The commit that carries v1.131.1:

```
34b8935 RV-1311: re-vendor LibKa0s v1.131.1   (CLAUDE.md, libs/LibKa0s/SimPanelRender.lua)
```
