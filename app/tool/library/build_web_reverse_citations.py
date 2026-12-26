#!/usr/bin/env python3
"""Build factual reverse Bible citation index for official web-hosted Magisterial texts.

IMPORTANT (Copyright Compliance):
This script extracts ONLY non-copyrightable factual bibliographic pointers:
  (Bible book/chapter/verse) -> (document ID, paragraph number, section heading, official vatican.va URL)
ZERO body prose or text snippets from copyrighted translations are stored in
the output file (`app/assets/catechism/web_reverse_citations.json.gz`).

Covered official vatican.va corpora:
  1. Catechism of the Catholic Church (1992) — all ~250 per-section ENG0015 pages
  2. Second Vatican Council (1962-1965) — all 16 Constitutions, Decrees & Declarations
  3. Modern Papal Encyclicals (1943-2024) — 15 flagship encyclicals (Pius XII to Francis)
"""

from __future__ import annotations

import argparse
import concurrent.futures
import gzip
import html
import json
import os
import re
import urllib.request
from typing import Any, Dict, List, Optional, Set, Tuple


USER_AGENT = "TwelveStarsCitationIndexer/1.0 (+https://twelvestars.app)"

# Official Vatican II documents (all 16)
VATICAN_II_DOCS: List[Dict[str, str]] = [
    {
        "sourceId": "v2_sacrosanctum_concilium",
        "bookId": "vatican_ii_documents",
        "volumeKey": "sacrosanctum_concilium",
        "bookTitle": "Second Vatican Council",
        "docTitle": "Sacrosanctum Concilium (On the Sacred Liturgy)",
        "author": "Second Vatican Council (1963)",
        "url": "https://www.vatican.va/archive/hist_councils/ii_vatican_council/documents/vat-ii_const_19631204_sacrosanctum-concilium_en.html",
    },
    {
        "sourceId": "v2_lumen_gentium",
        "bookId": "vatican_ii_documents",
        "volumeKey": "lumen_gentium",
        "bookTitle": "Second Vatican Council",
        "docTitle": "Lumen Gentium (Dogmatic Constitution on the Church)",
        "author": "Second Vatican Council (1964)",
        "url": "https://www.vatican.va/archive/hist_councils/ii_vatican_council/documents/vat-ii_const_19641121_lumen-gentium_en.html",
    },
    {
        "sourceId": "v2_dei_verbum",
        "bookId": "vatican_ii_documents",
        "volumeKey": "dei_verbum",
        "bookTitle": "Second Vatican Council",
        "docTitle": "Dei Verbum (Dogmatic Constitution on Divine Revelation)",
        "author": "Second Vatican Council (1965)",
        "url": "https://www.vatican.va/archive/hist_councils/ii_vatican_council/documents/vat-ii_const_19651118_dei-verbum_en.html",
    },
    {
        "sourceId": "v2_gaudium_et_spes",
        "bookId": "vatican_ii_documents",
        "volumeKey": "gaudium_et_spes",
        "bookTitle": "Second Vatican Council",
        "docTitle": "Gaudium et Spes (The Church in the Modern World)",
        "author": "Second Vatican Council (1965)",
        "url": "https://www.vatican.va/archive/hist_councils/ii_vatican_council/documents/vat-ii_const_19651207_gaudium-et-spes_en.html",
    },
    {
        "sourceId": "v2_inter_mirifica",
        "bookId": "vatican_ii_documents",
        "volumeKey": "inter_mirifica",
        "bookTitle": "Second Vatican Council",
        "docTitle": "Inter Mirifica (Means of Social Communication)",
        "author": "Second Vatican Council (1963)",
        "url": "https://www.vatican.va/archive/hist_councils/ii_vatican_council/documents/vat-ii_decree_19631204_inter-mirifica_en.html",
    },
    {
        "sourceId": "v2_orientalium_ecclesiarum",
        "bookId": "vatican_ii_documents",
        "volumeKey": "orientalium_ecclesiarum",
        "bookTitle": "Second Vatican Council",
        "docTitle": "Orientalium Ecclesiarum (Eastern Catholic Churches)",
        "author": "Second Vatican Council (1964)",
        "url": "https://www.vatican.va/archive/hist_councils/ii_vatican_council/documents/vat-ii_decree_19641121_orientalium-ecclesiarum_en.html",
    },
    {
        "sourceId": "v2_unitatis_redintegratio",
        "bookId": "vatican_ii_documents",
        "volumeKey": "unitatis_redintegratio",
        "bookTitle": "Second Vatican Council",
        "docTitle": "Unitatis Redintegratio (Decree on Ecumenism)",
        "author": "Second Vatican Council (1964)",
        "url": "https://www.vatican.va/archive/hist_councils/ii_vatican_council/documents/vat-ii_decree_19641121_unitatis-redintegratio_en.html",
    },
    {
        "sourceId": "v2_christus_dominus",
        "bookId": "vatican_ii_documents",
        "volumeKey": "christus_dominus",
        "bookTitle": "Second Vatican Council",
        "docTitle": "Christus Dominus (Pastoral Office of Bishops)",
        "author": "Second Vatican Council (1965)",
        "url": "https://www.vatican.va/archive/hist_councils/ii_vatican_council/documents/vat-ii_decree_19651028_christus-dominus_en.html",
    },
    {
        "sourceId": "v2_perfectae_caritatis",
        "bookId": "vatican_ii_documents",
        "volumeKey": "perfectae_caritatis",
        "bookTitle": "Second Vatican Council",
        "docTitle": "Perfectae Caritatis (Adaptation and Renewal of Religious Life)",
        "author": "Second Vatican Council (1965)",
        "url": "https://www.vatican.va/archive/hist_councils/ii_vatican_council/documents/vat-ii_decree_19651028_perfectae-caritatis_en.html",
    },
    {
        "sourceId": "v2_optatam_totius",
        "bookId": "vatican_ii_documents",
        "volumeKey": "optatam_totius",
        "bookTitle": "Second Vatican Council",
        "docTitle": "Optatam Totius (Decree on Priestly Training)",
        "author": "Second Vatican Council (1965)",
        "url": "https://www.vatican.va/archive/hist_councils/ii_vatican_council/documents/vat-ii_decree_19651028_optatam-totius_en.html",
    },
    {
        "sourceId": "v2_gravissimum_educationis",
        "bookId": "vatican_ii_documents",
        "volumeKey": "gravissimum_educationis",
        "bookTitle": "Second Vatican Council",
        "docTitle": "Gravissimum Educationis (Declaration on Christian Education)",
        "author": "Second Vatican Council (1965)",
        "url": "https://www.vatican.va/archive/hist_councils/ii_vatican_council/documents/vat-ii_decl_19651028_gravissimum-educationis_en.html",
    },
    {
        "sourceId": "v2_nostra_aetate",
        "bookId": "vatican_ii_documents",
        "volumeKey": "nostra_aetate",
        "bookTitle": "Second Vatican Council",
        "docTitle": "Nostra Aetate (Relation to Non-Christian Religions)",
        "author": "Second Vatican Council (1965)",
        "url": "https://www.vatican.va/archive/hist_councils/ii_vatican_council/documents/vat-ii_decl_19651028_nostra-aetate_en.html",
    },
    {
        "sourceId": "v2_apostolicam_actuositatem",
        "bookId": "vatican_ii_documents",
        "volumeKey": "apostolicam_actuositatem",
        "bookTitle": "Second Vatican Council",
        "docTitle": "Apostolicam Actuositatem (Apostolate of the Laity)",
        "author": "Second Vatican Council (1965)",
        "url": "https://www.vatican.va/archive/hist_councils/ii_vatican_council/documents/vat-ii_decree_19651118_apostolicam-actuositatem_en.html",
    },
    {
        "sourceId": "v2_dignitatis_humanae",
        "bookId": "vatican_ii_documents",
        "volumeKey": "dignitatis_humanae",
        "bookTitle": "Second Vatican Council",
        "docTitle": "Dignitatis Humanae (Declaration on Religious Freedom)",
        "author": "Second Vatican Council (1965)",
        "url": "https://www.vatican.va/archive/hist_councils/ii_vatican_council/documents/vat-ii_decl_19651207_dignitatis-humanae_en.html",
    },
    {
        "sourceId": "v2_ad_gentes",
        "bookId": "vatican_ii_documents",
        "volumeKey": "ad_gentes",
        "bookTitle": "Second Vatican Council",
        "docTitle": "Ad Gentes (Mission Activity of the Church)",
        "author": "Second Vatican Council (1965)",
        "url": "https://www.vatican.va/archive/hist_councils/ii_vatican_council/documents/vat-ii_decree_19651207_ad-gentes_en.html",
    },
    {
        "sourceId": "v2_presbyterorum_ordinis",
        "bookId": "vatican_ii_documents",
        "volumeKey": "presbyterorum_ordinis",
        "bookTitle": "Second Vatican Council",
        "docTitle": "Presbyterorum Ordinis (Ministry and Life of Priests)",
        "author": "Second Vatican Council (1965)",
        "url": "https://www.vatican.va/archive/hist_councils/ii_vatican_council/documents/vat-ii_decree_19651207_presbyterorum-ordinis_en.html",
    },
]

