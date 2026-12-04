#!/usr/bin/env python3
"""tools/seeds/matcats.py -- generate Ka0s TradeCraft's mat-category seed from a pinned wago.tools build.

WHAT THIS IS
    The mats bar groups the trade goods in the bags into fourteen categories (core/Constants.lua
    C.CATEGORIES: Herb, Ore, Bar, Stone, Cloth, Leather, Meat, Fish, Egg, Spice, Elemental, Enchant,
    Parts, Other). WoW Forever's item classes cannot place them alone: fish, eggs, meat and spices
    share trade-goods subclass 8, and vials, flux, dyes, gems and some fish sit in subclass 11
    (Other). This tool reads the WoW Forever client's own DB2 data on wago.tools (product `wowf`,
    always with `?build=`, clients-10) and writes defaults/MatCategories_Forever.lua: the subclass
    fallback map and one category per trade good, from tools/seeds/matcats_rulings.json's hand
    rulings. No ForeverDB row is read (GPL-3.0); Item and ItemSparse are the client's own data.

    The join, per item:
        Item         ID, ClassID, SubclassID: item class 7 (trade goods) only
        ItemSparse   ID, Display_lang: the English name the rulings match

    The rulings, in order (first match wins): `items` (one id), `skip` (a name that is not a real
    trade good: Deprecated, OLD, NYI, quest crates), `names` (subclass + regex), then `subclass`.
    An item whose category comes out Other is not written: Other is the fallback anyway. A nameless
    row is not written either.

THE STEPS
    python3 tools/seeds/matcats.py status
    python3 tools/seeds/matcats.py derive --bundle docs/seed-research/<date>-forever-matcats --date <date> [--build <build>] [--replay]
    python3 tools/seeds/matcats.py apply  --bundle docs/seed-research/<date>-forever-matcats
    python3 tools/seeds/matcats.py check

    `derive` downloads the two tables whole into ${XDG_CACHE_HOME:-~/.cache}/ka0s-seeds/wago/
    (outside the checkout) and freezes the EXTRACT into the bundle's raw/: Item's class-7 rows (its
    header kept) and those items' ItemSparse ID and Display_lang, gzipped with no timestamp, so a
    re-run writes the same bytes. MANIFEST.json and SOURCES.md record the build, the date, each
    whole table's sha256 and row count as served, the extract's digest and the per-category counts.
    `--replay` re-derives the manifest from raw/ alone, with no network. `apply` writes
    defaults/MatCategories_Forever.lua from the bundle and the rulings; `check` exits 1 unless that
    file equals the generator's output for the bundle its own header names. The date is always an
    argument; the tool never reads the clock.

    Like LibKa0s's seed tools it imports nothing from another seed tool: the build pin, the cache
    and the CRLF writer are copied in below.

Python 3.7+ (for `from __future__ import annotations`) and its standard library only.
"""

from __future__ import annotations

import argparse
import csv
import gzip
import hashlib
import io
import json
import os
import re
import sys
import urllib.error
import urllib.request
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent.parent
TARGET = REPO / "defaults" / "MatCategories_Forever.lua"
RULINGS = HERE / "matcats_rulings.json"

BUILDS_URL = "https://wago.tools/api/builds"
CSV_URL = "https://wago.tools/db2/{table}/csv?build={build}"
USER_AGENT = "Ka0s-TradeCraft-seed-check"  # wago.tools answers 403 to urllib's default agent
PRODUCT = "wowf"
DATE_RE = re.compile(r"^\d{4}-\d{2}-\d{2}$")
NEWLINE = "\r\n"  # .gitattributes pins the working tree CRLF
CACHE = Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache") / "ka0s-seeds" / "wago"
TRADE_GOODS = "7"
CATEGORIES = ["Herb", "Ore", "Bar", "Stone", "Cloth", "Leather", "Meat", "Fish", "Egg", "Spice",
              "Elemental", "Enchant", "Parts", "Other"]
TABLES = {
    "Item": "an item's class and subclass (ClassID 7, trade goods)",
    "ItemSparse": "a trade good's English name (Display_lang), what the rulings match",
}

csv.field_size_limit(1 << 30)


def log(msg: str) -> None:
    print(msg, file=sys.stderr, flush=True)


def write_repo_text(path: Path, text: str) -> None:
    """Write a text file with CRLF terminators, as bytes (the repo is pinned eol=crlf)."""
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(text.replace("\r\n", "\n").replace("\n", NEWLINE).encode("utf-8"))


def write_json(path: Path, doc) -> None:
    write_repo_text(path, json.dumps(doc, indent=1, sort_keys=True, ensure_ascii=False) + "\n")


