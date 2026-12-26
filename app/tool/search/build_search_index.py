#!/usr/bin/env python3
"""Build the deterministic prebuilt SQLite FTS5 search & thematic index.

Generates ``app/assets/search_index.db.gz`` covering:
- All 7 bundled Bible translations (CPDV, DRC, Vulgate, Junemann, Torres Amat,
  LXX, Original Greek/Hebrew) enriched with Lectionary feast context, curated
  Catholic doctrinal loci, archaic-to-modern synonyms, and optional LLM overlay.
- All 122 Library book/volume JSONs enriched with the 19,056 thematic metadata
  records (summaries, key excerpts, primary/secondary themes), regex-extracted
  Scripture citations (`bible_citations` table), and canonical catalog metadata.
- All 37 Prayers across every bundled language (including CJK token spacing).
- All 223 Saints (name, patronage, categories, feast day, doctor status, summary).
- Instant OneBox jump entries for Library Books (`corpus='book'`) and Themes
  (`corpus='theme'`).
- Dedicated `thematic_passages` & `thematic_passage_themes` tables replacing the
  29 MB `assets/catechism/thematic_index.json` bundle.
- `synonym_rings` table (single source of truth for Dart synonym expansion chips).
- `vocab` table (domain terms + document frequencies for offline "Did you mean?").
"""

from __future__ import annotations

import argparse
from collections import Counter
from dataclasses import dataclass
import glob
import gzip
import hashlib
import json
import os
import re
import sqlite3
import sys
import tempfile
from typing import Any, Dict, Iterable, List, Optional, Sequence, Set, Tuple

# Ensure sibling imports work whether invoked as script or module
_SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if _SCRIPT_DIR not in sys.path:
    sys.path.insert(0, _SCRIPT_DIR)

from catholic_synonyms import (  # noqa: E402
    BIBLE_DOCTRINAL_LOCI,
    BOOK_ALIASES_TO_ABBREV,
    CATHOLIC_BIBLE_BOOKS,
    CATHOLIC_SYNONYM_RINGS,
    THEME_TITLES,
    compute_synonym_terms,
)

SCHEMA_VERSION = 1

# USFM cleaning regexes matching app/lib/logic/usfm_parser.dart
_USFM_FOOTNOTE_RE = re.compile(r"\\f\s+.*?\\f\*")
_USFM_CROSSREF_RE = re.compile(r"\\x\s+.*?\\x\*")
_USFM_QS_RE = re.compile(r"\\qs\s*.*?\s*\\qs\*")
_USFM_TAG_RE = re.compile(r"\\[a-zA-Z0-9]+(?:\*|\s)?")
_USFM_ATTR_RE = re.compile(r'\|[a-zA-Z0-9_]+="[^"]*"(?:\s+[a-zA-Z0-9_]+="[^"]*")*')
_USFM_MULTI_SPACE_RE = re.compile(r"\s+")
_USFM_CHAPTER_RE = re.compile(r"^\\c\s+(\d+)")
_USFM_VERSE_RE = re.compile(r"\\v\s+(\d+)\s*")
_USFM_IGNORED_LINE_RE = re.compile(
    r"^\\(?:id|h|toc\d*|mt\d*|cl|ca|qa|s\d*|sd\d*|cd|rem|ip)\b"
)

# Scripture citation extraction regex for Library passages
_ROMAN_STRICT_RE = re.compile(
    r"^(?!$)(?:m{0,4}(?:cm|cd|d?c{0,3})(?:xc|xl|l?x{0,3})(?:ix|iv|v?i{0,3}))$",
    re.IGNORECASE,
)
_CITATION_RE = re.compile(
    r"\(?\b((?:[1-4]\s*)?(?:St\.\s*|Saint\s*)?[A-Z][a-zA-Z]{1,16}(?:\s+of\s+[A-Za-z]+)?)"
    r"(?:(?:\.?\s+|\.)([ivxlcdmIVXLCDM]+)|\.?\s*(\d{1,3}))"
    r"(?:\s*\[[0-9ivxlcdmIVXLCDM]{1,7}(?::\d{1,3}(?:\s*[\-\u2013\u2014]\s*\d{1,3})?)?\])?"
    r"(?:[\:\.\,\s]+(\d{1,3})(?:\s*[\-\u2013\u2014]\s*(\d{1,3}))?)?"
    r"\)?(?![a-zA-Z0-9])"
)
_SAINT_PREFIX_RE = re.compile(r"^(?:st|saint)\s+")

# CJK / non-space script character detection for shadow tokenization
_CJK_CHAR_RE = re.compile(r"([\u3400-\u4dbf\u4e00-\u9fff\uf900-\ufaff\u3040-\u30ff\uac00-\ud7af])")
_VOCAB_TOKEN_RE = re.compile(r"[a-zA-Z][a-zA-Z'\-]{2,29}")

# Bible translation asset directory -> (translation_code, lang_code)
BIBLE_TRANSLATION_SPECS: Tuple[Tuple[str, str, str], ...] = (
    ("cpdv", "cpdv", "en"),
    ("drc", "drc", "en"),
    ("vul", "vul", "la"),
    ("jun", "jun", "es"),
    ("tam", "tam", "es"),
    ("lxx", "lxx", "grc"),
    ("orig", "orig", "orig"),
)

# Approximate chronological era_year for Bible books (for Timeline sorting)
_OT_ERA_YEAR = -500
_NT_ERA_YEAR = 60

_STOPWORDS: Set[str] = {
    "the", "and", "that", "for", "with", "not", "you", "this", "but", "his",
    "from", "they", "have", "are", "was", "were", "their", "all", "will",
    "shall", "which", "who", "whom", "them", "him", "her", "she", "our",
    "your", "into", "unto", "upon", "there", "then", "than", "when", "what",
    "where", "also", "been", "being", "may", "might", "must", "should",
    "would", "could", "because", "therefore", "through", "about", "after",
    "before", "between", "under", "over", "such", "these", "those", "only",
    "more", "most", "some", "any", "each", "other", "than", "very", "even",
    "said", "saying", "say", "says", "one", "two", "three", "out", "now",
    "hath", "doth", "thy", "thee", "thou", "thine", "ye", "yea", "nay",
    "can", "cannot", "did", "does", "done", "had", "has", "its", "let",
    "nor", "own", "same", "still", "yet", "both", "much", "many", "well",
    "just", "how", "why", "way", "things", "thing", "man", "men", "make",
    "made", "come", "came", "give", "given", "take", "taken", "know", "known",
}


