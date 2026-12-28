#!/usr/bin/env python3
"""Build 5 deterministic public-domain Summa Theologiae gzipped JSON volumes.

Source:
  1920 Fathers of the English Dominican Province translation (Public Domain)
  via CCEL ThML XML (`https://ccel.org/ccel/aquinas/summa.xml`, `<DC.Rights>Public Domain</DC.Rights>`).

Outputs (in `app/assets/catechism/json/`):
  - summa_theologiae_i.json.gz      (Prima Pars — I, QQ. 1–119)
  - summa_theologiae_i_ii.json.gz   (Prima Secundae — I–II, Prologue + QQ. 1–114)
  - summa_theologiae_ii_ii.json.gz  (Secunda Secundae — II–II, QQ. 1–189)
  - summa_theologiae_iii.json.gz    (Tertia Pars — III, QQ. 1–90)
  - summa_theologiae_suppl.json.gz  (Supplementum — Suppl., QQ. 1–99 + Appendices I–II)
"""

from __future__ import annotations

import argparse
import gzip
import json
import os
import re
import urllib.request
import xml.etree.ElementTree as ET
from typing import Any, Dict, List, Optional, Tuple

SUMMA_XML_URL = "https://ccel.org/ccel/aquinas/summa.xml"
USER_AGENT = "TwelveStarsLibraryBuilder/1.0 (+https://twelvestars.app)"

PART_SPECS: List[Dict[str, Any]] = [
    {
        "xmlId": "FP",
        "filename": "summa_theologiae_i.json.gz",
        "bookId": "summa_theologiae_i",
        "title": "Summa Theologiae — Prima Pars (I)",
        "subtitle": "First Part · Questions 1–119 (1920 English Dominican Translation)",
        "includeAppendix": False,
    },
    {
        "xmlId": "FS",
        "filename": "summa_theologiae_i_ii.json.gz",
        "bookId": "summa_theologiae_i_ii",
        "title": "Summa Theologiae — Prima Secundae (I–II)",
        "subtitle": "First Part of the Second Part · Questions 1–114",
        "includeAppendix": False,
    },
    {
        "xmlId": "SS",
        "filename": "summa_theologiae_ii_ii.json.gz",
        "bookId": "summa_theologiae_ii_ii",
        "title": "Summa Theologiae — Secunda Secundae (II–II)",
        "subtitle": "Second Part of the Second Part · Questions 1–189",
        "includeAppendix": False,
    },
    {
        "xmlId": "TP",
        "filename": "summa_theologiae_iii.json.gz",
        "bookId": "summa_theologiae_iii",
        "title": "Summa Theologiae — Tertia Pars (III)",
        "subtitle": "Third Part · Questions 1–90",
        "includeAppendix": False,
    },
    {
        "xmlId": "XP",
        "filename": "summa_theologiae_suppl.json.gz",
        "bookId": "summa_theologiae_suppl",
        "title": "Summa Theologiae — Supplementum (Suppl.)",
        "subtitle": "Supplement to the Third Part & Appendices · Questions 1–99",
        "includeAppendix": True,
    },
]

_SMALL_TITLE_WORDS = {
    "a", "an", "and", "as", "at", "by", "for", "from", "in", "into",
    "nor", "of", "on", "or", "per", "the", "to", "unto", "upon", "with",
}
_ROMAN_TOKEN_RE = re.compile(
    r"^(?:I|II|III|IV|V|VI|VII|VIII|IX|X|XI|XII|XIII|XIV|XV|XVI|XVII|XVIII|XIX|XX)$",
    re.I,
)
_TRAILING_ARTICLES_RE = re.compile(
    r"\s*\((?:[A-Za-z0-9\-\s]+?\s+)?Articles?(?:\s+In\s+All)?\)\s*\.?$",
    re.I,
)
_TRAILING_QQ_RANGE_RE = re.compile(
    r"\s*\(QQ?\.?\s*\d+\s*[-–—]\s*\d+\)\s*$",
    re.I,
)
_Q_PREFIX_RE = re.compile(r"^Question\.?\s*\d+\s*[-–—:\.]\s*", re.I)
_A_PREFIX_RE = re.compile(r"^Article\.?\s*\d+\s*[-–—:\.]\s*", re.I)
_INLINE_FOOTNOTE_RE = re.compile(r"\s*\[\*[^\]]*\]")

# CCEL ASCII cross-reference tokens -> crisp scholarly typography
_PART_CODE_MAP = {
    "FP": "I",
    "FS": "I–II",
    "SS": "II–II",
    "TP": "III",
    "XP": "Suppl.",
}


