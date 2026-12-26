#!/usr/bin/env python3
"""Build verified pre-1931 Public Domain Catholic Classics (Milestone 3).

Generates clean, deterministic offline Library assets (15 files across 7 books):
  1. St. Thérèse of Lisieux — The Story of a Soul (Trans. T. N. Taylor, 1912)
       - therese_story_of_a_soul_autobiography.json
       - therese_story_of_a_soul_writings.json
  2. St. Catherine of Siena — The Dialogue (Trans. Algar Thorold, 1896)
       - catherine_dialogue_providence.json
       - catherine_dialogue_discretion.json
       - catherine_dialogue_prayer.json
       - catherine_dialogue_obedience.json
  3. St. Ignatius of Loyola — The Spiritual Exercises (Trans. E. Mullan, S.J., 1914)
       - ignatius_spiritual_exercises.json
  4. St. Thomas Aquinas — Summa Contra Gentiles (Trans. J. Rickaby, S.J., 1905)
       - summa_contra_gentiles_1.json.gz
       - summa_contra_gentiles_2.json.gz
       - summa_contra_gentiles_3.json.gz
       - summa_contra_gentiles_4.json.gz
  5. Dom Lorenzo Scupoli — The Spiritual Combat & Interior Peace (Rivingtons, 1875)
       - scupoli_spiritual_combat.json
       - scupoli_interior_peace.json
  6. G. K. Chesterton — Orthodoxy (1908)
       - chesterton_orthodoxy.json
  7. G. K. Chesterton — The Everlasting Man (1925)
       - chesterton_everlasting_man.json

Usage:
    python3 app/tool/library/build_pd_classics.py [--cache-dir DIR]
"""

from __future__ import annotations

import argparse
import gzip
import html
import json
import os
import re
import urllib.request
import xml.etree.ElementTree as ET
from html.parser import HTMLParser
from typing import Any, Dict, List, Optional, Tuple

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
APP_DIR = os.path.abspath(os.path.join(SCRIPT_DIR, "..", ".."))
OUT_DIR = os.path.join(APP_DIR, "assets", "catechism", "json")

SOURCES: Dict[str, str] = {
    "story_of_a_soul.html": "https://www.gutenberg.org/cache/epub/16772/pg16772-images.html",
    "catherine_dialog.xml": "https://ccel.org/ccel/c/catherine/dialog.xml",
    "ignatius_exercises.xml": "https://ccel.org/ccel/i/ignatius/exercises.xml",
    "aquinas_gentiles.xml": "https://ccel.org/ccel/a/aquinas/gentiles.xml",
    "chesterton_orthodoxy.html": "https://www.gutenberg.org/cache/epub/16769/pg16769-images.html",
    "chesterton_everlasting_man.html": "https://www.gutenberg.org/cache/epub/65688/pg65688-images.html",
    "scupoli_combat.html": "https://en.wikisource.org/wiki/The_Spiritual_Combat/The_Spiritual_Combat",
    "scupoli_peace.html": "https://en.wikisource.org/wiki/The_Spiritual_Combat/Interior_Peace",
}

_SMALL_WORDS = {
    "a", "an", "and", "as", "at", "but", "by", "for", "from", "in",
    "into", "nor", "of", "off", "on", "onto", "or", "per", "the", "to",
    "unto", "up", "upon", "via", "with", "within", "without",
}

_NON_ROMAN_WORDS = frozenset({
    "MIX", "CIVIL", "MILD", "DIM", "MID", "DID", "LID", "ILL", "LIVID",
})

_ROMAN_RE = re.compile(
    r"^(?:M{0,3})(?:CM|CD|D?C{0,3})(?:XC|XL|L?X{0,3})(?:IX|IV|V?I{0,3})$"
)

_DOTTED_INITIALISM_RE = re.compile(r"^(?:[A-Z]\.){2,}$")
_DROP_CAP_WORD_RE = re.compile(r"^([A-Z]{2,}(?:[’'][A-Z]+)?)([,;:]?\s+[A-Za-z])")
_INLINE_FN_REF_RE = re.compile(r"\[\d+\]")
_PAGE_REF_RE = re.compile(r"\(\s*p\.\s*\d+\s*\);?\s*", re.I)
_INLINE_PP_REF_RE = re.compile(r",\s*pp?\.\s*\d+(?:\s*[-–,]\s*\d+)*", re.I)
_BRACKET_PG_RE = re.compile(r"\[Pg\s*\d+\]\s*", re.I)
_UNDERSCORE_RULE_RE = re.compile(r"\s*_{3,}\s*")
_DOT_LEADER_RE = re.compile(r"\s*\.{4,}\s*")
_STRAY_ZERO_WIDTH_RE = re.compile(r"[\u200b\u200c\u200d\ufeff]")
_TRIPLE_DASH_RE = re.compile(r"\s*---\s*")
_DOUBLE_DASH_RE = re.compile(r"\s*--\s*")


def is_roman_numeral(token: str) -> bool:
    clean = token.strip(".,;:()[]—–-").upper()
    if not clean or clean in _NON_ROMAN_WORDS:
        return False
    return bool(_ROMAN_RE.match(clean))


def _is_shouting(text: str, *, min_letters: int = 1) -> bool:
    letters = [c for c in text if c.isalpha()]
    if len(letters) < min_letters:
        return False
    return sum(1 for c in letters if c.isupper()) / len(letters) > 0.70


def smart_title_case(text: str) -> str:
    """Convert ALL-CAPS headings to clean title case preserving Roman numerals & initialisms."""
    s = re.sub(r"\s+", " ", text).strip()
    if not s:
        return s
    if not _is_shouting(s):
        return s

    words = s.split(" ")
    out: List[str] = []
    for idx, w in enumerate(words):
        if _DOTTED_INITIALISM_RE.match(w.upper()):
            out.append(w.upper())
            continue
        if is_roman_numeral(w):
            out.append(w.upper())
            continue
        low = w.lower()
        prev_ends_colon = idx > 0 and out[-1].endswith((":", "—", "–", "."))
        if idx > 0 and idx < len(words) - 1 and not prev_ends_colon and low in _SMALL_WORDS:
            out.append(low)
        else:
            m = re.match(r'^(["\'(\[]*)(.+)$', low)
            if m:
                prefix, rest = m.group(1), m.group(2)
                titled = "-".join(
                    (part.upper() if is_roman_numeral(part) else (part[:1].upper() + part[1:]))
                    for part in rest.split("-")
                )
                out.append(prefix + titled)
            else:
                out.append(low[:1].upper() + low[1:])
    res = " ".join(out)
    return _normalize_french_catholic_names(res)