def space_cjk_for_fts(text: str) -> str:
    """Insert spaces around CJK characters so unicode61 FTS5 indexes them."""
    if not text or not _CJK_CHAR_RE.search(text):
        return text
    return _CJK_CHAR_RE.sub(r" \1 ", text)


def roman_to_int(roman: str) -> int:
    clean = roman.lower().strip()
    if not _ROMAN_STRICT_RE.match(clean):
        return 0
    vals = {"i": 1, "v": 5, "x": 10, "l": 50, "c": 100, "d": 500, "m": 1000}
    total = 0
    prev = 0
    for ch in reversed(clean):
        v = vals.get(ch, 0)
        if v < prev:
            total -= v
        else:
            total += v
            prev = v
    return total if total > 0 else 0


def extract_scripture_citations(text: str) -> List[Tuple[str, int, Optional[int]]]:
    """Extract deduplicated normalized `(book_abbrev, chapter, verse)` citations."""
    if not text:
        return []
    found: List[Tuple[str, int, Optional[int]]] = []
    seen: Set[Tuple[str, int, Optional[int]]] = set()

    for m in _CITATION_RE.finditer(text):
        raw_book = m.group(1).strip().replace(".", "")
        raw_roman = m.group(2)
        raw_arabic = m.group(3)
        raw_verse = m.group(4)

        book_key = _SAINT_PREFIX_RE.sub("", raw_book.lower()).strip()
        abbrev = BOOK_ALIASES_TO_ABBREV.get(book_key)
        if not abbrev:
            continue

        if raw_roman:
            chap = roman_to_int(raw_roman)
        elif raw_arabic:
            chap = int(raw_arabic)
        else:
            continue

        if chap < 1 or chap > 151:
            continue

        verse: Optional[int] = None
        if raw_verse:
            v_int = int(raw_verse)
            if 1 <= v_int <= 200:
                verse = v_int

        key = (abbrev, chap, verse)
        if key not in seen:
            seen.add(key)
            found.append(key)

    return found


def parse_usfm_verses(usfm_content: str) -> List[Tuple[int, int, str]]:
    """Parse USFM file into `(chapter, verse_number, clean_text)` tuples."""
    verses: List[Tuple[int, int, str]] = []
    current_chapter = 0
    current_verse = 0
    current_text = ""

    def flush() -> None:
        if current_chapter > 0 and current_verse > 0:
            t = _USFM_FOOTNOTE_RE.sub("", current_text)
            t = _USFM_CROSSREF_RE.sub("", t)
            t = _USFM_QS_RE.sub("", t)
            t = _USFM_TAG_RE.sub("", t)
            t = _USFM_ATTR_RE.sub("", t)
            t = _USFM_MULTI_SPACE_RE.sub(" ", t).strip()
            if t:
                verses.append((current_chapter, current_verse, t))

    for raw_line in usfm_content.splitlines():
        line = raw_line.strip()
        if not line:
            continue

        chap_m = _USFM_CHAPTER_RE.match(line)
        if chap_m:
            flush()
            current_chapter = int(chap_m.group(1))
            current_verse = 0
            current_text = ""
            continue

        v_matches = list(_USFM_VERSE_RE.finditer(line))
        if v_matches:
            for i, m in enumerate(v_matches):
                text_end = v_matches[i + 1].start() if i + 1 < len(v_matches) else len(line)
                chunk = line[m.end():text_end]
                if i == 0:
                    prefix = line[:m.start()].strip()
                    if prefix and current_chapter > 0 and current_verse > 0:
                        current_text += f" {prefix}"
                flush()
                current_verse = int(m.group(1))
                current_text = chunk
            continue

        if current_chapter > 0 and current_verse > 0:
            if _USFM_IGNORED_LINE_RE.match(line):
                continue
            current_text += f" {line}"

    flush()
    return verses


def parse_era_year_and_bucket(era_str: str) -> Tuple[str, int]:
    """Map catalog `era` label like 'c. 110 AD' or '1609 AD' to `(bucket, year)`."""
    if not era_str:
        return ("modern", 1900)
    m = re.search(r"(\d{2,4})", era_str)
    year = int(m.group(1)) if m else 1900
    if "BC" in era_str.upper():
        year = -year
    if year <= 150:
        return ("apostolic", year)
    if year <= 325:
        return ("ante_nicene", year)
    if year <= 451:
        return ("nicene", year)
    if year <= 800:
        return ("late_patristic", year)
    if year <= 1500:
        return ("medieval", year)
    return ("modern", year)


@dataclass
class CatalogVolumeMeta:
    book_id: str
    book_title: str
    author: str
    category: str
    era_label: str
    era_bucket: str
    era_year: int
    author_saint_id: Optional[str]
    description: str
    volume_key: Optional[str]
    volume_name: Optional[str]
    asset_path: str


def _unescape_dart_string(val: str) -> str:
    return val.replace("\\'", "'").replace('\\"', '"').replace("\\n", "\n")


def _extract_dart_field(block: str, field_name: str) -> Optional[str]:
    # Handles single- or double-quoted strings, including adjacent multiline literals.
    pattern = re.compile(
        rf"\b{re.escape(field_name)}\s*:\s*"
        r"((?:'(?:\\.|[^'\\])*'|\"(?:\\.|[^\"\\])*\"|\s)+)"
    )
    m = pattern.search(block)
    if not m:
        return None
    raw_expr = m.group(1)
    pieces = re.findall(r"'((?:\\.|[^'\\])*)'|\"((?:\\.|[^\"\\])*)\"", raw_expr)
    if not pieces:
        return None
    return "".join(_unescape_dart_string(a or b) for a, b in pieces)


def _iter_dart_ctor_blocks(src: str, ctor_name: str) -> Iterable[str]:
    """Yield balanced-parenthesis argument blocks for `ctor_name(...)` calls."""
    token = f"{ctor_name}("
    pos = 0
    n = len(src)
    while True:
        idx = src.find(token, pos)
        if idx == -1:
            break
        start = idx + len(token)
        depth = 1
        i = start
        in_quote: Optional[str] = None
        while i < n and depth > 0:
            ch = src[i]
            if in_quote:
                if ch == "\\" and i + 1 < n:
                    i += 2
                    continue
                if ch == in_quote:
                    in_quote = None
            else:
                if ch in ("'", '"'):
                    in_quote = ch
                elif ch == "(":
                    depth += 1
                elif ch == ")":
                    depth -= 1
            i += 1
        if depth == 0:
            yield src[start : i - 1]
        pos = i


