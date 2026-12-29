#!/usr/bin/env python3
"""Build Flavius Josephus's *Antiquities of the Jews* (Trans. William Whiston, 1737).

Public Domain source: Project Gutenberg EBook #2848 (HTML edition).
Generates 20 deterministic gzipped offline Library assets:
  app/assets/catechism/json/josephus_antiquities_book1.json.gz
  ...
  app/assets/catechism/json/josephus_antiquities_book20.json.gz

Usage:
    python3 app/tool/library/build_josephus_antiquities.py [--input HTML_PATH]
"""

from __future__ import annotations

import argparse
import gzip
import html
import json
import os
import re
import urllib.request
from typing import Any, Dict, List, Optional, Tuple

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
APP_DIR = os.path.abspath(os.path.join(SCRIPT_DIR, "..", ".."))
OUT_DIR = os.path.join(APP_DIR, "assets", "catechism", "json")

GUTENBERG_URL = "https://www.gutenberg.org/files/2848/2848-h/2848-h.htm"

_ROMAN_TO_INT = {
    "I": 1,
    "II": 2,
    "III": 3,
    "IV": 4,
    "V": 5,
    "VI": 6,
    "VII": 7,
    "VIII": 8,
    "IX": 9,
    "X": 10,
    "XI": 11,
    "XII": 12,
    "XIII": 13,
    "XIV": 14,
    "XV": 15,
    "XVI": 16,
    "XVII": 17,
    "XVIII": 18,
    "XIX": 19,
    "XX": 20,
}

# Match inline footnote anchors like <a href="#link18note-9" ...><small>9</small></a>
_FOOTNOTE_ANCHOR_RE = re.compile(
    r'<a\b[^>]*href=["\']#[^"\']*note[^"\']*["\'][^>]*>.*?</a>',
    re.I | re.S,
)
_INLINE_BRACKET_FN_RE = re.compile(r"\s*\[\d+\]")
_TAG_RE = re.compile(r"<[^>]+>")
_WS_RE = re.compile(r"\s+")
_BOOK_HDR_RE = re.compile(r"^BOOK\s+([IVX]+)\.\s*(.*)$", re.I)
_CHAPTER_HDR_RE = re.compile(r"^CHAPTER\s+(\d+)\.?\s*(.*)$", re.I)

# Block-level element scanner for h2, h3, and p elements
_BLOCK_RE = re.compile(r"<(h2|h3|p)\b([^>]*)>(.*?)</\1>", re.I | re.S)


def _clean_html_text(fragment: str) -> str:
    """Strips inline footnote anchors, bracketed [N] refs, HTML tags, and normalizes whitespace."""
    cleaned = _FOOTNOTE_ANCHOR_RE.sub("", fragment)
    cleaned = _TAG_RE.sub(" ", cleaned)
    cleaned = html.unescape(cleaned)
    cleaned = cleaned.replace("\u00a0", " ")
    cleaned = _INLINE_BRACKET_FN_RE.sub("", cleaned)
    # Normalize spaces before punctuation that can remain after stripping footnote anchors
    cleaned = _WS_RE.sub(" ", cleaned).strip()
    cleaned = re.sub(r"\s+([,.;:?!])", r"\1", cleaned)
    return cleaned


def _is_subtitle_continuation(section: Dict[str, Any], text: str) -> bool:
    """Detects Gutenberg chapter-subtitle lines accidentally split into the first <p>."""
    if section["content"]:
        return False
    # Never fold numbered body paragraphs like "1. ..."
    if re.match(r"^\d+\.\s", text):
        return False
    subtitle = section.get("subtitle", "").strip()
    if subtitle and subtitle[-1] not in ".?!":
        return True
    # Title-case trailing subtitle clause like "Also Concerning Antiochus Grypus..."
    if text.startswith("Also Concerning ") or text.startswith("Concerning "):
        return True
    return False