def smart_title_case(text: str) -> str:
    """Convert ALL-CAPS scholastic headings into clean title case."""
    s = re.sub(r"\s+", " ", text).strip()
    if not s:
        return s
    # Only title-case if text is predominantly ALL CAPS
    letters = [c for c in s if c.isalpha()]
    if not letters or sum(1 for c in letters if c.isupper()) / len(letters) < 0.72:
        return s

    words = s.split(" ")
    out: List[str] = []
    for idx, w in enumerate(words):
        core = w.strip(".,:;()[]\"'“”‘’—–-")
        if core and _ROMAN_TOKEN_RE.match(core):
            out.append(w.upper())
            continue
        low = w.lower()
        if idx > 0 and idx < len(words) - 1 and core.lower() in _SMALL_TITLE_WORDS:
            out.append(low)
        else:
            # Capitalize first alphabetic char while keeping `'s` lowercase
            chars = list(low)
            for ci, ch in enumerate(chars):
                if ch.isalpha():
                    chars[ci] = ch.upper()
                    break
            titled = "".join(chars)
            titled = re.sub(
                r"(['’])([A-Z])\b",
                lambda m: m.group(1) + m.group(2).lower(),
                titled,
            )
            out.append(titled)
    return " ".join(out)


def clean_ccel_text(raw: str) -> str:
    """Clean CCEL ThML inline text into publication-grade scholastic prose."""
    if not raw:
        return ""
    s = raw.replace("\u00a0", " ")
    s = re.sub(r"\s+", " ", s).strip()
    if not s:
        return ""

    # Fix CCEL triple-dash em-dashes and double-dash spacing
    s = re.sub(r"\s*---\s*", "—", s)
    s = re.sub(r"\s*--\s*", "—", s)

    # Normalize slash-delimited CCEL paths like `XP/Q[12]/A[3]/OBJ[1]`
    s = re.sub(
        r"\b(FP|FS|SS|TP|XP)/(Q\[\d+\])/(A\[\d+\])/(OBJ\[\d+\])",
        r"\1, \2, \3, \4",
        s,
    )
    s = re.sub(
        r"\b(FP|FS|SS|TP|XP)/(Q\[\d+\])/(A\[\d+\])",
        r"\1, \2, \3",
        s,
    )

    # Normalize CCEL cross-reference tokens:
    #   `FP, Q[1], A[9]` -> `I, Q. 1, Art. 9`
    #   `FS, Q[94], A[2]` -> `I–II, Q. 94, Art. 2`
    #   `QQ[2-26]` -> `QQ. 2–26`
    #   `Q[2], A[3]` -> `Q. 2, Art. 3`
    #   `AA[1-3]` -> `Arts. 1–3`, `A[1]` -> `Art. 1`, `OBJ[2]` -> `Obj. 2`
    #   Also bare `(TP).`, `in the TP`, `FS, Art. 1`, `FS, Prolog.`, `FS, 18`
    s = re.sub(
        r"\b(FP|FS|SS|TP|XP)(?=\s*[,/\.;:\)]|\s+(?:Q|A|Art|Prolog|\d))",
        lambda m: _PART_CODE_MAP[m.group(1)],
        s,
    )
    s = re.sub(
        r"\b([Ii]n|[Oo]f|[Tt]o|[Ss]ee|[Cc]f\.|[Tt]he)\s+(FP|FS|SS|TP|XP)\b",
        lambda m: f"{m.group(1)} {_PART_CODE_MAP[m.group(2)]}",
        s,
    )
    s = re.sub(
        r"\bQQ\[(\d+)\s*[-–—]\s*(\d+)\]",
        r"QQ. \1–\2",
        s,
    )
    s = re.sub(r"\bQQ\[([^\]]+)\]", r"QQ. \1", s)
    s = re.sub(r"\bQ\[([^\]]+)\]", r"Q. \1", s)
    s = re.sub(
        r"\bAA\[(\d+)\s*[-–—]\s*(\d+)\]",
        r"Arts. \1–\2",
        s,
    )
    s = re.sub(r"\bAA\[([^\]]+)\]", r"Arts. \1", s)
    s = re.sub(r"\bA\[([^\]]+)\]", r"Art. \1", s)
    s = re.sub(r"\bOBJ\[([^\]]+)\]", r"Obj. \1", s, flags=re.I)

    # Normalize rare CCEL scholastic lead-in typos so all articles render uniformly
    s = re.sub(
        r"^Reply\s+Obj\.?\s*(\d+)\s*:",
        r"Reply to Objection \1:",
        s,
        flags=re.I,
    )
    s = re.sub(
        r"^Repl(?:y|ies)\s+Obj\.?\s*([^:]+):",
        r"Reply to Objections \1:",
        s,
        flags=re.I,
    )
    s = re.sub(
        r"^Reply\s+Obj\.?\s*(\d+)\b",
        r"Reply to Objection \1",
        s,
        flags=re.I,
    )
    s = re.sub(r"^Objection\s+(\d+)\.\s+", r"Objection \1: ", s)

    # Collapse `Q. 2 , Art. 3` or stray spaces before punctuation
    s = re.sub(r"\s+([,;:.?!\)])", r"\1", s)
    s = re.sub(r"\(\s+", "(", s)
    s = re.sub(r"\s+", " ", s).strip()

    # Known minor CCEL XML typos in headings/prose
    s = s.replace("Distinctionn", "Distinction")
    return s