# Official Modern Papal Encyclicals (1943-2024)
MODERN_ENCYCLICAL_DOCS: List[Dict[str, str]] = [
    {
        "sourceId": "enc_mystici_corporis",
        "bookId": "modern_papal_encyclicals",
        "volumeKey": "mystici_corporis",
        "bookTitle": "Modern Papal Encyclicals",
        "docTitle": "Mystici Corporis Christi (1943)",
        "author": "Pope Pius XII",
        "url": "https://www.vatican.va/content/pius-xii/en/encyclicals/documents/hf_p-xii_enc_29061943_mystici-corporis-christi.html",
    },
    {
        "sourceId": "enc_divino_afflante",
        "bookId": "modern_papal_encyclicals",
        "volumeKey": "divino_afflante",
        "bookTitle": "Modern Papal Encyclicals",
        "docTitle": "Divino Afflante Spiritu (1943)",
        "author": "Pope Pius XII",
        "url": "https://www.vatican.va/content/pius-xii/en/encyclicals/documents/hf_p-xii_enc_30091943_divino-afflante-spiritu.html",
    },
    {
        "sourceId": "enc_humani_generis",
        "bookId": "modern_papal_encyclicals",
        "volumeKey": "humani_generis",
        "bookTitle": "Modern Papal Encyclicals",
        "docTitle": "Humani Generis (1950)",
        "author": "Pope Pius XII",
        "url": "https://www.vatican.va/content/pius-xii/en/encyclicals/documents/hf_p-xii_enc_12081950_humani-generis.html",
    },
    {
        "sourceId": "enc_pacem_in_terris",
        "bookId": "modern_papal_encyclicals",
        "volumeKey": "pacem_in_terris",
        "bookTitle": "Modern Papal Encyclicals",
        "docTitle": "Pacem in Terris (1963)",
        "author": "Pope St. John XXIII",
        "url": "https://www.vatican.va/content/john-xxiii/en/encyclicals/documents/hf_j-xxiii_enc_11041963_pacem.html",
    },
    {
        "sourceId": "enc_humanae_vitae",
        "bookId": "modern_papal_encyclicals",
        "volumeKey": "humanae_vitae",
        "bookTitle": "Modern Papal Encyclicals",
        "docTitle": "Humanae Vitae (1968)",
        "author": "Pope St. Paul VI",
        "url": "https://www.vatican.va/content/paul-vi/en/encyclicals/documents/hf_p-vi_enc_25071968_humanae-vitae.html",
    },
    {
        "sourceId": "enc_redemptor_hominis",
        "bookId": "modern_papal_encyclicals",
        "volumeKey": "redemptor_hominis",
        "bookTitle": "Modern Papal Encyclicals",
        "docTitle": "Redemptor Hominis (1979)",
        "author": "Pope St. John Paul II",
        "url": "https://www.vatican.va/content/john-paul-ii/en/encyclicals/documents/hf_jp-ii_enc_04031979_redemptor-hominis.html",
    },
    {
        "sourceId": "enc_veritatis_splendor",
        "bookId": "modern_papal_encyclicals",
        "volumeKey": "veritatis_splendor",
        "bookTitle": "Modern Papal Encyclicals",
        "docTitle": "Veritatis Splendor (1993)",
        "author": "Pope St. John Paul II",
        "url": "https://www.vatican.va/content/john-paul-ii/en/encyclicals/documents/hf_jp-ii_enc_06081993_veritatis-splendor.html",
    },
    {
        "sourceId": "enc_evangelium_vitae",
        "bookId": "modern_papal_encyclicals",
        "volumeKey": "evangelium_vitae",
        "bookTitle": "Modern Papal Encyclicals",
        "docTitle": "Evangelium Vitae (1995)",
        "author": "Pope St. John Paul II",
        "url": "https://www.vatican.va/content/john-paul-ii/en/encyclicals/documents/hf_jp-ii_enc_25031995_evangelium-vitae.html",
    },
    {
        "sourceId": "enc_ut_unum_sint",
        "bookId": "modern_papal_encyclicals",
        "volumeKey": "ut_unum_sint",
        "bookTitle": "Modern Papal Encyclicals",
        "docTitle": "Ut Unum Sint (1995)",
        "author": "Pope St. John Paul II",
        "url": "https://www.vatican.va/content/john-paul-ii/en/encyclicals/documents/hf_jp-ii_enc_25051995_ut-unum-sint.html",
    },
    {
        "sourceId": "enc_fides_et_ratio",
        "bookId": "modern_papal_encyclicals",
        "volumeKey": "fides_et_ratio",
        "bookTitle": "Modern Papal Encyclicals",
        "docTitle": "Fides et Ratio (1998)",
        "author": "Pope St. John Paul II",
        "url": "https://www.vatican.va/content/john-paul-ii/en/encyclicals/documents/hf_jp-ii_enc_14091998_fides-et-ratio.html",
    },
    {
        "sourceId": "enc_ecclesia_de_eucharistia",
        "bookId": "modern_papal_encyclicals",
        "volumeKey": "ecclesia_de_eucharistia",
        "bookTitle": "Modern Papal Encyclicals",
        "docTitle": "Ecclesia de Eucharistia (2003)",
        "author": "Pope St. John Paul II",
        "url": "https://www.vatican.va/content/john-paul-ii/en/encyclicals/documents/hf_jp-ii_enc_20030417_eccl-de-euch.html",
    },
    {
        "sourceId": "enc_deus_caritas_est",
        "bookId": "modern_papal_encyclicals",
        "volumeKey": "deus_caritas_est",
        "bookTitle": "Modern Papal Encyclicals",
        "docTitle": "Deus Caritas Est (2005)",
        "author": "Pope Benedict XVI",
        "url": "https://www.vatican.va/content/benedict-xvi/en/encyclicals/documents/hf_ben-xvi_enc_20051225_deus-caritas-est.html",
    },
    {
        "sourceId": "enc_spe_salvi",
        "bookId": "modern_papal_encyclicals",
        "volumeKey": "spe_salvi",
        "bookTitle": "Modern Papal Encyclicals",
        "docTitle": "Spe Salvi (2007)",
        "author": "Pope Benedict XVI",
        "url": "https://www.vatican.va/content/benedict-xvi/en/encyclicals/documents/hf_ben-xvi_enc_20071130_spe-salvi.html",
    },
    {
        "sourceId": "enc_laudato_si",
        "bookId": "modern_papal_encyclicals",
        "volumeKey": "laudato_si",
        "bookTitle": "Modern Papal Encyclicals",
        "docTitle": "Laudato Si' (2015)",
        "author": "Pope Francis",
        "url": "https://www.vatican.va/content/francesco/en/encyclicals/documents/papa-francesco_20150524_enciclica-laudato-si.html",
    },
    {
        "sourceId": "enc_dilexit_nos",
        "bookId": "modern_papal_encyclicals",
        "volumeKey": "dilexit_nos",
        "bookTitle": "Modern Papal Encyclicals",
        "docTitle": "Dilexit Nos (2024)",
        "author": "Pope Francis",
        "url": "https://www.vatican.va/content/francesco/en/encyclicals/documents/20241024-enciclica-dilexit-nos.html",
    },
]