def http_get(url: str, accept: str = "*/*"):
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT, "Accept": accept})
    try:
        return urllib.request.urlopen(req, timeout=300)
    except urllib.error.HTTPError as err:
        raise SystemExit("HTTP %s fetching %s: %s" % (err.code, url, err.reason))
    except urllib.error.URLError as err:
        raise SystemExit("Could not reach %s: %s (a new run needs network access)" % (url, err.reason))


def live_build() -> str:
    data = json.load(http_get(BUILDS_URL, accept="application/json"))
    builds = data.get(PRODUCT) or []
    if not builds:
        raise SystemExit("The builds API lists no '%s' build; pass --build." % PRODUCT)
    return builds[0]["version"]


def fetch_table(table: str, build: str) -> tuple[Path, str]:
    """`(cached CSV, provenance)`: the whole table of `build`, streamed into the cache once."""
    CACHE.mkdir(parents=True, exist_ok=True)
    dest = CACHE / ("%s-%s.csv" % (table, build))
    if dest.exists():
        return dest, "cache"
    url = CSV_URL.format(table=table, build=build)
    log("  %-12s fetching %s" % (table, url))
    tmp = dest.with_suffix(".csv.part")
    with http_get(url) as resp, open(tmp, "wb") as out:
        while True:
            chunk = resp.read(1 << 20)
            if not chunk:
                break
            out.write(chunk)
    tmp.replace(dest)
    return dest, "network"


def count_rows(path: Path) -> int:
    """Data rows in a CSV, by the csv reader (a quoted field may hold a newline)."""
    with open(path, newline="", encoding="utf-8") as f:
        return max(sum(1 for _ in csv.reader(f)) - 1, 0)


def sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def gz(data: bytes) -> bytes:
    """gzip with no name and no timestamp, so the same rows always write the same bytes."""
    buf = io.BytesIO()
    with gzip.GzipFile(filename="", mode="wb", fileobj=buf, mtime=0) as f:
        f.write(data)
    return buf.getvalue()


def csv_text(header: list, rows: list) -> bytes:
    out = io.StringIO()
    w = csv.writer(out, lineterminator="\n")
    w.writerow(header)
    w.writerows(rows)
    return out.getvalue().encode("utf-8")


def extract(item_csv: Path, sparse_csv: Path) -> dict:
    """The frozen extract: Item's class-7 rows and those items' names, sorted by id."""
    with open(item_csv, newline="", encoding="utf-8") as f:
        reader = csv.reader(f)
        item_header = next(reader)
        cls = item_header.index("ClassID")
        items = sorted((r for r in reader if r[cls] == TRADE_GOODS), key=lambda r: int(r[0]))
    ids = {r[0] for r in items}
    with open(sparse_csv, newline="", encoding="utf-8") as f:
        reader = csv.DictReader(f)
        names = sorted(([r["ID"], r["Display_lang"]] for r in reader if r["ID"] in ids), key=lambda r: int(r[0]))
    return {
        "Item.csv.gz": gz(csv_text(item_header, items)),
        "ItemSparse.csv.gz": gz(csv_text(["ID", "Display_lang"], names)),
    }


def read_raw(bundle: Path) -> tuple[list, dict]:
    """`(items, names)` from a bundle's raw/: items as dicts, names by id."""
    raw = bundle / "raw"
    with gzip.open(raw / "Item.csv.gz", "rt", encoding="utf-8", newline="") as f:
        items = list(csv.DictReader(f))
    with gzip.open(raw / "ItemSparse.csv.gz", "rt", encoding="utf-8", newline="") as f:
        names = {r["ID"]: r["Display_lang"] for r in csv.DictReader(f)}
    return items, names


def extract_digest(bundle: Path) -> str:
    raw = bundle / "raw"
    h = hashlib.sha256()
    for name in sorted(p.name for p in raw.iterdir()):
        h.update(name.encode("utf-8"))
        h.update((raw / name).read_bytes())
    return h.hexdigest()


def load_rulings(path: Path = RULINGS) -> dict:
    doc = json.loads(path.read_text(encoding="utf-8"))
    for cat in list(doc["subclass"].values()) + [r["category"] for r in doc["names"]] + \
            [v["category"] for v in doc["items"].values()]:
        if cat not in CATEGORIES:
            raise SystemExit("matcats_rulings.json names %r, not one of the fourteen categories" % cat)
    doc["_skip"] = [re.compile(p) for p in doc["skip"]]
    doc["_names"] = [(str(r["subclass"]), re.compile(r["match"]), r["category"]) for r in doc["names"]]
    return doc