def clean_question_title(raw_title: str, q_num: Optional[int]) -> str:
    """Clean Question title into `Question N — Topic`."""
    t = clean_ccel_text(raw_title)
    # Strip inline CCEL translator footnotes `[*...]` and stray footnote asterisks
    # BEFORE stripping `(FOUR ARTICLES)` and applying `smart_title_case`.
    t = _INLINE_FOOTNOTE_RE.sub("", t)
    t = t.replace("*", "")
    t = re.sub(r"\s+", " ", t).strip()
    t = _Q_PREFIX_RE.sub("", t).strip()
    t = _TRAILING_ARTICLES_RE.sub("", t).strip()
    t = _TRAILING_QQ_RANGE_RE.sub("", t).strip()
    t = t.rstrip(".")
    t = smart_title_case(t)
    if q_num is not None:
        return f"Question {q_num} — {t}" if t else f"Question {q_num}"
    return t or "Prologue"


def clean_article_title(raw_title: str, a_num: int) -> str:
    """Clean Article title into `Article N — Whether ...?`."""
    t = clean_ccel_text(raw_title)
    t = _INLINE_FOOTNOTE_RE.sub("", t)
    t = t.replace("*", "")
    t = re.sub(r"\s+", " ", t).strip()
    t = _A_PREFIX_RE.sub("", t).strip()
    t = smart_title_case(t)
    return f"Article {a_num} — {t}" if t else f"Article {a_num}"


def clean_treatise_title(raw_title: str) -> str:
    t = clean_ccel_text(raw_title)
    t = smart_title_case(t)
    # Normalize mixed `Qq. 1-59` / `Qq 90-108` / `QQ. 1 - 46` / `Q. 48-49` -> `QQ. 1–59`
    t = re.sub(
        r"\bQ[qQ]?\.?\s*(\d+)\s*[-–—]\s*(\d+)\b",
        r"QQ. \1–\2",
        t,
    )
    t = re.sub(r"\bI\.e\.", "i.e.", t)
    t = re.sub(r"\bTreatise On The\b", "Treatise on the", t)
    t = re.sub(r"\bTreatise on The\b", "Treatise on the", t)
    t = re.sub(r"\bOf The\b", "of the", t)
    t = re.sub(r"\bAnd\b", "and", t)
    t = re.sub(r"\bIn General\b", "in General", t)
    if re.match(r"^QQ\.\s*1–68$", t):
        t = "Treatise on the Sacraments (QQ. 1–68)"
    return t


_NO_MERGE_END_CHARS = frozenset('.?!:,;)}]"”’\'—–')


def extract_element_paragraphs(el: ET.Element) -> List[str]:
    """Extract clean non-empty direct `<p>` paragraphs from an XML element.

    CCEL's ``summa.xml`` occasionally breaks a single sentence or verse line
    across two consecutive ``<p>`` elements (e.g. ``...proceeding from`` /
    ``another, whereas...`` or ``...discreet, voluntary,`` / ``shamefaced,``).
    Rejoin those obvious mid-sentence continuations while keeping genuine
    post-verse prose continuations (like Suppl. Q. 55 Art. 1) separate.
    """
    out: List[str] = []
    for child in el:
        if child.tag == "p":
            txt = clean_ccel_text("".join(child.itertext()))
            if not txt:
                continue
            if out and txt[0].islower():
                prev = out[-1]
                is_mid_sentence = prev[-1] not in _NO_MERGE_END_CHARS
                is_wrapped_verse_word = (
                    prev.endswith(",") and txt.endswith(",") and " " not in txt
                )
                if is_mid_sentence or is_wrapped_verse_word:
                    out[-1] = f"{prev} {txt}"
                    continue
            out.append(txt)
    return out