def parse_library_catalog(catalog_dart_path: str) -> Tuple[List[CatalogVolumeMeta], List[Dict[str, Any]]]:
    """Parse `library_catalog_data.dart` into volume mappings and book summaries."""
    with open(catalog_dart_path, "r", encoding="utf-8") as f:
        src = f.read()

    # 1. Parse all `const List<BaltimoreVolume> k...Volumes = [ ... ];`
    volumes_by_const: Dict[str, List[Dict[str, str]]] = {}
    vol_list_re = re.compile(
        r"const\s+List<BaltimoreVolume>\s+(\w+)\s*=\s*\[(.*?)\];",
        re.DOTALL,
    )
    for m in vol_list_re.finditer(src):
        const_name = m.group(1)
        body = m.group(2)
        vols: List[Dict[str, str]] = []
        for vblock in _iter_dart_ctor_blocks(body, "BaltimoreVolume"):
            vk = _extract_dart_field(vblock, "volumeKey")
            vn = _extract_dart_field(vblock, "name")
            ap = _extract_dart_field(vblock, "assetPath")
            if vk and ap:
                vols.append({"volumeKey": vk, "name": vn or vk, "assetPath": ap})
        volumes_by_const[const_name] = vols

    # 2. Parse `const List<LibraryBookItem> kLibraryCatalog = [ ... ];`
    cat_m = re.search(
        r"const\s+List<LibraryBookItem>\s+kLibraryCatalog\s*=\s*\[(.*)\];",
        src,
        re.DOTALL,
    )
    if not cat_m:
        raise ValueError(f"Could not find kLibraryCatalog in {catalog_dart_path}")

    catalog_body = cat_m.group(1)
    volume_metas: List[CatalogVolumeMeta] = []
    book_records: List[Dict[str, Any]] = []

    for block in _iter_dart_ctor_blocks(catalog_body, "LibraryBookItem"):
        book_id = _extract_dart_field(block, "id")
        title = _extract_dart_field(block, "title")
        if not book_id or not title:
            continue
        author = _extract_dart_field(block, "author") or ""
        category = _extract_dart_field(block, "category") or ""
        era_label = _extract_dart_field(block, "era") or ""
        era_bucket, era_year = parse_era_year_and_bucket(era_label)
        author_saint_id = _extract_dart_field(block, "authorSaintId")
        description = _extract_dart_field(block, "description") or ""
        subtitle = _extract_dart_field(block, "subtitle") or ""
        default_asset = _extract_dart_field(block, "defaultAssetPath")
        vols_m = re.search(r"\bvolumes\s*:\s*(\w+)", block)
        vols_const = vols_m.group(1) if vols_m else None

        book_records.append(
            {
                "book_id": book_id,
                "title": title,
                "subtitle": subtitle,
                "author": author,
                "category": category,
                "era_label": era_label,
                "era_bucket": era_bucket,
                "era_year": era_year,
                "author_saint_id": author_saint_id,
                "description": description,
                "default_asset": default_asset,
            }
        )

        if vols_const and vols_const in volumes_by_const:
            for v in volumes_by_const[vols_const]:
                volume_metas.append(
                    CatalogVolumeMeta(
                        book_id=book_id,
                        book_title=title,
                        author=author,
                        category=category,
                        era_label=era_label,
                        era_bucket=era_bucket,
                        era_year=era_year,
                        author_saint_id=author_saint_id,
                        description=description,
                        volume_key=v["volumeKey"],
                        volume_name=v["name"],
                        asset_path=v["assetPath"],
                    )
                )
        elif default_asset:
            volume_metas.append(
                CatalogVolumeMeta(
                    book_id=book_id,
                    book_title=title,
                    author=author,
                    category=category,
                    era_label=era_label,
                    era_bucket=era_bucket,
                    era_year=era_year,
                    author_saint_id=author_saint_id,
                    description=description,
                    volume_key=None,
                    volume_name=None,
                    asset_path=default_asset,
                )
            )

    return volume_metas, book_records


def _parse_verse_range(verse_range: str) -> Set[int]:
    """Parse lectionary verse ranges like '2-4, 9-14' or '1a-6' into verse ints."""
    out: Set[int] = set()
    if not verse_range:
        return out
    for part in verse_range.split(","):
        part = part.strip()
        if not part:
            continue
        nums = re.findall(r"\d+", part)
        if len(nums) == 1:
            out.add(int(nums[0]))
        elif len(nums) >= 2:
            lo, hi = int(nums[0]), int(nums[1])
            if lo <= hi and (hi - lo) <= 200:
                out.update(range(lo, hi + 1))
    return out


def _format_reading_key(key: str) -> str:
    return key.replace("_", " ").strip().title()


def _load_lectionary_tags(lectionary_path: str) -> Dict[Tuple[str, int, int], List[str]]:
    """Build `(book_abbrev, chapter, verse) -> [feast/liturgical labels]` map."""
    if not os.path.exists(lectionary_path):
        return {}
    book_name_to_abbrev = {name.lower(): abbrev for _, name, abbrev, _ in CATHOLIC_BIBLE_BOOKS}
    tags: Dict[Tuple[str, int, int], Set[str]] = {}
    with open(lectionary_path, "r", encoding="utf-8") as f:
        entries = json.load(f)
    for e in entries:
        bname = (e.get("book_name") or "").lower().strip()
        abbrev = book_name_to_abbrev.get(bname) or BOOK_ALIASES_TO_ABBREV.get(bname)
        if not abbrev:
            continue
        chap = int(e.get("chapter") or 0)
        if chap <= 0:
            continue
        label = _format_reading_key(e.get("reading_key") or "")
        if not label:
            continue
        verses = _parse_verse_range(str(e.get("verse_range") or ""))
        for v in verses:
            tags.setdefault((abbrev, chap, v), set()).add(label)
    return {k: sorted(v)[:4] for k, v in tags.items()}


def _load_llm_overlay(overlay_path: Optional[str]) -> Dict[str, Dict[str, Any]]:
    """Load optional gzipped or plain JSON LLM enrichment overlay keyed by `group_key`."""
    if not overlay_path or not os.path.exists(overlay_path):
        return {}
    if overlay_path.endswith(".gz"):
        with gzip.open(overlay_path, "rt", encoding="utf-8") as f:
            data = json.load(f)
    else:
        with open(overlay_path, "r", encoding="utf-8") as f:
            data = json.load(f)
    if isinstance(data, dict) and "entries" in data and isinstance(data["entries"], dict):
        return data["entries"]
    if isinstance(data, dict):
        return data
    return {}