def load_bible_metadata(bible_metadata_dart: str) -> Tuple[Dict[int, Dict[str, Any]], Dict[str, int]]:
    """Parse canonical `catholicBooks` and `bookAliases` directly from `bible_metadata.dart`."""
    with open(bible_metadata_dart, "r", encoding="utf-8") as f:
        src = f.read()

    books_by_num: Dict[int, Dict[str, Any]] = {}
    alias_to_num: Dict[str, int] = {}

    book_re = re.compile(
        r"BibleBook\(\s*bookNumber:\s*(\d+),\s*bookName:\s*'([^']+)',\s*abbrev:\s*'([^']+)',\s*chaptersCount:\s*(\d+)",
        re.S,
    )
    for m in book_re.finditer(src):
        num = int(m.group(1))
        name = m.group(2)
        abbrev = m.group(3)
        chapters = int(m.group(4))
        books_by_num[num] = {"bookNumber": num, "bookName": name, "abbrev": abbrev, "chaptersCount": chapters}
        alias_to_num[name.lower()] = num
        alias_to_num[abbrev.lower()] = num

    # Parse ALL canonical `alias('...', N);` definitions directly from `bible_metadata.dart`
    # so the in-app `catholicBookAliases` table is the single source of truth (including
    # Douay-Rheims names like 3/4 Kings, Isaias, Jeremias, Tobias, Ecclesiasticus, Apocalypse).
    for m in re.finditer(r"alias\(\s*'([^']+)'\s*,\s*(\d+)\s*\)\s*;", src):
        alias_to_num[m.group(1).lower()] = int(m.group(2))

    abbrev_to_num: Dict[str, int] = {
        meta["abbrev"].upper(): num for num, meta in books_by_num.items()
    }

    # Add Vatican / Nova Vulgata 2-letter footnote abbreviations (which are safe in
    # structured footnotes/parentheticals, whereas `bible_metadata.dart` omits 2-letter
    # prose-colliding tokens like `is`, `am`, `in`, `no`). Always mapped via canonical
    # USFM `abbrev` from `bible_metadata.dart` — never hardcode bookNumber integers!
    extra_vatican_footnote_aliases: Dict[str, str] = {
        "gn": "GEN",
        "lv": "LEV",
        "nm": "NUM",
        "dt": "DEU",
        "jg": "JDG", "jgs": "JDG",
        "ru": "RUT",
        "1 sm": "1SA", "1sm": "1SA",
        "2 sm": "2SA", "2sm": "2SA",
        "1 kgs": "1KI", "1 kg": "1KI", "1kgs": "1KI",
        "2 kgs": "2KI", "2 kg": "2KI", "2kgs": "2KI",
        "1 chr": "1CH", "1 ch": "1CH", "1chr": "1CH",
        "2 chr": "2CH", "2 ch": "2CH", "2chr": "2CH",
        "tb": "TOB",
        "jth": "JDT",
        "1 mc": "1MA", "1mc": "1MA",
        "2 mc": "2MA", "2mc": "2MA",
        "jb": "JOB",
        "pr": "PRO", "prv": "PRO",
        "qoh": "ECC", "qo": "ECC",
        "sg": "SNG", "ct": "SNG",
        "ws": "WIS", "sap": "WIS",
        "eccli": "SIR",
        "is": "ISA",
        "jr": "JER",
        "lm": "LAM",
        "ez": "EZK", "ezk": "EZK",
        "dn": "DAN",
        "os": "HOS",
        "jl": "JOL",
        "am": "AMO",
        "ob": "OBA", "abd": "OBA",
        "mi": "MIC",
        "na": "NAM",
        "soph": "ZEP",
        "hg": "HAG", "agg": "HAG",
        "zec": "ZEC", "zach": "ZEC",
        "ml": "MAL",
        "matth": "MAT",
        "mrk": "MRK", "mc": "MRK",
        "lc": "LUK",
        "io": "JHN", "jo": "JHN",
        "rm": "ROM",
        "1 co": "1CO", "2 co": "2CO",
        "ga": "GAL",
        "1 th": "1TH", "2 th": "2TH",
        "1 tm": "1TI", "1tm": "1TI",
        "2 tm": "2TI", "2tm": "2TI",
        "ti": "TIT",
        "phlm": "PHM",
        "iac": "JAM",
        "1 pt": "1PE", "1pt": "1PE", "1 pe": "1PE",
        "2 pt": "2PE", "2pt": "2PE", "2 pe": "2PE",
        "1 joh": "1JN", "1 io": "1JN", "1 jo": "1JN",
        "2 joh": "2JN", "2 io": "2JN", "2 jo": "2JN",
        "3 joh": "3JN", "3 io": "3JN", "3 jo": "3JN",
        "jd": "JUD",
        "ap": "REV",
    }
    for k, abbr in extra_vatican_footnote_aliases.items():
        if abbr in abbrev_to_num and k not in alias_to_num:
            alias_to_num[k] = abbrev_to_num[abbr]

    return books_by_num, alias_to_num


# Single-chapter books where `Jude 9` or `Phlm 10` means chapter 1, verse N
SINGLE_CHAPTER_ABBREVS: Set[str] = {"OBA", "PHM", "2JN", "3JN", "JUD"}


def load_chapter_max_verses(usfm_dir: str) -> Dict[Tuple[int, int], int]:
    """Read actual per-(bookNum, chapter) max verse counts from bundled CPDV USFM files.

    Adds a small versification allowance (+2 verses, plus neighbor-chapter max for
    Psalms where Masoretic/Vulgate chapter numbers shift by 1) so legitimate modern
    references pass while impossible Vatican HTML typos (`Dt 6:45`, `Rom 6:34`,
    `1 Tim 2:45`) are rejected.
    """
    raw_counts: Dict[Tuple[int, int], int] = {}
    if not os.path.isdir(usfm_dir):
        return raw_counts

    for fname in os.listdir(usfm_dir):
        if not fname.endswith(".usfm"):
            continue
        m_b = re.match(r"^(\d{2})-", fname)
        if not m_b:
            continue
        book_num = int(m_b.group(1))
        ch = 0
        with open(os.path.join(usfm_dir, fname), "r", encoding="utf-8", errors="replace") as f:
            for line in f:
                if line.startswith("\\c "):
                    m_c = re.match(r"^\\c\s+(\d+)", line)
                    if m_c:
                        ch = int(m_c.group(1))
                elif ch > 0 and line.startswith("\\v "):
                    m_v = re.match(r"^\\v\s+(\d+)(?:-(\d+))?", line)
                    if m_v:
                        v = int(m_v.group(2) or m_v.group(1))
                        if v > raw_counts.get((book_num, ch), 0):
                            raw_counts[(book_num, ch)] = v

    bounds: Dict[Tuple[int, int], int] = {}
    for (bnum, ch), vmax in raw_counts.items():
        if bnum == 21:  # Psalms: Masoretic chapter N maps to Vulgate N-1, N, or N+1
            neighbor_max = max(
                raw_counts.get((bnum, ch - 1), 0),
                vmax,
                raw_counts.get((bnum, ch + 1), 0),
            )
            bounds[(bnum, ch)] = neighbor_max + 2
        else:
            bounds[(bnum, ch)] = vmax + 2
    # Joel (book 34) has 4 chapters in Masoretic/modern Bibles (ch 4 = Vulgate ch 3, 21 verses)
    if (34, 3) in raw_counts:
        bounds[(34, 4)] = raw_counts[(34, 3)] + 2
    return bounds


_ROMAN_VALS = {"i": 1, "v": 5, "x": 10, "l": 50, "c": 100, "d": 500, "m": 1000}
# Matches `BibleCitationParser._strictRomanRegex` exactly (case-insensitive)
_STRICT_ROMAN_RE = re.compile(
    r"^(?!$)(?:m{0,4}(?:cm|cd|d?c{0,3})(?:xc|xl|l?x{0,3})(?:ix|iv|v?i{0,3}))$",
    re.I,
)
_SAINT_PREFIX_RE = re.compile(r"^(?:st|saint)\s+")


def _roman_to_int(token: str) -> Optional[int]:
    """Convert a strict Roman numeral (1..150) to int, matching BibleCitationParser."""
    s = token.strip().lower()
    if not s or not _STRICT_ROMAN_RE.match(s):
        return None
    total = 0
    prev = 0
    for ch in reversed(s):
        v = _ROMAN_VALS[ch]
        if v < prev:
            total -= v
        else:
            total += v
            prev = v
    return total if 1 <= total <= 150 else None


