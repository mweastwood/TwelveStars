#!/usr/bin/env python3
"""Unit tests for PD Magisterium books and factual web reverse-citation index."""

import gzip
import json
import os
import sys
import unittest

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
APP_DIR = os.path.abspath(os.path.join(SCRIPT_DIR, "..", ".."))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

import build_web_reverse_citations as web_idx  # noqa: E402


EXPECTED_PD_FILES = [
    "council_nicaea_1.json",
    "council_constantinople_1.json",
    "council_ephesus.json",
    "council_chalcedon.json",
    "council_constantinople_2.json",
    "council_constantinople_3.json",
    "council_nicaea_2.json",
    "council_of_trent_canons.json",
    "vatican_i_constitutions.json",
    "encyclical_aeterni_patris.json",
    "encyclical_rerum_novarum.json",
    "encyclical_providentissimus_deus.json",
    "encyclical_satis_cognitum.json",
    "encyclical_pascendi.json",
    "encyclical_quas_primas.json",
    "encyclical_casti_connubii.json",
]


class TestLibraryBuilders(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        meta_path = os.path.join(APP_DIR, "lib", "logic", "bible_metadata.dart")
        usfm_dir = os.path.join(APP_DIR, "assets", "bible", "cpdv", "usfm")
        cls.books_by_num, cls.alias_to_num = web_idx.load_bible_metadata(meta_path)
        cls.chapter_max_verses = web_idx.load_chapter_max_verses(usfm_dir)

    def test_canonical_book_numbers_match_bible_metadata(self) -> None:
        self.assertEqual(self.alias_to_num["gen"], 1)
        self.assertEqual(self.alias_to_num["ps"], 21)
        self.assertEqual(self.alias_to_num["1 macc"], 45)
        self.assertEqual(self.alias_to_num["mt"], 49)
        self.assertEqual(self.alias_to_num["mk"], 50)
        self.assertEqual(self.alias_to_num["lk"], 51)
        self.assertEqual(self.alias_to_num["jn"], 52)
        self.assertEqual(self.alias_to_num["1 cor"], 55)
        self.assertEqual(self.alias_to_num["rev"], 76)

    def test_extract_scripture_citations_chained_and_filters(self) -> None:
        refs = web_idx.extract_scripture_citations(
            "Cf. Lk 24:26-27, 44-45; Mt 16:18-19; 18:18; Is 52:13-53:12.",
            self.books_by_num,
            self.alias_to_num,
            self.chapter_max_verses,
        )
        coords = [(r[0], r[1], r[2], r[3]) for r in refs]
        self.assertIn((51, 24, 26, 27), coords)
        self.assertIn((51, 24, 44, 45), coords)
        self.assertIn((49, 16, 18, 19), coords)
        self.assertIn((49, 18, 18, None), coords)
        # Cross-chapter Isaiah 52:13-53:12 splits into Isaiah 52:13-15 and 53:1-12
        isa_num = self.alias_to_num["is"]
        self.assertIn((isa_num, 52, 13, 15), coords)
        self.assertIn((isa_num, 53, 1, 12), coords)
        self.assertNotIn((isa_num, 52, 13, 53), coords)

        # Must reject Patrologia / Denzinger / Patristic commentary work titles
        noisy = web_idx.extract_scripture_citations(
            "S. Hilarius Pict., In Mt 23, 6: PL 9, 1047. DS 1500. LG 8.",
            self.books_by_num,
            self.alias_to_num,
            self.chapter_max_verses,
        )
        self.assertEqual(noisy, [])

        # Must reject impossible chapter verse typos like Dt 6:45, Rom 6:34, 1 Tim 2:45
        typos = web_idx.extract_scripture_citations(
            "Cf. Dt 6:45; Rom 6:34; 1 Tim 2:45.",
            self.books_by_num,
            self.alias_to_num,
            self.chapter_max_verses,
        )
        self.assertEqual(typos, [])

    def test_all_16_pd_magisterium_json_files_valid(self) -> None:
        json_dir = os.path.join(APP_DIR, "assets", "catechism", "json")
        for fname in EXPECTED_PD_FILES:
            fpath = os.path.join(json_dir, fname)
            self.assertTrue(os.path.isfile(fpath), f"Missing PD asset: {fname}")
            with open(fpath, "r", encoding="utf-8") as f:
                data = json.load(f)
            self.assertTrue(data.get("bookId"), f"Empty bookId in {fname}")
            self.assertTrue(data.get("title"), f"Empty title in {fname}")
            self.assertTrue(data.get("sections"), f"No sections in {fname}")
            self.assertEqual(
                len(data.get("toc", [])),
                len(data["sections"]),
                f"TOC/section count mismatch in {fname}",
            )
            for sec in data["sections"]:
                sec_title = sec.get("title", "")
                self.assertNotIn("Xiii", sec_title, f"Corrupted Roman numeral in {fname}")
                self.assertNotIn("Xi", sec_title.split(), f"Corrupted Roman numeral in {fname}")
                self.assertTrue(sec.get("content"), f"Empty section {sec.get('id')} in {fname}")
                for item in sec["content"]:
                    txt = item.get("text", "")
                    low = txt.strip().lower()
                    self.assertNotIn("<p>", low, f"Raw HTML leaked in {fname}")
                    self.assertNotIn("dicastery for communication", low, f"Copyright footer leaked in {fname}")
                    self.assertNotIn("libreria editrice vaticana", low, f"Copyright footer leaked in {fname}")
                    self.assertNotIn("copyright ©", low, f"Copyright footer leaked in {fname}")
                    self.assertNotEqual(low, "the council of trent", f"Hanover nav link leaked in {fname}")
                    self.assertNotEqual(low, "references:", f"Endnotes block leaked in {fname}")
                    self.assertFalse(low.startswith("_____"), f"Endnote separator leaked in {fname}")

    def test_web_reverse_citations_asset_zero_prose_and_accurate(self) -> None:
        gz_path = os.path.join(
            APP_DIR, "assets", "catechism", "web_reverse_citations.json.gz"
        )
        self.assertTrue(os.path.isfile(gz_path), "Missing web_reverse_citations.json.gz")
        with gzip.open(gz_path, "rb") as gz:
            payload = json.loads(gz.read().decode("utf-8"))

        self.assertEqual(payload.get("schemaVersion"), 1)
        self.assertNotIn("snippets", payload)
        sources = payload["sources"]
        urls = payload["urls"]
        headings = payload["headings"]
        citations = payload["citations"]

        self.assertGreaterEqual(len(sources), 30)
        self.assertGreater(len(citations), 5000)

        # Strict zero-prose, official-URL, verse-bound, and zero-duplicate checks
        for u in urls:
            self.assertTrue(
                u.startswith("https://www.vatican.va/"),
                f"Unexpected non-Vatican URL: {u}",
            )
        for h in headings:
            self.assertLessEqual(len(h), 120, f"Heading too long (prose leak?): {h}")
        seen_verse_keys = set()
        for row in citations:
            self.assertEqual(len(row), 11, "Row must contain strictly 11 factual fields")
            sidx, _, _, _, scroll, bn, ch, v1, v2, _, _ = row
            if v1 is not None:
                upper = self.chapter_max_verses.get((bn, ch), 176)
                self.assertLessEqual(v1, upper, f"Out-of-bounds verse {bn} {ch}:{v1}")
                if v2 is not None:
                    self.assertLessEqual(v2, upper, f"Out-of-bounds endVerse {bn} {ch}:{v1}-{v2}")
                for v in range(v1, (v2 or v1) + 1):
                    vk = (sidx, scroll, bn, ch, v)
                    self.assertNotIn(vk, seen_verse_keys, f"Duplicate verse citation: {vk}")
                    seen_verse_keys.add(vk)

        # Canonical verse lookups
        def find_hits(book_num: int, ch: int, v: int):
            out = []
            for row in citations:
                sidx, uidx, hidx, plabel, scroll, bn, c, v1, v2, vsys, dlabel = row
                if bn == book_num and c == ch and v1 is not None and v1 <= v <= (v2 or v1):
                    out.append((sources[sidx]["sourceId"], plabel, urls[uidx]))
            return out

        mt1618 = find_hits(49, 16, 18)
        self.assertTrue(
            any(s == "ccc_usccb" and p == "§ 552" for s, p, _ in mt1618),
            f"Expected CCC § 552 for Matt 16:18, got {mt1618[:5]}",
        )
        jn651 = find_hits(52, 6, 51)
        self.assertTrue(any(s == "ccc_usccb" for s, _, _ in jn651))
        self.assertTrue(any(s == "enc_ecclesia_de_eucharistia" for s, _, _ in jn651))

        lk128 = find_hits(51, 1, 28)
        self.assertTrue(any(s == "ccc_usccb" for s, _, _ in lk128))
        self.assertTrue(any(s == "v2_lumen_gentium" for s, _, _ in lk128))


if __name__ == "__main__":
    unittest.main()