def _normalize_french_catholic_names(text: str) -> str:
    s = re.sub(r"\bSoeur\b", "Sœur", text)
    s = re.sub(r"\bTherese\b", "Thérèse", s)
    s = re.sub(r"\bCeline\b", "Céline", s)
    s = re.sub(r"\bAlencon\b", "Alençon", s)
    s = re.sub(r"\bZelie\b", "Zélie", s)
    s = re.sub(r"\bLeonie\b", "Léonie", s)
    s = re.sub(r"\bGuerin\b", "Guérin", s)
    s = re.sub(r"\bFrancoise\b", "Françoise", s)
    return s


def _fix_drop_cap_word(s: str) -> str:
    """Convert an ALL-CAPS opening drop-cap word (e.g. `ACCORDING to`, `GOD’S love`, `IF Wisdom`)."""
    m = _DROP_CAP_WORD_RE.match(s)
    if not m:
        return s
    word = m.group(1)
    base = re.split(r"[’']", word)[0]
    if is_roman_numeral(base) and base not in ("I",):
        return s
    # Lowercase everything after the first letter (preserving apostrophe + lowercase s)
    fixed = word[0] + word[1:].lower()
    return fixed + s[len(word):]


def clean_prose(
    raw: str,
    *,
    fix_drop_cap: bool = False,
    preserve_newlines: bool = False,
) -> str:
    """Normalize whitespace, dashes, zero-width spaces, and footnote markers."""
    if not raw:
        return ""
    s = html.unescape(raw)
    s = s.replace("\u00a0", " ")
    s = _STRAY_ZERO_WIDTH_RE.sub("", s)
    s = _BRACKET_PG_RE.sub("", s)
    s = _INLINE_FN_REF_RE.sub("", s)
    s = _UNDERSCORE_RULE_RE.sub(" ", s)
    s = _TRIPLE_DASH_RE.sub("—", s)
    s = _DOUBLE_DASH_RE.sub("—", s)

    if preserve_newlines:
        lines: List[str] = []
        for ln in s.splitlines():
            ln = re.sub(r"[ \t]+", " ", ln).strip()
            ln = re.sub(r"\s+([,;:.?!\)])", r"\1", ln)
            ln = _DOT_LEADER_RE.sub(" ", ln).strip()
            ln = re.sub(r"\(\s+", "(", ln)
            if ln:
                lines.append(ln)
        s = "\n".join(lines).strip()
    else:
        s = re.sub(r"\s+", " ", s).strip()
        s = re.sub(r"\s+([,;:.?!\)])", r"\1", s)
        s = re.sub(r"\(\s+", "(", s)

    if fix_drop_cap:
        s = _fix_drop_cap_word(s)
    return s.strip()


def _truncate_rubric(text: str, max_len: int = 105) -> Tuple[str, bool]:
    """Truncate a verbose medieval chapter rubric cleanly at a clause or word boundary."""
    clean = re.sub(r"\s+", " ", text).strip().rstrip(".")
    if len(clean) <= max_len:
        return clean, False
    # Prefer cutting at a semicolon or comma if within a natural window
    for sep in (";", ","):
        idx = clean.rfind(sep, 45, max_len)
        if idx > 0:
            return clean[:idx].rstrip(" ,;:") + "…", True
    cut = clean.rfind(" ", 45, max_len)
    if cut <= 0:
        cut = max_len
    return clean[:cut].rstrip(" ,;:") + "…", True


def thml_text(el: ET.Element) -> str:
    """Extract readable inline text from a CCEL ThML element, skipping <note>, <pb>, <insertIndex>."""
    parts: List[str] = []
    if el.text:
        parts.append(el.text)
    for child in el:
        if child.tag not in ("note", "pb", "insertIndex"):
            parts.append(thml_text(child))
        if child.tail:
            parts.append(child.tail)
    return "".join(parts)


def write_json_asset(filename: str, payload: Dict[str, Any], *, gzipped: bool = False) -> Tuple[int, int]:
    os.makedirs(OUT_DIR, exist_ok=True)
    out_path = os.path.join(OUT_DIR, filename)
    raw_bytes = (
        json.dumps(payload, ensure_ascii=False, separators=(",", ":"))
        if gzipped
        else json.dumps(payload, ensure_ascii=False, indent=2)
    ).encode("utf-8")
    if gzipped:
        with open(out_path, "wb") as raw_f:
            with gzip.GzipFile(filename="", mode="wb", fileobj=raw_f, compresslevel=9, mtime=0) as gz:
                gz.write(raw_bytes)
        return len(raw_bytes), os.path.getsize(out_path)
    with open(out_path, "wb") as f:
        f.write(raw_bytes)
    return len(raw_bytes), len(raw_bytes)


def ensure_sources(cache_dir: str) -> None:
    os.makedirs(cache_dir, exist_ok=True)
    for fname, url in SOURCES.items():
        dest = os.path.join(cache_dir, fname)
        if os.path.isfile(dest) and os.path.getsize(dest) > 1000:
            continue
        req = urllib.request.Request(
            url,
            headers={"User-Agent": "TwelveStarsLibraryBuilder/1.0 (+https://twelvestars.app)"},
        )
        with urllib.request.urlopen(req, timeout=30) as resp:
            data = resp.read()
        with open(dest, "wb") as f:
            f.write(data)


# ---------------------------------------------------------------------------
# Generic HTML block extractor (stdlib html.parser, zero external deps)
# ---------------------------------------------------------------------------

_VOID_TAGS = frozenset({
    "area", "base", "br", "col", "embed", "hr", "img", "input",
    "link", "meta", "param", "source", "track", "wbr",
})


