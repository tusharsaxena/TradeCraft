#!/usr/bin/env python3
"""tools/seeds/test_matcats.py -- the mat-category seed's gate (Ka0s TradeCraft, the plan's M2).

Runs offline: the drift gate regenerates defaults/MatCategories_Forever.lua from the bundle its own
header names and fails on any difference, so a hand edit or an unapplied ruling is caught; the rule
cases pin the precedence (items, skip, names, subclass) on invented rows.

    python3 tools/seeds/test_matcats.py        (or: python3 -m pytest -q tools/seeds)
"""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import matcats  # noqa: E402


class Rules(unittest.TestCase):
    def setUp(self):
        self.r = matcats.load_rulings()

    def cat(self, sub, name, item_id="990001"):
        return matcats.categorize(item_id, str(sub), name, self.r)

    def test_small_egg_is_egg(self):
        self.assertEqual(self.cat(8, "Small Egg"), "Egg")

    def test_raw_fish_is_fish(self):
        self.assertEqual(self.cat(8, "Raw Brilliant Smallfish"), "Fish")
        self.assertEqual(self.cat(11, "Stonescale Eel"), "Fish")

    def test_spices(self):
        self.assertEqual(self.cat(11, "Mild Spices"), "Spice")

    def test_meat_stays_meat(self):
        self.assertEqual(self.cat(8, "Chunk of Boar Meat"), "Meat")

    def test_metal_and_stone_split(self):
        self.assertEqual(self.cat(7, "Copper Ore"), "Ore")
        self.assertEqual(self.cat(7, "Copper Bar"), "Bar")
        self.assertEqual(self.cat(7, "Rough Stone"), "Stone")

    def test_skip_beats_every_rule(self):
        self.assertEqual(self.cat(7, "Deprecated Copper Ingot"), "Other")

    def test_item_ruling_beats_names(self):
        self.r["items"]["990002"] = {"category": "Parts", "why": "test"}
        self.assertEqual(self.cat(8, "Raw Fixture Fish", "990002"), "Parts")

    def test_unlisted_subclass_is_other(self):
        self.assertEqual(self.cat(11, "Large Fang"), "Other")
        self.assertEqual(self.cat(99, "Anything"), "Other")

    def test_every_ruled_category_is_a_bar_category(self):
        cats = set(self.r["subclass"].values()) | {n["category"] for n in self.r["names"]}
        self.assertTrue(cats <= set(matcats.CATEGORIES), cats - set(matcats.CATEGORIES))

    def test_gzip_is_deterministic(self):
        self.assertEqual(matcats.gz(b"same rows\n"), matcats.gz(b"same rows\n"))


class Drift(unittest.TestCase):
    def test_shipped_file_matches_its_bundle(self):
        self.assertEqual(matcats.check(), [])


if __name__ == "__main__":
    unittest.main()
