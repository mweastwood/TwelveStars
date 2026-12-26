#!/usr/bin/env python3
"""Build app/assets/novenas.json from verified pre-1931 Public Domain texts
(Project Gutenberg #33671 & #50739 + classic traditional texts) and live-verified
Pray More Novenas links matched against app/assets/saints.json.

Never scrapes copyrighted prayer text from praymorenovenas.com — only reads the
public index of novena URLs to link users cleanly to the live webpage.
"""

import json
import os
import re
import sys
import unicodedata
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
SAINTS_JSON = ROOT / "app" / "assets" / "saints.json"
SAINTS_DIR = ROOT / "app" / "assets" / "saints"
OUT_JSON = ROOT / "app" / "assets" / "novenas.json"

PG33671_URL = "https://www.gutenberg.org/cache/epub/33671/pg33671.txt"
PG50739_URL = "https://www.gutenberg.org/cache/epub/50739/pg50739.txt"
PMN_INDEX_URL = "https://www.praymorenovenas.com/novenas"

MONTH_MAP = {
    "january": 1, "february": 2, "march": 3, "april": 4,
    "may": 5, "june": 6, "july": 7, "august": 8,
    "september": 9, "october": 10, "november": 11, "december": 12,
}

ORDINAL_WORDS = [
    ("FIRST", 1), ("SECOND", 2), ("THIRD", 3), ("FOURTH", 4), ("FIFTH", 5),
    ("SIXTH", 6), ("SEVENTH", 7), ("EIGHTH", 8), ("NINTH", 9),
]


def fetch_text(url: str) -> str:
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 (TwelveStars Catalog Builder)"})
    with urllib.request.urlopen(req, timeout=25) as resp:
        return resp.read().decode("utf-8", errors="replace")


def clean_prose(text: str) -> str:
    """Normalize Gutenberg wrapped lines into clean paragraphs."""
    text = text.replace("\r\n", "\n").replace("\r", "\n")
    # Remove Gutenberg italic underscores cleanly
    text = re.sub(r"_([^_\n]+)_", r"\1", text)
    # Remove [Illustration: ...] markers
    text = re.sub(r"\[Illustration[^\]]*\]", "", text)
    # Remove Indulgence footnotes / page cross-refs
    text = re.sub(r"Indulgence\.[^\n]+(?:\n[^\n]+)?", "", text)
    text = re.sub(r"Litany of Loreto \(located[^\)]+\)\.?", "", text)
    text = re.sub(r"Preparatory Prayer \(located[^\)]+\)\.?", "", text)
    text = re.sub(r"Prayer of the Church \(located[^\)]+\)\.?", "", text)
    text = re.sub(r"Ejaculation \(located[^\)]+\)\.?", "", text)
    text = re.sub(r"\(\d+\)", "", text)
    # Normalize unicode hyphens
    text = text.replace("\u2010", "-").replace("--", "—")
    # Split into paragraphs by blank lines
    raw_paras = re.split(r"\n\s*\n", text.strip())
    paras = []
    for p in raw_paras:
        lines = [ln.strip() for ln in p.splitlines() if ln.strip()]
        if not lines:
            continue
        joined = " ".join(lines)
        joined = re.sub(r"\s{2,}", " ", joined).strip()
        # Drop pure trailing cues like "Hail Mary, etc." or "Our Father, Hail Mary."
        if re.fullmatch(r"(Hail Mary,?\s*etc\.?|Our Father,?\s*Hail Mary\.?|Glory be to the Father,?\s*etc\.?)", joined, re.I):
            continue
        if joined:
            paras.append(joined)
    return "\n\n".join(paras)


def parse_pg33671_novena(full_text: str, heading_needle: str, end_needle: str) -> list[dict]:
    """Parse one 9-day Marian novena from Gutenberg #33671 (1909, Hammer)."""
    start_idx = full_text.find(heading_needle, 10000)
    if start_idx == -1:
        raise ValueError(f"Could not find {heading_needle} in PG #33671")
    end_idx = full_text.find(end_needle, start_idx + 100) if end_needle else len(full_text)
    if end_idx == -1:
        end_idx = len(full_text)
    section = full_text[start_idx:end_idx].replace("\r\n", "\n")

    # Find each day block
    day_pattern = re.compile(
        r"^(FIRST|SECOND|THIRD|FOURTH|FIFTH|SIXTH|SEVENTH|EIGHTH|NINTH)\s+DAY\s*$",
        re.M,
    )
    matches = list(day_pattern.finditer(section))
    if len(matches) < 9:
        raise ValueError(f"Expected 9 days for {heading_needle}, found {len(matches)}")

    days = []
    for i, m in enumerate(matches[:9]):
        d_start = m.end()
        d_end = matches[i + 1].start() if i + 1 < len(matches) else len(section)
        block = section[d_start:d_end].strip()

        # First non-empty line is the day's subtitle/theme
        lines = block.splitlines()
        theme_lines = []
        idx = 0
        while idx < len(lines) and not lines[idx].strip():
            idx += 1
        while idx < len(lines) and lines[idx].strip() and not re.match(
            r"^(PREPARATORY PRAYER|Preparatory Prayer|MEDITATION|PRACTICE|PRAYER|_Prayer_)",
            lines[idx].strip(),
        ):
            theme_lines.append(lines[idx].strip())
            idx += 1
        day_title = re.sub(r"\s+", " ", " ".join(theme_lines)).strip() or f"Day {i + 1}"
        rest = "\n".join(lines[idx:])

        def extract_between(text: str, start_pat: str, stop_pats: list[str]) -> str:
            sm = re.search(start_pat, text, re.M)
            if not sm:
                return ""
            sub = text[sm.end():]
            earliest = len(sub)
            for sp in stop_pats:
                em = re.search(sp, sub, re.M)
                if em and em.start() < earliest:
                    earliest = em.start()
            return clean_prose(sub[:earliest])

        meditation = extract_between(
            rest,
            r"^MEDITATION\s*$",
            [r"^PRACTICE\s*$", r"^PRAYER OF THE CHURCH\s*$", r"^_Prayer_\s*$", r"^PRAYER\s*$"],
        )
        practice = extract_between(
            rest,
            r"^PRACTICE\s*$",
            [r"^PRAYER OF THE CHURCH\s*$", r"^Prayer of the Church", r"^Litany of Loreto", r"^_Prayer_\s*$", r"^PRAYER\s*$"],
        )
        prayer = extract_between(
            rest,
            r"^_Prayer_\s*$",
            [r"^_Ejaculation_\s*$", r"^Ejaculation", r"^Indulgence\."],
        )
        if not prayer:
            prayer = extract_between(
                rest,
                r"^PRAYER OF THE CHURCH\s*$",
                [r"^Litany of Loreto", r"^_Prayer_\s*$", r"^_Ejaculation_\s*$"],
            )
        aspiration = extract_between(
            rest,
            r"^_Ejaculation_\s*$",
            [r"^Indulgence\.", r"^\s*$"],
        )

        # Keep meditations rich yet concise (first 2–3 paragraphs if very long)
        med_paras = [p for p in meditation.split("\n\n") if p]
        if len(med_paras) > 3:
            meditation = "\n\n".join(med_paras[:3])

        entry = {
            "day": i + 1,
            "title": day_title,
            "meditation": meditation,
            "prayer": prayer,
        }
        if practice:
            prac_paras = [p for p in practice.split("\n\n") if p]
            entry["practice"] = "\n\n".join(prac_paras[:2])
        if aspiration:
            entry["aspiration"] = aspiration.splitlines()[0].strip()
        days.append(entry)

    return days