def normalize_book_token(raw: str) -> str:
    s = raw.replace(".", " ").replace(",", " ").strip()
    s = re.sub(r"\s+", " ", s)
    # Match `BibleCitationParser`: strip St./Saint prefix and normalize Roman I-IV book prefixes
    low = _SAINT_PREFIX_RE.sub("", s.lower()).strip()
    low = re.sub(r"^iv\s+", "4 ", low)
    low = re.sub(r"^iii\s+", "3 ", low)
    low = re.sub(r"^ii\s+", "2 ", low)
    low = re.sub(r"^i\s+", "1 ", low)
    return low


# Patristic / Magisterial commentary contexts where "In Mt 16, 18: PL ..." is a work title, not a direct Bible ref
PATRISTIC_WORK_PREFIX_RE = re.compile(
    r"(?i)(?:in|hom\.?\s+in|comm\.?\s+in|tract\.?\s+in|enarr\.?\s+in|serm\.?\s+in|exp\.?\s+in)\s+$"
)


def extract_scripture_citations(
    text: str,
    books_by_num: Dict[int, Dict[str, Any]],
    alias_to_num: Dict[str, int],
    chapter_max_verses: Optional[Dict[Tuple[int, int], int]] = None,
) -> List[Tuple[int, int, Optional[int], Optional[int], str]]:
    """Extract validated (bookNum, chapter, verse, endVerse, displayLabel) tuples from a citation string.

    Aligned with the in-app `BibleCitationParser` (`bible_citation_parser.dart` &
    `bible_metadata.dart`): shares canonical `catholicBookAliases`, `St.`/`Saint`
    prefix stripping, Joel ch. 4 handling, strict case-insensitive Roman numeral
    chapters, `[N]` dual-psalm brackets, and `1-4`/`I-IV` book prefixes, plus
    footnote chaining (`; 18:18`), cross-chapter spans (`Is 52:13-53:12`), and
    period-space syntax (`Mt 7. 14`).
    """
    if not text or not text.strip():
        return []

    # Clean whitespace and HTML leftovers (collapse space before punctuation from `<i>Col</i>.,`)
    clean = html.unescape(text)
    clean = re.sub(r"<[^>]+>", " ", clean)
    clean = clean.replace("\u00a0", " ")
    clean = re.sub(r"\s+", " ", clean).strip()
    clean = re.sub(r"\s+([.,;:])", r"\1", clean)
    # Repair Vatican.va 1990s OCR typo where lowercase `l` replaced `1` before numbered books
    # (e.g. CCC § 221 footnote `l Jn 4:8, 16`, `l Cor 13:12`, `l Pt 3:21`, `l Tim 1:15`).
    clean = re.sub(
        r"(?<![A-Za-z0-9])l(?=\s+(?:Jn|John|Cor|Co|Tim|Tm|Pet|Pt|Pe|Thess|Th|Sam|Sm|Kings|Kgs|Kg|Chr|Ch|Mac|Macc|Mc)\b)",
        "1",
        clean,
    )

    # Split on semicolons while remembering the previous book for chained `18:18` segments
    segments = [seg.strip() for seg in re.split(r";", clean) if seg.strip()]
    results: List[Tuple[int, int, Optional[int], Optional[int], str]] = []
    seen: Set[Tuple[int, int, Optional[int], Optional[int]]] = set()

    # Verse spec supports single verses, same-chapter ranges, comma lists,
    # cross-chapter `13-53:12`, and comma-chained `ch:v` (`Jn 1:14, 3:16`,
    # `Acts 4:27, 10:38`) while NEVER swallowing the leading digit of a following
    # numbered book (`Col 1:15, 1 John 4:8`, `Rom 8:29, 2 Cor 3:18`) or
    # period-space chapter ref (`Mt 7. 14, 12. 11`).
    v_item_pat = (
        r"(?:\d{1,3}\s*:\s*\d{1,3}(?:\s*[-–—]\s*\d{1,3}(?:\s*:\s*\d{1,3})?)?"
        r"|(?!\d{1,3}\s*:)(?!\d{1,3}\.\s+\d)(?!\d{1,3}\s*(?:St\.\s*|Saint\s*)?[A-Z])"
        r"\d{1,3}(?:\s*[-–—]\s*\d{1,3}(?:\s*:\s*\d{1,3})?)?)"
    )
    v_list_pat = (
        r"(\d{1,3}(?:\s*[-–—]\s*\d{1,3}(?:\s*:\s*\d{1,3})?)?"
        r"(?:\s*,\s*" + v_item_pat + r")*)"
    )
    # Book prefix matches BibleCitationParser: 1-4 or Roman I-IV + optional St./Saint + book name
    book_pat = (
        r"((?:(?:[1-4]|(?:IV|III|II|I)(?=\s))\s*)?"
        r"(?:St\.\s*|Saint\s*)?"
        r"[A-Z][a-zA-Z]{1,16}\.?(?:\s+of\s+[A-Za-z]+)?)"
    )
    # Optional dual-psalm bracket `[23]` or `(22)` between chapter and verse separator (e.g. `Ps 23 [22]:1`)
    dual_psalm_pat = r"(?:\s*[\[\(][0-9ivxlcdmIVXLCDM]{1,7}[\]\)])?"
    # Regex matching `<Book> <ch>:<v-list>`, `<Book> <ch>,<v-list>`, `<Book> <ch>. <v-list>`,
    # or case-insensitive Roman chapter `<Book>, <ROMAN>, <v-list>` (`Apoc. xii. 1`, `II Tim. II, 11`)
    full_ref_re = re.compile(
        r"(?<![A-Za-z0-9])"
        + book_pat
        + r"[.,]?\s+"
        r"(\d{1,3}|[ivxlcdmIVXLCDM]{1,7})"
        + dual_psalm_pat
        + r"\s*([:,]|\.\s+)\s*"
        + v_list_pat
    )
    # Chained ref without book name at start of semicolon segment, e.g. `18:18`, `18:18-20`, `XX, 21`
    chained_ref_re = re.compile(
        r"^(?:cf\.?\s+|cfr\.?\s+|see\s+|and\s+)?(\d{1,3}|[ivxlcdmIVXLCDM]{1,7})"
        + dual_psalm_pat
        + r"\s*([:,]|\.\s+)\s*"
        + v_list_pat
    )

    last_book_num: Optional[int] = None

    def max_chapters_for(book_num: int, meta: Dict[str, Any]) -> int:
        # Match BibleCitationParser: Joel (34) has 4 chapters in Masoretic/modern numbering
        return 4 if book_num == 34 else meta["chaptersCount"]

    def parse_chapter(raw_ch: str) -> Optional[int]:
        if raw_ch.isdigit():
            return int(raw_ch)
        return _roman_to_int(raw_ch)

    def max_v_for(book_num: int, ch: int) -> int:
        if chapter_max_verses:
            return chapter_max_verses.get((book_num, ch), 176)
        return 176

    def emit_range(book_num: int, ch: int, v1: int, v2: Optional[int]) -> None:
        meta = books_by_num.get(book_num)
        if not meta or ch < 1 or ch > max_chapters_for(book_num, meta):
            return
        upper = max_v_for(book_num, ch)
        if v1 < 1 or v1 > upper:
            return
        if v2 is not None:
            if v2 < v1 or v2 > upper or (v2 - v1) > 40:
                return
            if v2 == v1:
                v2 = None
        key = (book_num, ch, v1, v2)
        if key in seen:
            return
        seen.add(key)
        label = (
            f"{meta['bookName']} {ch}:{v1}-{v2}"
            if v2 is not None
            else f"{meta['bookName']} {ch}:{v1}"
        )
        results.append((book_num, ch, v1, v2, label))

    def add_parsed(book_num: int, ch: int, v_spec: str) -> None:
        meta = books_by_num.get(book_num)
        max_ch = max_chapters_for(book_num, meta) if meta else 0
        if not meta or ch < 1 or ch > max_ch:
            return
        cur_ch = ch
        for part in re.split(r"\s*,\s*", v_spec.strip()):
            part = part.strip()
            # Handle comma-chained chapter:verse (e.g. `Jn 1:14, 3:16`, `Acts 4:27, 10:38`)
            m_chv = re.match(
                r"^(\d{1,3})\s*:\s*(\d{1,3})(?:\s*[-–—]\s*(\d{1,3})(?:\s*:\s*(\d{1,3}))?)?$",
                part,
            )
            if m_chv:
                new_ch = int(m_chv.group(1))
                v1 = int(m_chv.group(2))
                if 1 <= new_ch <= max_ch:
                    cur_ch = new_ch
                    if m_chv.group(4):
                        ch2 = int(m_chv.group(3))
                        v2 = int(m_chv.group(4))
                        if cur_ch < ch2 <= max_ch:
                            ch1_end = (
                                max(v1, chapter_max_verses[(book_num, cur_ch)] - 2)
                                if chapter_max_verses and (book_num, cur_ch) in chapter_max_verses
                                else v1
                            )
                            emit_range(book_num, cur_ch, v1, ch1_end if ch1_end > v1 else None)
                            emit_range(book_num, ch2, 1, v2)
                            cur_ch = ch2
                    else:
                        v2 = int(m_chv.group(3)) if m_chv.group(3) else None
                        emit_range(book_num, cur_ch, v1, v2)
                continue

            # Handle cross-chapter span `v1-ch2:v2` (e.g. `Is 52:13-53:12`)
            m_cross = re.match(
                r"^(\d{1,3})\s*[-–—]\s*(\d{1,3})\s*:\s*(\d{1,3})$", part
            )
            if m_cross:
                v1 = int(m_cross.group(1))
                ch2 = int(m_cross.group(2))
                v2 = int(m_cross.group(3))
                if cur_ch < ch2 <= max_ch:
                    if chapter_max_verses and (book_num, cur_ch) in chapter_max_verses:
                        ch1_end = max(v1, chapter_max_verses[(book_num, cur_ch)] - 2)
                    else:
                        ch1_end = v1
                    emit_range(book_num, cur_ch, v1, ch1_end if ch1_end > v1 else None)
                    emit_range(book_num, ch2, 1, v2)
                    cur_ch = ch2
                continue

            m_v = re.match(r"^(\d{1,3})(?:\s*[-–—]\s*(\d{1,3}))?$", part)
            if not m_v:
                continue
            v1 = int(m_v.group(1))
            v2 = int(m_v.group(2)) if m_v.group(2) else None
            emit_range(book_num, cur_ch, v1, v2)

    for seg in segments:
        # Use an explicit cursor loop matching `BibleCitationParser.parse`:
        # when a matched prefix is NOT a Bible book (`GS 22, 1 John 4:8`,
        # `LG 8, 1 Cor 13:4`, `Sess. VI, 1 John 4:8`), retry at `m.start() + 1`
        # so the non-book prefix never swallows the `1`/`2` of a following book.
        matched_any = False
        pos = 0
        while pos < len(seg):
            m = full_ref_re.search(seg, pos)
            if not m:
                break
            raw_book = m.group(1)
            norm = normalize_book_token(raw_book)
            book_num = alias_to_num.get(norm)
            if book_num is None:
                pos = m.start() + 1
                continue

            pos = m.end()
            prefix_ctx = seg[max(0, m.start() - 25) : m.start()]
            if PATRISTIC_WORK_PREFIX_RE.search(prefix_ctx):
                continue
            raw_ch = m.group(2)
            sep = m.group(3).strip()
            # Guard: if separator is `,` or `.`, reject if segment is a Patrologia/AAS/Denzinger ref
            after_ctx = seg[m.end() : min(len(seg), m.end() + 20)]
            if sep in (",", ".") and re.search(
                r"(?i)\b(PL|P\.L\.|PG|P\.G\.|Migne|CSEL|CCL|AAS|A\.A\.S\.|DS|SC)\b", seg
            ):
                continue
            if sep == "," and re.match(r"^\s*:\s*(PL|PG|AAS|DS)", after_ctx):
                continue

            ch = parse_chapter(raw_ch)
            if ch is None:
                continue
            v_spec = m.group(4)
            add_parsed(book_num, ch, v_spec)
            last_book_num = book_num
            matched_any = True

        if not matched_any and last_book_num is not None:
            cm = chained_ref_re.match(seg)
            if cm:
                ch = parse_chapter(cm.group(1))
                sep = cm.group(2).strip()
                if ch is not None and not (
                    sep in (",", ".")
                    and re.search(
                        r"(?i)\b(PL|P\.L\.|PG|P\.G\.|Migne|CSEL|CCL|AAS|A\.A\.S\.|DS|SC)\b",
                        seg,
                    )
                ):
                    add_parsed(last_book_num, ch, cm.group(3))
            else:
                last_book_num = None

    return results


