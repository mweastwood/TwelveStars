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

    # Parse bookAliases map if present in bible_metadata.dart
    alias_re = re.compile(r"'([^']+)'\s*:\s*(\d+)\s*,")
    aliases_block_m = re.search(r"const\s+Map<String,\s*int>\s+\w*[Aa]lias\w*\s*=\s*\{(.*?)\};", src, re.S)
    if aliases_block_m:
        for m in alias_re.finditer(aliases_block_m.group(1)):
            alias_to_num[m.group(1).lower()] = int(m.group(2))

    abbrev_to_num: Dict[str, int] = {
        meta["abbrev"].upper(): num for num, meta in books_by_num.items()
    }

    # Add standard Vatican / Nova Vulgata / RSV abbreviations mapped by canonical
    # USFM `abbrev` from `bible_metadata.dart` (never hardcode bookNumber integers!).
    extra_aliases_by_abbrev: Dict[str, str] = {
        "gn": "GEN", "gen": "GEN",
        "ex": "EXO", "exod": "EXO",
        "lv": "LEV", "lev": "LEV",
        "nm": "NUM", "num": "NUM",
        "dt": "DEU", "deut": "DEU",
        "jos": "JOS", "josh": "JOS",
        "jg": "JDG", "jgs": "JDG", "judg": "JDG",
        "ru": "RUT", "ruth": "RUT",
        "1 sm": "1SA", "1 sam": "1SA", "1sam": "1SA", "1sm": "1SA",
        "2 sm": "2SA", "2 sam": "2SA", "2sam": "2SA", "2sm": "2SA",
        "1 kgs": "1KI", "1 kg": "1KI", "1 ki": "1KI", "1 kings": "1KI", "1kgs": "1KI", "1ki": "1KI",
        "2 kgs": "2KI", "2 kg": "2KI", "2 ki": "2KI", "2 kings": "2KI", "2kgs": "2KI", "2ki": "2KI",
        "1 chr": "1CH", "1 chron": "1CH", "1 ch": "1CH", "1chr": "1CH",
        "2 chr": "2CH", "2 chron": "2CH", "2 ch": "2CH", "2chr": "2CH",
        "ezr": "EZR", "ezra": "EZR",
        "neh": "NEH",
        "tb": "TOB", "tob": "TOB",
        "jdt": "JDT", "jth": "JDT",
        "est": "EST", "esth": "EST",
        "1 mc": "1MA", "1 mac": "1MA", "1 macc": "1MA", "1mc": "1MA", "1macc": "1MA",
        "2 mc": "2MA", "2 mac": "2MA", "2 macc": "2MA", "2mc": "2MA", "2macc": "2MA",
        "jb": "JOB", "job": "JOB",
        "ps": "PSA", "pss": "PSA", "psa": "PSA",
        "pr": "PRO", "prv": "PRO", "prov": "PRO",
        "eccl": "ECC", "qoh": "ECC", "qo": "ECC", "ecc": "ECC",
        "sg": "SNG", "song": "SNG", "cant": "SNG", "ct": "SNG", "sng": "SNG",
        "ws": "WIS", "wis": "WIS", "sap": "WIS",
        "sir": "SIR", "ecclus": "SIR",
        "is": "ISA", "isa": "ISA",
        "jr": "JER", "jer": "JER",
        "lam": "LAM", "lm": "LAM",
        "bar": "BAR",
        "ez": "EZK", "ezek": "EZK", "ezk": "EZK",
        "dn": "DAN", "dan": "DAN",
        "hos": "HOS", "os": "HOS",
        "jl": "JOL", "joel": "JOL",
        "am": "AMO", "amos": "AMO",
        "ob": "OBA", "obad": "OBA", "abd": "OBA",
        "jon": "JON", "jonah": "JON",
        "mi": "MIC", "mic": "MIC",
        "na": "NAM", "nah": "NAM",
        "hab": "HAB",
        "zep": "ZEP", "zeph": "ZEP", "soph": "ZEP",
        "hg": "HAG", "hag": "HAG", "agg": "HAG",
        "zec": "ZEC", "zech": "ZEC", "zach": "ZEC",
        "mal": "MAL", "ml": "MAL",
        "mt": "MAT", "matt": "MAT", "matth": "MAT",
        "mk": "MRK", "mrk": "MRK", "mark": "MRK", "mc": "MRK",
        "lk": "LUK", "luk": "LUK", "luke": "LUK", "lc": "LUK",
        "jn": "JHN", "joh": "JHN", "john": "JHN", "io": "JHN", "jo": "JHN",
        "acts": "ACT", "act": "ACT",
        "rom": "ROM", "rm": "ROM",
        "1 cor": "1CO", "1cor": "1CO", "1 co": "1CO",
        "2 cor": "2CO", "2cor": "2CO", "2 co": "2CO",
        "gal": "GAL", "ga": "GAL",
        "eph": "EPH",
        "phil": "PHP", "php": "PHP",
        "col": "COL",
        "1 th": "1TH", "1 thes": "1TH", "1 thess": "1TH", "1thess": "1TH", "1th": "1TH",
        "2 th": "2TH", "2 thes": "2TH", "2 thess": "2TH", "2thess": "2TH", "2th": "2TH",
        "1 tm": "1TI", "1 tim": "1TI", "1tim": "1TI", "1tm": "1TI",
        "2 tm": "2TI", "2 tim": "2TI", "2tim": "2TI", "2tm": "2TI",
        "tit": "TIT", "ti": "TIT", "titus": "TIT",
        "phlm": "PHM", "phm": "PHM", "philem": "PHM",
        "heb": "HEB",
        "jas": "JAM", "jm": "JAM", "jam": "JAM", "iac": "JAM",
        "1 pt": "1PE", "1 pet": "1PE", "1pet": "1PE", "1pt": "1PE", "1 pe": "1PE",
        "2 pt": "2PE", "2 pet": "2PE", "2pet": "2PE", "2pt": "2PE", "2 pe": "2PE",
        "1 jn": "1JN", "1 joh": "1JN", "1 john": "1JN", "1jn": "1JN", "1 io": "1JN", "1 jo": "1JN",
        "2 jn": "2JN", "2 joh": "2JN", "2 john": "2JN", "2jn": "2JN", "2 io": "2JN", "2 jo": "2JN",
        "3 jn": "3JN", "3 joh": "3JN", "3 john": "3JN", "3jn": "3JN", "3 io": "3JN", "3 jo": "3JN",
        "jude": "JUD", "jd": "JUD",
        "rev": "REV", "apoc": "REV", "ap": "REV",
    }
    for k, abbr in extra_aliases_by_abbrev.items():
        if abbr in abbrev_to_num:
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
    return bounds