def categorize(item_id: str, subclass: str, name: str, rulings: dict) -> str:
    """One trade good's category: items, skip, names, subclass, in that order; Other otherwise."""
    if item_id in rulings["items"]:
        return rulings["items"][item_id]["category"]
    if any(p.search(name) for p in rulings["_skip"]):
        return "Other"
    for sub, pattern, cat in rulings["_names"]:
        if sub == subclass and pattern.search(name):
            return cat
    return rulings["subclass"].get(subclass, "Other")


def seed_rows(items: list, names: dict, rulings: dict) -> list:
    """`[(id, category, name)]`, by id, for every named trade good not ruled Other."""
    out = []
    for r in items:
        name = (names.get(r["ID"]) or "").strip()
        if not name:
            continue
        cat = categorize(r["ID"], r["SubclassID"], name, rulings)
        if cat != "Other":
            out.append((int(r["ID"]), cat, name))
    out.sort()
    return out


def lua_string(s: str) -> str:
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def render(manifest: dict, bundle_rel: str, rows: list, rulings: dict) -> str:
    lines = [
        "local _, NS = ...",
        "-- defaults/MatCategories_Forever.lua -- GENERATED by tools/seeds/matcats.py; never edit it by hand.",
        "-- Ka0s TradeCraft's mat categories: WoW Forever's trade goods (item class 7) by category, from the",
        "-- client's own DB2 data (wago.tools product wowf) and tools/seeds/matcats_rulings.json. NS.Classify",
        "-- (modules/Classify.lua) reads MAT_CATEGORIES first, then MAT_SUBCLASS on the item's class-7",
        "-- subclass, then Other. The procedure is docs/validate-seeds.md, flavor forever-matcats.",
        "--",
        "-- Build: %s" % manifest["build"],
        "-- Date: %s" % manifest["date"],
        "-- Inputs: sha256 %s" % manifest["extractSha256"],
        "-- Bundle: %s" % bundle_rel,
        "",
        "-- A class-7 subclass's category when an item has no row below (a subclass not listed is Other).",
        "NS.MAT_SUBCLASS = {",
    ]
    for sub in sorted(rulings["subclass"], key=int):
        lines.append("    [%d] = %s," % (int(sub), lua_string(rulings["subclass"][sub])))
    lines += ["}", "", "-- One trade good each, by item id; the name is the build's, for review.", "NS.MAT_CATEGORIES = {"]
    for item_id, cat, name in rows:
        lines.append("    [%d] = %s, -- %s" % (item_id, lua_string(cat), name))
    lines.append("}")
    return "\n".join(lines) + "\n"


def counts(rows: list) -> dict:
    out = {}
    for _, cat, _ in rows:
        out[cat] = out.get(cat, 0) + 1
    return out


def generate(bundle: Path, rulings: dict | None = None) -> str:
    """The file's text for `bundle` (its MANIFEST.json and raw/)."""
    rulings = rulings or load_rulings()
    manifest = json.loads((bundle / "MANIFEST.json").read_text(encoding="utf-8"))
    items, names = read_raw(bundle)
    rel = bundle.resolve().relative_to(REPO).as_posix()
    return render(manifest, rel, seed_rows(items, names, rulings), rulings)


def write_sources(bundle: Path, manifest: dict) -> None:
    rows = ["| `%s` | %s | %d | %d | `%s` | <%s> |" % (
        t, TABLES[t], m["rows"], m["extract"], m["sha256"], CSV_URL.format(table=t, build=manifest["build"]))
        for t, m in sorted(manifest["tables"].items())]
    cats = ", ".join("%s %d" % (c, manifest["categories"].get(c, 0)) for c in CATEGORIES if c != "Other")
    text = "\n".join([
        "# Sources -- Ka0s TradeCraft mat categories, %s (WoW Forever)" % manifest["date"],
        "",
        "Generated by `tools/seeds/matcats.py derive`. Frozen: this directory is never edited after the run, apart",
        "from the hand-written `ANALYSIS.md`.",
        "",
        "| Field | Value |",
        "| --- | --- |",
        "| Seed | the mat categories (`defaults/MatCategories_Forever.lua`, generated) |",
        "| Product | `%s` (WoW Forever) |" % PRODUCT,
        "| Build | `%s` |" % manifest["build"],
        "| Date | %s (the run's argument) |" % manifest["date"],
        "| Extract sha256 | `%s` (the `Inputs:` line of the generated file's header) |" % manifest["extractSha256"],
        "| Trade goods | %d (item class 7), %d named |" % (manifest["tradeGoods"], manifest["named"]),
        "| Written | %d (%s); the rest are Other, the fallback |" % (sum(manifest["categories"].values()), cats),
        "",
        "## Tables",
        "",
        "| Table | Why | Rows | Extract | sha256 | URL |",
        "| --- | --- | --- | --- | --- | --- |",
    ] + rows + [
        "",
        "`matcats.py derive --replay --bundle %s --date %s` re-derives this manifest from `raw/` offline;"
        % (bundle.resolve().relative_to(REPO).as_posix(), manifest["date"]),
        "`matcats.py apply --bundle <the same>` regenerates `defaults/MatCategories_Forever.lua` from it.",
        "",
    ])
    write_repo_text(bundle / "SOURCES.md", text)