def fetch_text(url: str, cache_path: Optional[str] = None, encoding: str = "utf-8") -> str:
    if cache_path and os.path.exists(cache_path):
        with open(cache_path, "rb") as f:
            return f.read().decode(encoding, errors="replace")
    import time

    last_err: Optional[Exception] = None
    for attempt in range(4):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(req, timeout=30) as resp:
                data = resp.read()
            if cache_path:
                os.makedirs(os.path.dirname(cache_path), exist_ok=True)
                with open(cache_path, "wb") as f:
                    f.write(data)
            return data.decode(encoding, errors="replace")
        except Exception as e:
            last_err = e
            time.sleep(0.5 * (attempt + 1))
    raise RuntimeError(f"Failed to fetch {url} after retries: {last_err}")


def clean_plain(raw: str) -> str:
    s = html.unescape(raw)
    s = re.sub(r"<[^>]+>", " ", s)
    s = s.replace("\u00a0", " ")
    return re.sub(r"\s+", " ", s).strip()


_ROMAN_HEADING_TOKEN_RE = re.compile(
    r"^(?:I|II|III|IV|V|VI|VII|VIII|IX|X|XI|XII|XIII|XIV|XV|XVI|XVII|XVIII|XIX|XX)$",
    re.I,
)


def _smart_title(text: str) -> str:
    """Title-case an ALL-CAPS heading while preserving Roman numerals and `'s`."""
    words = text.split()
    out: List[str] = []
    for w in words:
        core = w.strip(".,:;()[]\"'")
        if core and _ROMAN_HEADING_TOKEN_RE.match(core):
            out.append(w.upper())
        else:
            titled = w.lower().capitalize()
            # Keep possessive `'s` / `'t` lowercase instead of Python str.title()'s `'S`
            titled = re.sub(r"(['’])([A-Z])\b", lambda m: m.group(1) + m.group(2).lower(), titled)
            out.append(titled)
    return " ".join(out)


def clean_heading(raw: str) -> str:
    s = clean_plain(raw)
    if len(s) > 120:
        s = s[:117].rstrip() + "..."
    return s


# ---------------------------------------------------------------------------
# 1. Catechism of the Catholic Church (vatican.va/archive/ENG0015/)
# ---------------------------------------------------------------------------