def _parse_books(raw_html: str) -> Dict[int, Dict[str, Any]]:
    """Parses the Gutenberg HTML into Books 1..20 with sections and paragraphs."""
    # Start after the main CONTENTS section (at the actual PREFACE heading)
    preface_match = re.search(
        r"<h2\b[^>]*>\s*PREFACE\b.*?</h2>", raw_html, re.I | re.S
    )
    if not preface_match:
        raise ValueError("Could not locate PREFACE <h2> in Josephus HTML")
    body = raw_html[preface_match.start() :]

    # Stop before Project Gutenberg footer if present
    footer_idx = body.find("*** END OF THE PROJECT GUTENBERG")
    if footer_idx != -1:
        body = body[:footer_idx]

    books: Dict[int, Dict[str, Any]] = {}
    preface_paragraphs: List[str] = []

    current_book: Optional[int] = None
    current_section: Optional[Dict[str, Any]] = None
    in_preface = False
    in_footnotes = False
    pending_bare_chapter: Optional[int] = None

    for m in _BLOCK_RE.finditer(body):
        tag = m.group(1).lower()
        attrs = m.group(2)
        inner = m.group(3)

        # Skip TOC paragraphs and book-level TOC heading links (after stripping
        # footnote anchors so real chapter headings with inline footnotes are kept!)
        if 'class="toc"' in attrs or "class='toc'" in attrs:
            continue
        if tag == "h3":
            inner_without_footnotes = _FOOTNOTE_ANCHOR_RE.sub("", inner)
            if re.search(r'<a\b[^>]*href=', inner_without_footnotes, re.I):
                continue

        text = _clean_html_text(inner)
        if not text:
            continue

        if tag == "h2":
            upper = text.upper()
            if upper.startswith("PREFACE"):
                in_preface = True
                in_footnotes = False
            elif upper.startswith("FOOTNOTES"):
                in_preface = False
                in_footnotes = True
            continue

        if tag == "h3":
            upper = text.upper()
            if upper.startswith("FOOTNOTES"):
                in_footnotes = True
                pending_bare_chapter = None
                continue

            book_m = _BOOK_HDR_RE.match(text)
            if book_m:
                roman = book_m.group(1).upper()
                book_num = _ROMAN_TO_INT.get(roman)
                if book_num is None:
                    raise ValueError(f"Unexpected Roman numeral in book header: {text}")
                in_preface = False
                in_footnotes = False
                pending_bare_chapter = None
                current_book = book_num
                current_section = None
                books[book_num] = {
                    "bookNumber": book_num,
                    "roman": roman,
                    "interval": book_m.group(2).strip(),
                    "sections": [],
                }
                continue

            chap_m = _CHAPTER_HDR_RE.match(text)
            if chap_m and current_book is not None:
                in_footnotes = False
                chap_num = int(chap_m.group(1))
                subtitle = chap_m.group(2).strip()
                if not subtitle:
                    # Handle Gutenberg quirk where CHAPTER 3 and its subtitle are in two consecutive <h3> tags
                    pending_bare_chapter = chap_num
                    current_section = {
                        "id": f"sec_josephus_antiquities_b{current_book}_{chap_num}",
                        "title": f"Chapter {chap_num}",
                        "subtitle": "",
                        "content": [],
                    }
                    books[current_book]["sections"].append(current_section)
                else:
                    pending_bare_chapter = None
                    current_section = {
                        "id": f"sec_josephus_antiquities_b{current_book}_{chap_num}",
                        "title": f"Chapter {chap_num}",
                        "subtitle": subtitle,
                        "content": [],
                    }
                    books[current_book]["sections"].append(current_section)
                continue

            if pending_bare_chapter is not None and current_section is not None:
                current_section["subtitle"] = text
                pending_bare_chapter = None
                continue

            continue

        # Paragraph <p>
        if in_footnotes:
            continue
        if in_preface:
            preface_paragraphs.append(text)
            continue
        if current_book is not None and current_section is not None:
            # Skip bare anchor-only or decorative divider paragraphs
            if re.fullmatch(r"[\*\-\s_]+", text):
                continue
            if _is_subtitle_continuation(current_section, text):
                existing = current_section.get("subtitle", "").strip()
                current_section["subtitle"] = (
                    f"{existing} {text}".strip() if existing else text
                )
                continue
            current_section["content"].append({"type": "text", "text": text})

    # Prepend Preface to Book 1
    if 1 in books and preface_paragraphs:
        books[1]["sections"].insert(
            0,
            {
                "id": "sec_josephus_antiquities_b1_preface",
                "title": "Preface",
                "subtitle": "Introduction by Flavius Josephus",
                "content": [{"type": "text", "text": p} for p in preface_paragraphs],
            },
        )

    return books


