#!/usr/bin/env python3
"""Standalone offline LLM enrichment script for Bible pericopes & new Library books.

Generates/updates a cached, checkpointed overlay (`llm_enrichment_overlay.json.gz`)
that `build_search_index.py` merges deterministically at index build time so CI
and app builds never require live network or LLM access.

Supported providers (configured via environment variables):
- Gemini API: `GEMINI_API_KEY` (default model: `gemini-2.5-flash`)
- OpenAI-compatible API: `OPENAI_API_KEY` (+ optional `OPENAI_BASE_URL`, `OPENAI_MODEL`)

Example usage:
    # Preview candidate pericopes/passages without making API calls:
    python3 app/tool/search/enrich_corpus.py --corpus bible --dry-run --limit 20

    # Enrich Bible chapters with Gemini (resumes automatically if interrupted):
    GEMINI_API_KEY=... python3 app/tool/search/enrich_corpus.py --corpus bible --limit 100
"""

from __future__ import annotations

import argparse
import glob
import gzip
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
from typing import Any, Callable, Dict, List, Optional, Sequence, Tuple

_SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if _SCRIPT_DIR not in sys.path:
    sys.path.insert(0, _SCRIPT_DIR)

from build_search_index import parse_usfm_verses  # noqa: E402
from catholic_synonyms import CATHOLIC_BIBLE_BOOKS, THEME_TITLES  # noqa: E402

VALID_THEMES = set(THEME_TITLES.keys())


def build_enrichment_prompt(items: Sequence[Dict[str, str]]) -> str:
    """Build a strict JSON-only Catholic enrichment prompt for a batch of passages."""
    theme_catalog = "\n".join(f"- {k}: {v}" for k, v in sorted(THEME_TITLES.items()))
    passages_json = json.dumps(list(items), ensure_ascii=False, indent=2)
    return (
        "You are a Catholic biblical and patristic scholar creating concise, accurate "
        "search metadata for an offline Catholic study app (Twelve Stars).\n\n"
        "For each input passage object (with `groupKey`, `title`, and `text`), return "
        "a JSON array of objects with the exact schema:\n"
        "{\n"
        '  "groupKey": "<same groupKey as input>",\n'
        '  "primaryTheme": "<one valid theme ID from the taxonomy below>",\n'
        '  "secondaryThemes": ["<0 to 2 additional valid theme IDs>"],\n'
        '  "oneSentenceSummary": "<1 clear modern-English sentence summarizing the passage>",\n'
        '  "synonyms": ["<3 to 6 modern Catholic theological/search terms relevant to the passage>"]\n'
        "}\n\n"
        f"Valid Theme Taxonomy:\n{theme_catalog}\n\n"
        f"Input Passages:\n{passages_json}\n\n"
        "Respond ONLY with a valid JSON array (no markdown fences or commentary)."
    )


def extract_json_array(raw_text: str) -> List[Dict[str, Any]]:
    """Extract and parse the first JSON array from an LLM text response."""
    match = re.search(r"\[[\s\S]*\]", raw_text)
    payload = match.group(0) if match else raw_text.strip()
    parsed = json.loads(payload)
    if not isinstance(parsed, list):
        raise ValueError("Expected JSON array from enrichment response")
    return [item for item in parsed if isinstance(item, dict)]


def validate_enrichment_entry(raw: Dict[str, Any]) -> Optional[Tuple[str, Dict[str, Any]]]:
    """Validate and normalize a single LLM enrichment entry against Twelve Stars' taxonomy."""
    group_key = str(raw.get("groupKey") or "").strip()
    if not group_key:
        return None

    primary = str(raw.get("primaryTheme") or "").strip()
    if primary not in VALID_THEMES:
        primary = ""

    raw_sec = raw.get("secondaryThemes") or []
    secondary = [
        str(t).strip()
        for t in raw_sec
        if str(t).strip() in VALID_THEMES and str(t).strip() != primary
    ][:3]

    summary = re.sub(r"\s+", " ", str(raw.get("oneSentenceSummary") or "")).strip()
    if len(summary) > 400:
        summary = summary[:397].rstrip() + "..."

    raw_syn = raw.get("synonyms") or []
    synonyms = []
    seen_syn = set()
    for s in raw_syn:
        cleaned = re.sub(r"\s+", " ", str(s)).strip().lower()
        if 2 <= len(cleaned) <= 50 and cleaned not in seen_syn:
            seen_syn.add(cleaned)
            synonyms.append(cleaned)

    if not primary and not summary and not synonyms:
        return None

    entry: Dict[str, Any] = {}
    if primary:
        entry["primaryTheme"] = primary
    if secondary:
        entry["secondaryThemes"] = secondary
    if summary:
        entry["oneSentenceSummary"] = summary
    if synonyms:
        entry["synonyms"] = synonyms[:8]
    return group_key, entry