def index_ccc(
    cache_dir: str,
    books_by_num: Dict[int, Dict[str, Any]],
    alias_to_num: Dict[str, int],
    chapter_max_verses: Optional[Dict[Tuple[int, int], int]] = None,
) -> List[Dict[str, Any]]:
    ccc_cache = os.path.join(cache_dir, "ccc")
    index_html = fetch_text(
        "https://www.vatican.va/archive/ENG0015/_INDEX.HTM",
        os.path.join(ccc_cache, "_INDEX.HTM"),
        encoding="latin-1",
    )
    pages = sorted(set(re.findall(r"__P[0-9A-Z]+\.HTM", index_html)))
    print(f"  CCC: discovered {len(pages)} official section pages on vatican.va")

    def process_page(page: str) -> List[Dict[str, Any]]:
        url = f"https://www.vatican.va/archive/ENG0015/{page}"
        raw = fetch_text(url, os.path.join(ccc_cache, page), encoding="latin-1")

        # Extract concise section heading from `<meta name="part" content="...">`
        meta_m = re.search(r'<meta\s+name="part"\s+content="([^"]+)"', raw, re.I)
        heading = "Catechism of the Catholic Church"
        if meta_m:
            parts = [clean_heading(p) for p in html.unescape(meta_m.group(1)).split(">") if p.strip()]
            if parts:
                heading = parts[-1]
                if heading.isupper() and len(heading) > 6:
                    heading = _smart_title(heading)

        # Map footnote IDs (`$NH`) -> footnote text
        fn_map: Dict[str, str] = {}
        fn_re = re.compile(
            r'<a\s+name=(\$[0-9A-Z]+)\s+href=#-[0-9A-Z]+>[^<]*</a>\s*</b></font>\s*<font[^>]*>(.*?)</font>',
            re.S | re.I,
        )
        for fm in fn_re.finditer(raw):
            fn_map[fm.group(1).upper()] = fm.group(2)

        if not fn_map:
            fn_re2 = re.compile(
                r'<a\s+name=(\$[0-9A-Z]+)\b[^>]*>[^<]*</a>(.*?)(?=<a\s+name=\$[0-9A-Z]+|<center><br><br><hr|$)',
                re.S | re.I,
            )
            for fm in fn_re2.finditer(raw):
                fn_map[fm.group(1).upper()] = fm.group(2)

        # Split off bottom footnotes area before scanning body `<p>` tags
        body_part = raw.split("<hr size=1 width=30%", 1)[0]
        p_re = re.compile(r"<p\b[^>]*>(.*?)</p>", re.S | re.I)
        current_para: Optional[str] = None
        hits: List[Dict[str, Any]] = []
        page_seen: Set[Tuple[str, int, int, Optional[int], Optional[int]]] = set()

        for pm in p_re.finditer(body_part):
            p_html = pm.group(1)
            p_plain = clean_plain(p_html)
            num_m = re.match(r"^(\d{1,4})\b", p_plain)
            if num_m:
                n = int(num_m.group(1))
                if 1 <= n <= 2865:
                    current_para = str(n)
            if not current_para:
                continue

            cite_sources: List[str] = []
            # Footnote links inside this paragraph
            for fn_id in re.findall(r"href=#(\$[0-9A-Z]+)", p_html, re.I):
                fn_body = fn_map.get(fn_id.upper(), "")
                if fn_body:
                    cite_sources.append(fn_body)
            # Also inline parenthetical Scripture citations in CCC body
            cite_sources.extend(re.findall(r"\(([^()]{3,140})\)", p_plain))

            for ctext in cite_sources:
                for bnum, ch, v1, v2, label in extract_scripture_citations(
                    ctext, books_by_num, alias_to_num, chapter_max_verses
                ):
                    key = (current_para, bnum, ch, v1, v2)
                    if key in page_seen:
                        continue
                    page_seen.add(key)
                    hits.append(
                        {
                            "sourceId": "ccc_usccb",
                            "url": url,
                            "heading": heading,
                            "paragraphLabel": f"§ {current_para}",
                            "scrollTarget": current_para,
                            "bookNumber": bnum,
                            "chapter": ch,
                            "verse": v1,
                            "endVerse": v2,
                            "verseSystem": "modern",
                            "displayLabel": label,
                        }
                    )

        return hits

    all_hits: List[Dict[str, Any]] = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as ex:
        for page_hits in ex.map(process_page, pages):
            all_hits.extend(page_hits)
    print(f"  CCC: extracted {len(all_hits):,} factual reverse-citation pointers")
    return all_hits


# ---------------------------------------------------------------------------
# 2. Vatican II & Modern Papal Encyclicals (vatican.va single-page documents)
# ---------------------------------------------------------------------------

def index_single_page_vatican_doc(
    doc: Dict[str, str],
    cache_dir: str,
    books_by_num: Dict[int, Dict[str, Any]],
    alias_to_num: Dict[str, int],
    chapter_max_verses: Optional[Dict[Tuple[int, int], int]] = None,
) -> List[Dict[str, Any]]:
    raw = fetch_text(
        doc["url"],
        os.path.join(cache_dir, f"{doc['sourceId']}.html"),
        encoding="utf-8",
    )

    m_doc = re.search(
        r'<div[^>]*class="[^"]*documento[^"]*"[^>]*>(.*?)<!--\s*/CONTENUTO DOCUMENTO\s*-->',
        raw,
        re.S | re.I,
    )
    body_html = m_doc.group(1) if m_doc else raw

    p_re = re.compile(r"<p\b[^>]*>(.*?)</p>", re.S | re.I)
    paragraphs = [pm.group(1) for pm in p_re.finditer(body_html)]

    # Parse body paragraphs and doc-end NOTES into aligned footnote groups.
    # Modern Encyclicals and many Vatican II documents number footnotes
    # sequentially across the whole document (1..N), whereas 6 major Vatican II
    # documents (Gaudium et Spes, Dei Verbum, Ad Gentes, Presbyterorum Ordinis,
    # Christus Dominus, Apostolicam Actuositatem) place all endnotes at the end
    # of the page while resetting numbering to 1 for each chapter/section.
    body_records: List[Tuple[str, str, str]] = []  # (paraNum, heading, p_html)
    note_groups: List[Dict[str, str]] = []
    cur_notes: Dict[str, str] = {}
    in_notes = False
    saw_dateline = False
    current_para: Optional[str] = None
    current_heading = doc["docTitle"]

    def record_note(num_str: str, text_val: str) -> None:
        nonlocal cur_notes
        if cur_notes and num_str == "1":
            note_groups.append(cur_notes)
            cur_notes = {}
        cur_notes[num_str] = text_val

    for p_html in paragraphs:
        plain = clean_plain(p_html)
        if not plain:
            continue
        low = plain.lower()
        if "copyright" in low or "dicastery for communication" in low:
            continue

        # Older Vatican.va encyclicals (Pius XII, Paul VI) start endnotes right
        # after the papal dateline ("Given at ...") + pope signature, without a
        # literal "NOTES" heading.
        if not in_notes and saw_dateline:
            if re.match(r"^(?:pope\s+)?(?:pius|paul|paulus|john|leo|benedict|francis)\b", low) and len(plain) < 40:
                continue
            in_notes = True

        # Detect start of the doc-end NOTES / Endnotes block
        if not in_notes and (
            re.match(r"^(notes|endnotes|footnotes|references):?\b(\s*\(\*\))?$", low)
            or re.search(r'<a\s+name="?_ftn1\b|<a\s+name="?\$1\b', p_html, re.I)
        ):
            in_notes = True
            if re.match(r"^(notes|endnotes|footnotes|references)\b", low):
                continue

        if in_notes:
            # Ignore chapter/part/article subheadings inside doc-end NOTES
            if re.match(
                r"^(?:part|chapter|section|article|preface|introduction|conclusion)\b",
                low,
            ) and len(plain) < 80:
                continue
            # Match `(1) ...`, `[1] ...`, `1. ...`, `4.Cf. ...`, or `1 Cf. ...`
            fn_m = re.match(
                r"^(?:\((\d{1,3})\)|\[(\d{1,3})\]|(\d{1,3})[\.\)])\s*(?!\d)(.+)$",
                plain,
            )
            if not fn_m:
                # Space-delimited Vatican II footnote: `1 Cf. Mk. 16:15.` or `2 Col. 1:15.`
                fn_m = re.match(r"^(\d{1,3})\s+([A-Za-z\(\[].*)$", plain)
                if fn_m:
                    record_note(fn_m.group(1), fn_m.group(2))
                    continue
            if fn_m:
                num = fn_m.group(1) or fn_m.group(2) or fn_m.group(3)
                record_note(num, fn_m.group(4))
            else:
                am = re.search(r'<a\s+name="?(?:_ftn|note|n|\$)?(\d{1,3})"?', p_html, re.I)
                if am:
                    record_note(am.group(1), plain)
            continue

        # Detect papal closing dateline ("Given at Rome...", "Given at St. Peter's...")
        if re.match(r"^given at\b", low):
            saw_dateline = True
            continue

        # Main document body
        is_chapter_header = len(plain) < 100 and (
            plain.upper().startswith("CHAPTER ")
            or plain.upper().startswith("PART ")
            or plain.upper().startswith("SECTION ")
        )
        if is_chapter_header:
            current_heading = clean_heading(
                f"{doc['docTitle']} — {_smart_title(plain) if plain.isupper() else plain}"
            )
            continue

        pm = re.match(r"^(\d{1,3})\.\s+", plain)
        if pm:
            n = int(pm.group(1))
            if 1 <= n <= 400:
                current_para = str(n)
        elif (
            current_para is None
            and len(plain) > 80
            and not plain.isupper()
            and "encyclical" not in low[:40]
            and not low.startswith(("venerable brethren", "honored brothers", "to our venerable"))
        ):
            # Several classic encyclicals leave paragraph 1 unnumbered before `2. ...`
            current_para = "1"

        if current_para:
            body_records.append((current_para, current_heading, p_html))

    if cur_notes:
        note_groups.append(cur_notes)

    # Match full <sup>...</sup> and <a href="#_ftnN">...</a> elements atomically
    # BEFORE bare `(N)` / `[N]` / `#_ftnN` tokens so `<a href="#_ftn1">[1]</a>`
    # or `<sup><a href="#_ftn1">[1]</a></sup>` never double-fires on the same call.
    fn_call_re = re.compile(
        r"(?:"
        r"<sup\b[^>]*>\s*(?:<a\b[^>]*>)?\s*[\(\[]?(\d{1,3})[\)\]]?\s*(?:</a>)?\s*</sup>"
        r"|<a\b[^>]*href=[\"']?[^\"'>]*#(?:_ftn|\$|note)(\d{1,3})\b[^>]*>.*?</a>"
        r"|\((\d{1,3})\)"
        r"|\[(\d{1,3})\]"
        r"|#(?:_ftn|\$|note)(\d{1,3})\b"
        r")",
        re.I | re.S,
    )

    # Extract ordered footnote calls per body paragraph and determine whether
    # body footnote numbering resets per chapter to match `note_groups`.
    para_fn_calls: List[List[str]] = []
    body_group_count = 0
    max_body_fn = 0
    for _, _, p_html in body_records:
        calls: List[str] = []
        for m_fn in fn_call_re.finditer(p_html):
            g = next((x for x in m_fn.groups() if x), None)
            if g:
                calls.append(g)
                n_val = int(g)
                if 1 <= n_val <= 400:
                    if body_group_count == 0:
                        body_group_count = 1
                        max_body_fn = n_val
                    elif n_val == 1 and max_body_fn >= 1:
                        body_group_count += 1
                        max_body_fn = 1
                    elif n_val > max_body_fn:
                        max_body_fn = n_val
        para_fn_calls.append(calls)

    use_grouped_notes = (
        len(note_groups) > 1 and body_group_count == len(note_groups)
    )
    # Only allow single-group fallback `note_groups[0]` when there is 1 note group
    # OR 1 sequential body group (e.g. Lumen Gentium 1..304 + appended starred notes).
    # Never silently reuse Chapter 1's notes across misaligned multi-chapter bodies.
    use_first_group_only = (
        len(note_groups) == 1
        or (len(note_groups) > 1 and body_group_count <= 1)
    )
    if len(note_groups) > 1 and not use_grouped_notes and not use_first_group_only:
        print(
            f"  WARNING: {doc['sourceId']} footnote group mismatch "
            f"(body={body_group_count}, notes={len(note_groups)}); skipping endnote mapping"
        )

    # Extract citations from every paragraph (inline parentheticals + aligned endnotes)
    hits: List[Dict[str, Any]] = []
    seen: Set[Tuple[str, int, int, Optional[int], Optional[int]]] = set()

    cur_group_idx = 0
    cur_max_fn = 0
    for (para_num, heading, p_html), calls in zip(body_records, para_fn_calls):
        plain = clean_plain(p_html)
        cite_texts: List[str] = re.findall(r"\(([^()]{3,160})\)", plain)

        for fn_num in calls:
            n_val = int(fn_num)
            if use_grouped_notes and 1 <= n_val <= 400:
                if n_val == 1 and cur_max_fn >= 1 and cur_group_idx + 1 < len(note_groups):
                    cur_group_idx += 1
                    cur_max_fn = 1
                elif n_val > cur_max_fn:
                    cur_max_fn = n_val
            if note_groups and (use_grouped_notes or use_first_group_only):
                note_map = note_groups[cur_group_idx] if use_grouped_notes else note_groups[0]
                if fn_num in note_map:
                    cite_texts.append(note_map[fn_num])

        for ctext in cite_texts:
            for bnum, ch, v1, v2, label in extract_scripture_citations(
                ctext, books_by_num, alias_to_num, chapter_max_verses
            ):
                key = (para_num, bnum, ch, v1, v2)
                if key in seen:
                    continue
                seen.add(key)
                hits.append(
                    {
                        "sourceId": doc["sourceId"],
                        "url": doc["url"],
                        "heading": heading,
                        "paragraphLabel": f"§ {para_num}",
                        "scrollTarget": para_num,
                        "bookNumber": bnum,
                        "chapter": ch,
                        "verse": v1,
                        "endVerse": v2,
                        "verseSystem": "modern",
                        "displayLabel": label,
                    }
                )

    return hits