class _BlockExtractor(HTMLParser):
    """Extract ordered block elements (h1-h6, p, li) skipping boilerplate and void tags."""

    def __init__(self, *, skip_classes: Tuple[str, ...] = (), root_id: Optional[str] = None):
        super().__init__(convert_charrefs=True)
        self.skip_classes = frozenset(skip_classes)
        self.root_id = root_id
        self.in_root = root_id is None
        self.root_depth = 0
        self.skip_depth = 0
        self.blocks: List[Tuple[str, str, str]] = []  # (tag, class_str, text)
        self._active_tag: Optional[str] = None
        self._active_cls: str = ""
        self._active_depth = 0
        self._buf: List[str] = []

    def _has_skip_class(self, cls: str) -> bool:
        if not cls or not self.skip_classes:
            return False
        tokens = set(cls.split())
        return bool(tokens & self.skip_classes)

    def handle_startendtag(self, tag: str, attrs: List[Tuple[str, Optional[str]]]) -> None:
        if tag == "br" and self.in_root and self.skip_depth == 0 and self._active_tag:
            self._buf.append("\n")

    def handle_starttag(self, tag: str, attrs: List[Tuple[str, Optional[str]]]) -> None:
        if tag in _VOID_TAGS:
            if tag == "br" and self.in_root and self.skip_depth == 0 and self._active_tag:
                self._buf.append("\n")
            return

        attr_map = dict(attrs)
        cls = (attr_map.get("class") or "").strip()
        el_id = (attr_map.get("id") or "").strip()

        if not self.in_root:
            if el_id == self.root_id:
                self.in_root = True
                self.root_depth = 1
            return
        elif self.root_id is not None:
            self.root_depth += 1

        if self.skip_depth > 0:
            self.skip_depth += 1
            return

        if tag in ("script", "style", "noscript", "sup", "nav", "header", "footer") or self._has_skip_class(cls):
            self.skip_depth = 1
            return

        if self._active_tag is not None:
            self._active_depth += 1
            return

        if tag in ("h1", "h2", "h3", "h4", "h5", "h6", "p", "li"):
            self._active_tag = tag
            self._active_cls = cls
            self._active_depth = 1
            self._buf = []

    def handle_endtag(self, tag: str) -> None:
        if tag in _VOID_TAGS:
            return
        if not self.in_root:
            return
        if self.root_id is not None:
            self.root_depth -= 1
            if self.root_depth <= 0:
                self.in_root = False

        if self.skip_depth > 0:
            self.skip_depth -= 1
            return

        if self._active_tag is not None:
            self._active_depth -= 1
            if self._active_depth <= 0:
                raw_text = "".join(self._buf)
                self.blocks.append((self._active_tag, self._active_cls, raw_text))
                self._active_tag = None
                self._active_cls = ""
                self._buf = []

    def handle_data(self, data: str) -> None:
        if self.in_root and self.skip_depth == 0 and self._active_tag is not None:
            self._buf.append(data)


def _strip_gutenberg_chrome(raw_html: str) -> str:
    start_m = re.search(r"\*\*\*\s*START OF (?:THE|THIS) PROJECT GUTENBERG EBOOK.*?\*\*\*", raw_html, re.I | re.S)
    if start_m:
        raw_html = raw_html[start_m.end():]
    end_m = re.search(r"\*\*\*\s*END OF (?:THE|THIS) PROJECT GUTENBERG EBOOK", raw_html, re.I)
    if end_m:
        raw_html = raw_html[:end_m.start()]
    return raw_html


def _finalize_book(
    *,
    book_id: str,
    title: str,
    subtitle: str,
    author: str,
    sections: List[Dict[str, Any]],
    verse_system: str = "vulgate",
) -> Dict[str, Any]:
    cleaned_sections = [s for s in sections if s["content"]]
    toc = [{"id": s["id"], "title": s["title"]} for s in cleaned_sections]
    return {
        "bookId": book_id,
        "title": title,
        "subtitle": subtitle,
        "author": author,
        "verseSystem": verse_system,
        "toc": toc,
        "sections": cleaned_sections,
    }


# ---------------------------------------------------------------------------
# 1. St. Thérèse of Lisieux — The Story of a Soul (Taylor, 1912)
# ---------------------------------------------------------------------------

def build_story_of_a_soul(cache_dir: str) -> List[Tuple[str, Dict[str, Any], bool]]:
    with open(os.path.join(cache_dir, "story_of_a_soul.html"), "r", encoding="utf-8", errors="replace") as f:
        raw = _strip_gutenberg_chrome(f.read())

    ext = _BlockExtractor(skip_classes=("pg-boilerplate", "pagenum", "footnote"))
    ext.feed(raw)

    blocks = ext.blocks
    start_idx = 0
    for i, (tag, _, text) in enumerate(blocks):
        t = clean_prose(text)
        if t.startswith("PROLOGUE: THE PARENTAGE"):
            start_idx = i
            break

    auto_sections: List[Dict[str, Any]] = []
    writings_sections: List[Dict[str, Any]] = []
    current_target = auto_sections
    current_sec: Optional[Dict[str, Any]] = None
    in_poems = False
    sec_counter = 0

    def start_section(sec_title: str, subtitle: str = "", *, poems: bool = False) -> None:
        nonlocal current_sec, sec_counter, in_poems
        sec_counter += 1
        in_poems = poems
        current_sec = {
            "id": f"sec_{sec_counter}",
            "title": sec_title,
            "subtitle": subtitle,
            "content": [],
        }
        current_target.append(current_sec)

    fn_para_re = re.compile(r"^\[\d+\]\s+")
    ch_heading_re = re.compile(r"^(CHAPTER\s+[IVX]+)\s+(.+)$")

    for tag, _, raw_text in blocks[start_idx:]:
        t = clean_prose(raw_text, preserve_newlines=(in_poems and tag not in ("h3", "h4", "h5")))
        if not t:
            continue
        is_heading_tag = tag in ("h3", "h4", "h5")
        # Preserve single-char Roman numeral letter headings (`I`, `V`, `X`), drop stray punctuation
        if len(t) <= 1 and not (is_heading_tag and is_roman_numeral(t)):
            continue
        if fn_para_re.match(raw_text.strip()):
            continue
        if t.startswith("NOTE.—The above poems are reprinted"):
            continue
        if t.startswith("END OF THE AUTOBIOGRAPHY"):
            continue
        if t in ("AUTOBIOGRAPHY", "LETTERS OF SOEUR THERESE THE LITTLE FLOWER OF JESUS"):
            continue

        if t.startswith("PROLOGUE: THE PARENTAGE"):
            start_section("Prologue — Parentage and Birth", "The Autobiography")
            continue

        m_ch = ch_heading_re.match(t)
        if m_ch and tag in ("h4", "h5"):
            parts = m_ch.group(1).split()
            ch_label = f"Chapter {parts[1].upper()}"
            ch_name = smart_title_case(m_ch.group(2))
            start_section(f"{ch_label} — {ch_name}", "The Autobiography")
            continue

        if t.startswith("EPILOGUE: A VICTIM OF DIVINE LOVE") and tag in ("h4", "h5"):
            start_section("Epilogue — A Victim of Divine Love", "The Autobiography")
            continue

        if t.startswith("COUNSELS AND REMINISCENCES") and tag in ("h4", "h5"):
            current_target = writings_sections
            sec_counter = 0
            start_section("Counsels and Reminiscences", "Additional Writings & Sayings")
            continue

        if t.startswith("LETTERS OF SOEUR THERESE TO HER SISTER CELINE") and tag == "h4":
            start_section("Letters to Her Sister Céline", "Letters of St. Thérèse")
            continue
        if t.startswith("LETTERS TO MOTHER AGNES OF JESUS") and tag == "h4":
            start_section("Letters to Mother Agnes of Jesus", "Letters of St. Thérèse")
            continue
        if t.startswith("LETTERS TO SISTER MARY OF THE SACRED HEART") and tag == "h4":
            start_section("Letters to Sister Mary of the Sacred Heart", "Letters of St. Thérèse")
            continue
        if t.startswith("LETTERS TO SISTER FRANCES TERESA") and tag == "h4":
            start_section("Letters to Sister Frances Teresa", "Letters of St. Thérèse")
            continue
        if t.startswith("LETTERS TO HER COUSIN MARIE GUERIN") and tag == "h4":
            start_section("Letters to Her Cousin Marie Guérin", "Letters of St. Thérèse")
            continue
        if t.startswith("LETTERS TO HER BROTHER MISSIONARIES") and tag == "h4":
            start_section("Letters to Her Brother Missionaries", "Letters of St. Thérèse")
            continue
        if t.startswith("PRAYERS OF SOEUR THERESE") and tag == "h4":
            start_section("Prayers of St. Thérèse", "Prayers & Act of Oblation")
            continue
        if t.startswith("SELECTED POEMS OF SOEUR THERESE") and tag == "h4":
            start_section("Selected Poems", "Canticle of Love", poems=True)
            continue

        if current_sec is None:
            continue

        if is_heading_tag:
            heading_txt = smart_title_case(t)
            if is_roman_numeral(heading_txt):
                heading_txt = f"Letter {heading_txt.upper()}"
            # Balance stray unmatched double quotes in Epilogue subheadings
            if heading_txt.count('"') % 2 == 1:
                heading_txt = heading_txt.strip('"').strip()
            heading_txt = _normalize_french_catholic_names(heading_txt)
            current_sec["content"].append({"type": "heading", "text": heading_txt})
        else:
            if set(t) <= {"_", "-", "*", " ", "."}:
                continue
            body_txt = _normalize_french_catholic_names(t)
            # Known OCR typos in Project Gutenberg #16772
            body_txt = body_txt.replace("littleless", "littleness")
            if body_txt == "March 12, 1899.":
                body_txt = "March 12, 1889."
            current_sec["content"].append({"type": "text", "text": body_txt})

    vol1 = _finalize_book(
        book_id="therese_story_of_a_soul_autobiography",
        title="The Story of a Soul — Autobiography",
        subtitle="L'Histoire d'une Âme (Trans. Fr. T. N. Taylor, 1912)",
        author="St. Thérèse of Lisieux",
        sections=auto_sections,
    )
    vol2 = _finalize_book(
        book_id="therese_story_of_a_soul_writings",
        title="The Story of a Soul — Counsels, Letters & Prayers",
        subtitle="Additional Writings & Sayings (Trans. Fr. T. N. Taylor, 1912)",
        author="St. Thérèse of Lisieux",
        sections=writings_sections,
    )
    return [
        ("therese_story_of_a_soul_autobiography.json", vol1, False),
        ("therese_story_of_a_soul_writings.json", vol2, False),
    ]


