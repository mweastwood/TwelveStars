"""Unit tests for the offline SQLite FTS5 search index & enrichment pipeline."""

from __future__ import annotations

import gzip
import json
import os
import sqlite3
import sys
import tempfile
import unittest

_SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if _SCRIPT_DIR not in sys.path:
    sys.path.insert(0, _SCRIPT_DIR)

from build_search_index import (  # noqa: E402
    build_search_index,
    extract_scripture_citations,
    parse_era_year_and_bucket,
    parse_library_catalog,
    parse_usfm_verses,
    space_cjk_for_fts,
)
from catholic_synonyms import (  # noqa: E402
    CATHOLIC_SYNONYM_RINGS,
    THEME_TITLES,
    compute_synonym_terms,
)
from enrich_corpus import (  # noqa: E402
    build_enrichment_prompt,
    enrich_candidates,
    extract_json_array,
    load_overlay,
    validate_enrichment_entry,
)


class SearchIndexPipelineTest(unittest.TestCase):
    def test_synonym_expansion_bridges_archaic_and_doctrinal_terms(self) -> None:
        euch = compute_synonym_terms("He who eats the Bread of Life receives the Eucharist.")
        self.assertIn("real presence", euch)
        self.assertIn("blessed sacrament", euch)

        archaic = compute_synonym_terms("Have charity and do penance before the Holy Ghost.")
        self.assertIn("love", archaic)
        self.assertIn("confession", archaic)
        self.assertIn("spirit", archaic)
        self.assertIn("repent", archaic)

    def test_extract_scripture_citations_normalizes_books_and_verses(self) -> None:
        text = (
            "As our Lord teaches in John 6:54 and St. Matt. 16:18-19, "
            "and St. Paul writes in 1 Cor. 11:24 and Rom. viii. 28."
        )
        cites = extract_scripture_citations(text)
        self.assertIn(("JHN", 6, 54), cites)
        self.assertIn(("MAT", 16, 18), cites)
        self.assertIn(("1CO", 11, 24), cites)
        self.assertIn(("ROM", 8, 28), cites)

    def test_parse_usfm_verses_strips_footnotes_and_tags(self) -> None:
        sample = (
            "\\id JHN ENG\n"
            "\\c 1\n"
            "\\p\n"
            "\\v 1 In the beginning\\f + note\\f* was the \\w Word|strong=\"G3056\"\\w*.\n"
            "\\v 2 The same was in the beginning with God.\n"
        )
        verses = parse_usfm_verses(sample)
        self.assertEqual(len(verses), 2)
        self.assertEqual(verses[0], (1, 1, "In the beginning was the Word."))
        self.assertEqual(verses[1], (1, 2, "The same was in the beginning with God."))

    def test_space_cjk_for_fts_inserts_spaces(self) -> None:
        spaced = space_cjk_for_fts("万福玛利亚")
        self.assertEqual(spaced.split(), ["万", "福", "玛", "利", "亚"])
        self.assertEqual(space_cjk_for_fts("Ave Maria"), "Ave Maria")

    def test_parse_era_year_and_bucket(self) -> None:
        self.assertEqual(parse_era_year_and_bucket("c. 110 AD"), ("apostolic", 110))
        self.assertEqual(parse_era_year_and_bucket("c. 180 AD"), ("ante_nicene", 180))
        self.assertEqual(parse_era_year_and_bucket("397 AD"), ("nicene", 397))
        self.assertEqual(parse_era_year_and_bucket("c. 590 AD"), ("late_patristic", 590))
        self.assertEqual(parse_era_year_and_bucket("1259 AD"), ("medieval", 1259))
        self.assertEqual(parse_era_year_and_bucket("1609 AD"), ("modern", 1609))

    def test_parse_library_catalog_loads_all_books(self) -> None:
        app_dir = os.path.abspath(os.path.join(_SCRIPT_DIR, "..", ".."))
        catalog_dart = os.path.join(app_dir, "lib", "logic", "catalog", "library_catalog_data.dart")
        volumes, books = parse_library_catalog(catalog_dart)
        self.assertGreaterEqual(len(books), 30)
        self.assertGreaterEqual(len(volumes), 100)
        book_ids = {b["book_id"] for b in books}
        self.assertIn("baltimore_catechism", book_ids)
        self.assertIn("augustine_confessions", book_ids)
        self.assertIn("kempis_imitation_of_christ", book_ids)

    def test_llm_enrichment_validation_and_checkpointing(self) -> None:
        prompt = build_enrichment_prompt(
            [{"groupKey": "bible:JHN:6:54", "title": "John 6:54", "text": "He who eats my flesh..."}]
        )
        self.assertIn("sacraments.eucharist", prompt)

        fake_llm_response = json.dumps(
            [
                {
                    "groupKey": "bible:JHN:6:54",
                    "primaryTheme": "sacraments.eucharist",
                    "secondaryThemes": ["virtues.faith_hope_charity", "invalid.theme"],
                    "oneSentenceSummary": "Jesus promises eternal life to those who receive His Body and Blood.",
                    "synonyms": ["Real Presence", "Holy Communion", "real presence"],
                }
            ]
        )
        parsed = extract_json_array(f"```json\n{fake_llm_response}\n```")
        validated = validate_enrichment_entry(parsed[0])
        self.assertIsNotNone(validated)
        assert validated is not None
        gkey, entry = validated
        self.assertEqual(gkey, "bible:JHN:6:54")
        self.assertEqual(entry["primaryTheme"], "sacraments.eucharist")
        self.assertEqual(entry["secondaryThemes"], ["virtues.faith_hope_charity"])
        self.assertEqual(entry["synonyms"], ["real presence", "holy communion"])

        with tempfile.TemporaryDirectory() as tmpdir:
            overlay_path = os.path.join(tmpdir, "overlay.json.gz")
            candidates = [
                {
                    "groupKey": "bible:JHN:6:54",
                    "verseKeys": ["bible:JHN:6:54", "bible:JHN:6:55"],
                    "title": "John 6:54-55",
                    "text": "My flesh is true food.",
                }
            ]
            stats = enrich_candidates(
                candidates=candidates,
                overlay_path=overlay_path,
                llm_call=lambda _: fake_llm_response,
            )
            self.assertEqual(stats["added"], 2)
            loaded = load_overlay(overlay_path)
            self.assertIn("bible:JHN:6:54", loaded)
            self.assertIn("bible:JHN:6:55", loaded)

            # Second run should be a no-op because checkpoint already covers it
            stats2 = enrich_candidates(
                candidates=candidates,
                overlay_path=overlay_path,
                llm_call=lambda _: self.fail("Should not call LLM for already enriched keys"),
            )
            self.assertEqual(stats2["pending"], 0)

    def test_mini_end_to_end_index_build_and_fts5_queries(self) -> None:
        app_dir = os.path.abspath(os.path.join(_SCRIPT_DIR, "..", ".."))
        thematic_gz = os.path.join(_SCRIPT_DIR, "thematic_metadata.json.gz")
        if not os.path.exists(thematic_gz):
            self.skipTest("thematic_metadata.json.gz not present")

        with tempfile.TemporaryDirectory() as tmpdir:
            # Build fast mini index using CPDV + VUL to verify full schema,
            # multilingual deduplication, citations, themes, and LLM overlay
            overlay_path = os.path.join(tmpdir, "overlay.json.gz")
            with gzip.open(overlay_path, "wt", encoding="utf-8") as f:
                json.dump(
                    {
                        "entries": {
                            "bible:JHN:6:54": {
                                "primaryTheme": "sacraments.eucharist",
                                "oneSentenceSummary": "Custom overlay test summary for Bread of Life.",
                                "synonyms": ["eucharistic overlay beacon"],
                            }
                        }
                    },
                    f,
                )

            out_gz = os.path.join(tmpdir, "mini_search.db.gz")
            stats = build_search_index(
                app_dir=app_dir,
                thematic_metadata_gz=thematic_gz,
                output_gz_path=out_gz,
                llm_overlay_path=overlay_path,
                translations=(("cpdv", "cpdv", "en"), ("vul", "vul", "la")),
            )
            self.assertGreater(stats["total_docs"], 60000)
            self.assertEqual(stats["thematic_passages"], 19056)

            db_path = os.path.join(tmpdir, "mini_search.db")
            with gzip.open(out_gz, "rb") as src, open(db_path, "wb") as dst:
                dst.write(src.read())

            conn = sqlite3.connect(db_path)
            try:
                # 1. Verify synonym ring export
                rings = conn.execute("SELECT COUNT(*) FROM synonym_rings").fetchone()[0]
                self.assertEqual(rings, len(CATHOLIC_SYNONYM_RINGS))

                # 2. Verify FTS5 BM25 search hits overlay synonym
                hits = conn.execute(
                    """
                    SELECT d.corpus, d.group_key, d.translation, bm25(docs_fts, 10, 5, 3, 2.5, 1.5, 8)
                    FROM docs_fts
                    JOIN docs d ON d.doc_id = docs_fts.rowid
                    WHERE docs_fts MATCH '"eucharistic overlay beacon"'
                    ORDER BY 4
                    LIMIT 5
                    """
                ).fetchall()
                self.assertTrue(any(r[1] == "bible:JHN:6:54" for r in hits))

                # 3. Verify Latin Vulgate search works
                lat_hits = conn.execute(
                    """
                    SELECT d.group_key, d.translation
                    FROM docs_fts
                    JOIN docs d ON d.doc_id = docs_fts.rowid
                    WHERE docs_fts MATCH '"in principio"'
                    LIMIT 10
                    """
                ).fetchall()
                self.assertTrue(any(r[0] == "bible:GEN:1:1" and r[1] == "vul" for r in lat_hits))

                # 4. Verify Cited in Library lookup works
                cited = conn.execute(
                    "SELECT COUNT(*) FROM bible_citations WHERE book_abbrev = 'MAT' AND chapter = 16"
                ).fetchone()[0]
                self.assertGreater(cited, 0)

                # 5. Verify thematic_passages count & theme counts
                tp_count = conn.execute("SELECT COUNT(*) FROM thematic_passages").fetchone()[0]
                self.assertEqual(tp_count, 19056)
                euch_count = conn.execute(
                    "SELECT COUNT(*) FROM thematic_passage_themes WHERE theme_id = 'sacraments.eucharist'"
                ).fetchone()[0]
                self.assertGreater(euch_count, 100)

                # 6. Verify vocab populated
                vocab_count = conn.execute("SELECT COUNT(*) FROM vocab").fetchone()[0]
                self.assertGreater(vocab_count, 3000)
                self.assertEqual(len(THEME_TITLES), 35)

                # 7. Verify Summa OneBox partial index avoids TEMP B-TREE for ORDER BY verse ASC
                plan_rows = conn.execute(
                    """
                    EXPLAIN QUERY PLAN
                    SELECT title, body, verse, question_number
                    FROM docs
                    WHERE corpus = 'library'
                      AND book_id = 'summa_theologiae'
                      AND volume_key = 'prima_pars'
                      AND section_id = 'q_2'
                    ORDER BY verse ASC
                    """
                ).fetchall()
                plan_text = " ".join(str(r[-1]) for r in plan_rows)
                self.assertIn("idx_docs_summa_ref", plan_text)
                self.assertNotIn("TEMP B-TREE", plan_text.upper())
            finally:
                conn.close()


if __name__ == "__main__":
    unittest.main()