def _create_schema(conn: sqlite3.Connection) -> None:
    conn.executescript(
        """
        PRAGMA page_size = 4096;
        PRAGMA journal_mode = OFF;
        PRAGMA synchronous = OFF;
        PRAGMA temp_store = MEMORY;

        CREATE TABLE meta (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
        );

        CREATE TABLE docs (
            doc_id INTEGER PRIMARY KEY,
            corpus TEXT NOT NULL,
            group_key TEXT NOT NULL,
            lang TEXT NOT NULL,
            translation TEXT NOT NULL,
            era TEXT NOT NULL,
            era_year INTEGER NOT NULL,
            book_id TEXT NOT NULL,
            volume_key TEXT,
            asset_path TEXT,
            section_id TEXT,
            chapter INTEGER,
            verse INTEGER,
            question_number INTEGER,
            title TEXT NOT NULL,
            subtitle TEXT NOT NULL,
            body TEXT NOT NULL,
            summary TEXT NOT NULL,
            key_excerpt TEXT NOT NULL,
            primary_theme TEXT,
            secondary_themes TEXT,
            author_saint_id TEXT
        );

        CREATE INDEX idx_docs_bible_ref
            ON docs(book_id, chapter, verse, translation)
            WHERE corpus = 'bible';

        CREATE INDEX idx_docs_summa_ref
            ON docs(book_id, volume_key, section_id, verse, question_number)
            WHERE corpus = 'library' AND book_id = 'summa_theologiae';

        CREATE VIRTUAL TABLE docs_fts USING fts5(
            title,
            body,
            summary,
            themes,
            synonyms,
            citations,
            content='',
            tokenize='porter unicode61 remove_diacritics 2'
        );

        CREATE TABLE thematic_passages (
            id INTEGER PRIMARY KEY,
            doc_id INTEGER,
            book_id TEXT NOT NULL,
            book_title TEXT NOT NULL,
            author TEXT NOT NULL,
            section_id TEXT NOT NULL,
            section_title TEXT NOT NULL,
            item_index INTEGER NOT NULL,
            question_number INTEGER,
            primary_theme TEXT NOT NULL,
            secondary_themes TEXT NOT NULL,
            key_excerpt TEXT NOT NULL,
            one_sentence_summary TEXT NOT NULL,
            fallback_full_text TEXT,
            author_saint_id TEXT
        );

        CREATE TABLE thematic_passage_themes (
            passage_id INTEGER NOT NULL,
            theme_id TEXT NOT NULL
        );

        CREATE INDEX idx_tpt_theme ON thematic_passage_themes(theme_id);
        CREATE INDEX idx_tpt_passage ON thematic_passage_themes(passage_id);

        CREATE TABLE bible_citations (
            book_abbrev TEXT NOT NULL,
            chapter INTEGER NOT NULL,
            verse INTEGER,
            doc_id INTEGER NOT NULL
        );

        CREATE INDEX idx_bible_citations_ref
            ON bible_citations(book_abbrev, chapter, verse);
        CREATE INDEX idx_bible_citations_doc
            ON bible_citations(doc_id);

        CREATE TABLE synonym_rings (
            ring_id INTEGER PRIMARY KEY,
            canonical TEXT NOT NULL,
            label TEXT NOT NULL,
            terms TEXT NOT NULL
        );

        CREATE TABLE vocab (
            term TEXT PRIMARY KEY,
            doc_freq INTEGER NOT NULL
        );
        """
    )


def _extract_vocab_tokens(text: str, vocab_counter: Counter) -> None:
    if not text:
        return
    seen_in_doc: Set[str] = set()
    for m in _VOCAB_TOKEN_RE.finditer(text):
        tok = m.group(0).lower().strip("'-")
        if len(tok) < 3 or tok in _STOPWORDS:
            continue
        seen_in_doc.add(tok)
    for tok in seen_in_doc:
        vocab_counter[tok] += 1


