#!/usr/bin/env python3
"""Unit tests for PD Magisterium books and factual web reverse-citation index."""

import gzip
import json
import os
import re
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

        # Must parse Roman-numeral book prefixes, Roman-numeral chapters, and period-space syntax
        classic_refs = web_idx.extract_scripture_citations(
            "II Tim. II, 11; Col., I, 24; Rom., V, 12-19; Mt 7. 14; see Heb 12. 11; Ti 2. 12.",
            self.books_by_num,
            self.alias_to_num,
            self.chapter_max_verses,
        )
        classic_coords = [(r[0], r[1], r[2], r[3]) for r in classic_refs]
        self.assertIn((self.alias_to_num["2 tim"], 2, 11, None), classic_coords)
        self.assertIn((self.alias_to_num["col"], 1, 24, None), classic_coords)
        self.assertIn((self.alias_to_num["rom"], 5, 12, 19), classic_coords)
        self.assertIn((self.alias_to_num["mt"], 7, 14, None), classic_coords)
        self.assertIn((self.alias_to_num["heb"], 12, 11, None), classic_coords)
        self.assertIn((self.alias_to_num["tit"], 2, 12, None), classic_coords)

        # Cross-language parity with in-app BibleCitationParser
        parity_refs = web_idx.extract_scripture_citations(
            "Apoc. xii. 1; St. Matt. 16:18; Ps. 22 [23]:1; Joel 4:1; "
            "3 Kings 18:21; III Kings 18:21; Isaias 53:5; Hebr. 4:15; "
            "Ephes. 5:25; I Jn 4:8; l Jn 4:16.",
            self.books_by_num,
            self.alias_to_num,
            self.chapter_max_verses,
        )
        parity_coords = [(r[0], r[1], r[2], r[3]) for r in parity_refs]
        self.assertIn((self.alias_to_num["rev"], 12, 1, None), parity_coords)
        self.assertIn((self.alias_to_num["mt"], 16, 18, None), parity_coords)
        self.assertIn((self.alias_to_num["ps"], 22, 1, None), parity_coords)
        self.assertIn((self.alias_to_num["joel"], 4, 1, None), parity_coords)
        self.assertIn((self.alias_to_num["1 kings"], 18, 21, None), parity_coords)
        self.assertIn((self.alias_to_num["isa"], 53, 5, None), parity_coords)
        self.assertIn((self.alias_to_num["heb"], 4, 15, None), parity_coords)
        self.assertIn((self.alias_to_num["eph"], 5, 25, None), parity_coords)
        self.assertIn((self.alias_to_num["1 jn"], 4, 8, None), parity_coords)
        self.assertIn((self.alias_to_num["1 jn"], 4, 16, None), parity_coords)
        self.assertNotIn((self.alias_to_num["jn"], 4, 8, None), parity_coords)
        self.assertNotIn((self.alias_to_num["jn"], 4, 16, None), parity_coords)

        # Comma-separated numbered books & comma-chained ch:v must NOT fabricate phantom verses
        comma_refs = web_idx.extract_scripture_citations(
            "Col 1:15, 1 John 4:8; Rom 8:29, 2 Cor 3:18; Mt 16:18, 1 Pet 2:5; "
            "Jn 1:14, 3:16; Acts 4:27, 10:38.",
            self.books_by_num,
            self.alias_to_num,
            self.chapter_max_verses,
        )
        comma_coords = [(r[0], r[1], r[2], r[3]) for r in comma_refs]
        self.assertEqual(
            comma_coords,
            [
                (self.alias_to_num["col"], 1, 15, None),
                (self.alias_to_num["1 jn"], 4, 8, None),
                (self.alias_to_num["rom"], 8, 29, None),
                (self.alias_to_num["2 cor"], 3, 18, None),
                (self.alias_to_num["mt"], 16, 18, None),
                (self.alias_to_num["1 pet"], 2, 5, None),
                (self.alias_to_num["jn"], 1, 14, None),
                (self.alias_to_num["jn"], 3, 16, None),
                (self.alias_to_num["acts"], 4, 27, None),
                (self.alias_to_num["acts"], 10, 38, None),
            ],
        )

        # Non-book prefixes (`GS 22,`, `LG 8,`, `Sess. VI,`, `Art. 1,`) must NOT swallow `1`/`2`
        prefixed_refs = web_idx.extract_scripture_citations(
            "GS 22, 1 John 4:8; LG 8, 1 Cor 13:4; Sess. VI, 1 John 4:16; "
            "Art. 1, 1 Tim 2:4; No. 5, 2 Tim 3:16.",
            self.books_by_num,
            self.alias_to_num,
            self.chapter_max_verses,
        )
        prefixed_coords = [(r[0], r[1], r[2], r[3]) for r in prefixed_refs]
        self.assertEqual(
            prefixed_coords,
            [
                (self.alias_to_num["1 jn"], 4, 8, None),
                (self.alias_to_num["1 cor"], 13, 4, None),
                (self.alias_to_num["1 jn"], 4, 16, None),
                (self.alias_to_num["1 tim"], 2, 4, None),
                (self.alias_to_num["2 tim"], 3, 16, None),
            ],
        )

        # Smart title-casing preserves Roman numerals and possessive apostrophes
        self.assertEqual(
            web_idx._smart_title("CHAPTER III — MAN'S RESPONSE TO PART II"),
            "Chapter III — Man's Response To Part II",
        )

        # Must reject Patrologia / Migne / Denzinger / Patristic commentary work titles
        noisy = web_idx.extract_scripture_citations(
            "S. Hilarius Pict., In Mt 23, 6: PL 9, 1047. Serm., LXIII, 6: Migne, P.L., LIV, 357. DS 1500. LG 8.",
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

        self.assertEqual(len(sources), 33)
        self.assertGreater(len(citations), 6000)

        # Every one of the 33 web sources (CCC, 16 Vatican II, 15 Modern Encyclicals, Code of Canon Law) has >= 1 citation
        counts_by_src = {s["sourceId"]: 0 for s in sources}
        for row in citations:
            counts_by_src[sources[row[0]]["sourceId"]] += 1
        for sid, count in counts_by_src.items():
            self.assertGreater(count, 0, f"Expected >= 1 citation for web source {sid}")

        # Strict zero-prose, official-URL, verse-bound, heading-case, and zero-duplicate checks
        for u in urls:
            self.assertTrue(
                u.startswith("https://www.vatican.va/"),
                f"Unexpected non-Vatican URL: {u}",
            )
        for h in headings:
            self.assertLessEqual(len(h), 120, f"Heading too long (prose leak?): {h}")
            self.assertNotIn("Chapter Ii", h, f"Mangled Roman numeral in heading: {h}")
            self.assertNotIn("Part Ii", h, f"Mangled Roman numeral in heading: {h}")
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

        # Regression: CCC § 214 & § 221 cite 1 John 4:8/16 ("God is love"), NOT Gospel of John
        first_jn48 = find_hits(self.alias_to_num["1 jn"], 4, 8)
        self.assertTrue(any(s == "ccc_usccb" and p == "§ 214" for s, p, _ in first_jn48))
        self.assertTrue(any(s == "ccc_usccb" and p == "§ 221" for s, p, _ in first_jn48))
        gospel_jn48 = find_hits(self.alias_to_num["jn"], 4, 8)
        self.assertFalse(any(s == "ccc_usccb" and p in ("§ 214", "§ 221") for s, p, _ in gospel_jn48))

        # Regression: Gaudium et Spes per-chapter endnotes align cleanly (Gen 1:26 -> § 12)
        self.assertGreater(counts_by_src["v2_gaudium_et_spes"], 100)
        gen126 = find_hits(1, 1, 26)
        self.assertTrue(any(s == "v2_gaudium_et_spes" and p == "§ 12" for s, p, _ in gen126))

        # Regression: comma-chained ch:v (`Acts 4:27, 10:38` in PO § 2, `Mt 18:18, 28:16-20` in LG § 22)
        acts1038 = find_hits(self.alias_to_num["acts"], 10, 38)
        self.assertTrue(any(s == "v2_presbyterorum_ordinis" and p == "§ 2" for s, p, _ in acts1038))
        mt2819 = find_hits(49, 28, 19)
        self.assertTrue(any(s == "v2_lumen_gentium" and p == "§ 22" for s, p, _ in mt2819))

        # Verify newly added classic-format encyclicals & Code of Canon Law lookups
        mt517 = find_hits(49, 5, 17)
        self.assertTrue(any(s == "code_of_canon_law" for s, _, _ in mt517))
        mt714 = find_hits(49, 7, 14)
        self.assertTrue(any(s == "enc_humanae_vitae" for s, _, _ in mt714))
        rom512 = find_hits(self.alias_to_num["rom"], 5, 12)
        self.assertTrue(any(s == "enc_humani_generis" for s, _, _ in rom512))
        cor311 = find_hits(self.alias_to_num["1 cor"], 3, 11)
        self.assertTrue(any(s == "enc_divino_afflante" for s, _, _ in cor311))
        tim211 = find_hits(self.alias_to_num["2 tim"], 2, 11)
        self.assertTrue(any(s == "enc_mystici_corporis" for s, _, _ in tim211))

    def test_all_5_summa_theologiae_gzipped_volumes_valid(self) -> None:
        import build_summa_theologiae as summa_bld

        json_dir = os.path.join(APP_DIR, "assets", "catechism", "json")
        expected_files = [spec["filename"] for spec in summa_bld.PART_SPECS]
        total_sections = 0
        total_articles = 0

        for fname in expected_files:
            fpath = os.path.join(json_dir, fname)
            self.assertTrue(os.path.isfile(fpath), f"Missing Summa asset: {fname}")
            with gzip.open(fpath, "rt", encoding="utf-8") as gz:
                data = json.load(gz)

            self.assertEqual(data.get("author"), "St. Thomas Aquinas")
            self.assertEqual(data.get("verseSystem"), "vulgate")
            self.assertEqual(
                len(data.get("toc", [])),
                len(data.get("sections", [])),
                f"TOC/section count mismatch in {fname}",
            )
            total_sections += len(data["sections"])
            for sec in data["sections"]:
                self.assertTrue(sec.get("content"), f"Empty section {sec.get('id')} in {fname}")
                self.assertNotIn("[*", sec["title"], f"Inline footnote in title: {sec['title']}")
                self.assertNotIn("*", sec["title"], f"Stray asterisk in title: {sec['title']}")
                # Ensure no raw ALL-CAPS shouting question titles
                letters = [c for c in sec["title"] if c.isalpha()]
                if letters:
                    self.assertLess(
                        sum(1 for c in letters if c.isupper()) / len(letters),
                        0.72,
                        f"ALL-CAPS title in {fname}: {sec['title']}",
                    )
                art_nums = []
                for item in sec["content"]:
                    if item.get("type") != "qa":
                        self.assertNotIn(
                            "questionNumber",
                            item,
                            f"Non-QA item must not set questionNumber in {fname} {sec.get('id')}",
                        )
                    txt = item.get("text", "")
                    self.assertNotIn("Q[", txt, f"Raw CCEL Q[] token leaked in {fname}")
                    self.assertNotIn("A[", txt, f"Raw CCEL A[] token leaked in {fname}")
                    self.assertNotIn("OBJ[", txt.upper(), f"Raw CCEL OBJ[] token leaked in {fname}")
                    self.assertNotIn("---", txt, f"Raw triple-dash leaked in {fname}")
                    self.assertIsNone(
                        re.search(r"\b(FP|FS|SS|TP|XP)\b", txt),
                        f"Bare CCEL part code leaked in {fname} {sec.get('id')}: {txt[:120]}",
                    )
                    if item.get("type") == "heading":
                        self.assertIn("articleNumber", item)
                        art_nums.append(item["articleNumber"])
                        total_articles += 1
                if art_nums:
                    self.assertEqual(
                        art_nums,
                        list(range(1, len(art_nums) + 1)),
                        f"Non-sequential article numbers in {fname} {sec.get('id')}: {art_nums}",
                    )

        self.assertEqual(total_sections, 615)
        self.assertEqual(total_articles, 3123)

        # Spot-check Prima Pars Q. 2, Art. 3 (The Five Ways)
        with gzip.open(os.path.join(json_dir, "summa_theologiae_i.json.gz"), "rt", encoding="utf-8") as gz:
            prima = json.load(gz)
        q2 = next(s for s in prima["sections"] if s["id"] == "q_2")
        art3 = next(
            it for it in q2["content"]
            if it.get("type") == "heading" and it.get("articleNumber") == 3
        )
        self.assertIn("Whether God exists", art3["text"])
        full_q2 = " ".join(it.get("text", "") for it in q2["content"])
        self.assertIn("five ways", full_q2.lower())
        self.assertIn("Ex. 3:14", full_q2)

        # Spot-check the 3 II-II articles where CCEL omitted <div4> tags
        with gzip.open(os.path.join(json_dir, "summa_theologiae_ii_ii.json.gz"), "rt", encoding="utf-8") as gz:
            sec_sec = json.load(gz)
        by_id = {s["id"]: s for s in sec_sec["sections"]}
        for q_id, expected_art, phrase in [
            ("q_64", 8, "Whether one is guilty of murder through killing someone by chance"),
            ("q_66", 6, "Whether theft is a mortal sin"),
            ("q_123", 11, "Whether fortitude is a cardinal virtue"),
        ]:
            heading = next(
                it for it in by_id[q_id]["content"]
                if it.get("type") == "heading" and it.get("articleNumber") == expected_art
            )
            self.assertIn(phrase.lower(), heading["text"].lower())

        # Verify smart_title_case and clean_ccel_text helpers
        self.assertEqual(
            summa_bld.clean_ccel_text("See FP, Q[1], A[9] and QQ[2-26] --- cf. FS, Q[94], A[2]."),
            "See I, Q. 1, Art. 9 and QQ. 2–26—cf. I–II, Q. 94, Art. 2.",
        )
        self.assertEqual(
            summa_bld.clean_ccel_text("See XP/Q[12]/A[3]/OBJ[1] and in the TP."),
            "See Suppl., Q. 12, Art. 3, Obj. 1 and in the III.",
        )
        self.assertEqual(
            summa_bld.clean_ccel_text("Reply OBJ 2 and 3: These reasons refer to grace."),
            "Reply to Objections 2 and 3: These reasons refer to grace.",
        )

    def test_all_15_pd_classics_assets_valid(self) -> None:
        import build_pd_classics as classics_bld

        json_dir = os.path.join(APP_DIR, "assets", "catechism", "json")
        expected_specs = [
            ("therese_story_of_a_soul_autobiography.json", "St. Thérèse of Lisieux", 13),
            ("therese_story_of_a_soul_writings.json", "St. Thérèse of Lisieux", 9),
            ("catherine_dialogue_providence.json", "St. Catherine of Siena", 8),
            ("catherine_dialogue_discretion.json", "St. Catherine of Siena", 42),
            ("catherine_dialogue_prayer.json", "St. Catherine of Siena", 32),
            ("catherine_dialogue_obedience.json", "St. Catherine of Siena", 12),
            ("ignatius_spiritual_exercises.json", "St. Ignatius of Loyola", 31),
            ("summa_contra_gentiles_1.json.gz", "St. Thomas Aquinas", 97),
            ("summa_contra_gentiles_2.json.gz", "St. Thomas Aquinas", 76),
            ("summa_contra_gentiles_3.json.gz", "St. Thomas Aquinas", 134),
            ("summa_contra_gentiles_4.json.gz", "St. Thomas Aquinas", 72),
            ("scupoli_spiritual_combat.json", "Dom Lorenzo Scupoli", 66),
            ("scupoli_interior_peace.json", "Dom Lorenzo Scupoli", 15),
            ("chesterton_orthodoxy.json", "G. K. Chesterton", 9),
            ("chesterton_everlasting_man.json", "G. K. Chesterton", 19),
        ]

        loaded = {}
        for fname, expected_author, expected_secs in expected_specs:
            fpath = os.path.join(json_dir, fname)
            self.assertTrue(os.path.isfile(fpath), f"Missing Milestone 3 asset: {fname}")
            if fname.endswith(".gz"):
                with gzip.open(fpath, "rt", encoding="utf-8") as gz:
                    data = json.load(gz)
            else:
                with open(fpath, "r", encoding="utf-8") as f:
                    data = json.load(f)
            loaded[fname] = data

            self.assertEqual(data.get("author"), expected_author, f"Wrong author in {fname}")
            self.assertEqual(len(data["sections"]), expected_secs, f"Section count mismatch in {fname}")
            self.assertEqual(len(data["toc"]), len(data["sections"]), f"TOC mismatch in {fname}")
            for sec in data["sections"]:
                self.assertTrue(sec.get("content"), f"Empty section {sec.get('id')} in {fname}")
                letters = [c for c in sec["title"] if c.isalpha()]
                if letters:
                    self.assertLess(
                        sum(1 for c in letters if c.isupper()) / len(letters),
                        0.72,
                        f"ALL-CAPS title in {fname}: {sec['title']}",
                    )
                prev_heading_key = None
                for item in sec["content"]:
                    txt = item.get("text", "")
                    low = txt.lower()
                    for bad in ("project gutenberg", "gutenberg.org", "wikisource", "muir and paterson", "<p>", "\u200b"):
                        self.assertNotIn(bad, low, f"Leaked {bad!r} in {fname} {sec['id']}")
                    self.assertIsNone(
                        re.search(r"\[\d+\]", txt),
                        f"Leaked footnote marker in {fname} {sec['id']}: {txt[:80]}",
                    )
                    if item.get("type") == "heading":
                        hkey = re.sub(r"[^a-z0-9]+", "", low)
                        self.assertNotEqual(
                            hkey,
                            prev_heading_key,
                            f"Consecutive duplicate heading in {fname} {sec['id']}: {txt}",
                        )
                        prev_heading_key = hkey
                    else:
                        prev_heading_key = None

        # Story of a Soul: Letter I/V/X restored, J.M.J.T. preserved, poem newlines kept, no dot leaders
        writ = loaded["therese_story_of_a_soul_writings.json"]
        celine_headings = [it["text"] for it in writ["sections"][1]["content"] if it["type"] == "heading"]
        for expected_h in ("Letter I", "J.M.J.T.", "Letter V", "Letter X"):
            self.assertIn(expected_h, celine_headings)
        poems = writ["sections"][-1]["content"]
        self.assertGreater(sum(1 for it in poems if "\n" in it["text"]), 20)
        self.assertFalse(any("...." in it["text"] for it in poems))
        self.assertFalse(any("1899" in it["text"] for s in writ["sections"] for it in s["content"]))

        # Spiritual Exercises: no bare "G", no leaked page refs, accurate sec_17/sec_18 titles
        ign = loaded["ignatius_spiritual_exercises.json"]
        self.assertEqual(ign["sections"][16]["title"], "Second Week — Fourth Day: Meditation on Two Standards")
        self.assertEqual(ign["sections"][17]["title"], "Second Week — Fourth Day: Three Classes of Men & Days 5–12")
        for s in ign["sections"]:
            for it in s["content"]:
                self.assertNotEqual(it["text"].strip(), "G")
                self.assertIsNone(re.search(r"\bpp?\.\s*\d+", it["text"]))

        # Summa Contra Gentiles: clean titles, contiguous IDs, no inline CHAPTER 101 / CHAP. / GOD shouting
        for b in range(1, 5):
            scg = loaded[f"summa_contra_gentiles_{b}.json.gz"]
            for idx, s in enumerate(scg["sections"], 1):
                self.assertEqual(s["id"], f"b{b}_ch_{idx}")
                self.assertIn(" — ", s["title"])
                self.assertNotIn("Chapte ", s["title"])
                self.assertNotIn("Chaptr ", s["title"])
                self.assertNotIn("Chapter Chapter", s["title"])
                self.assertIsNone(re.search(r"\bGOD\b", s["title"]))
                for it in s["content"]:
                    self.assertIsNone(re.match(r"^(?:CHAPTER\s+\d+|CHAP\.)", it["text"]))
                    self.assertIsNone(re.search(r"\bGOD\b", it["text"]))
        scg4_titles = [s["title"] for s in loaded["summa_contra_gentiles_4.json.gz"]["sections"]]
        self.assertIn("Chapter XCVI — Of the Last Judgement", scg4_titles)
        self.assertNotIn("Chapter CXVI — Of the Last Judgement", scg4_titles)

        # Dialogue of St. Catherine: capped TOC titles, no GOD shouting, fixed OCR typo
        for part in ("providence", "discretion", "prayer", "obedience"):
            cath = loaded[f"catherine_dialogue_{part}.json"]
            for s in cath["sections"]:
                self.assertLessEqual(len(s["title"]), 125)
                self.assertIsNone(re.search(r"\bGOD\b", s["title"]))
                self.assertNotIn("eternal lift", s["title"])
                for it in s["content"]:
                    self.assertIsNone(re.search(r"\bGOD\b", it["text"]))

        # Scupoli: modern verseSystem, fixed drop-caps, fixed Baruch iv. 25 OCR
        for fname in ("scupoli_spiritual_combat.json", "scupoli_interior_peace.json"):
            scup = loaded[fname]
            self.assertEqual(scup["verseSystem"], "modern")
            for s in scup["sections"]:
                self.assertIsNone(re.match(r"^[A-Z]{2,}\s+[A-Za-z]", s["content"][0]["text"]))
                for it in s["content"]:
                    self.assertNotIn("Baruch x. 25", it["text"])
                    self.assertNotIn("GoodPleasure", it["text"])
                    self.assertNotIn("preception", it["text"])

        # Spot-check iconic content and Part II / Appendix II ordering
        em_titles = [s["title"] for s in loaded["chesterton_everlasting_man.json"]["sections"]]
        self.assertIn("Part II, Chapter I — The God in the Cave", em_titles)
        self.assertIn("Appendix II — On Authority and Accuracy", em_titles)

        orth_text = " ".join(
            it["text"]
            for s in loaded["chesterton_orthodoxy.json"]["sections"]
            for it in s["content"]
        )
        self.assertIn("gigantic secret of the Christian", orth_text)

        scupoli_start = loaded["scupoli_spiritual_combat.json"]["sections"][0]["content"][0]["text"]
        self.assertTrue(scupoli_start.startswith("If you wish, beloved in Christ"))

        # Verify helper functions directly
        self.assertEqual(
            classics_bld.clean_prose("LO, these things [1] --- test", fix_drop_cap=True),
            "Lo, these things—test",
        )
        self.assertEqual(
            classics_bld.clean_prose("OUR Enemy is strong.", fix_drop_cap=True),
            "Our Enemy is strong.",
        )
        self.assertEqual(classics_bld.smart_title_case("J.M.J.T."), "J.M.J.T.")

    def test_vatican_i_extraction_and_generated_integrity(self) -> None:
        import xml.etree.ElementTree as ET
        import build_pd_magisterium_books as mag_bld

        # Synthetic ThML table reproducing CCEL creeds2.xml quirks:
        # 1) <note><p class="footnote"> inside <td> (including mid-sentence with tail) must NOT replace <td> prose
        # 2) non-indented continuation <td> across page break must merge
        # 3) CSS whitespace ("text-align: center") and non-indented ALL-CAPS headings after text must NOT merge
        # 4) Pastor Aeternus "Chapter IV." before "Chapter II." normalizes to "Chapter I."
        # 5) Known CCEL typos ("Of Revelations.", "true aud good", unclosed Gregory quote) are repaired
        sample_xml = ET.fromstring(
            """
            <div3 id="v.ii.i">
              <table>
                <tr><td>Lat</td><td style="text-align:center">Dogmatic Constitution on the Catholic Faith.</td></tr>
                <tr><td>Lat</td><td style="text-align: center">Published in the Third Session held April 24, 1870.</td></tr>
                <tr><td>Lat</td><td style="vertical-align:top">PIUS, BISHOP, SERVANT OF THE SERVANTS OF GOD.</td></tr>
                <tr><td>Lat</td><td style="text-align: center">Chapter II.</td></tr>
                <tr><td>Lat</td><td style="text-align:center"><i>Of Revelations.</i></td></tr>
                <tr><td>Lat</td><td style="text-indent:1em">The same holy Mother Church<note><p class="footnote">Rom. i. 20.</p></note> holds and teaches.</td></tr>
                <tr><td>Lat</td><td style="vertical-align:top">And it continues cleanly without breaking.</td></tr>
                <tr><td>Lat</td><td style="text-align: center">First Dogmatic Constitution on the Church of Christ.</td></tr>
                <tr><td>Lat</td><td style="text-align:center">Chapter IV.</td></tr>
                <tr><td>Lat</td><td style="text-indent:1em">We teach true aud good doctrine: 'Honor due to each and all is not withheld.<note><p class="footnote">Gregory.</p></note></td></tr>
                <tr><td>Lat</td><td style="text-align:center">Chapter II.</td></tr>
                <tr><td>Lat</td><td style="text-indent:1em">Second chapter body.</td></tr>
                <tr><td>Lat</td><td style="text-align:center">Chapter IV.</td></tr>
                <tr><td>Lat</td><td style="text-indent:1em">Fourth chapter body.</td></tr>
              </table>
            </div3>
            """
        )
        dei, pastor = mag_bld._extract_vatican_i_sections(sample_xml)
        self.assertEqual(
            [(it["type"], it["text"]) for it in dei],
            [
                ("heading", "Dogmatic Constitution on the Catholic Faith."),
                ("text", "Published in the Third Session held April 24, 1870."),
                ("heading", "PIUS, BISHOP, SERVANT OF THE SERVANTS OF GOD."),
                ("heading", "Chapter II."),
                ("heading", "Of Revelation."),
                (
                    "text",
                    "The same holy Mother Church holds and teaches. And it continues cleanly without breaking.",
                ),
            ],
        )
        self.assertFalse(any("Rom. i. 20" in it["text"] for it in dei))
        self.assertEqual(
            [it["text"] for it in pastor if it["type"] == "heading"],
            [
                "First Dogmatic Constitution on the Church of Christ.",
                "Chapter I.",
                "Chapter II.",
                "Chapter IV.",
            ],
        )
        self.assertIn("true and good", pastor[2]["text"])
        self.assertIn("is not withheld.'", pastor[2]["text"])

        # Verify actual generated asset on disk
        v1_path = os.path.join(
            APP_DIR, "assets", "catechism", "json", "vatican_i_constitutions.json"
        )
        with open(v1_path, "r", encoding="utf-8") as f:
            v1 = json.load(f)
        self.assertEqual(len(v1["sections"]), 2)
        dei_items = v1["sections"][0]["content"]
        pastor_items = v1["sections"][1]["content"]

        # Dei Filius Chapter II opening paragraph & full Wisdom 8:1 sentence restored
        self.assertIn(
            "may be certainly known by the natural light of human reason",
            dei_items[17]["text"],
        )
        self.assertIn(
            "reaching from end to end mightily, and ordering all things sweetly",
            dei_items[14]["text"],
        )
        self.assertEqual(dei_items[44]["text"], "Of Revelation.")
        self.assertFalse(
            any(it["text"] == "Of Revelations." for it in dei_items),
            "Plural typo 'Of Revelations.' should be normalized to 'Of Revelation.'",
        )
        self.assertIn("true and good", " ".join(it["text"] for it in dei_items))
        self.assertNotIn("true aud good", " ".join(it["text"] for it in dei_items))

        # Pastor Aeternus has Chapters I..IV in order, closed Gregory quote, and ex cathedra text
        pastor_chapters = [
            it["text"]
            for it in pastor_items
            if it["type"] == "heading" and it["text"].startswith("Chapter ")
        ]
        self.assertEqual(
            pastor_chapters,
            ["Chapter I.", "Chapter II.", "Chapter III.", "Chapter IV."],
        )
        self.assertIn("is not withheld.'", pastor_items[16]["text"])
        self.assertIn(
            "ex cathedra",
            " ".join(it["text"] for it in pastor_items).lower(),
        )

        # No leaked bare footnotes, balanced single quotes, and every prose paragraph ends cleanly
        footnote_re = re.compile(
            r"^(?:Rom|Heb|Wisd|John|Matt|Luke|Mark|Isaiah|2 Peter|1 Cor|2 Cor|Coloss)\.?\s+[ivx]+\."
        )
        for sec in v1["sections"]:
            for idx, it in enumerate(sec["content"]):
                txt = it["text"]
                self.assertIsNone(
                    footnote_re.match(txt),
                    f"Leaked bare footnote in {sec['id']}[{idx}]: {txt}",
                )
                self.assertFalse(
                    txt.startswith("From Sermon ") or txt.startswith("From the Acts "),
                    f"Leaked editorial footnote in {sec['id']}[{idx}]: {txt}",
                )
                # Strip intra-word apostrophes (e.g. Lord's) before checking balanced quotes
                quote_only = re.sub(r"(?<=\w)'(?=\w)", "", txt)
                self.assertEqual(
                    quote_only.count("'") % 2,
                    0,
                    f"Unbalanced single quotes in {sec['id']}[{idx}]: {txt}",
                )
                if it["type"] == "text":
                    self.assertTrue(
                        txt.endswith((".", "!", "?", "'", '"', "”", ")")),
                        f"Truncated paragraph in {sec['id']}[{idx}]: {txt[-60:]}",
                    )

    def test_summa_and_trent_paragraph_split_repairs(self) -> None:
        """Verify Summa, Trent Catechism, and Trent Canons have no split paragraphs or leaked banners."""
        import xml.etree.ElementTree as ET
        import build_pd_magisterium_books as mag_bld
        import build_summa_theologiae as summa_bld

        # 1) Synthetic Summa <p> merger: joins mid-sentence splits and single-word wrapped verse
        #    lines, while keeping post-verse prose continuations (Suppl. Q. 55 Art. 1) separate.
        sample_art = ET.fromstring(
            """
            <div4 id="TEST_A1">
              <p>Only to the person proceeding from</p>
              <p>another, whereas to send belongs to each person.</p>
              <p>Frequent, undisguised, discreet, voluntary,</p>
              <p>shamefaced,</p>
              <p>While birth makes a new degree,</p>
              <p>because, to wit, the person begotten is in the same kind of relationship.</p>
            </div4>
            """
        )
        self.assertEqual(
            summa_bld.extract_element_paragraphs(sample_art),
            [
                "Only to the person proceeding from another, whereas to send belongs to each person.",
                "Frequent, undisguised, discreet, voluntary, shamefaced,",
                "While birth makes a new degree,",
                "because, to wit, the person begotten is in the same kind of relationship.",
            ],
        )

        # 2) Synthetic Trent Canons Hanover banner trimmer
        banner_content = [
            {"type": "text", "text": "The Fourteenth Session"},
            {"type": "text", "text": "The canons and decrees of the sacred"},
            {"type": "text", "text": "and oecumenical Council of Trent,"},
            {"type": "text", "text": "Ed. and trans. J. Waterworth (London: Dolman, 1848), 92-121."},
            {"type": "heading", "text": "SESSION THE FOURTEENTH,"},
            {"type": "text", "text": "Body text."},
        ]
        self.assertEqual(
            mag_bld._trim_trent_hanover_preamble(banner_content),
            [
                {"type": "heading", "text": "SESSION THE FOURTEENTH,"},
                {"type": "text", "text": "Body text."},
            ],
        )
        # Normal sessions without a Hanover banner remain untouched
        normal_content = [
            {"type": "heading", "text": "SESSION THE FIRST"},
            {"type": "text", "text": "Body text."},
        ]
        self.assertEqual(
            mag_bld._trim_trent_hanover_preamble(normal_content),
            normal_content,
        )

        # 3) On-disk integrity across Vatican I, Trent Catechism, Trent Canons, and all 5 Summa volumes
        json_dir = os.path.join(APP_DIR, "assets", "catechism", "json")
        target_files = [
            "vatican_i_constitutions.json",
            "council_of_trent.json",
            "council_of_trent_canons.json",
            "summa_theologiae_i.json.gz",
            "summa_theologiae_i_ii.json.gz",
            "summa_theologiae_ii_ii.json.gz",
            "summa_theologiae_iii.json.gz",
            "summa_theologiae_suppl.json.gz",
        ]
        no_merge_end = summa_bld._NO_MERGE_END_CHARS
        for fn in target_files:
            full_path = os.path.join(json_dir, fn)
            if fn.endswith(".gz"):
                with gzip.open(full_path, "rt", encoding="utf-8") as f:
                    book = json.load(f)
            else:
                with open(full_path, "r", encoding="utf-8") as f:
                    book = json.load(f)
            for sec in book["sections"]:
                items = sec["content"]
                for i in range(len(items) - 1):
                    a, b = items[i], items[i + 1]
                    if a.get("type") != "text" or b.get("type") != "text":
                        continue
                    ta, tb = a["text"].strip(), b["text"].strip()
                    if not ta or not tb or not tb[0].islower():
                        continue
                    # Mid-sentence lowercase continuation (no terminal/clause punctuation)
                    self.assertIn(
                        ta[-1],
                        no_merge_end,
                        f"Mid-sentence split in {fn} {sec['id']}[{i}..{i + 1}]: "
                        f"{ta[-40:]!r} | {tb[:40]!r}",
                    )
                    # Single-word wrapped verse line after comma
                    self.assertFalse(
                        ta.endswith(",") and tb.endswith(",") and " " not in tb,
                        f"Wrapped verse word in {fn} {sec['id']}[{i}..{i + 1}]: "
                        f"{ta[-40:]!r} | {tb!r}",
                    )
                    # Comma-split prose in Trent Catechism should also be zero
                    if fn == "council_of_trent.json":
                        self.assertFalse(
                            ta.endswith(","),
                            f"Comma-split prose in {fn} {sec['id']}[{i}..{i + 1}]: "
                            f"{ta[-40:]!r} | {tb[:40]!r}",
                        )

        # 4) Verify Trent Catechism restored 1923 line & Trent Canons clean session headers
        with open(os.path.join(json_dir, "council_of_trent.json"), "r", encoding="utf-8") as f:
            trent = json.load(f)
        trent_secs = {s["id"]: s["content"] for s in trent["sections"]}
        self.assertIn(
            "by whose wisdom and authority it is governed is called father, so by an analogy derived from human things",
            trent_secs["sec_trent_2"][34]["text"],
        )
        self.assertNotIn("that Of the entire body", trent_secs["sec_trent_10"][84]["text"])
        self.assertIn(
            "but God gave the increase. Therefore neither",
            trent_secs["sec_trent_14"][78]["text"],
        )

        with open(os.path.join(json_dir, "council_of_trent_canons.json"), "r", encoding="utf-8") as f:
            canons = json.load(f)
        canons_secs = {s["id"]: s["content"] for s in canons["sections"]}
        self.assertEqual(canons_secs["sec_trent_s14"][0]["text"], "SESSION THE FOURTEENTH,")
        self.assertEqual(canons_secs["sec_trent_s25"][0]["text"], "SESSION THE TWENTY-FIFTH,")

        # 5) Verify thematic_metadata.json.gz coordinates for council_of_trent are all in-bounds
        tm_path = os.path.join(APP_DIR, "tool", "search", "thematic_metadata.json.gz")
        if os.path.exists(tm_path):
            with gzip.open(tm_path, "rt", encoding="utf-8") as f:
                tm = json.load(f)
            for p in tm["passages"]:
                if p.get("bookId") != "council_of_trent":
                    continue
                sid = p["sectionId"]
                idx = int(p["itemIndex"])
                self.assertIn(sid, trent_secs)
                self.assertGreaterEqual(idx, 0)
                self.assertLess(
                    idx,
                    len(trent_secs[sid]),
                    f"Out-of-bounds thematic_metadata index {sid}[{idx}] >= {len(trent_secs[sid])}",
                )


class JosephusAntiquitiesBuilderTests(unittest.TestCase):
    def test_parses_footnote_bearing_chapters_skips_toc_and_folds_split_subtitles(self):
        import build_josephus_antiquities as bja

        sample_html = """
        <html><body>
        <h2>PREFACE. <a href="#linkpnote-1"><small>1</small></a></h2>
        <p>1. Those who undertake to write histories.</p>
        <h3><b><a href="#link82H_4_0001"><b>BOOK I. Duplicate TOC Header.</b></a></b></h3>
        <p class="toc"><a href="#ch1">CHAPTER 1.</a></p>
        <h3>BOOK I. From Creation.</h3>
        <h3>CHAPTER 1. How Caius <a href="#link19note-1"><small>1</small></a> Was Slain.</h3>
        <p>1. Now this Caius having noted down,[15] with great accuracy, all things.</p>
        <h3>CHAPTER 2. Concerning The Death</h3>
        <p>Of Demetrius.</p>
        <p>1. Now in the hundred and sixtieth year.</p>
        <h3>CHAPTER 3</h3>
        <h3>How Great Disturbances Arose.</h3>
        <p>1. But now the affairs.</p>
        <h3>FOOTNOTES:</h3>
        <p>1. Ignored footnote text.</p>
        </body></html>
        """
        books = bja._parse_books(sample_html)
        self.assertEqual(list(books.keys()), [1])
        secs = books[1]["sections"]
        self.assertEqual(
            [s["id"] for s in secs],
            [
                "sec_josephus_antiquities_b1_preface",
                "sec_josephus_antiquities_b1_1",
                "sec_josephus_antiquities_b1_2",
                "sec_josephus_antiquities_b1_3",
            ],
        )
        self.assertEqual(secs[1]["subtitle"], "How Caius Was Slain.")
        self.assertNotIn("[15]", secs[1]["content"][0]["text"])
        self.assertEqual(secs[2]["subtitle"], "Concerning The Death Of Demetrius.")
        self.assertTrue(secs[2]["content"][0]["text"].startswith("1. Now in the"))
        self.assertEqual(secs[3]["subtitle"], "How Great Disturbances Arose.")
        bja._verify_contiguous_chapters(1, secs)

    def test_verify_contiguous_chapters_rejects_gaps(self):
        import build_josephus_antiquities as bja

        gapped = [
            {"id": "sec_josephus_antiquities_b19_2", "title": "Chapter 2"},
            {"id": "sec_josephus_antiquities_b19_3", "title": "Chapter 3"},
        ]
        with self.assertRaises(ValueError):
            bja._verify_contiguous_chapters(19, gapped)

    def test_bundled_20_josephus_books_integrity(self):
        import build_josephus_antiquities as bja

        json_dir = os.path.join(APP_DIR, "assets", "catechism", "json")
        for book_num in range(1, 21):
            path = os.path.join(json_dir, f"josephus_antiquities_book{book_num}.json.gz")
            self.assertTrue(os.path.exists(path), f"Missing {path}")
            with gzip.open(path, "rt", encoding="utf-8") as f:
                data = json.load(f)
            sections = data["sections"]
            self.assertTrue(sections)
            bja._verify_contiguous_chapters(book_num, sections)
            for sec in sections:
                self.assertTrue(sec["content"], f"Empty section {sec['id']}")
                for idx, item in enumerate(sec["content"]):
                    txt = item["text"]
                    self.assertNotRegex(txt, r"\[\d+\]", f"Stray footnote in {sec['id']}[{idx}]")
                    if idx > 0:
                        self.assertNotRegex(
                            txt,
                            r"^1\.\s",
                            f"Possible merged chapter in {sec['id']}[{idx}]",
                        )

        # Spot-check restored chapters (Book II Ch. 9, Book XVIII Ch. 8, Book XIX Ch. 1)
        for book_num, sec_id in [
            (2, "sec_josephus_antiquities_b2_9"),
            (18, "sec_josephus_antiquities_b18_3"),
            (18, "sec_josephus_antiquities_b18_8"),
            (19, "sec_josephus_antiquities_b19_1"),
            (20, "sec_josephus_antiquities_b20_9"),
        ]:
            path = os.path.join(json_dir, f"josephus_antiquities_book{book_num}.json.gz")
            with gzip.open(path, "rt", encoding="utf-8") as f:
                data = json.load(f)
            sec_ids = {s["id"] for s in data["sections"]}
            self.assertIn(sec_id, sec_ids)


if __name__ == "__main__":
    unittest.main()