# ---------------------------------------------------------------------------
# 2. St. Catherine of Siena — The Dialogue (Thorold, 1896)
# ---------------------------------------------------------------------------

def _clean_catherine_text(text: str) -> str:
    s = re.sub(r"\bGOD\b", "God", text)
    s = s.replace("eternal lift", "eternal life")
    return s


def build_catherine_dialogue(cache_dir: str) -> List[Tuple[str, Dict[str, Any], bool]]:
    tree = ET.parse(os.path.join(cache_dir, "catherine_dialog.xml"))
    body = tree.find(".//ThML.body")
    assert body is not None

    treatise_specs = [
        ("iv.ii", "catherine_dialogue_providence", "Treatise of Divine Providence", "catherine_dialogue_providence.json"),
        ("iv.iii", "catherine_dialogue_discretion", "Treatise of Discretion", "catherine_dialogue_discretion.json"),
        ("iv.iv", "catherine_dialogue_prayer", "Treatise of Prayer", "catherine_dialogue_prayer.json"),
        ("iv.v", "catherine_dialogue_obedience", "Treatise of Obedience", "catherine_dialogue_obedience.json"),
    ]

    results: List[Tuple[str, Dict[str, Any], bool]] = []
    for div2_id, book_id, treatise_name, filename in treatise_specs:
        d2 = body.find(f".//div2[@id='{div2_id}']")
        assert d2 is not None, f"Missing {div2_id} in catherine_dialog.xml"
        sections: List[Dict[str, Any]] = []
        for idx, d3 in enumerate(d2.findall("div3"), start=1):
            raw_title = _clean_catherine_text(clean_prose(d3.attrib.get("title", "")))
            full_rubric = raw_title.rstrip(".")
            short_rubric, was_truncated = _truncate_rubric(full_rubric, max_len=105)
            sec_title = f"Chapter {idx} — {short_rubric}" if short_rubric else f"Chapter {idx}"
            content: List[Dict[str, Any]] = []
            if was_truncated and full_rubric:
                content.append({"type": "heading", "text": full_rubric})
            for child in d3:
                if child.tag in ("h1", "h2", "h3", "h4", "h5", "h6"):
                    continue
                if child.tag == "verse":
                    lines = [_clean_catherine_text(clean_prose(thml_text(l))) for l in child.findall("l")]
                    verse_txt = "\n".join(x for x in lines if x)
                    if verse_txt:
                        content.append({"type": "text", "text": verse_txt})
                else:
                    txt = _clean_catherine_text(clean_prose(thml_text(child)))
                    if txt:
                        content.append({"type": "text", "text": txt})
            if content:
                sections.append({
                    "id": f"ch_{idx}",
                    "title": sec_title,
                    "subtitle": treatise_name,
                    "content": content,
                })

        payload = _finalize_book(
            book_id=book_id,
            title=f"The Dialogue of St. Catherine — {treatise_name}",
            subtitle="Dictated 1378 (Trans. Algar Thorold, 1896)",
            author="St. Catherine of Siena",
            sections=sections,
        )
        results.append((filename, payload, False))

    return results


# ---------------------------------------------------------------------------
# 3. St. Ignatius of Loyola — The Spiritual Exercises (Mullan, 1914)
# ---------------------------------------------------------------------------

_EXAMEN_DAYS = [
    ("Sunday", "G ————————————"),
    ("Monday", "G ——————————"),
    ("Tuesday", "G ————————"),
    ("Wednesday", "G ——————"),
    ("Thursday", "G —————"),
    ("Friday", "G ————"),
    ("Saturday", "G ———"),
]


def _norm_heading_key(text: str) -> str:
    return re.sub(r"[^a-z0-9]+", "", text.lower())