def _verify_contiguous_chapters(book_num: int, sections: List[Dict[str, Any]]) -> None:
    """Asserts chapter sections are strictly contiguous 1..N with no dropped or merged chapters."""
    chapter_nums: List[int] = []
    for sec in sections:
        if sec["id"].endswith("_preface"):
            continue
        m = re.match(r"^Chapter (\d+)$", sec["title"])
        if not m:
            raise ValueError(
                f"Book {book_num} unexpected section title: {sec['title']!r}"
            )
        chapter_nums.append(int(m.group(1)))
    expected = list(range(1, len(chapter_nums) + 1))
    if chapter_nums != expected:
        raise ValueError(
            f"Book {book_num} non-contiguous chapters: got {chapter_nums}, expected {expected}"
        )


def build_all(raw_html: str, out_dir: str = OUT_DIR) -> List[Tuple[int, str, int, int]]:
    """Generates all 20 gzipped JSON assets and returns summary stats."""
    os.makedirs(out_dir, exist_ok=True)
    books = _parse_books(raw_html)
    if len(books) != 20:
        raise ValueError(f"Expected 20 books, got {len(books)}: {sorted(books.keys())}")

    stats: List[Tuple[int, str, int, int]] = []
    for book_num in range(1, 21):
        b = books[book_num]
        sections = [s for s in b["sections"] if s["content"]]
        if not sections:
            raise ValueError(f"Book {book_num} produced zero non-empty sections")
        _verify_contiguous_chapters(book_num, sections)

        toc = [
            {
                "id": s["id"],
                "title": f"{s['title']}: {s['subtitle']}"
                if s.get("subtitle")
                else s["title"],
            }
            for s in sections
        ]

        payload = {
            "bookId": f"josephus_antiquities_book{book_num}",
            "title": f"Antiquities of the Jews: Book {b['roman']}",
            "subtitle": b["interval"] or "Translated by William Whiston (1737)",
            "author": "Flavius Josephus (Trans. William Whiston)",
            "verseSystem": "modern",
            "toc": toc,
            "sections": sections,
        }

        out_path = os.path.join(
            out_dir, f"josephus_antiquities_book{book_num}.json.gz"
        )
        raw_bytes = json.dumps(payload, ensure_ascii=False, separators=(",", ":")).encode(
            "utf-8"
        )
        # Use mtime=0 for deterministic gzip output
        with open(out_path, "wb") as f:
            with gzip.GzipFile(filename="", mode="wb", fileobj=f, mtime=0) as gz:
                gz.write(raw_bytes)

        para_count = sum(len(s["content"]) for s in sections)
        stats.append((book_num, out_path, len(sections), para_count))

    return stats


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--input",
        help="Optional local path to Gutenberg 2848-h.htm (downloads if omitted)",
    )
    parser.add_argument("--out-dir", default=OUT_DIR)
    args = parser.parse_args()

    if args.input and os.path.exists(args.input):
        with open(args.input, encoding="utf-8") as f:
            raw_html = f.read()
    else:
        req = urllib.request.Request(
            GUTENBERG_URL, headers={"User-Agent": "TwelveStarsLibraryBuilder/1.0"}
        )
        with urllib.request.urlopen(req, timeout=30) as resp:
            raw_html = resp.read().decode("utf-8")

    stats = build_all(raw_html, args.out_dir)
    total_bytes = sum(os.path.getsize(p) for _, p, _, _ in stats)
    total_sections = sum(sc for _, _, sc, _ in stats)
    total_paras = sum(pc for _, _, _, pc in stats)
    print(
        f"Built 20 Josephus Antiquities books: {total_sections} sections, "
        f"{total_paras} paragraphs, {total_bytes / 1024:.1f} KB gzipped total."
    )
    for num, path, sc, pc in stats:
        print(
            f"  Book {num:2d}: {sc:2d} sections, {pc:3d} paragraphs "
            f"({os.path.getsize(path) / 1024:.1f} KB)"
        )


if __name__ == "__main__":
    main()