def _dedupe_overlapping_hits(
    raw_hits: List[Dict[str, Any]],
    books_by_num: Optional[Dict[int, Dict[str, Any]]] = None,
) -> List[Dict[str, Any]]:
    """Merge overlapping verse ranges for the same (sourceId, scrollTarget, book, chapter).

    Prevents duplicate cards on the same Bible verse when a paragraph cites both
    `Gen 2:18` and `Gen 2:18-25` in the same section.
    """
    grouped: Dict[Tuple[str, str, int, int], List[Dict[str, Any]]] = {}
    passthrough: List[Dict[str, Any]] = []
    for h in raw_hits:
        if h["verse"] is None:
            passthrough.append(h)
            continue
        gk = (h["sourceId"], h["scrollTarget"], h["bookNumber"], h["chapter"])
        grouped.setdefault(gk, []).append(h)

    merged_all: List[Dict[str, Any]] = list(passthrough)
    for (source_id, scroll_target, bnum, ch), items in grouped.items():
        items.sort(key=lambda h: (h["verse"], -(h["endVerse"] or h["verse"])))
        cur = dict(items[0])
        cur_end = cur["endVerse"] or cur["verse"]
        for nxt in items[1:]:
            nv1 = nxt["verse"]
            nv2 = nxt["endVerse"] or nv1
            if nv1 <= cur_end:
                # Overlapping or contained range: extend cur_end if wider
                if nv2 > cur_end:
                    cur_end = nv2
                    cur["endVerse"] = cur_end if cur_end > cur["verse"] else None
                    bname = (
                        books_by_num[bnum]["bookName"]
                        if books_by_num and bnum in books_by_num
                        else cur["displayLabel"].rsplit(" ", 1)[0]
                    )
                    cur["displayLabel"] = (
                        f"{bname} {ch}:{cur['verse']}-{cur_end}"
                        if cur["endVerse"] is not None
                        else f"{bname} {ch}:{cur['verse']}"
                    )
            else:
                merged_all.append(cur)
                cur = dict(nxt)
                cur_end = nv2
        merged_all.append(cur)

    return merged_all


def build_compact_index(
    sources_meta: Dict[str, Dict[str, str]],
    raw_hits: List[Dict[str, Any]],
    books_by_num: Optional[Dict[int, Dict[str, Any]]] = None,
) -> Dict[str, Any]:
    """Pack factual citations into a compact, zero-prose indexed JSON payload."""
    source_ids = sorted(sources_meta.keys())
    source_idx_map = {sid: i for i, sid in enumerate(source_ids)}
    sources_list = [sources_meta[sid] for sid in source_ids]

    urls: List[str] = []
    url_idx_map: Dict[str, int] = {}
    headings: List[str] = []
    heading_idx_map: Dict[str, int] = {}

    deduped_hits = _dedupe_overlapping_hits(raw_hits, books_by_num)

    packed: List[List[Any]] = []
    # Sort deterministically for clean reproducible diffs
    deduped_hits.sort(
        key=lambda h: (
            h["bookNumber"],
            h["chapter"],
            h["verse"] or 0,
            h["sourceId"],
            int(h["scrollTarget"]) if h["scrollTarget"].isdigit() else 999999,
        )
    )

    for h in deduped_hits:
        u = h["url"]
        if u not in url_idx_map:
            url_idx_map[u] = len(urls)
            urls.append(u)
        hd = h["heading"]
        if hd not in heading_idx_map:
            heading_idx_map[hd] = len(headings)
            headings.append(hd)

        packed.append(
            [
                source_idx_map[h["sourceId"]],
                url_idx_map[u],
                heading_idx_map[hd],
                h["paragraphLabel"],
                h["scrollTarget"],
                h["bookNumber"],
                h["chapter"],
                h["verse"],
                h["endVerse"],
                h["verseSystem"],
                h["displayLabel"],
            ]
        )

    return {
        "schemaVersion": 1,
        "notice": "Factual bibliographic cross-reference index only; zero copyrighted body text stored.",
        "sources": sources_list,
        "urls": urls,
        "headings": headings,
        "citations": packed,
    }