_EMBEDDED_ARTICLE_TITLE_RE = re.compile(r"^Whether\b.+\?\s*$")
_ARTICLE_BODY_START_RE = re.compile(
    r"^(?:Objection\s+1:|On\s+the\s+contrary\b|I\s+answer\b)"
)


def parse_question_div3(
    d3: ET.Element,
    treatise_name: str,
    id_prefix: str = "",
) -> Tuple[str, str, Dict[str, Any]]:
    """Convert one `<div3>` Question element into a `BookSection` dict."""
    raw_id = d3.attrib.get("id", "")
    raw_title = d3.attrib.get("title", "")
    if not raw_title:
        h3 = d3.find("h3")
        raw_title = "".join(h3.itertext()) if h3 is not None else ""

    q_num: Optional[int] = None
    m_q = re.search(r"_Q(\d+)$", raw_id)
    if m_q:
        q_num = int(m_q.group(1))

    if raw_id.endswith(".i") and "prologue" in raw_title.lower():
        sec_id = "prologue"
        sec_title = "Prologue to the Prima Secundae"
    elif id_prefix:
        sec_id = f"{id_prefix}_q_{q_num}" if q_num is not None else id_prefix
        q_label = clean_question_title(raw_title, q_num)
        sec_title = f"{treatise_name} — {q_label}" if treatise_name else q_label
    else:
        sec_id = f"q_{q_num}" if q_num is not None else raw_id.lower()
        sec_title = clean_question_title(raw_title, q_num)

    articles = d3.findall("div4")
    content: List[Dict[str, Any]] = []

    # Question prologue / overview paragraphs
    for para in extract_element_paragraphs(d3):
        content.append({"type": "text", "text": para})

    # Articles inside this Question.
    # CCEL's XML omits `<div4>` wrappers around 3 articles in II-II (Q. 64 A. 8,
    # Q. 66 A. 6, Q. 123 A. 11), placing `<p>Whether ...?</p>` + `<p>Objection 1: ...</p>`
    # inside the preceding `<div4>`. Detect and split those cleanly so every
    # article receives its proper sequential heading and `articleNumber`.
    art_count = 0
    for a_idx, d4 in enumerate(articles, start=1):
        a_id = d4.attrib.get("id", "")
        m_a = re.search(r"_A(\d+)$", a_id)
        a_num = int(m_a.group(1)) if m_a else a_idx

        a_raw_title = d4.attrib.get("title", "")
        h4 = d4.find("h4")
        h4_text = clean_ccel_text("".join(h4.itertext())) if h4 is not None else ""
        heading_text = clean_article_title(a_raw_title or h4_text, a_num)

        content.append(
            {
                "type": "heading",
                "articleNumber": a_num,
                "text": heading_text,
            }
        )
        art_count += 1

        paras = extract_element_paragraphs(d4)
        cur_a_num = a_num
        for p_idx, para in enumerate(paras):
            if (
                p_idx > 0
                and len(para) < 220
                and _EMBEDDED_ARTICLE_TITLE_RE.match(para)
                and p_idx + 1 < len(paras)
                and _ARTICLE_BODY_START_RE.match(paras[p_idx + 1])
            ):
                cur_a_num += 1
                art_count += 1
                content.append(
                    {
                        "type": "heading",
                        "articleNumber": cur_a_num,
                        "text": clean_article_title(para, cur_a_num),
                    }
                )
                continue
            content.append({"type": "text", "text": para})

    subtitle_parts: List[str] = []
    if treatise_name:
        subtitle_parts.append(treatise_name)
    if art_count > 0:
        subtitle_parts.append(f"{art_count} {'Article' if art_count == 1 else 'Articles'}")
    subtitle = " · ".join(subtitle_parts)

    section = {
        "id": sec_id,
        "title": sec_title,
        "subtitle": subtitle,
        "content": content,
    }
    return sec_id, sec_title, section