def normalize_book_token(raw: str) -> str:
    s = raw.replace(".", " ").strip().lower()
    s = re.sub(r"\s+", " ", s)
    return s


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

    Supports chained refs and cross-chapter spans like:
      - `Lk 24:26-27, 44-45`
      - `Mk 8:31; Mt 20:19`
      - `Mt 16:18-19; 18:18`
      - `Is 52:13-53:12`
      - `1 Cor 11:23-26`
    """
    if not text or not text.strip():
        return []

    # Clean whitespace and HTML leftovers
    clean = html.unescape(text)
    clean = re.sub(r"<[^>]+>", " ", clean)
    clean = clean.replace("\u00a0", " ")
    clean = re.sub(r"\s+", " ", clean).strip()

    # Split on semicolons while remembering the previous book for chained `18:18` segments
    segments = [seg.strip() for seg in re.split(r";", clean) if seg.strip()]
    results: List[Tuple[int, int, Optional[int], Optional[int], str]] = []
    seen: Set[Tuple[int, int, Optional[int], Optional[int]]] = set()

    # Verse spec supports single verses, same-chapter ranges, comma lists, AND cross-chapter `13-53:12`
    v_list_pat = (
        r"(\d{1,3}(?:\s*[-–—]\s*\d{1,3}(?:\s*:\s*\d{1,3})?)?"
        r"(?:\s*,\s*\d{1,3}(?:\s*[-–—]\s*\d{1,3}(?:\s*:\s*\d{1,3})?)?)*)"
    )
    # Regex matching `<Book> <ch>:<v-list>` (also `<Book> <ch>,<v-list>` common in Vatican Latin-style notes)
    full_ref_re = re.compile(
        r"(?<![A-Za-z0-9])((?:[123]\s*)?[A-Z][a-zA-Z]{0,14}\.?(?:\s+of\s+[A-Z][a-z]+)?)\s+"
        r"(\d{1,3})\s*([:,])\s*"
        + v_list_pat
    )
    # Chained ref without book name at start of semicolon segment, e.g. `18:18` or `18:18-20`
    chained_ref_re = re.compile(
        r"^(?:cf\.?\s+|cfr\.?\s+|see\s+|and\s+)?(\d{1,3})\s*[:]\s*"
        + v_list_pat
    )

    last_book_num: Optional[int] = None

    def max_v_for(book_num: int, ch: int) -> int:
        if chapter_max_verses:
            return chapter_max_verses.get((book_num, ch), 176)
        return 176

    def emit_range(book_num: int, ch: int, v1: int, v2: Optional[int]) -> None:
        meta = books_by_num.get(book_num)
        if not meta or ch < 1 or ch > meta["chaptersCount"]:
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
        if not meta or ch < 1 or ch > meta["chaptersCount"]:
            return
        for part in re.split(r"\s*,\s*", v_spec.strip()):
            part = part.strip()
            # Handle cross-chapter span `v1-ch2:v2` (e.g. `Is 52:13-53:12`)
            m_cross = re.match(
                r"^(\d{1,3})\s*[-–—]\s*(\d{1,3})\s*:\s*(\d{1,3})$", part
            )
            if m_cross:
                v1 = int(m_cross.group(1))
                ch2 = int(m_cross.group(2))
                v2 = int(m_cross.group(3))
                if ch < ch2 <= meta["chaptersCount"]:
                    if chapter_max_verses and (book_num, ch) in chapter_max_verses:
                        ch1_end = max(v1, chapter_max_verses[(book_num, ch)] - 2)
                    else:
                        ch1_end = v1
                    emit_range(book_num, ch, v1, ch1_end if ch1_end > v1 else None)
                    emit_range(book_num, ch2, 1, v2)
                continue

            m_v = re.match(r"^(\d{1,3})(?:\s*[-–—]\s*(\d{1,3}))?$", part)
            if not m_v:
                continue
            v1 = int(m_v.group(1))
            v2 = int(m_v.group(2)) if m_v.group(2) else None
            emit_range(book_num, ch, v1, v2)

    for seg in segments:
        # Skip segments that look purely like Patrologia / Denzinger / AAS / Vatican II refs
        # unless a valid Scripture ref is explicitly present (not preceded by `In ` / `Hom. in `)
        matched_any = False
        for m in full_ref_re.finditer(seg):
            prefix_ctx = seg[max(0, m.start() - 25) : m.start()]
            if PATRISTIC_WORK_PREFIX_RE.search(prefix_ctx):
                continue
            raw_book = m.group(1)
            sep = m.group(3)
            # Guard: if separator is `,`, reject if followed by `PL`, `PG`, `CSEL`, `AAS`, `p.` nearby
            after_ctx = seg[m.end() : min(len(seg), m.end() + 20)]
            if sep == "," and re.search(r"(?i)\b(PL|PG|CSEL|CCL|AAS|DS|SC)\b", seg):
                continue
            if sep == "," and re.match(r"^\s*:\s*(PL|PG|AAS|DS)", after_ctx):
                continue

            norm = normalize_book_token(raw_book)
            book_num = alias_to_num.get(norm)
            if book_num is None:
                continue
            ch = int(m.group(2))
            v_spec = m.group(4)
            add_parsed(book_num, ch, v_spec)
            last_book_num = book_num
            matched_any = True

        if not matched_any and last_book_num is not None:
            cm = chained_ref_re.match(seg)
            if cm:
                add_parsed(last_book_num, int(cm.group(1)), cm.group(2))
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
                    heading = heading.title()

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

    # Group paragraphs into chunks of (body_records, note_map).
    # Vatican II documents often put a per-chapter `NOTES` block at the end of
    # each chapter (resetting footnote numbers at 1), whereas Encyclicals put a
    # single `NOTES` block at the end of the document. Supporting both handles
    # 100% of official Vatican.va documents cleanly.
    chunks: List[Tuple[List[Tuple[str, str, str]], Dict[str, str]]] = []
    cur_body: List[Tuple[str, str, str]] = []  # (paraNum, heading, p_html)
    cur_notes: Dict[str, str] = {}
    in_notes = False
    current_para: Optional[str] = None
    current_heading = doc["docTitle"]

    def flush_chunk() -> None:
        nonlocal cur_body, cur_notes
        if cur_body:
            chunks.append((cur_body, cur_notes))
        cur_body = []
        cur_notes = {}

    for p_html in paragraphs:
        plain = clean_plain(p_html)
        if not plain:
            continue
        low = plain.lower()

        # Check if a new CHAPTER starts after a NOTES block (Vatican II style)
        is_chapter_header = len(plain) < 100 and (
            plain.upper().startswith("CHAPTER ")
            or plain.upper().startswith("PART ")
            or plain.upper().startswith("SECTION ")
        )
        if in_notes and is_chapter_header:
            flush_chunk()
            in_notes = False
            current_heading = clean_heading(
                f"{doc['docTitle']} — {plain.title() if plain.isupper() else plain}"
            )
            continue

        # Detect start of a NOTES / Endnotes block
        if not in_notes and (
            re.match(r"^(notes|endnotes|footnotes)\b(\s*\(\*\))?$", low)
            or re.search(r'<a\s+name="?_ftn1\b|<a\s+name="?\$1\b', p_html, re.I)
        ):
            in_notes = True
            if re.match(r"^(notes|endnotes|footnotes)\b", low):
                continue

        if in_notes:
            # Check for `NOTES` sub-chapter markers like `Chapter I` inside doc-end notes
            if re.match(r"^chapter\s+[ivx0-9]+\.?$", low):
                continue
            # Match `(1) ...`, `[1] ...`, `1. ...`, or `1 Cf. ...`
            fn_m = re.match(
                r"^(?:\((\d{1,3})\)|\[(\d{1,3})\]|(\d{1,3})[\.\)])\s+(.*)$",
                plain,
            )
            if not fn_m:
                # Space-delimited Vatican II footnote: `1 Cf. Mk. 16:15.` or `2 Col. 1:15.`
                fn_m = re.match(r"^(\d{1,3})\s+([A-Za-z\(\[].*)$", plain)
                if fn_m:
                    cur_notes[fn_m.group(1)] = fn_m.group(2)
                    continue
            if fn_m:
                num = fn_m.group(1) or fn_m.group(2) or fn_m.group(3)
                cur_notes[num] = fn_m.group(4)
            else:
                am = re.search(r'<a\s+name="?(?:_ftn|note|n|\$)?(\d{1,3})"?', p_html, re.I)
                if am:
                    cur_notes[am.group(1)] = plain
            continue

        # Main document body
        if is_chapter_header:
            current_heading = clean_heading(
                f"{doc['docTitle']} — {plain.title() if plain.isupper() else plain}"
            )
            continue

        pm = re.match(r"^(\d{1,3})\.\s+", plain)
        if pm:
            n = int(pm.group(1))
            if 1 <= n <= 400:
                current_para = str(n)

        if current_para:
            cur_body.append((current_para, current_heading, p_html))

    flush_chunk()

    # Extract citations from every chunk (inline parentheticals + footnote map)
    hits: List[Dict[str, Any]] = []
    seen: Set[Tuple[str, int, int, Optional[int], Optional[int]]] = set()

    for body_records, note_map in chunks:
        for para_num, heading, p_html in body_records:
            plain = clean_plain(p_html)
            cite_texts: List[str] = re.findall(r"\(([^()]{3,160})\)", plain)

            # Collect footnote numbers referenced from this paragraph
            fn_nums: Set[str] = set()
            for m_fn in re.finditer(
                r"(?:\((\d{1,3})\)|\[(\d{1,3})\]|<sup>\s*(?:<a[^>]*>)?\s*\(?(\d{1,3})\)?\s*(?:</a>)?\s*</sup>|#(?:_ftn|\$|note)(\d{1,3}))",
                p_html,
                re.I,
            ):
                for g in m_fn.groups():
                    if g:
                        fn_nums.add(g)
            for fn_num in fn_nums:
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
        }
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