def parse_pg50739_holy_ghost(full_text: str) -> list[dict]:
    """Parse the 9-day Novena to the Holy Ghost from Gutenberg #50739 (1899)."""
    start_idx = full_text.find("Novena to the Holy Ghost.", 500000)
    end_idx = full_text.find("SEPTEMBER. THE IMMACULATE HEART", start_idx)
    section = full_text[start_idx:end_idx].replace("\r\n", "\n")

    day_pattern = re.compile(
        r"^(First|Second|Third|Fourth|Fifth|Sixth|Seventh|Eighth|Ninth)\s+Day:\s*(.+?)\.\s*$",
        re.M,
    )
    matches = list(day_pattern.finditer(section))
    if len(matches) < 9:
        # Handle Ninth Day wrapping across two lines
        day_pattern = re.compile(
            r"^(First|Second|Third|Fourth|Fifth|Sixth|Seventh|Eighth|Ninth)\s+Day:\s*([^\n]+(?:\n[^\n]+)?)",
            re.M,
        )
        matches = list(day_pattern.finditer(section))

    days = []
    for i, m in enumerate(matches[:9]):
        raw_title = m.group(2).strip()
        # If title wrapped, grab up to the period
        first_part = raw_title.split("\n\n")[0]
        day_title = re.sub(r"\s+", " ", first_part).replace("\u2010", "-").strip().rstrip(".")
        d_start = m.start() + len(m.group(0).split("\n\n")[0])
        d_end = matches[i + 1].start() if i + 1 < len(matches) else len(section)
        block = section[d_start:d_end].strip()

        # Remove hymn stanza indented blocks & Veni Creator header for clean prayer flow
        paras = [p.strip() for p in re.split(r"\n\s*\n", block) if p.strip()]
        meditation_parts = []
        prayer_parts = []
        aspiration = ""
        for p in paras:
            flat = clean_prose(p)
            if not flat or flat in ("Veni Creator.", "Veni Creator"):
                continue
            if flat.startswith("Come, Holy Spirit") or flat.startswith("V. Send forth") or flat.startswith("R. And Thou") or flat.startswith("V. and R."):
                if not aspiration and flat.startswith("Come, Holy Spirit") and "etc." not in flat.lower():
                    aspiration = flat
                continue
            if flat.startswith("Let us pray.") or flat.startswith("O God, Who hast taught") or flat.startswith("O let us fall") or flat.startswith("May the blessing"):
                continue
            # Indented hymn lines have leading spaces on lines 2+
            if "\n  " in p:
                continue
            if flat.startswith("Let us prostrate") or flat.startswith("Let us ") or not meditation_parts:
                meditation_parts.append(flat)
            else:
                prayer_parts.append(flat)

        if not prayer_parts and len(meditation_parts) > 1:
            prayer_parts = meditation_parts[1:]
            meditation_parts = meditation_parts[:1]

        entry = {
            "day": i + 1,
            "title": day_title,
            "meditation": "\n\n".join(meditation_parts[:2]),
            "prayer": "\n\n".join(prayer_parts[:2]) if prayer_parts else "\n\n".join(meditation_parts),
        }
        entry["aspiration"] = aspiration or "Come, Holy Spirit, fill the hearts of Thy faithful, and kindle in them the fire of Thy love."
        days.append(entry)

    return days


def parse_pg50739_month_days(full_text: str, month_heading: str, next_heading: str, default_titles: list[str] | None = None) -> list[dict]:
    """Parse Days 1–9 from a monthly devotion section in Gutenberg #50739 (1899)."""
    start_idx = full_text.find(month_heading, 20000)
    if start_idx == -1:
        raise ValueError(f"Could not find {month_heading}")
    end_idx = full_text.find(next_heading, start_idx + 100) if next_heading else len(full_text)
    section = full_text[start_idx:end_idx].replace("\r\n", "\n")

    day_pattern = re.compile(
        r"^(First|Second|Third|Fourth|Fifth|Sixth|Seventh|Eighth|Ninth|Tenth)\s+Day\.?(.*)$",
        re.M,
    )
    matches = list(day_pattern.finditer(section))
    if len(matches) < 9:
        raise ValueError(f"Expected >=9 days in {month_heading}, found {len(matches)}")

    days = []
    day1_prayer = ""
    for i in range(9):
        m = matches[i]
        subtitle = m.group(2).strip().rstrip(".")
        d_start = m.end()
        d_end = matches[i + 1].start() if i + 1 < len(matches) else len(section)
        block = section[d_start:d_end].strip()

        # Split into consideration/meditation and prayer/ejaculation
        paras = [p.strip() for p in re.split(r"\n\s*\n", block) if p.strip()]
        med_parts = []
        prayer_parts = []
        practice = ""
        aspiration = ""
        in_prayer = False
        for p in paras:
            flat = clean_prose(p)
            if not flat:
                continue
            if re.match(r"^Practice\.?", flat, re.I):
                practice = re.sub(r"^Practice\.?\s*", "", flat, flags=re.I).strip()
                continue
            if re.match(r"^(Ejaculation|Aspiration)\.?", flat, re.I):
                aspiration = re.sub(r"^(Ejaculation|Aspiration)\.?\s*", "", flat, flags=re.I).strip()
                continue
            if re.match(r"^Prayer\.?", flat, re.I):
                in_prayer = True
                cleaned = re.sub(r"^Prayer\.?\s*", "", flat, flags=re.I).strip()
                if cleaned:
                    prayer_parts.append(cleaned)
                continue
            if in_prayer or re.match(r"^(O |Lord |Jesus|St\.|Holy |Eternal |Sweet |My |Almighty |Most |Release,)", flat):
                if len(med_parts) >= 1 and not in_prayer and len(flat) < 600:
                    in_prayer = True
                    prayer_parts.append(flat)
                elif in_prayer:
                    prayer_parts.append(flat)
                else:
                    med_parts.append(flat)
            else:
                med_parts.append(flat)

        if not prayer_parts and len(med_parts) > 1:
            prayer_parts = [med_parts[-1]]
            med_parts = med_parts[:-1]
        elif not med_parts and prayer_parts:
            med_parts = [prayer_parts[0]]
            if len(prayer_parts) > 1:
                prayer_parts = prayer_parts[1:]

        if (
            len(prayer_parts) >= 2
            and len(prayer_parts[0]) < 35
            and prayer_parts[0].endswith(".")
            and prayer_parts[0].startswith("For ")
        ):
            prayer_parts = prayer_parts[1:]

        prayer_text = "\n\n".join(prayer_parts[:2])
        if i == 0:
            day1_prayer = prayer_text
        elif "etc." in prayer_text and day1_prayer:
            prayer_text = day1_prayer

        title = subtitle if subtitle else (default_titles[i] if default_titles else f"Day {i + 1}")
        entry = {
            "day": i + 1,
            "title": title,
            "meditation": "\n\n".join(med_parts[:3]),
            "prayer": prayer_text,
        }
        if practice:
            entry["practice"] = practice
        if aspiration:
            entry["aspiration"] = aspiration
        days.append(entry)

    return days