def _clean_ignatius_page_refs(text: str) -> str:
    s = _PAGE_REF_RE.sub("", text)
    s = _INLINE_PP_REF_RE.sub("", s)
    s = re.sub(r"\s+([,;:.?!\)])", r"\1", s)
    s = re.sub(r"\s+", " ", s).strip()
    return s


def build_spiritual_exercises(cache_dir: str) -> List[Tuple[str, Dict[str, Any], bool]]:
    tree = ET.parse(os.path.join(cache_dir, "ignatius_exercises.xml"))
    body = tree.find(".//ThML.body")
    assert body is not None

    def extract_div_items(
        node: ET.Element,
        *,
        parent_title: str = "",
        is_particular_examen: bool = False,
        strip_page_refs: bool = False,
    ) -> List[Dict[str, Any]]:
        items: List[Dict[str, Any]] = []
        heading_buf: List[str] = []
        parent_key = _norm_heading_key(parent_title)
        saw_examen_chart = False

        def flush_headings() -> None:
            nonlocal heading_buf
            if not heading_buf:
                return
            merged = smart_title_case(" ".join(heading_buf))
            heading_buf = []
            merged_key = _norm_heading_key(merged)
            if not merged_key:
                return
            # Skip duplicate of enclosing section/div title
            if parent_key and merged_key == parent_key and not items:
                return
            # Skip consecutive duplicate heading
            if items and items[-1]["type"] == "heading" and _norm_heading_key(items[-1]["text"]) == merged_key:
                return
            items.append({"type": "heading", "text": merged})

        for child in node:
            tag = child.tag
            if tag in ("pb", "note", "insertIndex"):
                continue
            if tag in ("div2", "div3"):
                flush_headings()
                sub_title = smart_title_case(clean_prose(child.attrib.get("title", "")))
                sub_key = _norm_heading_key(sub_title)
                if sub_title and not (
                    items and items[-1]["type"] == "heading" and _norm_heading_key(items[-1]["text"]) == sub_key
                ):
                    items.append({"type": "heading", "text": sub_title})
                sub_items = extract_div_items(
                    child,
                    parent_title=sub_title,
                    is_particular_examen=is_particular_examen,
                    strip_page_refs=strip_page_refs,
                )
                # Guard against sub-item first heading duplicating sub_title
                if sub_items and sub_items[0]["type"] == "heading" and _norm_heading_key(sub_items[0]["text"]) == sub_key:
                    sub_items = sub_items[1:]
                items.extend(sub_items)
                continue

            txt = clean_prose(thml_text(child))
            if strip_page_refs:
                if re.match(r"^Consolation and desolation are spoken of on p\.", txt, re.I):
                    continue
                txt = _clean_ignatius_page_refs(txt)
            else:
                txt = _PAGE_REF_RE.sub("", txt).strip()

            if not txt:
                continue

            if tag in ("h1", "h2", "h3", "h4", "h5", "h6"):
                # Coalesce consecutive heading fragments (`It Is On` + `The Incarnation` + ...)
                # Skip exact repeat of the parent heading at the start of a div
                if not items and not heading_buf and parent_key and _norm_heading_key(txt) == parent_key:
                    continue
                heading_buf.append(txt)
                continue

            flush_headings()

            # Replace bare `"G"` Particular Examen chart paragraphs with a clean 7-day chart
            if is_particular_examen and txt == "G":
                if not saw_examen_chart:
                    saw_examen_chart = True
                    chart_lines = "\n".join(f"{day}: {bar}" for day, bar in _EXAMEN_DAYS)
                    items.append({"type": "text", "text": chart_lines})
                continue

            # Convert ALL-CAPS rubric paragraphs into clean title-cased headings
            if _is_shouting(txt, min_letters=20):
                rubric = smart_title_case(txt)
                if not (items and items[-1]["type"] == "heading" and _norm_heading_key(items[-1]["text"]) == _norm_heading_key(rubric)):
                    items.append({"type": "heading", "text": rubric})
                continue

            items.append({"type": "text", "text": txt})

        flush_headings()
        return items

    sections: List[Dict[str, Any]] = []
    sec_num = 0

    def add_section(title: str, subtitle: str, items: List[Dict[str, Any]]) -> None:
        nonlocal sec_num
        if not items:
            return
        sec_num += 1
        sections.append({
            "id": f"sec_{sec_num}",
            "title": title,
            "subtitle": subtitle,
            "content": items,
        })

    # Annotations + Presupposition
    d_ann = body.find("div1[@id='ix']")
    d_pre = body.find("div1[@id='xi']")
    if d_ann is not None:
        add_section(
            "Annotations",
            "Introductory Guidelines",
            extract_div_items(d_ann, parent_title="Annotations", strip_page_refs=True),
        )
    if d_pre is not None:
        add_section(
            "Presupposition",
            "Introductory Guidelines",
            extract_div_items(d_pre, parent_title="Presupposition"),
        )

    # First, Second, Third Weeks
    second_week_overrides = {
        "xiii.v": "Fourth Day: Meditation on Two Standards",
        "xiii.vi": "Fourth Day: Three Classes of Men & Days 5–12",
    }
    for d1_id, week_label in [
        ("xii", "First Week"),
        ("xiii", "Second Week"),
        ("xiv", "Third Week"),
    ]:
        d1 = body.find(f"div1[@id='{d1_id}']")
        if d1 is None:
            continue
        for d2 in d1.findall("div2"):
            d2_id = d2.attrib.get("id", "")
            raw_d2_title = smart_title_case(clean_prose(d2.attrib.get("title", "")))
            d2_title = second_week_overrides.get(d2_id, raw_d2_title)
            items = extract_div_items(
                d2,
                parent_title=raw_d2_title,
                is_particular_examen=(d2_id == "xii.ii"),
            )
            add_section(f"{week_label} — {d2_title}", week_label, items)

    # Fourth Week & Contemplation to Gain Love
    for d1_id, title, sub, ptitle in [
        ("xv", "Fourth Week — Contemplations on the Risen Christ", "Fourth Week", "Fourth Week"),
        ("xvi", "Contemplation to Gain Love", "Fourth Week", "Contemplation to Gain Love"),
    ]:
        d1 = body.find(f"div1[@id='{d1_id}']")
        if d1 is not None:
            add_section(title, sub, extract_div_items(d1, parent_title=ptitle))

    # Three Methods of Prayer
    d_pray = body.find("div1[@id='xvii']")
    if d_pray is not None:
        add_section(
            "Three Methods of Prayer",
            "Methods of Prayer",
            extract_div_items(d_pray, parent_title="Three Methods of Prayer"),
        )

    # Mysteries of the Life of Christ Our Lord
    d_myst = body.find("div1[@id='xviii']")
    if d_myst is not None:
        add_section(
            "Mysteries of the Life of Christ Our Lord",
            "Gospel Contemplations",
            extract_div_items(d_myst, parent_title="The Mysteries of the Life of Christ Our Lord"),
        )

    # Rules (5 rule sets)
    d_rules = body.find("div1[@id='xix']")
    if d_rules is not None:
        rule_titles = {
            "xix.i": "Rules for the Discernment of Spirits (First Week)",
            "xix.ii": "Rules for Greater Discernment of Spirits (Second Week)",
            "xix.iii": "Rules in the Ministry of Distributing Alms",
            "xix.iv": "Notes for Perceiving and Understanding Scruples",
            "xix.v": "Rules for Thinking with the Church",
        }
        for d2 in d_rules.findall("div2"):
            rid = d2.attrib.get("id", "")
            raw_rtitle = smart_title_case(clean_prose(d2.attrib.get("title", "")))
            rtitle = rule_titles.get(rid) or raw_rtitle
            add_section(rtitle, "Rules of St. Ignatius", extract_div_items(d2, parent_title=rtitle))

    payload = _finalize_book(
        book_id="ignatius_spiritual_exercises",
        title="The Spiritual Exercises",
        subtitle="Translated from the Autograph by Fr. Elder Mullan, S.J. (1914)",
        author="St. Ignatius of Loyola",
        sections=sections,
    )
    return [("ignatius_spiritual_exercises.json", payload, False)]