# ---------------------------------------------------------------------------
# 3. Code of Canon Law (1983) — Official Vatican.va English Archive
# ---------------------------------------------------------------------------

def index_canon_law(
    cache_dir: str,
    books_by_num: Dict[int, Dict[str, Any]],
    alias_to_num: Dict[str, int],
    chapter_max_verses: Optional[Dict[Tuple[int, int], int]] = None,
) -> List[Dict[str, Any]]:
    cic_cache = os.path.join(cache_dir, "canon_law")
    index_url = "https://www.vatican.va/archive/cod-iuris-canonici/cic_index_en.html"
    index_html = fetch_text(
        index_url,
        os.path.join(cic_cache, "cic_index_en.html"),
        encoding="latin-1",
    )
    raw_links = re.findall(
        r'href="([^"]*cod-iuris-canonici/eng/documents/[^"#]+\.html)',
        index_html,
        re.I,
    )
    pages = sorted(
        set(
            link if link.startswith("http") else f"https://www.vatican.va{link}"
            for link in raw_links
        )
    )
    print(f"  Code of Canon Law: discovered {len(pages)} official English pages on vatican.va")

    def process_page(url: str) -> List[Dict[str, Any]]:
        fname = os.path.basename(url)
        raw = fetch_text(url, os.path.join(cic_cache, fname), encoding="utf-8")
        p_re = re.compile(r"<p\b[^>]*>(.*?)</p>", re.S | re.I)

        is_intro = "introduction" in fname.lower()
        current_canon: Optional[str] = None
        current_heading = (
            "Apostolic Constitution Sacrae Disciplinae Leges"
            if is_intro
            else "Code of Canon Law (1983)"
        )
        hits: List[Dict[str, Any]] = []
        seen: Set[Tuple[str, int, int, Optional[int], Optional[int]]] = set()

        for pm in p_re.finditer(raw):
            plain = clean_plain(pm.group(1))
            if not plain:
                continue
            low = plain.lower()
            if "copyright" in low or "dicastery for communication" in low:
                continue

            if not is_intro:
                if len(plain) < 100 and (
                    plain.upper().startswith(("BOOK ", "PART ", "TITLE ", "CHAPTER "))
                ):
                    current_heading = clean_heading(
                        f"Code of Canon Law — {_smart_title(plain) if plain.isupper() else plain}"
                    )
                    continue
                cm = re.match(r"^Can\.\s*(\d{1,4})\b", plain)
                if cm:
                    current_canon = cm.group(1)

            refs = extract_scripture_citations(
                plain, books_by_num, alias_to_num, chapter_max_verses
            )
            if not refs:
                continue

            para_label = (
                "Introduction"
                if is_intro
                else (f"Can. {current_canon}" if current_canon else "Code of Canon Law")
            )
            scroll_target = "" if is_intro else (current_canon or "")

            for bnum, ch, v1, v2, label in refs:
                key = (para_label, bnum, ch, v1, v2)
                if key in seen:
                    continue
                seen.add(key)
                hits.append(
                    {
                        "sourceId": "code_of_canon_law",
                        "url": url,
                        "heading": current_heading,
                        "paragraphLabel": para_label,
                        "scrollTarget": scroll_target,
                        "bookNumber": bnum,
                        "chapter": ch,
                        "verse": v1,
                        "endVerse": v2,
                        "verseSystem": "modern",
                        "displayLabel": label,
                    }
                )

        return hits

    all_hits: List[Dict[str, Any]] = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=6) as ex:
        for page_hits in ex.map(process_page, pages):
            all_hits.extend(page_hits)
    print(f"  Code of Canon Law: extracted {len(all_hits):,} factual reverse-citation pointers")
    return all_hits


def main() -> None:
    parser = argparse.ArgumentParser(description="Build web reverse Bible citation index")
    app_dir = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    parser.add_argument(
        "--bible-metadata",
        default=os.path.join(app_dir, "lib", "logic", "bible_metadata.dart"),
    )
    parser.add_argument(
        "--usfm-dir",
        default=os.path.join(app_dir, "assets", "bible", "cpdv", "usfm"),
    )
    parser.add_argument(
        "--out",
        default=os.path.join(app_dir, "assets", "catechism", "web_reverse_citations.json.gz"),
    )
    parser.add_argument(
        "--cache-dir",
        default=os.path.join(os.path.dirname(__file__), ".web_cache"),
    )
    args = parser.parse_args()

    books_by_num, alias_to_num = load_bible_metadata(args.bible_metadata)
    chapter_max_verses = load_chapter_max_verses(args.usfm_dir)
    print(
        f"Loaded {len(books_by_num)} Bible books, {len(alias_to_num)} aliases, "
        f"and {len(chapter_max_verses)} chapter verse bounds"
    )

    sources_meta: Dict[str, Dict[str, str]] = {
        "ccc_usccb": {
            "sourceId": "ccc_usccb",
            "bookId": "ccc_usccb",
            "volumeKey": "",
            "bookTitle": "Catechism of the Catholic Church",
            "docTitle": "Catechism of the Catholic Church",
            "author": "Libreria Editrice Vaticana (1992)",
        },
        "code_of_canon_law": {
            "sourceId": "code_of_canon_law",
            "bookId": "code_of_canon_law",
            "volumeKey": "",
            "bookTitle": "Code of Canon Law",
            "docTitle": "Code of Canon Law (1983)",
            "author": "Pope St. John Paul II / Libreria Editrice Vaticana (1983)",
        },
    }
    for d in VATICAN_II_DOCS + MODERN_ENCYCLICAL_DOCS:
        sources_meta[d["sourceId"]] = {
            "sourceId": d["sourceId"],
            "bookId": d["bookId"],
            "volumeKey": d["volumeKey"],
            "bookTitle": d["bookTitle"],
            "docTitle": d["docTitle"],
            "author": d["author"],
        }

    all_hits: List[Dict[str, Any]] = []
    print("1) Indexing Catechism of the Catholic Church (vatican.va ENG0015)...")
    all_hits.extend(index_ccc(args.cache_dir, books_by_num, alias_to_num, chapter_max_verses))

    print("2) Indexing Second Vatican Council (16 official vatican.va documents)...")
    v2_cache = os.path.join(args.cache_dir, "vatican_ii")
    with concurrent.futures.ThreadPoolExecutor(max_workers=6) as ex:
        futs = [
            (
                d,
                ex.submit(
                    index_single_page_vatican_doc,
                    d,
                    v2_cache,
                    books_by_num,
                    alias_to_num,
                    chapter_max_verses,
                ),
            )
            for d in VATICAN_II_DOCS
        ]
        v2_total = 0
        for d, fut in futs:
            res = fut.result()
            v2_total += len(res)
            all_hits.extend(res)
    print(f"  Vatican II: extracted {v2_total:,} factual reverse-citation pointers")

    print("3) Indexing Modern Papal Encyclicals (15 official vatican.va documents)...")
    enc_cache = os.path.join(args.cache_dir, "modern_enc")
    with concurrent.futures.ThreadPoolExecutor(max_workers=6) as ex:
        futs = [
            (
                d,
                ex.submit(
                    index_single_page_vatican_doc,
                    d,
                    enc_cache,
                    books_by_num,
                    alias_to_num,
                    chapter_max_verses,
                ),
            )
            for d in MODERN_ENCYCLICAL_DOCS
        ]
        enc_total = 0
        for d, fut in futs:
            res = fut.result()
            enc_total += len(res)
            all_hits.extend(res)
    print(f"  Modern Encyclicals: extracted {enc_total:,} factual reverse-citation pointers")

    print("4) Indexing Code of Canon Law (1983, vatican.va official English archive)...")
    all_hits.extend(
        index_canon_law(args.cache_dir, books_by_num, alias_to_num, chapter_max_verses)
    )

    payload = build_compact_index(sources_meta, all_hits, books_by_num)
    raw_bytes = json.dumps(payload, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    with gzip.open(args.out, "wb", compresslevel=9) as gz:
        gz.write(raw_bytes)

    gz_size = os.path.getsize(args.out)
    print(
        f"\nWrote {args.out}: {len(payload['citations']):,} citations across "
        f"{len(payload['sources'])} sources ({len(raw_bytes):,} raw bytes -> {gz_size:,} bytes gzipped)"
    )


if __name__ == "__main__":
    main()