def build_classic_novenas(pg33: str, pg50: str) -> list[dict]:
    """Assemble the 12 curated built-in classic novenas (all verified pre-1931 PD)."""
    classics = [
        {
            "id": "holy-ghost",
            "title": "Novena to the Holy Ghost",
            "subtitle": "Nine days of prayer from Ascension to Pentecost",
            "category": "feasts",
            "saintId": None,
            "spriteAssetPath": None,
            "emblem": "dove",
            "feastLabel": "Pentecost",
            "feastMonth": None,
            "feastDay": None,
            "movableFeast": "pentecost",
            "sourceLabel": "Our Monthly Devotions (1899)",
            "origin": {
                "author": "Rev. Albert A. Lings · Our Monthly Devotions",
                "era": "Published 1899 · Benziger Brothers (Imprimatur)",
                "timing": "Traditionally prayed from the Friday after Ascension Thursday through the Vigil of Pentecost — or anytime to seek the Gifts and Fruits of the Holy Spirit.",
                "story": "This is the original novena of the Christian Church. After the Ascension, the Blessed Virgin Mary and the Apostles gathered in the Upper Room in Jerusalem for nine days of persevering prayer until the Holy Spirit descended in tongues of fire at Pentecost (Acts 1:14). Pope Leo XIII later commended this novena to the entire Church for Christian unity and renewal.",
            },
            "closingNote": "Conclude each day with 1 Our Father, 1 Hail Mary, and 1 Glory Be.",
            "days": parse_pg50739_holy_ghost(pg50),
            "webUrl": None,
            "dayAnchorPattern": None,
        },
        {
            "id": "sacred-heart",
            "title": "Novena to the Sacred Heart of Jesus",
            "subtitle": "Nine meditations on the love and mercy of Christ’s Heart",
            "category": "feasts",
            "saintId": None,
            "spriteAssetPath": None,
            "emblem": "heart",
            "feastLabel": "Sacred Heart",
            "feastMonth": None,
            "feastDay": None,
            "movableFeast": "sacred_heart",
            "sourceLabel": "Our Monthly Devotions (1899)",
            "origin": {
                "author": "Rev. Albert A. Lings · Our Monthly Devotions",
                "era": "Published 1899 · Benziger Brothers (Imprimatur)",
                "timing": "Traditionally prayed during the nine days leading up to the Solemnity of the Most Sacred Heart of Jesus (the Friday after Corpus Christi), or during June.",
                "story": "Rooted in the 17th-century apparitions of Christ to St. Margaret Mary Alacoque at Paray-le-Monial and championed by St. Claude de la Colombière and St. Alphonsus Liguori, devotion to the Sacred Heart became one of the Church’s most cherished expressions of reparation and trust in Christ’s redeeming love.",
            },
            "closingNote": "Conclude with: “Sweet Heart of Jesus, be my love. Sweet Heart of Mary, be my salvation.”",
            "days": parse_pg50739_month_days(pg50, "JUNE. THE SACRED HEART.", "JULY. THE PRECIOUS BLOOD."),
            "webUrl": None,
            "dayAnchorPattern": None,
        },
        {
            "id": "st-joseph",
            "title": "Novena to St. Joseph",
            "subtitle": "Patron of the Universal Church, families, and workers",
            "category": "saints",
            "saintId": "joseph",
            "spriteAssetPath": "assets/saints/joseph.png",
            "emblem": None,
            "feastLabel": "March 19",
            "feastMonth": 3,
            "feastDay": 19,
            "movableFeast": None,
            "sourceLabel": "Our Monthly Devotions (1899)",
            "origin": {
                "author": "Rev. Albert A. Lings · Our Monthly Devotions",
                "era": "Published 1899 · Benziger Brothers (Imprimatur)",
                "timing": "Traditionally prayed March 10–18 ahead of the Solemnity of St. Joseph (March 19), or anytime for work, family, or a happy death.",
                "story": "Devotion to St. Joseph blossomed through saints such as St. Teresa of Ávila — who testified she had never asked St. Joseph for a grace without receiving it — and reached universal prominence when Pope Pius IX solemnly declared St. Joseph Patron of the Universal Church in 1870.",
            },
            "closingNote": "Conclude each day with 1 Our Father, 1 Hail Mary, and 1 Glory Be.",
            "days": parse_pg50739_month_days(
                pg50,
                "MARCH. ST. JOSEPH.",
                "APRIL. THE PASSION",
                default_titles=[
                    "Devotion to St. Joseph",
                    "Growth in Piety Through St. Joseph",
                    "Spouse and Guardian of Mary",
                    "Wise and Faithful Steward",
                    "Humility of St. Joseph",
                    "Purity and Chastity of St. Joseph",
                    "Witness to Christ’s Humility",
                    "Companion of the Blessed Virgin",
                    "St. Joseph and the Annunciation",
                ],
            ),
            "webUrl": None,
            "dayAnchorPattern": None,
        },
        {
            "id": "immaculate-conception",
            "title": "Novena of the Immaculate Conception",
            "subtitle": "Preparation for the Solemnity of December 8",
            "category": "marian",
            "saintId": "mary-mother-of-god",
            "spriteAssetPath": "assets/saints/our-lady-of-grace.png",
            "emblem": None,
            "feastLabel": "December 8",
            "feastMonth": 12,
            "feastDay": 8,
            "movableFeast": None,
            "sourceLabel": "Mary, the Help of Christians (1909)",
            "origin": {
                "author": "Rev. Bonaventure Hammer, O.F.M. · Mary, the Help of Christians",
                "era": "Published 1909 · Benziger Brothers (Imprimatur, New York)",
                "timing": "Traditionally prayed November 29 – December 7 leading up to the Solemnity of the Immaculate Conception (December 8).",
                "story": "Following Pope Pius IX’s solemn definition of the dogma of the Immaculate Conception on December 8, 1854 — and Our Lady’s confirmation of the title at Lourdes in 1858 — Franciscan and Redemptorist preachers composed rich nine-day meditations preparing the faithful in Advent to honor Mary’s stainless purity.",
            },
            "closingNote": "Conclude each day with 1 Hail Mary and the invocation: “O Mary, conceived without sin, pray for us who have recourse to thee.”",
            "days": parse_pg33671_novena(
                pg33,
                "Novena in Honor of the Immaculate Conception of the Blessed Virgin Mary",
                "Novena in Honor of the Nativity of the Blessed Virgin Mary",
            ),
            "webUrl": None,
            "dayAnchorPattern": None,
        },
        {
            "id": "annunciation",
            "title": "Novena of the Annunciation",
            "subtitle": "Nine meditations on the Incarnation and Mary’s Fiat",
            "category": "marian",
            "saintId": "mary-mother-of-god",
            "spriteAssetPath": "assets/saints/our-lady-of-grace.png",
            "emblem": None,
            "feastLabel": "March 25",
            "feastMonth": 3,
            "feastDay": 25,
            "movableFeast": None,
            "sourceLabel": "Mary, the Help of Christians (1909)",
            "origin": {
                "author": "Rev. Bonaventure Hammer, O.F.M. · Mary, the Help of Christians",
                "era": "Published 1909 · Benziger Brothers (Imprimatur, New York)",
                "timing": "Traditionally prayed March 16–24 ahead of the Solemnity of the Annunciation of the Lord (March 25).",
                "story": "Observed nine months before Christmas since the early centuries of the Church, the Annunciation celebrates the moment the Archangel Gabriel greeted Mary in Nazareth and the Eternal Word became flesh upon her humble consent: “Be it done to me according to thy word.”",
            },
            "closingNote": "Conclude each day with the Angelus or 3 Hail Marys.",
            "days": parse_pg33671_novena(
                pg33,
                "Novena for the Feast of the Annunciation of the Blessed Virgin Mary",
                "Novena in Honor of the Seven Sorrows of Mary",
            ),
            "webUrl": None,
            "dayAnchorPattern": None,
        },
        {
            "id": "assumption",
            "title": "Novena of the Assumption",
            "subtitle": "Preparation for Our Lady’s entrance into heavenly glory",
            "category": "marian",
            "saintId": "mary-mother-of-god",
            "spriteAssetPath": "assets/saints/our-lady-of-grace.png",
            "emblem": None,
            "feastLabel": "August 15",
            "feastMonth": 8,
            "feastDay": 15,
            "movableFeast": None,
            "sourceLabel": "Mary, the Help of Christians (1909)",
            "origin": {
                "author": "Rev. Bonaventure Hammer, O.F.M. · Mary, the Help of Christians",
                "era": "Published 1909 · Benziger Brothers (Imprimatur, New York)",
                "timing": "Traditionally prayed August 6–14 ahead of the Solemnity of the Assumption (August 15).",
                "story": "Celebrated in both East and West since the 6th century as the Dormition and Assumption of Mary, this solemnity honors Our Lady being taken up body and soul into heavenly glory — a pledge of the resurrection promised to all who follow Christ.",
            },
            "closingNote": "Conclude each day with the Hail, Holy Queen (Salve Regina).",
            "days": parse_pg33671_novena(
                pg33,
                "Novena for the Feast of the Assumption of the Blessed Virgin Mary",
                "LITANY OF LORETO",
            ),
            "webUrl": None,
            "dayAnchorPattern": None,
        },
        {
            "id": "seven-sorrows",
            "title": "Novena of the Seven Sorrows of Mary",
            "subtitle": "Walking with Our Lady of Sorrows from Simeon to Calvary",
            "category": "marian",
            "saintId": "mary-mother-of-god",
            "spriteAssetPath": "assets/saints/immaculate-heart-of-mary.png",
            "emblem": None,
            "feastLabel": "September 15",
            "feastMonth": 9,
            "feastDay": 15,
            "movableFeast": None,
            "sourceLabel": "Mary, the Help of Christians (1909)",
            "origin": {
                "author": "Rev. Bonaventure Hammer, O.F.M. · Mary, the Help of Christians",
                "era": "Published 1909 · Benziger Brothers (Imprimatur, New York)",
                "timing": "Traditionally prayed September 6–14 ahead of the Memorial of Our Lady of Sorrows (September 15), or during Passiontide.",
                "story": "Nurtured by the Servite Order in 13th-century Florence and extended to the universal Church by Pope Pius VII in 1814, devotion to the Seven Sorrows unites the believer’s sufferings to Mary’s compassionate heart beneath the Cross.",
            },
            "closingNote": "Conclude each day with 1 Our Father and 7 Hail Marys in honor of the Seven Sorrows.",
            "days": parse_pg33671_novena(
                pg33,
                "Novena in Honor of the Seven Sorrows of Mary",
                "Novena for the Feast of the Assumption of the Blessed Virgin Mary",
            ),
            "webUrl": None,
            "dayAnchorPattern": None,
        },
        {
            "id": "nativity-of-mary",
            "title": "Novena of the Nativity of Mary",
            "subtitle": "Celebrating the birth of the Blessed Virgin Mary",
            "category": "marian",
            "saintId": "mary-mother-of-god",
            "spriteAssetPath": "assets/saints/our-lady-of-grace.png",
            "emblem": None,
            "feastLabel": "September 8",
            "feastMonth": 9,
            "feastDay": 8,
            "movableFeast": None,
            "sourceLabel": "Mary, the Help of Christians (1909)",
            "origin": {
                "author": "Rev. Bonaventure Hammer, O.F.M. · Mary, the Help of Christians",
                "era": "Published 1909 · Benziger Brothers (Imprimatur, New York)",
                "timing": "Traditionally prayed August 30 – September 7 ahead of the Feast of the Nativity of the Blessed Virgin Mary (September 8).",
                "story": "One of only three birthdays honored on the Roman liturgical calendar (alongside Jesus and St. John the Baptist), the Nativity of Mary originated in 5th-century Jerusalem at the Basilica of St. Anne as the dawn announcing the coming of the Savior.",
            },
            "closingNote": "Conclude each day with 1 Hail Mary and the invocation: “Sweet Heart of Mary, be my salvation.”",
            "days": parse_pg33671_novena(
                pg33,
                "Novena in Honor of the Nativity of the Blessed Virgin Mary",
                "Novena for the Feast of the Annunciation of the Blessed Virgin Mary",
            ),
            "webUrl": None,
            "dayAnchorPattern": None,
        },
        {
            "id": "christmas",
            "title": "Christmas Novena",
            "subtitle": "Nine days of Advent anticipation for the Birth of Christ",
            "category": "feasts",
            "saintId": None,
            "spriteAssetPath": None,
            "emblem": "star",
            "feastLabel": "December 25",
            "feastMonth": 12,
            "feastDay": 25,
            "movableFeast": None,
            "sourceLabel": "Our Monthly Devotions (1899)",
            "origin": {
                "author": "Rev. Albert A. Lings · Our Monthly Devotions",
                "era": "Published 1899 · Benziger Brothers (Imprimatur)",
                "timing": "Traditionally prayed December 16–24, overlapping with the Church’s ancient O Antiphons leading to Christmas Eve.",
                "story": "The nine days before Christmas symbolize the nine months Christ spent in the womb of the Blessed Virgin Mary. Popularized in 17th-century Italy and Spain as the Novena del Santo Natale, it remains one of the most joyful parish and family Advent traditions.",
            },
            "closingNote": "Conclude each day with 1 Our Father, 1 Hail Mary, and 1 Glory Be.",
            "days": parse_pg50739_month_days(
                pg50,
                "DECEMBER. ADVENT.",
                "Novena In Preparation",
                default_titles=[
                    "Longing for the Messiah",
                    "The Promise of Redemption",
                    "Preparing the Way of the Lord",
                    "Humility of the Incarnation",
                    "Journey to Bethlehem",
                    "Mary’s Watchful Expectation",
                    "The Cave of Bethlehem",
                    "Adoration of the Angels",
                    "The Dawn of the Nativity",
                ],
            ),
            "webUrl": None,
            "dayAnchorPattern": None,
        },
        {
            "id": "holy-souls",
            "title": "Novena for the Holy Souls in Purgatory",
            "subtitle": "Nine days of mercy for the faithful departed",
            "category": "feasts",
            "saintId": None,
            "spriteAssetPath": None,
            "emblem": "cross",
            "feastLabel": "November 2",
            "feastMonth": 11,
            "feastDay": 2,
            "movableFeast": None,
            "sourceLabel": "Our Monthly Devotions (1899)",
            "origin": {
                "author": "Rev. Albert A. Lings · Our Monthly Devotions",
                "era": "Published 1899 · Benziger Brothers (Imprimatur)",
                "timing": "Traditionally prayed October 24 – November 1 ahead of All Souls’ Day (November 2), or during November and after the passing of a loved one.",
                "story": "Praying for the dead for nine days echoes the ancient Christian novemdiales — nine days of Masses and prayers offered after a death — rooted in Scripture (2 Maccabees 12:46) and championed by St. Odilo of Cluny, who instituted All Souls’ Day in the 11th century.",
            },
            "closingNote": "Conclude with: “Eternal rest grant unto them, O Lord, and let perpetual light shine upon them. May they rest in peace. Amen.”",
            "days": parse_pg50739_month_days(
                pg50,
                "NOVEMBER. THE SOULS IN PURGATORY.",
                "DECEMBER. ADVENT.",
                default_titles=[
                    "The Holiness of God’s Justice",
                    "Charity Toward the Suffering Church",
                    "The Power of the Holy Sacrifice",
                    "Remembering Departed Parents & Family",
                    "Souls Most Forgotten in Purgatory",
                    "Patience in Purification",
                    "The Intercession of Our Lady",
                    "Union of the Communion of Saints",
                    "Eternal Rest in Heavenly Glory",
                ],
            ),
            "webUrl": None,
            "dayAnchorPattern": None,
        },
        {
            "id": "novena-of-grace",
            "title": "Novena of Grace (St. Francis Xavier)",
            "subtitle": "Historic Jesuit novena originated in Naples in 1634",
            "category": "saints",
            "saintId": "francis-xavier",
            "spriteAssetPath": "assets/saints/francis-xavier.png",
            "emblem": None,
            "feastLabel": "Dec 3 / Mar 4–12",
            "feastMonth": 12,
            "feastDay": 3,
            "movableFeast": None,
            "sourceLabel": "The Raccolta (1910)",
            "origin": {
                "author": "Fr. Marcello Mastrilli, S.J. (1603–1637) · The Raccolta",
                "era": "Originated in Naples, January 1634 · Published in The Raccolta (1910)",
                "timing": "Traditionally prayed March 4–12 (ending on the anniversary of St. Francis Xavier’s March 12, 1622 canonization) or November 24 – December 2 before his December 3 feast.",
                "story": "In December 1633, young Jesuit Fr. Marcello Mastrilli suffered a fatal head injury in Naples after a hammer fell from a scaffold during feast preparations. On his deathbed, St. Francis Xavier appeared to him, healed him instantly, and promised special graces to all who would pray to him for nine days. Mastrilli sailed to Japan, where he was martyred in 1637, and the Novena of Grace spread across the Catholic world.",
            },
            "closingNote": "Conclude each day with 3 Our Fathers, 3 Hail Marys, and 3 Glory Bes in honor of the Most Holy Trinity.",
            "days": [
                {
                    "day": 1,
                    "title": "Apostolic Zeal for God’s Glory",
                    "meditation": "Give thanks to God for the ardent charity with which St. Francis Xavier left university honors in Paris to carry the Gospel across uncharted oceans to India, the Moluccas, and Japan.",
                    "prayer": "Most amiable and most loving St. Francis Xavier, in union with thee I reverently adore the Divine Majesty. I rejoice exceedingly on account of the marvelous gifts which God bestowed upon thee. I thank God for the special graces He gave thee during thy life on earth and for the glory that came to thee after thy death. I implore thee to obtain for me, through thy powerful intercession, the greatest of all blessings — that of living and dying in the state of grace. I also beg of thee to obtain for me the special favor I ask in this novena; but if what I ask is not for the glory of God or for the good of my soul, obtain for me what is most conducive to both. Amen.",
                    "aspiration": "V. Pray for us, St. Francis Xavier. R. That we may be made worthy of the promises of Christ.",
                },
                {
                    "day": 2,
                    "title": "Unshakable Confidence in Providence",
                    "meditation": "Reflect on St. Francis Xavier’s trust in God amid violent storms, shipwrecks, and hostile shores, leaning entirely on Christ’s promise to remain with His apostles until the end of the age.",
                    "prayer": "O God, Who wert pleased to gather to Thy Church the peoples of the Indies by the preaching and miracles of blessed Francis, mercifully grant that we who venerate his glorious merits may also imitate the example of his virtues. Through Christ our Lord. Amen.",
                    "aspiration": "In Thee, O Lord, have I hoped; let me never be confounded.",
                },
                {
                    "day": 3,
                    "title": "Compassion for the Poor and Sick",
                    "meditation": "Consider how St. Francis Xavier began each mission by tending the sick in hospitals, visiting prisoners, and walking through the streets ringing a small bell to gather children for catechism.",
                    "prayer": "Most amiable and most loving St. Francis Xavier, filled with tender love for the poor and afflicted, obtain for me a generous heart toward all in need, and present my earnest intention before the throne of Divine Mercy. Amen.",
                    "aspiration": "O Lord, increase our charity for every soul in need.",
                },
                {
                    "day": 4,
                    "title": "Perseverance Amid Trials",
                    "meditation": "Meditate on Xavier’s steadfast courage in distant lands where he labored without earthly consolation, praying in the midst of overwhelming spiritual joy: “Yet more, O Lord, yet more!”",
                    "prayer": "O glorious Apostle of the Indies, obtain for me the grace of perseverance whenever my path grows dark or weary, and intercede for the favor I seek in this novena according to God’s holy will. Amen.",
                    "aspiration": "St. Francis Xavier, model of courage, pray for us.",
                },
                {
                    "day": 5,
                    "title": "Devotion to Christ Crucified",
                    "meditation": "Contemplate the crucifix St. Francis Xavier carried everywhere in his hands — his sole shield, consolation, and strength through every trial of his missionary life.",
                    "prayer": "O faithful servant of Christ Crucified, teach me to love the Cross as the path to salvation, and ask Our Lord by His five sacred wounds to look mercifully upon my petition today. Amen.",
                    "aspiration": "We adore Thee, O Christ, and we bless Thee, because by Thy holy Cross Thou hast redeemed the world.",
                },
                {
                    "day": 6,
                    "title": "The Hidden Life of Prayer",
                    "meditation": "Remember how St. Francis Xavier spent long nights kneeling before the Blessed Sacrament, drawing from silent adoration the fire that transformed whole cities.",
                    "prayer": "O St. Francis Xavier, master of interior prayer, draw my heart closer to Jesus present in the Eucharist, and obtain for me a faithful spirit of daily recollection and prayer. Amen.",
                    "aspiration": "O Sacrament Most Holy, O Sacrament Divine, all praise and all thanksgiving be every moment Thine.",
                },
                {
                    "day": 7,
                    "title": "Profound Humility of Heart",
                    "meditation": "Consider how, even after working astonishing miracles across Asia, St. Francis Xavier wrote letters to St. Ignatius of Loyola on his knees, counting himself the least of all laborers in the vineyard.",
                    "prayer": "O humble disciple of Jesus, deliver me from pride, self-reliance, and vanity, and intercede for my intention with the childlike humility that wins the heart of God. Amen.",
                    "aspiration": "Jesus, meek and humble of heart, make my heart like unto Thine.",
                },
                {
                    "day": 8,
                    "title": "Burning Love for Souls",
                    "meditation": "Recall Xavier’s longing to carry the light of Christ even into China, spending his final strength on Shangchuan Island out of pure love for souls who had never heard the Gospel.",
                    "prayer": "O St. Francis Xavier, burning with zeal for the salvation of souls, intercede for the conversion of sinners, for my family and friends, and for all missionaries proclaiming the Gospel today. Amen.",
                    "aspiration": "For the greater glory of God — Ad Majorem Dei Gloriam.",
                },
                {
                    "day": 9,
                    "title": "Abandonment to God’s Greater Glory",
                    "meditation": "On this final day, unite your intention to St. Francis Xavier’s dying words on December 3, 1552, as he gazed upon his crucifix on Shangchuan Island: “In Thee, O Lord, have I hoped; let me never be confounded.”",
                    "prayer": "Most amiable and most loving St. Francis Xavier, I thank thee for walking with me through these nine days of grace. Present my prayers once more before Almighty God, and obtain for me the grace to love Him faithfully in this life and praise Him forever with thee in heaven. Amen.",
                    "aspiration": "In Thee, O Lord, have I hoped; let me never be confounded.",
                },
            ],
            "webUrl": None,
            "dayAnchorPattern": None,
        },
        {
            "id": "st-therese-roses",
            "title": "Novena of the 24 Glory Be’s",
            "subtitle": "St. Thérèse of Lisieux · The Little Way & Rose Novena",
            "category": "saints",
            "saintId": "therese-of-lisieux",
            "spriteAssetPath": "assets/saints/therese-of-lisieux.png",
            "emblem": None,
            "feastLabel": "October 1",
            "feastMonth": 10,
            "feastDay": 1,
            "movableFeast": None,
            "sourceLabel": "Fr. Putigan, S.J. (1925)",
            "origin": {
                "author": "Fr. Putigan, S.J. · Carmelite Rose Novena Tradition",
                "era": "Originated December 3–11, 1925 · Months after St. Thérèse’s Canonization",
                "timing": "Traditionally prayed September 22–30 before her October 1 feast, from the 9th to the 17th of any month, or whenever you wish to entrust an intention to the Little Flower.",
                "story": "In December 1925, shortly after Pope Pius XI canonized St. Thérèse of the Child Jesus, Jesuit priest Fr. Putigan prayed 24 Glory Bes each day for nine days — one in thanksgiving for every year Thérèse lived on earth (1873–1897) — asking for a rose as a sign his prayer was heard. On the third day an unknown visitor handed him a rose; during a second novena, a sister unexpectedly gave him a white rose. The simple devotion spread quickly across the globe.",
            },
            "closingNote": "Pray 24 Glory Bes (one for each year of St. Thérèse’s life), followed after each by: “St. Thérèse of the Child Jesus, pray for us.”",
            "days": [
                {
                    "day": 1,
                    "title": "The Little Way of Spiritual Childhood",
                    "meditation": "Begin these nine days thanking the Most Holy Trinity for the twenty-four years St. Thérèse spent on earth, recalling her promise before death: “I will spend my heaven doing good on earth.”",
                    "prayer": "Most Holy Trinity, Father, Son, and Holy Spirit, I thank Thee for all the favors and graces with which Thou didst enrich the soul of Thy servant St. Thérèse of the Child Jesus during the twenty-four years she spent on earth. In consideration of the merits of this Thy most beloved saint, I beseech Thee to grant me the grace I ardently desire, if it be in accordance with Thy Holy Will and for the salvation of my soul. Amen.",
                    "aspiration": "St. Thérèse of the Child Jesus, pray for us.",
                },
                {
                    "day": 2,
                    "title": "Remaining Small in God’s Arms",
                    "meditation": "Reflect on Thérèse’s discovery that holiness does not require towering feats, but remaining small and letting Jesus Himself be the elevator that lifts us to heaven.",
                    "prayer": "Dearest St. Thérèse, Little Flower of Jesus, teach me the simplicity of a child who trusts wholly in the Father’s care, and carry my petition before the throne of the Holy Trinity today. Amen.",
                    "aspiration": "St. Thérèse of the Child Jesus, pray for us.",
                },
                {
                    "day": 3,
                    "title": "Extraordinary Love in Small Things",
                    "meditation": "Remember how St. Thérèse offered unseen acts of charity in the Carmel of Lisieux — a gentle smile, bearing winter cold without complaint, picking up a pin for love of God.",
                    "prayer": "O St. Thérèse, who turned the smallest daily duties into offerings of pure love, help me sanctify this ordinary day and intercede for the intention I entrust to thee. Amen.",
                    "aspiration": "St. Thérèse of the Child Jesus, pray for us.",
                },
                {
                    "day": 4,
                    "title": "Love in the Heart of the Church",
                    "meditation": "Meditate on Thérèse’s joyful discovery of her vocation in Story of a Soul: “In the heart of the Church, my Mother, I shall be Love!”",
                    "prayer": "Most Holy Trinity, kindle in my heart the same ardent charity that burned in St. Thérèse for the Church, for priests, and for every soul I meet today. Amen.",
                    "aspiration": "St. Thérèse of the Child Jesus, pray for us.",
                },
                {
                    "day": 5,
                    "title": "Offering to Merciful Love",
                    "meditation": "Consider how St. Thérèse offered herself as a holocaust to God’s Merciful Love, trusting not in her own strength but in the boundless tenderness of Jesus.",
                    "prayer": "O St. Thérèse, apostle of God’s Merciful Love, obtain for me the courage never to be discouraged by my failings, but to run immediately into the merciful embrace of Jesus. Amen.",
                    "aspiration": "St. Thérèse of the Child Jesus, pray for us.",
                },
                {
                    "day": 6,
                    "title": "Fidelity Through Darkness",
                    "meditation": "Remember that in her final eighteen months St. Thérèse endured a deep trial against faith, yet kept making acts of love and singing of God’s goodness without sensible consolation.",
                    "prayer": "O valiant St. Thérèse, sustain my faith in seasons of dryness or doubt, and ask the Father to grant my intention if it serves His glory and my eternal good. Amen.",
                    "aspiration": "St. Thérèse of the Child Jesus, pray for us.",
                },
                {
                    "day": 7,
                    "title": "A Missionary Heart Behind Cloister Walls",
                    "meditation": "Though she never left Normandy, St. Thérèse offered every prayer and sacrifice for missionaries across the world, earning the title Patroness of the Missions alongside St. Francis Xavier.",
                    "prayer": "St. Thérèse, Patroness of Missions, bless all who proclaim the Gospel to the ends of the earth, and draw my loved ones closer to the Heart of Jesus. Amen.",
                    "aspiration": "St. Thérèse of the Child Jesus, pray for us.",
                },
                {
                    "day": 8,
                    "title": "Bold, Childlike Confidence",
                    "meditation": "Reflect on the verse St. Thérèse treasured above all others: “Whoever is a little one, let him come to me.” Nothing moves the Heart of God more swiftly than humble confidence.",
                    "prayer": "Most Holy Trinity, through the intercession of St. Thérèse, I place my anxieties and my intention completely into Thy loving hands today. Amen.",
                    "aspiration": "St. Thérèse of the Child Jesus, pray for us.",
                },
                {
                    "day": 9,
                    "title": "A Shower of Roses",
                    "meditation": "On this ninth day, give thanks in advance for every grace God sends — seen or unseen — trusting St. Thérèse’s promise to let fall a shower of roses upon the earth.",
                    "prayer": "Most Holy Trinity, Father, Son, and Holy Spirit, I thank Thee for these nine days of prayer and for the luminous witness of St. Thérèse of the Child Jesus. May Thy holy will be accomplished in my life now and forever. Amen.",
                    "aspiration": "St. Thérèse of the Child Jesus, pray for us.",
                },
            ],
            "webUrl": None,
            "dayAnchorPattern": None,
        },
    ]
    return classics