def build_search_index(
    app_dir: str,
    thematic_metadata_gz: str,
    output_gz_path: str,
    llm_overlay_path: Optional[str] = None,
    translations: Optional[Sequence[Tuple[str, str, str]]] = None,
) -> Dict[str, Any]:
    """Build the complete SQLite FTS5 search index and compress it with gzip."""
    catalog_dart = os.path.join(app_dir, "lib", "logic", "catalog", "library_catalog_data.dart")
    volume_metas, book_records = parse_library_catalog(catalog_dart)
    asset_to_meta: Dict[str, CatalogVolumeMeta] = {m.asset_path: m for m in volume_metas}
    book_id_to_saint: Dict[str, Optional[str]] = {}
    for br in book_records:
        book_id_to_saint[br["book_id"]] = br["author_saint_id"]
    for vm in volume_metas:
        if vm.volume_key:
            book_id_to_saint[vm.volume_key] = vm.author_saint_id
        # Also map JSON filename stem (e.g., baltimore_1) -> author_saint_id
        base_name = os.path.basename(vm.asset_path)
        stem = base_name[:-8] if base_name.endswith(".json.gz") else os.path.splitext(base_name)[0]
        book_id_to_saint.setdefault(stem, vm.author_saint_id)

    lectionary_tags = _load_lectionary_tags(
        os.path.join(app_dir, "assets", "bible", "lectionary.json")
    )
    llm_overlay = _load_llm_overlay(llm_overlay_path)

    # Index doctrinal loci by (book_abbrev, chapter, verse)
    loci_by_verse: Dict[Tuple[str, int, int], List[Any]] = {}
    for locus in BIBLE_DOCTRINAL_LOCI:
        for v in range(locus.start_verse, locus.end_verse + 1):
            loci_by_verse.setdefault((locus.book_abbrev, locus.chapter, v), []).append(locus)

    # Load compact thematic metadata (19,056 pre-processed Library passages)
    thematic_passages_raw: List[Dict[str, Any]] = []
    if os.path.exists(thematic_metadata_gz):
        with gzip.open(thematic_metadata_gz, "rt", encoding="utf-8") as f:
            thematic_passages_raw = json.load(f).get("passages", [])

    thematic_by_coords: Dict[Tuple[str, str, int], List[Dict[str, Any]]] = {}
    for tp in thematic_passages_raw:
        bid = tp["bookId"]
        sid = tp.get("resolvedSectionId") or tp["sectionId"]
        idx = int(tp.get("resolvedItemIndex", tp["itemIndex"]))
        thematic_by_coords.setdefault((bid, sid, idx), []).append(tp)

    with tempfile.TemporaryDirectory() as tmpdir:
        db_path = os.path.join(tmpdir, "search_index.db")
        conn = sqlite3.connect(db_path)
        _create_schema(conn)

        cur = conn.cursor()
        doc_id = 0
        vocab_counter: Counter = Counter()
        corpus_counts: Counter = Counter()

        def insert_doc(
            *,
            corpus: str,
            group_key: str,
            lang: str,
            translation: str,
            era: str,
            era_year: int,
            book_id: str,
            volume_key: Optional[str],
            asset_path: Optional[str],
            section_id: Optional[str],
            chapter: Optional[int],
            verse: Optional[int],
            question_number: Optional[int],
            title: str,
            subtitle: str,
            body: str,
            summary: str,
            key_excerpt: str,
            primary_theme: Optional[str],
            secondary_themes: Sequence[str],
            author_saint_id: Optional[str],
            fts_themes: str,
            fts_synonyms: str,
            fts_citations: str,
            index_vocab: bool = False,
        ) -> int:
            nonlocal doc_id
            doc_id += 1
            sec_str = ",".join(secondary_themes) if secondary_themes else ""
            cur.execute(
                """
                INSERT INTO docs (
                    doc_id, corpus, group_key, lang, translation, era, era_year,
                    book_id, volume_key, asset_path, section_id, chapter, verse,
                    question_number, title, subtitle, body, summary, key_excerpt,
                    primary_theme, secondary_themes, author_saint_id
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    doc_id, corpus, group_key, lang, translation, era, era_year,
                    book_id, volume_key, asset_path, section_id, chapter, verse,
                    question_number, title, subtitle, body, summary, key_excerpt,
                    primary_theme, sec_str, author_saint_id,
                ),
            )
            cur.execute(
                """
                INSERT INTO docs_fts(rowid, title, body, summary, themes, synonyms, citations)
                VALUES (?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    doc_id,
                    space_cjk_for_fts(title),
                    space_cjk_for_fts(body),
                    space_cjk_for_fts(summary),
                    fts_themes,
                    fts_synonyms,
                    fts_citations,
                ),
            )
            corpus_counts[corpus] += 1
            if index_vocab:
                _extract_vocab_tokens(f"{title} {body} {summary}", vocab_counter)
            return doc_id

        # ------------------------------------------------------------------
        # 1. Synonym Rings Table
        # ------------------------------------------------------------------
        for ring_idx, ring in enumerate(CATHOLIC_SYNONYM_RINGS, start=1):
            cur.execute(
                "INSERT INTO synonym_rings(ring_id, canonical, label, terms) VALUES (?, ?, ?, ?)",
                (ring_idx, ring.canonical, ring.label, "|".join(ring.terms)),
            )
            for term in ring.terms:
                _extract_vocab_tokens(term, vocab_counter)

        # ------------------------------------------------------------------
        # 2. Library Books (OneBox jump cards) & Themes (OneBox jump cards)
        # ------------------------------------------------------------------
        for br in book_records:
            syn = compute_synonym_terms(f"{br['title']} {br['description']}")
            insert_doc(
                corpus="book",
                group_key=f"book:{br['book_id']}",
                lang="en",
                translation="en",
                era=br["era_bucket"],
                era_year=br["era_year"],
                book_id=br["book_id"],
                volume_key=None,
                asset_path=br["default_asset"],
                section_id=None,
                chapter=None,
                verse=None,
                question_number=None,
                title=br["title"],
                subtitle=f"{br['author']} · {br['era_label']}".strip(" ·"),
                body=br["description"],
                summary=br["subtitle"],
                key_excerpt="",
                primary_theme=None,
                secondary_themes=(),
                author_saint_id=br["author_saint_id"],
                fts_themes=br["category"],
                fts_synonyms=syn,
                fts_citations="",
                index_vocab=True,
            )

        for theme_id, theme_title in THEME_TITLES.items():
            syn = compute_synonym_terms(theme_title)
            insert_doc(
                corpus="theme",
                group_key=f"theme:{theme_id}",
                lang="en",
                translation="en",
                era="liturgy",
                era_year=0,
                book_id=theme_id,
                volume_key=None,
                asset_path=None,
                section_id=None,
                chapter=None,
                verse=None,
                question_number=None,
                title=theme_title,
                subtitle="Doctrinal Theme",
                body=theme_title,
                summary="",
                key_excerpt="",
                primary_theme=theme_id,
                secondary_themes=(),
                author_saint_id=None,
                fts_themes=theme_title,
                fts_synonyms=syn,
                fts_citations="",
                index_vocab=True,
            )

        # ------------------------------------------------------------------
        # 3. Library Passages (122 JSONs) + Thematic Linkage + Citations
        # ------------------------------------------------------------------
        library_doc_id_by_coords: Dict[Tuple[str, str, int], int] = {}
        catechism_json_dir = os.path.join(app_dir, "assets", "catechism", "json")
        library_json_paths = sorted(
            glob.glob(os.path.join(catechism_json_dir, "*.json"))
            + glob.glob(os.path.join(catechism_json_dir, "*.json.gz"))
        )
        for json_path in library_json_paths:
            rel_asset = os.path.relpath(json_path, app_dir).replace("\\", "/")
            if json_path.endswith(".gz"):
                with gzip.open(json_path, "rt", encoding="utf-8") as f:
                    book_data = json.load(f)
            else:
                with open(json_path, "r", encoding="utf-8") as f:
                    book_data = json.load(f)

            base_name = os.path.basename(json_path)
            fallback_stem = (
                base_name[:-8]
                if base_name.endswith(".json.gz")
                else os.path.splitext(base_name)[0]
            )
            raw_book_id = book_data.get("bookId") or fallback_stem
            meta = asset_to_meta.get(rel_asset)

            canonical_book_id = meta.book_id if meta else raw_book_id
            book_title = book_data.get("title") or (meta.book_title if meta else raw_book_id)
            author = book_data.get("author") or (meta.author if meta else "")
            era_bucket = meta.era_bucket if meta else "modern"
            era_year = meta.era_year if meta else 1900
            volume_key = meta.volume_key if meta else None
            author_saint_id = meta.author_saint_id if meta else book_id_to_saint.get(raw_book_id)

            for sec_idx, sec in enumerate(book_data.get("sections", [])):
                sec_id = sec.get("id", "")
                sec_title = sec.get("title", "")
                for item_idx, item in enumerate(sec.get("content", [])):
                    item_type = item.get("type", "paragraph")
                    q_num = (
                        item.get("questionNumber")
                        if item_type == "qa"
                        else item.get("articleNumber")
                    )
                    if item_type == "qa":
                        q_text = item.get("question") or ""
                        a_text = item.get("answer") or ""
                        exp_text = item.get("explanation") or ""
                        body_text = f"Q. {q_num} {q_text} A. {a_text}"
                        if exp_text:
                            body_text += f" {exp_text}"
                    else:
                        body_text = (item.get("text") or "").strip()

                    if not body_text:
                        continue

                    tp_list = thematic_by_coords.get((raw_book_id, sec_id, item_idx), [])
                    tp_first = tp_list[0] if tp_list else None
                    group_key = f"lib:{canonical_book_id}:{volume_key or ''}:{sec_id}:{item_idx}"
                    overlay = llm_overlay.get(group_key) or {}

                    primary_theme = overlay.get("primaryTheme") or (tp_first.get("primaryTheme") if tp_first else None)
                    seen_sec: List[str] = []
                    if overlay.get("secondaryThemes"):
                        seen_sec.extend(overlay["secondaryThemes"])
                    else:
                        for tp_item in tp_list:
                            pt = tp_item.get("primaryTheme")
                            if pt and pt != primary_theme and pt not in seen_sec:
                                seen_sec.append(pt)
                            for st in tp_item.get("secondaryThemes", []):
                                if st != primary_theme and st not in seen_sec:
                                    seen_sec.append(st)
                    secondary_themes = seen_sec

                    if overlay.get("oneSentenceSummary"):
                        summary = overlay["oneSentenceSummary"]
                    else:
                        summaries = [
                            tp_item.get("oneSentenceSummary", "").strip()
                            for tp_item in tp_list
                            if tp_item.get("oneSentenceSummary", "").strip()
                        ]
                        summary = " ".join(dict.fromkeys(summaries))
                    key_excerpt = overlay.get("keyExcerpt") or (tp_first.get("keyExcerpt", "") if tp_first else "")

                    theme_names: List[str] = []
                    if primary_theme and primary_theme in THEME_TITLES:
                        theme_names.append(THEME_TITLES[primary_theme])
                    for st in secondary_themes:
                        if st in THEME_TITLES:
                            theme_names.append(THEME_TITLES[st])
                    fts_themes = " ".join(theme_names)

                    syn_terms = compute_synonym_terms(f"{sec_title} {body_text} {summary} {fts_themes}")
                    if overlay.get("synonyms"):
                        syn_terms = f"{syn_terms} {' '.join(overlay['synonyms'])}".strip()

                    citations = extract_scripture_citations(body_text)
                    citation_tokens = " ".join(
                        f"{ab} {ch}:{vs}" if vs is not None else f"{ab} {ch}"
                        for ab, ch, vs in citations
                    )

                    if item_type == "qa" and q_num is not None:
                        doc_title = f"{book_title} — Q. {q_num}"
                    elif sec_title:
                        doc_title = f"{book_title} — {sec_title}"
                    else:
                        doc_title = book_title

                    inserted_id = insert_doc(
                        corpus="library",
                        group_key=group_key,
                        lang="en",
                        translation="en",
                        era=era_bucket,
                        era_year=era_year,
                        book_id=canonical_book_id,
                        volume_key=volume_key,
                        asset_path=rel_asset,
                        section_id=sec_id,
                        chapter=sec_idx,
                        verse=item_idx,
                        question_number=int(q_num) if q_num is not None else None,
                        title=doc_title,
                        subtitle=author,
                        body=body_text,
                        summary=summary,
                        key_excerpt=key_excerpt,
                        primary_theme=primary_theme,
                        secondary_themes=secondary_themes,
                        author_saint_id=author_saint_id,
                        fts_themes=fts_themes,
                        fts_synonyms=syn_terms,
                        fts_citations=citation_tokens,
                        index_vocab=True,
                    )
                    library_doc_id_by_coords[(raw_book_id, sec_id, item_idx)] = inserted_id

                    for ab, ch, vs in citations:
                        cur.execute(
                            "INSERT INTO bible_citations(book_abbrev, chapter, verse, doc_id) VALUES (?, ?, ?, ?)",
                            (ab, ch, vs, inserted_id),
                        )

        # Populate `thematic_passages` and `thematic_passage_themes` (replacing thematic_index.json).
        # Each passage preserves its own exact key_excerpt and one_sentence_summary because
        # multiple thematic quotes can share a single long Library paragraph (`doc_id`).
        for tp_idx, tp in enumerate(thematic_passages_raw, start=1):
            raw_bid = tp["bookId"]
            resolved_sid = tp.get("resolvedSectionId") or tp["sectionId"]
            resolved_idx = int(tp.get("resolvedItemIndex", tp["itemIndex"]))
            linked_doc_id = library_doc_id_by_coords.get((raw_bid, resolved_sid, resolved_idx))
            fallback_text = tp.get("fallbackFullText") if linked_doc_id is None else None
            sec_themes = tp.get("secondaryThemes", [])
            saint_id = book_id_to_saint.get(raw_bid)

            cur.execute(
                """
                INSERT INTO thematic_passages (
                    id, doc_id, book_id, book_title, author, section_id,
                    section_title, item_index, question_number, primary_theme,
                    secondary_themes, key_excerpt, one_sentence_summary,
                    fallback_full_text, author_saint_id
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    tp_idx,
                    linked_doc_id,
                    raw_bid,
                    tp.get("bookTitle", ""),
                    tp.get("author", ""),
                    tp.get("sectionId", ""),
                    tp.get("sectionTitle", ""),
                    int(tp.get("itemIndex", 0)),
                    tp.get("questionNumber"),
                    tp.get("primaryTheme", "theology.trinity"),
                    json.dumps(sec_themes, separators=(",", ":")),
                    tp.get("keyExcerpt", ""),
                    tp.get("oneSentenceSummary", ""),
                    fallback_text,
                    saint_id,
                ),
            )
            seen_themes = {tp.get("primaryTheme", "theology.trinity")}
            for st in sec_themes:
                seen_themes.add(st)
            for th in seen_themes:
                cur.execute(
                    "INSERT INTO thematic_passage_themes(passage_id, theme_id) VALUES (?, ?)",
                    (tp_idx, th),
                )

        # ------------------------------------------------------------------
        # 4. Bible Verses (All 7 bundled translations)
        # ------------------------------------------------------------------
        book_info_by_abbrev = {
            abbrev: (bnum, bname, test)
            for bnum, bname, abbrev, test in CATHOLIC_BIBLE_BOOKS
        }
        active_translations = translations or BIBLE_TRANSLATION_SPECS

        for folder, trans_code, lang_code in active_translations:
            usfm_dir = os.path.join(app_dir, "assets", "bible", folder, "usfm")
            if not os.path.isdir(usfm_dir):
                continue
            is_primary_en = trans_code == "cpdv"
            for usfm_path in sorted(glob.glob(os.path.join(usfm_dir, "*.usfm"))):
                basename = os.path.basename(usfm_path)
                parts = basename.split("-")
                if len(parts) < 2:
                    continue
                abbrev = parts[1].upper()
                info = book_info_by_abbrev.get(abbrev)
                if not info:
                    continue
                bnum, bname, testament = info
                era_year = _OT_ERA_YEAR + bnum if testament == "OT" else _NT_ERA_YEAR + (bnum - 46)

                with open(usfm_path, "r", encoding="utf-8") as f:
                    verses = parse_usfm_verses(f.read())

                for chap, vnum, vtext in verses:
                    group_key = f"bible:{abbrev}:{chap}:{vnum}"
                    primary_theme: Optional[str] = None
                    sec_themes_list: List[str] = []
                    summary = ""
                    fts_themes = ""
                    syn_terms = ""

                    if is_primary_en:
                        loci = loci_by_verse.get((abbrev, chap, vnum), ())
                        lec = lectionary_tags.get((abbrev, chap, vnum), ())
                        overlay = llm_overlay.get(group_key) or {}

                        primary_theme = overlay.get("primaryTheme") or (loci[0].primary_theme if loci else None)
                        if overlay.get("secondaryThemes"):
                            sec_themes_list.extend(overlay["secondaryThemes"])
                        else:
                            for loc in loci:
                                sec_themes_list.extend(loc.secondary_themes)

                        summary_parts: List[str] = []
                        if overlay.get("oneSentenceSummary"):
                            summary_parts.append(overlay["oneSentenceSummary"])
                        elif loci:
                            summary_parts.append(f"{loci[0].title}: {loci[0].summary}")
                        if lec:
                            summary_parts.append("Lectionary: " + ", ".join(lec))
                        summary = " · ".join(summary_parts)

                        theme_names = [
                            THEME_TITLES[t]
                            for t in ([primary_theme] + sec_themes_list)
                            if t and t in THEME_TITLES
                        ]
                        if loci:
                            theme_names.append(loci[0].title)
                        fts_themes = " ".join(theme_names)

                        syn_terms = compute_synonym_terms(f"{vtext} {summary} {fts_themes}")
                        if overlay.get("synonyms"):
                            syn_terms = f"{syn_terms} {' '.join(overlay['synonyms'])}".strip()
                    elif trans_code == "drc":
                        # Only add lightweight archaic-to-modern bridges on DRC
                        syn_terms = compute_synonym_terms(vtext, archaic_only=True)

                    ref_citation = f"{abbrev} {chap}:{vnum}" if is_primary_en else ""
                    insert_doc(
                        corpus="bible",
                        group_key=group_key,
                        lang=lang_code,
                        translation=trans_code,
                        era="scripture",
                        era_year=era_year,
                        book_id=abbrev,
                        volume_key=None,
                        asset_path=None,
                        section_id=None,
                        chapter=chap,
                        verse=vnum,
                        question_number=None,
                        title=f"{bname} {chap}:{vnum}",
                        subtitle=f"{trans_code.upper()} · {testament}",
                        body=vtext,
                        summary=summary,
                        key_excerpt="",
                        primary_theme=primary_theme,
                        secondary_themes=sec_themes_list,
                        author_saint_id=None,
                        fts_themes=fts_themes,
                        fts_synonyms=syn_terms,
                        fts_citations=ref_citation,
                        index_vocab=is_primary_en,
                    )

        # ------------------------------------------------------------------
        # 5. Prayers (All 37 prayers across every bundled language)
        # ------------------------------------------------------------------
        prayers_path = os.path.join(app_dir, "assets", "prayers.json")
        if os.path.exists(prayers_path):
            with open(prayers_path, "r", encoding="utf-8") as f:
                prayers = json.load(f)
            for prayer in prayers:
                pid = prayer.get("id", "")
                default_title = prayer.get("default_title", pid)
                category = prayer.get("category", "")
                raw_translations = prayer.get("translations") or {}
                lang_entries: List[Tuple[str, Dict[str, Any]]] = []
                if isinstance(raw_translations, dict):
                    for lang_name, versions in sorted(raw_translations.items()):
                        if isinstance(versions, list):
                            for ver in versions:
                                if isinstance(ver, dict):
                                    lang_entries.append((str(lang_name).lower(), ver))
                        elif isinstance(versions, dict):
                            lang_entries.append((str(lang_name).lower(), versions))
                elif isinstance(raw_translations, list):
                    for ver in raw_translations:
                        if isinstance(ver, dict):
                            lang_entries.append((str(ver.get("language") or "english").lower(), ver))

                for lang, t in lang_entries:
                    title = t.get("title") or default_title
                    body = (t.get("text") or "").strip()
                    history = (t.get("history_origin") or t.get("historyOrigin") or "").strip()
                    if not body:
                        continue
                    syn_terms = compute_synonym_terms(f"{title} {default_title} {body} {history}")
                    insert_doc(
                        corpus="prayer",
                        group_key=f"prayer:{pid}",
                        lang=lang,
                        translation=lang,
                        era="liturgy",
                        era_year=300,
                        book_id=pid,
                        volume_key=None,
                        asset_path=None,
                        section_id=None,
                        chapter=int(prayer.get("default_order") or 0),
                        verse=None,
                        question_number=None,
                        title=title,
                        subtitle=f"{category} · {lang.title()}".strip(" ·"),
                        body=body,
                        summary=history,
                        key_excerpt="",
                        primary_theme=None,
                        secondary_themes=(),
                        author_saint_id=None,
                        fts_themes=f"{category} {default_title}",
                        fts_synonyms=syn_terms,
                        fts_citations="",
                        index_vocab=(lang in ("en", "english")),
                    )

        # ------------------------------------------------------------------
        # 6. Saints (All 223 saints)
        # ------------------------------------------------------------------
        saints_path = os.path.join(app_dir, "assets", "saints.json")
        if os.path.exists(saints_path):
            with open(saints_path, "r", encoding="utf-8") as f:
                saints = json.load(f)
            for saint in saints:
                sid = saint.get("id", "")
                name = saint.get("name", sid)
                summary = (saint.get("summary") or "").strip()
                patronage = saint.get("patronage") or []
                categories = saint.get("categories") or []
                feast_day = saint.get("feastDay") or ""
                death_str = str(saint.get("deathDate") or "")
                era_bucket, era_year = parse_era_year_and_bucket(death_str)
                is_doctor = bool(saint.get("isDoctor"))
                nationality = saint.get("nationality") or ""
                profession = saint.get("profession") or ""

                subtitle_parts = []
                if feast_day:
                    subtitle_parts.append(f"Feast: {feast_day}")
                if is_doctor:
                    subtitle_parts.append("Doctor of the Church")
                elif categories:
                    subtitle_parts.append(", ".join(categories[:2]))
                subtitle = " · ".join(subtitle_parts)

                pat_str = ", ".join(patronage)
                cat_str = ", ".join(categories)
                body_parts = [p for p in [summary, f"Patronage: {pat_str}" if pat_str else ""] if p]
                body = "\n".join(body_parts) or name
                syn_terms = compute_synonym_terms(f"{name} {cat_str} {pat_str} {summary}")

                insert_doc(
                    corpus="saint",
                    group_key=f"saint:{sid}",
                    lang="en",
                    translation="en",
                    era=era_bucket,
                    era_year=era_year,
                    book_id=sid,
                    volume_key=None,
                    asset_path=None,
                    section_id=None,
                    chapter=None,
                    verse=None,
                    question_number=None,
                    title=name,
                    subtitle=subtitle,
                    body=body,
                    summary=summary,
                    key_excerpt=pat_str,
                    primary_theme=None,
                    secondary_themes=(),
                    author_saint_id=sid,
                    fts_themes=f"{cat_str} {profession} {nationality} {'Doctor of the Church' if is_doctor else ''}".strip(),
                    fts_synonyms=syn_terms,
                    fts_citations="",
                    index_vocab=True,
                )

        # ------------------------------------------------------------------
        # 7. Domain Vocabulary Table (Top 8,000 terms for offline "Did you mean?")
        # ------------------------------------------------------------------
        for term, freq in vocab_counter.most_common(8000):
            cur.execute("INSERT OR IGNORE INTO vocab(term, doc_freq) VALUES (?, ?)", (term, freq))

        # Optimize FTS5 & store deterministic metadata
        cur.execute("INSERT INTO docs_fts(docs_fts) VALUES('optimize')")

        # Compute deterministic hash over counts + schema version
        content_sig = json.dumps(
            {
                "schema_version": SCHEMA_VERSION,
                "total_docs": doc_id,
                "corpus_counts": dict(sorted(corpus_counts.items())),
                "thematic_count": len(thematic_passages_raw),
            },
            sort_keys=True,
        )
        index_hash = hashlib.sha256(content_sig.encode("utf-8")).hexdigest()[:16]

        meta_rows = [
            ("schema_version", str(SCHEMA_VERSION)),
            ("index_hash", index_hash),
            ("total_docs", str(doc_id)),
            ("thematic_passages_count", str(len(thematic_passages_raw))),
            ("corpus_counts", json.dumps(dict(sorted(corpus_counts.items())))),
        ]
        cur.executemany("INSERT INTO meta(key, value) VALUES (?, ?)", meta_rows)
        conn.commit()
        conn.execute("VACUUM")
        conn.close()

        raw_size = os.path.getsize(db_path)
        os.makedirs(os.path.dirname(output_gz_path), exist_ok=True)
        with open(db_path, "rb") as src_f:
            with open(output_gz_path, "wb") as raw_out:
                with gzip.GzipFile(filename="", mode="wb", fileobj=raw_out, compresslevel=9, mtime=0) as gz:
                    while True:
                        chunk = src_f.read(1024 * 1024)
                        if not chunk:
                            break
                        gz.write(chunk)

        gz_size = os.path.getsize(output_gz_path)

    return {
        "schema_version": SCHEMA_VERSION,
        "index_hash": index_hash,
        "total_docs": doc_id,
        "corpus_counts": dict(corpus_counts),
        "thematic_passages": len(thematic_passages_raw),
        "raw_bytes": raw_size,
        "gz_bytes": gz_size,
    }


def main(argv: Optional[Sequence[str]] = None) -> int:
    parser = argparse.ArgumentParser(description="Build prebuilt Twelve Stars SQLite FTS5 search index.")
    parser.add_argument(
        "--app-dir",
        default=os.path.abspath(os.path.join(_SCRIPT_DIR, "..", "..")),
        help="Path to the Flutter app/ directory.",
    )
    parser.add_argument(
        "--thematic-metadata",
        default=os.path.join(_SCRIPT_DIR, "thematic_metadata.json.gz"),
        help="Path to compact thematic_metadata.json.gz.",
    )
    parser.add_argument(
        "--llm-overlay",
        default=os.path.join(_SCRIPT_DIR, "llm_enrichment_overlay.json.gz"),
        help="Optional path to offline LLM enrichment JSON/JSON.GZ overlay.",
    )
    parser.add_argument(
        "--output",
        default=None,
        help="Output .db.gz path (defaults to <app-dir>/assets/search_index.db.gz).",
    )
    args = parser.parse_args(argv)

    out_path = args.output or os.path.join(args.app_dir, "assets", "search_index.db.gz")
    stats = build_search_index(
        app_dir=args.app_dir,
        thematic_metadata_gz=args.thematic_metadata,
        output_gz_path=out_path,
        llm_overlay_path=args.llm_overlay if os.path.exists(args.llm_overlay) else None,
    )
    print(
        f"Built {out_path}\n"
        f"  hash={stats['index_hash']} total_docs={stats['total_docs']} "
        f"thematic={stats['thematic_passages']}\n"
        f"  corpora={stats['corpus_counts']}\n"
        f"  raw={stats['raw_bytes'] / (1024 * 1024):.2f} MB -> "
        f"gz={stats['gz_bytes'] / (1024 * 1024):.2f} MB"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