def cmd_derive(args) -> int:
    if not DATE_RE.match(args.date):
        raise SystemExit("--date must be YYYY-MM-DD")
    bundle = Path(args.bundle).resolve()
    raw = bundle / "raw"
    tables = {}
    if args.replay:
        old = json.loads((bundle / "MANIFEST.json").read_text(encoding="utf-8"))
        build, tables = old["build"], old["tables"]
    else:
        build = args.build or live_build()
        paths = {}
        for t in TABLES:
            path, prov = fetch_table(t, build)
            data = path.read_bytes()
            paths[t] = path
            tables[t] = {"rows": count_rows(path), "sha256": sha256_bytes(data), "served": prov}
        raw.mkdir(parents=True, exist_ok=True)
        for name, data in extract(paths["Item"], paths["ItemSparse"]).items():
            (raw / name).write_bytes(data)
    items, names = read_raw(bundle)
    tables["Item"]["extract"] = len(items)
    tables["ItemSparse"]["extract"] = len(names)
    rows = seed_rows(items, names, load_rulings())
    manifest = {
        "build": build, "date": args.date, "product": PRODUCT, "extractSha256": extract_digest(bundle),
        "tables": tables, "tradeGoods": len(items), "named": sum(1 for r in items if (names.get(r["ID"]) or "").strip()),
        "categories": counts(rows),
    }
    write_json(bundle / "MANIFEST.json", manifest)
    write_sources(bundle, manifest)
    log("derived %s: %d trade goods, %d written" % (build, len(items), len(rows)))
    return 0


def cmd_apply(args) -> int:
    text = generate(Path(args.bundle).resolve())
    write_repo_text(TARGET, text)
    log("wrote %s" % TARGET.relative_to(REPO).as_posix())
    return 0


def header_field(text: str, field: str) -> str | None:
    m = re.search(r"^-- %s: (.+?)\r?$" % re.escape(field), text, re.M)
    return m.group(1).strip() if m else None


def check() -> list:
    """Problems with the shipped file against the generator's output for its own bundle; [] if none."""
    if not TARGET.exists():
        return ["%s is missing" % TARGET]
    shipped = TARGET.read_bytes().decode("utf-8")
    bundle = header_field(shipped, "Bundle")
    if not bundle:
        return ["the shipped file names no Bundle"]
    want = generate(REPO / bundle).replace("\n", NEWLINE)
    if shipped != want:
        return ["%s differs from the generator's output for %s (a hand edit, or rulings not applied)"
                % (TARGET.relative_to(REPO).as_posix(), bundle)]
    return []


def cmd_check(_args) -> int:
    problems = check()
    for p in problems:
        log("FAIL " + p)
    if not problems:
        log("OK %s matches its bundle" % TARGET.relative_to(REPO).as_posix())
    return 1 if problems else 0


def cmd_status(_args) -> int:
    shipped = TARGET.read_text(encoding="utf-8") if TARGET.exists() else ""
    have, live = header_field(shipped, "Build"), live_build()
    print("%s %s (generated from %s)" % ("CURRENT" if have == live else "NEW", live, have))
    return 0


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sub = ap.add_subparsers(dest="cmd", required=True)
    sub.add_parser("status").set_defaults(fn=cmd_status)
    d = sub.add_parser("derive")
    d.add_argument("--bundle", required=True)
    d.add_argument("--date", required=True)
    d.add_argument("--build")
    d.add_argument("--replay", action="store_true")
    d.set_defaults(fn=cmd_derive)
    a = sub.add_parser("apply")
    a.add_argument("--bundle", required=True)
    a.set_defaults(fn=cmd_apply)
    sub.add_parser("check").set_defaults(fn=cmd_check)
    args = ap.parse_args(argv)
    return args.fn(args)


if __name__ == "__main__":
    sys.exit(main())