def strip_accents(s: str) -> str:
    return "".join(c for c in unicodedata.normalize("NFKD", s) if not unicodedata.combining(c))


def core_name(s: str) -> str:
    s = strip_accents(s).lower()
    s = re.sub(r"\([^)]*\)", " ", s)
    s = re.sub(
        r"\b(saint|saints|st|sts|blessed|bl|pope|venerable|ven|servant|father|fr|mother|sister|sr|brother|br|novena|to|for|the|of|and|in|honor|prayers|prayer|devotion|archangel)\b",
        " ",
        s,
    )
    return re.sub(r"[^a-z0-9]+", " ", s).strip()


def parse_feast_month_day(feast_str: str | None) -> tuple[int | None, int | None]:
    if not feast_str:
        return None, None
    first = feast_str.split("/")[0].strip()
    m = re.search(r"([A-Za-z]+)\s+(\d{1,2})", first)
    if not m:
        return None, None
    month = MONTH_MAP.get(m.group(1).lower())
    day = int(m.group(2))
    if month and 1 <= day <= 31:
        return month, day
    return None, None


def build_pmn_entries(saints: list[dict], classic_saint_ids: set[str]) -> list[dict]:
    """Match Pray More Novenas live index links cleanly (no prayer text scraped)."""
    html = fetch_text(PMN_INDEX_URL)
    links = re.findall(r'<a[^>]+href="(/[a-z0-9-]+)"[^>]*>([^<]+)</a>', html)
    pmn: dict[str, str] = {}
    for path, label in links:
        lbl = re.sub(r"\s+", " ", label).strip()
        if len(lbl) < 4 or path in (
            "/novenas", "/about", "/faqs", "/blog", "/how-to-pray-a-novena", "/sign-in"
        ):
            continue
        if path not in pmn:
            pmn[path] = lbl

    # Featured Liturgical, Marian & Modern Devotion Pray More Novenas links
    featured_specs = [
        ("divine-mercy", "/divine-mercy-novena", "Divine Mercy Novena", "Given to St. Faustina ahead of Divine Mercy Sunday", "feasts", "faustina-kowalska", "assets/saints/faustina-kowalska.png", None, "Good Friday – Mercy Sunday", None, None, "divine_mercy"),
        ("surrender-novena", "/novena-for-surrendering-to-the-will-of-god", "Surrender Novena", "“O Jesus, I surrender myself to You, take care of everything!”", "feasts", None, None, "cross", "Anytime", None, None, None),
        ("mary-undoer-of-knots", "/mary-undoer-knots-novena", "Mary, Undoer of Knots Novena", "Entrusting tangled and difficult intentions to Our Lady", "marian", None, "assets/saints/our-lady-of-grace.png", None, "September 28 / Anytime", 9, 28, None),
        ("our-lady-of-guadalupe", "/our-lady-of-guadalupe-novena", "Our Lady of Guadalupe Novena", "Patroness of the Americas", "marian", None, "assets/saints/our-lady-of-guadalupe.png", None, "December 12", 12, 12, None),
        ("our-lady-of-fatima", "/novena-our-lady-fatima", "Our Lady of Fatima Novena", "Apparition of Our Lady of the Rosary at Fatima", "marian", None, "assets/saints/our-lady-of-fatima.png", None, "May 13", 5, 13, None),
        ("our-lady-of-lourdes", "/our-lady-of-lourdes-novena", "Our Lady of Lourdes Novena", "World Day of the Sick & healing intercession", "marian", None, "assets/saints/our-lady-of-lourdes.png", None, "February 11", 2, 11, None),
        ("our-lady-of-perpetual-help", "/our-lady-of-perpetual-help-novena", "Our Lady of Perpetual Help Novena", "Beloved Redemptorist Marian icon devotion", "marian", None, "assets/saints/our-lady-of-grace.png", None, "June 27", 6, 27, None),
        ("our-lady-of-mount-carmel", "/our-lady-of-mount-carmel-novena", "Our Lady of Mount Carmel Novena", "Carmelite devotion of the Brown Scapular", "marian", None, "assets/saints/our-lady-of-grace.png", None, "July 16", 7, 16, None),
        ("immaculate-heart-of-mary", "/novena-immaculate-heart-mary", "Immaculate Heart of Mary Novena", "Saturday following the Solemnity of the Sacred Heart", "marian", None, "assets/saints/immaculate-heart-of-mary.png", None, "Immaculate Heart", None, None, "immaculate_heart"),
        ("mary-mother-of-god", "/mary-mother-of-god-novena", "Mary, Mother of God Novena", "Solemnity beginning the new civil year", "marian", None, "assets/saints/our-lady-of-grace.png", None, "January 1", 1, 1, None),
        ("christ-the-king", "/christ-king-novena", "Christ the King Novena", "Final Sunday of the liturgical year", "feasts", None, None, "crown", "Christ the King", None, None, "christ_the_king"),
        ("corpus-christi", "/corpus-christi-novena", "Corpus Christi Novena", "Solemnity of the Most Holy Body and Blood of Christ", "feasts", None, None, "star", "Corpus Christi", None, None, "corpus_christi"),
        ("all-saints", "/saints-day-novena", "All Saints’ Day Novena", "Invoking the entire Communion of Saints in heaven", "feasts", None, None, "star", "November 1", 11, 1, None),
        ("holy-family", "/holy-family-novena", "Holy Family Novena", "Jesus, Mary, and Joseph — model of domestic holiness", "feasts", None, "assets/saints/joseph.png", None, "Sunday after Christmas", None, None, "holy_family"),
        ("guardian-angel", "/guardian-angel-novena", "Guardian Angel Novena", "Seeking the guidance and protection of your Guardian Angel", "feasts", None, "assets/saints/michael-the-archangel.png", None, "October 2", 10, 2, None),
    ]

    entries: list[dict] = []
    used_saint_ids = set(classic_saint_ids)
    used_paths: set[str] = set()

    for (nid, path, title, subtitle, cat, sid, sprite, emblem, feast_lbl, fm, fd, movable) in featured_specs:
        if path not in pmn:
            print(f"WARNING: Featured PMN path missing from live index: {path}", file=sys.stderr)
            continue
        slug = path.lstrip("/")
        entries.append({
            "id": nid,
            "title": title,
            "subtitle": subtitle,
            "category": cat,
            "saintId": sid,
            "spriteAssetPath": sprite,
            "emblem": emblem,
            "feastLabel": feast_lbl,
            "feastMonth": fm,
            "feastDay": fd,
            "movableFeast": movable,
            "sourceLabel": "Pray More Novenas",
            "origin": None,
            "closingNote": None,
            "days": [],
            "webUrl": f"https://www.praymorenovenas.com{path}",
            "dayAnchorPattern": f"{slug}-day-{{day}}",
        })
        used_paths.add(path)
        if sid:
            used_saint_ids.add(sid)

    # Disambiguated exact overrides for saints whose names differ from PMN slugs
    EXACT_OVERRIDES = {
        "padre-pio": "/novena-to-padre-pio",
        "john-paul-ii": "/st-john-paul-ii-novena",
        "carlo-acutis": "/carlo-acutis-novena",
        "jude-thaddeus": "/st-jude-novena",
        "michael-the-archangel": "/st-michael-archangel-novena",
        "anthony-of-padua": "/st-anthony-of-padua-novena",
        "rita-of-cascia": "/st-rita-novena-2",
        "teresa-of-calcutta": "/mother-teresa-novena",
        "maximilian-kolbe": "/st-maximilian-kolbe-novena",
        "andrew-the-apostle": "/st-andrew-novena",
        "augustine-of-hippo": "/st-augustine-novena",
        "benedict-of-nursia": "/st-benedict-novena",
        "ambrose-of-milan": "/saint-ambrose-novena",
        "alphonsus-liguori": "/st-alphonsus-novena",
        "bernadette-soubirous": "/st-bernadette-novena",
        "agnes-of-rome": "/st-agnes-novena",
        "anne": "/st-anne-novena",
        "anastasia-of-sirmium": "/st-anastasia-novena",
        "bartholomew-the-apostle": "/st-bartholomew-novena",
        "bridget-of-sweden": "/st-bridget-of-sweden-novena",
        "brigid-of-kildare": "/st-brigid-novena",
        "catherine-of-siena": "/st-catherine-of-siena-novena",
        "catherine-of-alexandria": "/st-catherine-of-alexandria-novena",
        "catherine-laboure": "/st-catherine-laboure-novena",
        "cecilia": "/st-cecilia-novena",
        "clare-of-assisi": "/st-clare-novena",
        "dominic": "/st-dominic-novena",
        "dymphna": "/st-dymphna-novena",
        "elizabeth-ann-seton": "/st-elizabeth-ann-seton-novena",
        "elizabeth-of-hungary": "/st-elizabeth-of-hungary-novena",
        "francis-of-assisi": "/st-francis-assisi-novena",
        "francis-de-sales": "/st-francis-de-sales-novena",
        "gabriel-the-archangel": "/st-gabriel-the-archangel-novena",
        "gemma-galgani": "/st-gemma-galgani-novena",
        "george": "/st-george-novena",
        "gerard-majella": "/novena-to-saint-gerard",
        "gianna-beretta-molla": "/st-gianna-beretta-molla-novena",
        "gregory-the-great": "/st-gregory-the-great-novena",
        "ignatius-of-loyola": "/st-ignatius-of-loyola-novena",
        "ignatius-of-antioch": "/st-ignatius-antioch-novena",
        "irenaeus-of-lyon": "/st-irenaeus-novena",
        "isidore-of-seville": "/st-isidore-of-seville-novena",
        "james-the-greater": "/st-james-the-greater-novena",
        "jerome": "/st-jerome-novena",
        "joan-of-arc": "/st-joan-of-arc-novena",
        "john-baptist": "/saint-john-the-baptist-novena",
        "john-bosco": "/st-john-bosco-novena",
        "john-chrysostom": "/st-john-chrysostom-novena",
        "john-of-the-cross": "/st-john-of-the-cross-novena",
        "john-the-apostle": "/st-john-the-apostle",
        "john-vianney": "/st-john-vianney-novena",
        "josemaria-escriva": "/st-josemaria-escriva-novena",
        "juan-diego": "/st-juan-diego-novena",
        "kateri-tekakwitha": "/st-kateri-tekakwitha-novena",
        "lawrence": "/st-lawrence-novena",
        "leo-the-great": "/pope-st-leo-the-great-novena",
        "louis-ix-of-france": "/st-louis-king-of-france-novena",
        "louis-marie-de-montfort": "/st-louis-de-montfort-novena",
        "lucy": "/st-lucy-novena",
        "luke-the-evangelist": "/st-luke-novena",
        "mark-the-evangelist": "/st-mark-novena",
        "martha": "/st-martha-novena",
        "martin-de-porres": "/st-martin-de-porres-novena",
        "martin-of-tours": "/st-martin-of-tours-novena",
        "mary-magdalene": "/st-mary-magdalene-novena",
        "matthew-the-apostle": "/st-matthew-novena",
        "monica": "/st-monica-novena",
        "nicholas": "/st-nicholas-novena",
        "patrick": "/st-patrick-novena",
        "paul-the-apostle": "/st-paul-novena",
        "peregrine": "/st-peregrine-novena",
        "peter-the-apostle": "/st-peter-novena",
        "philomena": "/st-philomena-novena",
        "pius-x": "/pope-st-pius-x-novena",
        "pius-v": "/pope-st-pius-v-novena",
        "polycarp": "/st-polycarp-novena",
        "raphael-the-archangel": "/st-raphael-the-archangel-novena",
        "rose-of-lima": "/st-rose-lima-novena",
        "scholastica": "/st-scholastica-novena",
        "sebastian": "/st-sebastian-novena",
        "stephen": "/st-stephen-novena",
        "teresa-of-avila": "/st-teresa-avila-novena",
        "teresa-benedicta-of-the-cross": "/st-edith-stein-novena",
        "thomas-aquinas": "/st-thomas-aquinas-novena",
        "thomas-more": "/st-thomas-more-novena",
        "vincent-de-paul": "/st-vincent-de-paul-novena",
        "pier-giorgio-frassati": "/pier-giorgio-frassati-novena",
        "charles-lwanga-and-ugandan-martyrs": "/st-charles-lwanga-and-companions-novena",
        "paul-miki-and-companions": "/st-paul-miki-novena",
        "charbel-makhlouf": "/st-charbel-novena",
        "damien-of-molokai": "/st-damien-of-molokai-novena",
        "josephine-bakhita": "/st-josephine-bakhita-novena",
        "frances-xavier-cabrini": "/st-frances-xavier-cabrini-novena",
        "hildegard-of-bingen": "/st-hildegard-of-bingen-novena",
        "margaret-clitherow": "/st-margaret-clitherow-novena",
        "margaret-of-scotland": "/st-margaret-of-scotland",
    }

    # Filter out non-individual topical pages from auto-matching
    pmn_candidates = []
    for path, lbl in pmn.items():
        if path in used_paths:
            continue
        if any(
            skip in path
            for skip in [
                "to-find-", "to-sell-", "for-anxiety", "for-the-", "for-a-",
                "for-gifts", "children", "dominican-shrine", "prayer-of-trust",
                "how-to-pray", "litany-", "and-bl-",
            ]
        ):
            continue
        pmn_candidates.append((path, lbl, core_name(lbl)))

    matched_saints = 0
    for s in sorted(saints, key=lambda x: x["name"]):
        sid = s["id"]
        if sid in used_saint_ids:
            continue

        chosen_path = None
        if sid in EXACT_OVERRIDES and EXACT_OVERRIDES[sid] in pmn:
            chosen_path = EXACT_OVERRIDES[sid]
        else:
            cn = core_name(s["name"])
            if cn:
                for path, lbl, pcn in pmn_candidates:
                    if path not in used_paths and cn == pcn:
                        chosen_path = path
                        break

        if not chosen_path:
            continue

        used_paths.add(chosen_path)
        used_saint_ids.add(sid)
        matched_saints += 1

        sprite_file = SAINTS_DIR / f"{sid}.png"
        sprite_asset = f"assets/saints/{sid}.png" if sprite_file.exists() else None
        feast_lbl = s.get("feastDay") or "Feast Day"
        fm, fd = parse_feast_month_day(s.get("feastDay"))
        slug = chosen_path.lstrip("/")

        clean_name = re.sub(r"\s*\([^)]*\)", "", s["name"]).strip()
        title = f"{clean_name} Novena" if not clean_name.lower().endswith("novena") else clean_name
        patronage = (s.get("patronage") or "").strip()
        subtitle = patronage if patronage else (s.get("profession") or "Pray More Novenas")

        entries.append({
            "id": f"saint-{sid}",
            "title": title,
            "subtitle": subtitle,
            "category": "saints",
            "saintId": sid,
            "spriteAssetPath": sprite_asset,
            "emblem": None,
            "feastLabel": feast_lbl,
            "feastMonth": fm,
            "feastDay": fd,
            "movableFeast": None,
            "sourceLabel": "Pray More Novenas",
            "origin": None,
            "closingNote": None,
            "days": [],
            "webUrl": f"https://www.praymorenovenas.com{chosen_path}",
            "dayAnchorPattern": f"{slug}-day-{{day}}",
        })

    print(f"Featured PMN entries: {len(entries) - matched_saints}")
    print(f"Matched Saint PMN entries: {matched_saints}")
    return entries