# ---------------------------------------------------------------------------
# 4. St. Thomas Aquinas — Summa Contra Gentiles (Rickaby, 1905)
# ---------------------------------------------------------------------------

def _int_to_roman(n: int) -> str:
    vals = [
        (100, "C"), (90, "XC"), (50, "L"), (40, "XL"),
        (10, "X"), (9, "IX"), (5, "V"), (4, "IV"), (1, "I"),
    ]
    out: List[str] = []
    for v, sym in vals:
        while n >= v:
            out.append(sym)
            n -= v
    return "".join(out)


def _normalize_scg_title(raw_title: str, *, book_num: int) -> str:
    t = re.sub(r"\s+", " ", raw_title).strip().rstrip(".")
    # Fix known CCEL typos in Rickaby's SCG XML
    t = re.sub(r"^Chapter\s+Chapter\b", "Chapter", t, flags=re.I)
    t = re.sub(r"^Chapt(?:e|r)\b", "Chapter", t, flags=re.I)
    if book_num == 4:
        t = re.sub(r"^CHAPTER\s+CXVI\b", "Chapter XCVI", t, flags=re.I)
        t = re.sub(r"^CHAPTER\s+12\b", "Chapter XII", t, flags=re.I)

    # Convert `CHAPTER I—The Function...` / `CHAPTERS LI, LII—...` / `LXX. How...`
    m = re.match(
        r"^(?:(Chapters?)\s+)?([IVXLCDM]+(?:\s*[,–-]\s*[IVXLCDM]+)*|\d+)\s*[—–.\-]+\s*(.+)$",
        t,
        flags=re.I,
    )
    if m:
        label_word = m.group(1)
        num_part = m.group(2).strip()
        rest = m.group(3).strip().rstrip(".")
        if num_part.isdigit():
            num_part = _int_to_roman(int(num_part))
        else:
            num_part = num_part.upper()
        if label_word:
            prefix = "Chapters" if label_word.lower().endswith("s") or ("," in num_part or "–" in num_part or "-" in num_part) else "Chapter"
        else:
            prefix = "Chapter"
        t = f"{prefix} {num_part} — {rest}"

    t = re.sub(r"\bGOD\b", "God", t)
    return t


def _clean_scg_body(text: str) -> str:
    # Strip leaked inline `CHAPTER 101—` or `CHAP. XVI.` prefixes before fixing drop-cap
    s = re.sub(r"^CHAPTER\s+\d+\s*[—–-]\s*", "", text)
    s = re.sub(r"^CHAP\.\s*[IVXLCDM]+\.?\s*[—–-]?\s*", "", s)
    s = _fix_drop_cap_word(s)
    # Fix Rickaby unclosed paren + print page refs
    s = s.replace("(Chap. LXVIII, and note, p. 154, that", "(Chap. LXVIII) that")
    s = _INLINE_PP_REF_RE.sub("", s)
    s = re.sub(r"\s*\[\s*See\s+p\.\s*\d+\.?\]?", "", s, flags=re.I)
    # Fix spacing & OCR glitches
    s = s.replace("mention.But", "mention. But")
    s = s.replace("Chapp.CXLI", "Chapp. CXLI")
    s = s.replace("knowedge", "knowledge")
    s = s.replace("canse", "cause")
    s = s.replace("supperadded", "superadded")
    s = re.sub(r"\bGOD\b", "God", s)
    s = re.sub(r"\s+([,;:.?!\)])", r"\1", s)
    s = re.sub(r"\s+", " ", s).strip()
    return s