def build_part_book(
    body: ET.Element,
    spec: Dict[str, Any],
) -> Tuple[Dict[str, Any], int, int]:
    """Build one Part volume dictionary + `(question_count, article_count)`."""
    d1 = body.find(f"div1[@id='{spec['xmlId']}']")
    if d1 is None:
        raise ValueError(f"Missing div1[@id='{spec['xmlId']}'] in summa.xml")

    toc: List[Dict[str, str]] = []
    sections: List[Dict[str, Any]] = []
    total_articles = 0

    for d2 in d1.findall("div2"):
        treatise_title = clean_treatise_title(d2.attrib.get("title", ""))
        for d3 in d2.findall("div3"):
            sec_id, sec_title, sec = parse_question_div3(d3, treatise_title)
            if not sec["content"]:
                continue
            toc.append({"id": sec_id, "title": sec_title})
            sections.append(sec)
            total_articles += sum(1 for item in sec["content"] if item["type"] == "heading")

    if spec.get("includeAppendix"):
        vii = body.find("div1[@id='vii']")
        if vii is not None:
            for app_idx, d2 in enumerate(vii.findall("div2"), start=1):
                app_title = clean_treatise_title(d2.attrib.get("title", "")) or f"Appendix {app_idx}"
                for d3 in d2.findall("div3"):
                    sec_id, sec_title, sec = parse_question_div3(
                        d3,
                        app_title,
                        id_prefix=f"app{app_idx}",
                    )
                    if not sec["content"]:
                        continue
                    toc.append({"id": sec_id, "title": sec_title})
                    sections.append(sec)
                    total_articles += sum(
                        1 for item in sec["content"] if item["type"] == "heading"
                    )

    payload: Dict[str, Any] = {
        "bookId": spec["bookId"],
        "title": spec["title"],
        "subtitle": spec["subtitle"],
        "author": "St. Thomas Aquinas",
        "verseSystem": "vulgate",
        "toc": toc,
        "sections": sections,
    }
    return payload, len(sections), total_articles


def fetch_summa_xml(cache_dir: str) -> str:
    os.makedirs(cache_dir, exist_ok=True)
    xml_path = os.path.join(cache_dir, "summa.xml")
    if os.path.isfile(xml_path) and os.path.getsize(xml_path) > 1_000_000:
        return xml_path
    print(f"Downloading {SUMMA_XML_URL} -> {xml_path} ...")
    req = urllib.request.Request(SUMMA_XML_URL, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(req, timeout=60) as resp:
        data = resp.read()
    with open(xml_path, "wb") as f:
        f.write(data)
    return xml_path


def write_deterministic_gzip_json(path: str, payload: Dict[str, Any]) -> Tuple[int, int]:
    raw_bytes = json.dumps(
        payload,
        ensure_ascii=False,
        separators=(",", ":"),
    ).encode("utf-8")
    gz_bytes = gzip.compress(raw_bytes, compresslevel=9, mtime=0)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(gz_bytes)
    return len(raw_bytes), len(gz_bytes)


def main() -> None:
    parser = argparse.ArgumentParser(description="Build Summa Theologiae gzipped JSON assets.")
    script_dir = os.path.dirname(os.path.abspath(__file__))
    default_out = os.path.abspath(
        os.path.join(script_dir, "..", "..", "assets", "catechism", "json")
    )
    parser.add_argument(
        "--cache-dir",
        default="/tmp/twelve_stars_summa_cache",
        help="Directory to cache downloaded summa.xml",
    )
    parser.add_argument(
        "--out-dir",
        default=default_out,
        help="Output directory for summa_theologiae_*.json.gz files",
    )
    args = parser.parse_args()

    xml_path = fetch_summa_xml(args.cache_dir)
    print(f"Parsing {xml_path} ...")
    tree = ET.parse(xml_path)
    root = tree.getroot()
    body = root.find(".//ThML.body")
    if body is None:
        raise RuntimeError("Invalid ThML XML: missing <ThML.body>")

    grand_sections = 0
    grand_articles = 0
    grand_raw = 0
    grand_gz = 0

    for spec in PART_SPECS:
        payload, sec_count, art_count = build_part_book(body, spec)
        out_path = os.path.join(args.out_dir, spec["filename"])
        raw_sz, gz_sz = write_deterministic_gzip_json(out_path, payload)
        grand_sections += sec_count
        grand_articles += art_count
        grand_raw += raw_sz
        grand_gz += gz_sz
        print(
            f"  {spec['filename']:32s}  {sec_count:3d} sections, "
            f"{art_count:3d} articles  ({raw_sz/1024/1024:.2f} MB -> {gz_sz/1024:.0f} KB gz)"
        )

    print(
        f"\nBuilt 5 Summa Theologiae volumes: {grand_sections} sections, "
        f"{grand_articles:,} articles ({grand_raw/1024/1024:.2f} MB raw -> "
        f"{grand_gz/1024/1024:.2f} MB gzipped)"
    )


if __name__ == "__main__":
    main()