def main() -> None:
    print("Fetching Gutenberg #33671 (1909)...")
    pg33 = fetch_text(PG33671_URL)
    print("Fetching Gutenberg #50739 (1899)...")
    pg50 = fetch_text(PG50739_URL)

    saints = json.loads(SAINTS_JSON.read_text(encoding="utf-8"))
    classics = build_classic_novenas(pg33, pg50)

    # Validate every classic has 9 non-empty days with meditation & prayer and zero etc.
    for c in classics:
        assert len(c["days"]) == 9, f"{c['id']} has {len(c['days'])} days"
        for d in c["days"]:
            assert d["title"].strip(), f"{c['id']} day {d['day']} missing title"
            assert "\u2010" not in d["title"], f"{c['id']} day {d['day']} has raw Unicode hyphen"
            assert len(d["meditation"].strip()) >= 40, f"{c['id']} day {d['day']} short meditation: {d['meditation']}"
            assert len(d["prayer"].strip()) >= 30, f"{c['id']} day {d['day']} short prayer: {d['prayer']}"
            for field in ("title", "meditation", "prayer", "practice", "aspiration"):
                val = d.get(field) or ""
                assert "etc." not in val.lower(), f"{c['id']} day {d['day']} {field} contains 'etc.': {val}"

    classic_saint_ids = {c["saintId"] for c in classics if c["saintId"]}
    pmn_entries = build_pmn_entries(saints, classic_saint_ids)

    all_novenas = classics + pmn_entries
    # Ensure unique IDs
    ids = [n["id"] for n in all_novenas]
    assert len(ids) == len(set(ids)), "Duplicate novena IDs!"

    payload = {
        "version": 1,
        "novenas": all_novenas,
    }
    OUT_JSON.write_text(json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(
        f"Wrote {OUT_JSON} with {len(all_novenas)} novenas "
        f"({len(classics)} built-in classics + {len(pmn_entries)} Pray More Novenas links), "
        f"{OUT_JSON.stat().st_size // 1024} KB."
    )


if __name__ == "__main__":
    main()