def build_summa_contra_gentiles(cache_dir: str) -> List[Tuple[str, Dict[str, Any], bool]]:
    tree = ET.parse(os.path.join(cache_dir, "aquinas_gentiles.xml"))
    body = tree.find(".//ThML.body")
    assert body is not None

    book_specs = [
        ("iv", 1, "summa_contra_gentiles_1", "Book I — Of God as He Is in Himself", "summa_contra_gentiles_1.json.gz"),
        ("v", 2, "summa_contra_gentiles_2", "Book II — God the Origin of Creatures", "summa_contra_gentiles_2.json.gz"),
        ("vi", 3, "summa_contra_gentiles_3", "Book III — God the End of Creatures", "summa_contra_gentiles_3.json.gz"),
        ("vii", 4, "summa_contra_gentiles_4", "Book IV — Of God in His Revelation", "summa_contra_gentiles_4.json.gz"),
    ]

    results: List[Tuple[str, Dict[str, Any], bool]] = []
    for div1_id, book_num, book_id, book_name, filename in book_specs:
        d1 = body.find(f"div1[@id='{div1_id}']")
        assert d1 is not None, f"Missing {div1_id} in aquinas_gentiles.xml"
        sections: List[Dict[str, Any]] = []
        for d2 in d1.findall("div2"):
            # Prefer `<p class="chaptertitle">` (skipping <note>) as primary title source
            # because several CCEL `div2/@title` attributes are truncated stubs or typos.
            ch_title_p = d2.find("p[@class='chaptertitle']")
            raw_title = (
                clean_prose(thml_text(ch_title_p))
                if ch_title_p is not None and clean_prose(thml_text(ch_title_p))
                else clean_prose(d2.attrib.get("title", ""))
            )
            sec_title = _normalize_scg_title(raw_title, book_num=book_num)

            content: List[Dict[str, Any]] = []
            for child in d2:
                tag = child.tag
                cls = (child.attrib.get("class") or "").lower()
                if tag in ("pb", "note", "insertIndex", "h1", "h2"):
                    continue
                if tag == "p" and "chaptertitle" in cls:
                    continue
                if tag in ("ul", "ol"):
                    for li in child.findall("li"):
                        li_txt = _clean_scg_body(clean_prose(thml_text(li)))
                        if li_txt:
                            content.append({"type": "text", "text": li_txt})
                    continue
                if tag == "blockquote":
                    bq_txt = _clean_scg_body(clean_prose(thml_text(child)))
                    if bq_txt:
                        content.append({"type": "text", "text": bq_txt})
                    continue
                if tag == "verse":
                    lines = [_clean_scg_body(clean_prose(thml_text(l))) for l in child.findall("l")]
                    vtxt = "\n".join(x for x in lines if x)
                    if vtxt:
                        content.append({"type": "text", "text": vtxt})
                    continue
                txt = clean_prose(thml_text(child), fix_drop_cap=True)
                if not txt:
                    continue
                # Skip pure duplicate chapter-title paragraph
                if re.match(r"^CHAPTERS?\s+[IVXLCDM,\s–-]+\s*[—–-]", txt) and len(txt) < 180 and "." not in txt[15:]:
                    continue
                txt = _clean_scg_body(txt)
                if txt:
                    content.append({"type": "text", "text": txt})

            if content:
                sec_idx = len(sections) + 1
                sections.append({
                    "id": f"b{book_num}_ch_{sec_idx}",
                    "title": sec_title or f"Chapter {sec_idx}",
                    "subtitle": book_name,
                    "content": content,
                })

        payload = _finalize_book(
            book_id=book_id,
            title=f"Summa Contra Gentiles — {book_name}",
            subtitle="Of God and His Creatures (Trans. Fr. Joseph Rickaby, S.J., 1905)",
            author="St. Thomas Aquinas",
            sections=sections,
        )
        results.append((filename, payload, True))

    return results


# ---------------------------------------------------------------------------
# 5. Dom Lorenzo Scupoli — The Spiritual Combat & Interior Peace (1875)
# ---------------------------------------------------------------------------

def _clean_scupoli_ocr(text: str) -> str:
    s = text.replace("Baruch x. 25", "Baruch iv. 25")
    s = s.replace("invites you. to", "invites you to")
    s = s.replace("subtle serpent. demands", "subtle serpent demands")
    s = s.replace("GoodPleasure", "Good Pleasure")
    s = s.replace("should- be", "should be")
    s = s.replace("every. thing", "everything")
    s = s.replace("want of preception", "want of perception")
    return s


def _parse_scupoli_wikisource(html_path: str, *, book_id: str, title: str, subtitle: str) -> Dict[str, Any]:
    with open(html_path, "r", encoding="utf-8", errors="replace") as f:
        raw = f.read()

    m_start = re.search(r'<div[^>]*class="[^"]*\bmw-parser-output\b[^"]*"[^>]*>', raw)
    if m_start:
        raw = raw[m_start.end():]
    m_end = re.search(r'<div class="printfooter"|<!--\s*NewPP limit report', raw)
    if m_end:
        raw = raw[:m_end.start()]

    ext = _BlockExtractor(
        skip_classes=(
            "pagenum",
            "ws-pagenum",
            "pagenum-inner",
            "ws-noexport",
            "mw-editsection",
            "noprint",
            "ws-header",
            "headerContainer",
            "catlinks",
        )
    )
    ext.feed(raw)

    ch_re = re.compile(r"^CHAPTER\s+([IVXLCDM]+)\.?$", re.I)
    sections: List[Dict[str, Any]] = []
    current_sec: Optional[Dict[str, Any]] = None
    awaiting_subtitle = False
    ch_num_idx = 0

    for tag, _, raw_text in ext.blocks:
        t = _clean_scupoli_ocr(clean_prose(raw_text, fix_drop_cap=True))
        if not t:
            continue
        m_ch = ch_re.match(t)
        if m_ch:
            ch_num_idx += 1
            roman = m_ch.group(1).upper()
            current_sec = {
                "id": f"ch_{ch_num_idx}",
                "title": f"Chapter {roman}",
                "subtitle": title,
                "content": [],
            }
            sections.append(current_sec)
            awaiting_subtitle = True
            continue

        if current_sec is None:
            continue

        if awaiting_subtitle:
            rubric = t.rstrip(".")
            current_sec["title"] = f"{current_sec['title']} — {rubric}"
            awaiting_subtitle = False
            continue

        up = t.upper()
        if up in (
            "THE SPIRITUAL COMBAT.",
            "OF INWARD PEACE.",
            "THE PATH OF PARADISE.",
            "MUIR AND PATERSON, PRINTERS, EDINBURGH.",
        ) or "MUIR AND PATERSON" in up:
            continue
        current_sec["content"].append({"type": "text", "text": t})

    return _finalize_book(
        book_id=book_id,
        title=title,
        subtitle=subtitle,
        author="Dom Lorenzo Scupoli",
        sections=sections,
        verse_system="modern",
    )


def build_spiritual_combat(cache_dir: str) -> List[Tuple[str, Dict[str, Any], bool]]:
    vol1 = _parse_scupoli_wikisource(
        os.path.join(cache_dir, "scupoli_combat.html"),
        book_id="scupoli_spiritual_combat",
        title="The Spiritual Combat",
        subtitle="Library of Spiritual Works for English Catholics (1875)",
    )
    vol2 = _parse_scupoli_wikisource(
        os.path.join(cache_dir, "scupoli_peace.html"),
        book_id="scupoli_interior_peace",
        title="The Path of Paradise — On Interior Peace",
        subtitle="Companion Treatise to The Spiritual Combat (1875)",
    )
    return [
        ("scupoli_spiritual_combat.json", vol1, False),
        ("scupoli_interior_peace.json", vol2, False),
    ]


# ---------------------------------------------------------------------------
# 6. G. K. Chesterton — Orthodoxy (1908)
# ---------------------------------------------------------------------------

