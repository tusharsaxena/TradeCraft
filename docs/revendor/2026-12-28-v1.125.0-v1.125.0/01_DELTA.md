Delta: LibKa0s v1.125.0 -> v1.125.0 (span: v1.125.0)

A back-fill span, written by `RV-TC` beside `docs/revendor/2026-12-28-v1.148.0/`. v1.125.0 is the tag the scaffold
arrived with (`3095787`, 2026-12-04), the day the first bundle, `2026-12-04-v1.127.0/`, was written. That bundle names it
as its base and no bundle records it, so the re-vendor walk reports it as unrecorded.

## The listing

The vendored walk (payload commits plus the `CLAUDE.md` commits that roll the provenance line, each read for the tag its
`CLAUDE.md` names):

```
git log --since="2026-12-04 00:00" --format=%H -- libs/LibKa0s tests/_kit
git log --since="2026-12-04 00:00" --format=%H -G'Bundles \[LibKa0s\]' -- CLAUDE.md
```

```
vendored:   v1.125.0 v1.127.0 v1.129.0 v1.130.0 v1.130.1 v1.131.0 v1.131.1 v1.132.0 v1.133.0 v1.134.0 v1.135.0 v1.137.0 v1.138.0 v1.139.0 v1.139.1 v1.140.0 v1.140.1 v1.141.0 v1.142.0 v1.143.0 v1.144.0 v1.145.0
recorded:   v1.127.0 v1.129.0 v1.130.0 v1.130.1 v1.131.0 v1.131.1 v1.132.0 v1.133.0 v1.134.0 v1.135.0 v1.137.0 v1.138.0 v1.139.0 v1.139.1 v1.140.0 v1.140.1 v1.141.0 v1.142.0 v1.143.0 v1.144.0 v1.145.0
unrecorded: v1.125.0
```