def load_overlay(path: str) -> Dict[str, Dict[str, Any]]:
    if not os.path.exists(path):
        return {}
    if path.endswith(".gz"):
        with gzip.open(path, "rt", encoding="utf-8") as f:
            data = json.load(f)
    else:
        with open(path, "r", encoding="utf-8") as f:
            data = json.load(f)
    if isinstance(data, dict) and isinstance(data.get("entries"), dict):
        return dict(data["entries"])
    return {}


def save_overlay(path: str, entries: Dict[str, Dict[str, Any]]) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    payload = {
        "schemaVersion": 1,
        "totalEntries": len(entries),
        "entries": dict(sorted(entries.items())),
    }
    raw = json.dumps(payload, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    if path.endswith(".gz"):
        with open(path, "wb") as f_out:
            with gzip.GzipFile(filename="", mode="wb", fileobj=f_out, compresslevel=9, mtime=0) as gz:
                gz.write(raw)
    else:
        with open(path, "wb") as f_out:
            f_out.write(raw)


def collect_bible_pericope_candidates(
    app_dir: str,
    verses_per_chunk: int = 8,
) -> List[Dict[str, str]]:
    """Group CPDV Bible chapters into compact pericope chunks for LLM enrichment."""
    book_names = {abbrev: name for _, name, abbrev, _ in CATHOLIC_BIBLE_BOOKS}
    usfm_dir = os.path.join(app_dir, "assets", "bible", "cpdv", "usfm")
    candidates: List[Dict[str, str]] = []

    for usfm_path in sorted(glob.glob(os.path.join(usfm_dir, "*.usfm"))):
        parts = os.path.basename(usfm_path).split("-")
        if len(parts) < 2:
            continue
        abbrev = parts[1].upper()
        bname = book_names.get(abbrev)
        if not bname:
            continue
        with open(usfm_path, "r", encoding="utf-8") as f:
            verses = parse_usfm_verses(f.read())

        by_chap: Dict[int, List[Tuple[int, str]]] = {}
        for chap, vnum, text in verses:
            by_chap.setdefault(chap, []).append((vnum, text))

        for chap, chap_verses in sorted(by_chap.items()):
            for start in range(0, len(chap_verses), verses_per_chunk):
                chunk = chap_verses[start : start + verses_per_chunk]
                first_v = chunk[0][0]
                last_v = chunk[-1][0]
                joined = " ".join(f"[{v}] {t}" for v, t in chunk)
                candidates.append(
                    {
                        "groupKey": f"bible:{abbrev}:{chap}:{first_v}",
                        "verseKeys": [f"bible:{abbrev}:{chap}:{v}" for v, _ in chunk],
                        "title": f"{bname} {chap}:{first_v}-{last_v}",
                        "text": joined,
                    }
                )
    return candidates


def call_gemini_api(prompt: str, api_key: str, model: str = "gemini-2.5-flash") -> str:
    url = (
        f"https://generativelanguage.googleapis.com/v1beta/models/"
        f"{model}:generateContent?key={api_key}"
    )
    body = json.dumps(
        {
            "contents": [{"parts": [{"text": prompt}]}],
            "generationConfig": {"responseMimeType": "application/json", "temperature": 0.2},
        }
    ).encode("utf-8")
    req = urllib.request.Request(url, data=body, headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=60) as resp:
        data = json.loads(resp.read().decode("utf-8"))
    return data["candidates"][0]["content"]["parts"][0]["text"]


def call_openai_compatible_api(
    prompt: str,
    api_key: str,
    model: str = "gpt-4o-mini",
    base_url: str = "https://api.openai.com/v1",
) -> str:
    url = f"{base_url.rstrip('/')}/chat/completions"
    body = json.dumps(
        {
            "model": model,
            "temperature": 0.2,
            "messages": [{"role": "user", "content": prompt}],
        }
    ).encode("utf-8")
    req = urllib.request.Request(
        url,
        data=body,
        headers={
            "Content-Type": "application/json",
            "Authorization": f"Bearer {api_key}",
        },
    )
    with urllib.request.urlopen(req, timeout=60) as resp:
        data = json.loads(resp.read().decode("utf-8"))
    return data["choices"][0]["message"]["content"]


def enrich_candidates(
    candidates: Sequence[Dict[str, Any]],
    overlay_path: str,
    llm_call: Callable[[str], str],
    batch_size: int = 8,
    limit: Optional[int] = None,
    sleep_seconds: float = 0.0,
) -> Dict[str, int]:
    """Run batched, checkpointed enrichment over *candidates* into *overlay_path*."""
    entries = load_overlay(overlay_path)
    pending = [c for c in candidates if c["groupKey"] not in entries]
    if limit is not None:
        pending = pending[:limit]

    added = 0
    skipped = 0

    for i in range(0, len(pending), batch_size):
        batch = pending[i : i + batch_size]
        prompt_items = [
            {"groupKey": c["groupKey"], "title": c["title"], "text": c["text"]}
            for c in batch
        ]
        raw_resp = llm_call(build_enrichment_prompt(prompt_items))
        parsed_items = extract_json_array(raw_resp)
        verse_keys_by_group = {
            c["groupKey"]: c.get("verseKeys", [c["groupKey"]]) for c in batch
        }

        for raw_item in parsed_items:
            validated = validate_enrichment_entry(raw_item)
            if not validated:
                skipped += 1
                continue
            gkey, entry = validated
            for target_key in verse_keys_by_group.get(gkey, [gkey]):
                entries[target_key] = entry
                added += 1

        # Checkpoint after every batch so interrupted runs resume cleanly
        save_overlay(overlay_path, entries)
        if sleep_seconds > 0 and (i + batch_size) < len(pending):
            time.sleep(sleep_seconds)

    return {"pending": len(pending), "added": added, "skipped": skipped, "total": len(entries)}


def main(argv: Optional[Sequence[str]] = None) -> int:
    parser = argparse.ArgumentParser(
        description="Offline LLM enrichment overlay generator for Twelve Stars search."
    )
    parser.add_argument(
        "--app-dir",
        default=os.path.abspath(os.path.join(_SCRIPT_DIR, "..", "..")),
    )
    parser.add_argument(
        "--overlay",
        default=os.path.join(_SCRIPT_DIR, "llm_enrichment_overlay.json.gz"),
    )
    parser.add_argument("--corpus", choices=["bible"], default="bible")
    parser.add_argument("--batch-size", type=int, default=8)
    parser.add_argument("--limit", type=int, default=None)
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--model", default=None)
    parser.add_argument("--sleep", type=float, default=0.5)
    args = parser.parse_args(argv)

    candidates = collect_bible_pericope_candidates(args.app_dir)
    existing = load_overlay(args.overlay)
    pending = [c for c in candidates if c["groupKey"] not in existing]
    if args.limit is not None:
        pending = pending[: args.limit]

    if args.dry_run:
        print(
            f"[dry-run] total_candidates={len(candidates)} existing={len(existing)} "
            f"pending={len(pending)}"
        )
        for sample in pending[:3]:
            print(f"  - {sample['groupKey']} ({sample['title']})")
        return 0

    gemini_key = os.environ.get("GEMINI_API_KEY")
    openai_key = os.environ.get("OPENAI_API_KEY")
    if gemini_key:
        model = args.model or os.environ.get("GEMINI_MODEL", "gemini-2.5-flash")
        llm_call = lambda p: call_gemini_api(p, api_key=gemini_key, model=model)
    elif openai_key:
        model = args.model or os.environ.get("OPENAI_MODEL", "gpt-4o-mini")
        base_url = os.environ.get("OPENAI_BASE_URL", "https://api.openai.com/v1")
        llm_call = lambda p: call_openai_compatible_api(
            p, api_key=openai_key, model=model, base_url=base_url
        )
    else:
        print(
            "ERROR: Set GEMINI_API_KEY or OPENAI_API_KEY (or use --dry-run).",
            file=sys.stderr,
        )
        return 2

    stats = enrich_candidates(
        candidates=candidates,
        overlay_path=args.overlay,
        llm_call=llm_call,
        batch_size=args.batch_size,
        limit=args.limit,
        sleep_seconds=args.sleep,
    )
    print(f"Enrichment complete: {stats}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