def build_chesterton_orthodoxy(cache_dir: str) -> List[Tuple[str, Dict[str, Any], bool]]:
    with open(os.path.join(cache_dir, "chesterton_orthodoxy.html"), "r", encoding="utf-8", errors="replace") as f:
        raw = _strip_gutenberg_chrome(f.read())

    ext = _BlockExtractor(skip_classes=("pg-boilerplate", "pagenum", "toc"))
    ext.feed(raw)

    ch_re = re.compile(r"^CHAPTER\s+([IVX]+)\.?[—–\-\s]+(.+)$", re.I)
    sections: List[Dict[str, Any]] = []
    current_sec: Optional[Dict[str, Any]] = None
    ch_idx = 0

    for tag, _, raw_text in ext.blocks:
        t = clean_prose(raw_text)
        if not t:
            continue
        if tag == "h2":
            m_ch = ch_re.match(t)
            if m_ch:
                ch_idx += 1
                roman = m_ch.group(1).upper()
                ch_title = m_ch.group(2).strip()
                current_sec = {
                    "id": f"ch_{ch_idx}",
                    "title": f"Chapter {roman} — {ch_title}",
                    "subtitle": "Orthodoxy (1908)",
                    "content": [],
                }
                sections.append(current_sec)
            continue
        if current_sec is None:
            continue
        if tag in ("h3", "h4"):
            if "JOHN LANE" in t.upper() or "WILLIAM CLOWES" in t.upper():
                break
            current_sec["content"].append({"type": "heading", "text": smart_title_case(t)})
        else:
            if "WILLIAM CLOWES" in t.upper() or "PRINTED IN GREAT BRITAIN" in t.upper():
                break
            current_sec["content"].append({"type": "text", "text": t})

    payload = _finalize_book(
        book_id="chesterton_orthodoxy",
        title="Orthodoxy",
        subtitle="The Romance of Christian Faith (1908)",
        author="G. K. Chesterton",
        sections=sections,
    )
    return [("chesterton_orthodoxy.json", payload, False)]


# ---------------------------------------------------------------------------
# 7. G. K. Chesterton — The Everlasting Man (1925)
# ---------------------------------------------------------------------------

def build_chesterton_everlasting_man(cache_dir: str) -> List[Tuple[str, Dict[str, Any], bool]]:
    with open(os.path.join(cache_dir, "chesterton_everlasting_man.html"), "r", encoding="utf-8", errors="replace") as f:
        raw = _strip_gutenberg_chrome(f.read())

    ext = _BlockExtractor(skip_classes=("pg-boilerplate", "pagenum", "toc"))
    ext.feed(raw)

    sections: List[Dict[str, Any]] = []
    current_sec: Optional[Dict[str, Any]] = None
    current_part = "The Everlasting Man (1925)"
    in_contents = False
    sec_idx = 0

    def start_sec(sec_title: str, sub: str) -> None:
        nonlocal current_sec, sec_idx
        sec_idx += 1
        current_sec = {
            "id": f"sec_{sec_idx}",
            "title": sec_title,
            "subtitle": sub,
            "content": [],
        }
        sections.append(current_sec)

    ch_re = re.compile(r"^CHAPTER\s+([IVX]+)\s+(.+)$", re.I)

    for tag, _, raw_text in ext.blocks:
        t = clean_prose(raw_text)
        if not t:
            continue

        if tag == "h2":
            up = t.upper()
            if up == "CONTENTS":
                in_contents = True
                current_sec = None
                continue
            in_contents = False
            if up == "PREFATORY NOTE":
                start_sec("Prefatory Note", "The Everlasting Man (1925)")
            elif up.startswith("INTRODUCTION"):
                start_sec("Introduction — The Plan of This Book", "The Everlasting Man (1925)")
            elif up.startswith("PART II"):
                current_part = "Part II — On the Man Called Christ"
                current_sec = None
            elif up.startswith("PART I"):
                current_part = "Part I — On the Creature Called Man"
                current_sec = None
            elif up.startswith("APPENDIX II"):
                current_part = "Appendices"
                start_sec("Appendix II — On Authority and Accuracy", "Appendices")
            elif up.startswith("APPENDIX I"):
                current_part = "Appendices"
                start_sec("Appendix I — On Prehistoric Man", "Appendices")
            continue

        if in_contents:
            continue

        if tag == "h3":
            up = t.upper()
            if up.startswith("CONCLUSION"):
                start_sec("Conclusion — The Summary of This Book", current_part)
                continue
            m_ch = ch_re.match(t)
            if m_ch:
                roman = m_ch.group(1).upper()
                ch_name = smart_title_case(m_ch.group(2))
                part_prefix = "Part I" if "Part I —" in current_part else ("Part II" if "Part II —" in current_part else "")
                full_title = (
                    f"{part_prefix}, Chapter {roman} — {ch_name}"
                    if part_prefix
                    else f"Chapter {roman} — {ch_name}"
                )
                start_sec(full_title, current_part)
            continue

        if current_sec is None:
            continue

        if t.upper() in ("THE END", "THE END."):
            continue
        current_sec["content"].append({"type": "text", "text": t})

    payload = _finalize_book(
        book_id="chesterton_everlasting_man",
        title="The Everlasting Man",
        subtitle="History of Humanity and the Incarnation (1925)",
        author="G. K. Chesterton",
        sections=sections,
    )
    return [("chesterton_everlasting_man.json", payload, False)]


def main() -> None:
    parser = argparse.ArgumentParser(description="Build Milestone 3 PD Catholic Classics")
    parser.add_argument(
        "--cache-dir",
        default=os.path.join(SCRIPT_DIR, ".cache_pd_classics"),
        help="Directory holding cached source XML/HTML files",
    )
    args = parser.parse_args()

    ensure_sources(args.cache_dir)

    builders = [
        ("Story of a Soul", build_story_of_a_soul),
        ("Dialogue of St. Catherine", build_catherine_dialogue),
        ("Spiritual Exercises", build_spiritual_exercises),
        ("Summa Contra Gentiles", build_summa_contra_gentiles),
        ("Spiritual Combat", build_spiritual_combat),
        ("Orthodoxy", build_chesterton_orthodoxy),
        ("The Everlasting Man", build_chesterton_everlasting_man),
    ]

    total_files = 0
    total_sections = 0
    total_items = 0
    total_disk = 0

    for label, fn in builders:
        outputs = fn(args.cache_dir)
        for fname, payload, is_gz in outputs:
            raw_sz, disk_sz = write_json_asset(fname, payload, gzipped=is_gz)
            n_sec = len(payload["sections"])
            n_items = sum(len(s["content"]) for s in payload["sections"])
            total_files += 1
            total_sections += n_sec
            total_items += n_items
            total_disk += disk_sz
            gz_tag = f" ({raw_sz/1024:.0f} KB -> {disk_sz/1024:.0f} KB gz)" if is_gz else f" ({disk_sz/1024:.0f} KB)"
            print(f"  {fname:44s} {n_sec:3d} sections, {n_items:4d} items{gz_tag}")

    print(
        f"\nBuilt {total_files} files across 7 classics: "
        f"{total_sections} sections, {total_items:,d} items ({total_disk/1024/1024:.2f} MB on disk)"
    )


if __name__ == "__main__":
    main()
