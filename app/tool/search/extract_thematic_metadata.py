#!/usr/bin/env python3
"""Extract compact non-duplicated thematic metadata from thematic_index.json.

Strips duplicated `fullText` for passages that resolve cleanly to an item in
`app/assets/catechism/json/*.json`, writing a deterministic gzip-compressed
metadata file (`app/tool/search/thematic_metadata.json.gz`) used by
`build_search_index.py` so the 29 MB `app/assets/catechism/thematic_index.json`
no longer needs to be bundled inside the app assets.
"""

from __future__ import annotations

import glob
import gzip
import json
import os
import sys
from typing import Any, Dict, List, Tuple


def _build_library_lookup(json_dir: str) -> Tuple[Dict[Tuple[str, str, int], str], Dict[Tuple[str, int], Tuple[str, int, str]]]:
    by_coords: Dict[Tuple[str, str, int], str] = {}
    by_question: Dict[Tuple[str, int], Tuple[str, int, str]] = {}

    json_paths = sorted(
        glob.glob(os.path.join(json_dir, "*.json"))
        + glob.glob(os.path.join(json_dir, "*.json.gz"))
    )
    for path in json_paths:
        if path.endswith(".gz"):
            with gzip.open(path, "rt", encoding="utf-8") as f:
                data = json.load(f)
            base = os.path.basename(path)
            stem = base[:-8] if base.endswith(".json.gz") else os.path.splitext(base)[0]
        else:
            with open(path, "r", encoding="utf-8") as f:
                data = json.load(f)
            stem = os.path.splitext(os.path.basename(path))[0]
        book_id = data.get("bookId") or stem
        for sec in data.get("sections", []):
            sec_id = sec.get("id", "")
            for idx, item in enumerate(sec.get("content", [])):
                if item.get("type") == "qa":
                    q_num = item.get("questionNumber")
                    q_text = item.get("question") or ""
                    a_text = item.get("answer") or ""
                    exp_text = item.get("explanation") or ""
                    full = f"Q. {q_num} {q_text} A. {a_text}"
                    if exp_text:
                        full += f" {exp_text}"
                    if q_num is not None:
                        by_question[(book_id, int(q_num))] = (sec_id, idx, full)
                else:
                    full = item.get("text") or ""
                by_coords[(book_id, sec_id, idx)] = full

    return by_coords, by_question


def extract_metadata(
    thematic_index_path: str,
    catechism_json_dir: str,
    output_gz_path: str,
) -> Dict[str, int]:
    with open(thematic_index_path, "r", encoding="utf-8") as f:
        raw = json.load(f)

    by_coords, by_question = _build_library_lookup(catechism_json_dir)
    passages = raw.get("passages", [])

    compact_passages: List[Dict[str, Any]] = []
    matched_coords = 0
    matched_question = 0
    fallback_kept = 0

    for p in passages:
        book_id = p.get("bookId", "")
        sec_id = p.get("sectionId", "")
        item_idx = int(p.get("itemIndex", 0))
        q_num = p.get("questionNumber")
        full_text = p.get("fullText", "")

        entry: Dict[str, Any] = {
            "bookId": book_id,
            "bookTitle": p.get("bookTitle", ""),
            "author": p.get("author", ""),
            "sectionId": sec_id,
            "sectionTitle": p.get("sectionTitle", ""),
            "itemIndex": item_idx,
            "primaryTheme": p.get("primaryTheme", "theology.trinity"),
            "secondaryThemes": p.get("secondaryThemes", []),
            "keyExcerpt": p.get("keyExcerpt", ""),
            "oneSentenceSummary": p.get("oneSentenceSummary", ""),
        }
        if q_num is not None:
            entry["questionNumber"] = int(q_num)

        if (book_id, sec_id, item_idx) in by_coords:
            matched_coords += 1
        elif q_num is not None and (book_id, int(q_num)) in by_question:
            resolved_sec, resolved_idx, _ = by_question[(book_id, int(q_num))]
            entry["resolvedSectionId"] = resolved_sec
            entry["resolvedItemIndex"] = resolved_idx
            matched_question += 1
        else:
            entry["fallbackFullText"] = full_text
            fallback_kept += 1

        compact_passages.append(entry)

    payload = {
        "generatedAt": raw.get("generatedAt", ""),
        "totalPassages": len(compact_passages),
        "passages": compact_passages,
    }

    os.makedirs(os.path.dirname(output_gz_path), exist_ok=True)
    raw_bytes = json.dumps(payload, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    with open(output_gz_path, "wb") as raw_out:
        with gzip.GzipFile(filename="", mode="wb", fileobj=raw_out, mtime=0) as gz:
            gz.write(raw_bytes)

    return {
        "total": len(compact_passages),
        "matched_coords": matched_coords,
        "matched_question": matched_question,
        "fallback_kept": fallback_kept,
        "output_bytes": os.path.getsize(output_gz_path),
    }


def main() -> int:
    script_dir = os.path.dirname(os.path.abspath(__file__))
    app_dir = os.path.abspath(os.path.join(script_dir, "..", ".."))
    thematic_index = os.path.join(app_dir, "assets", "catechism", "thematic_index.json")
    json_dir = os.path.join(app_dir, "assets", "catechism", "json")
    out_gz = os.path.join(script_dir, "thematic_metadata.json.gz")

    if not os.path.exists(thematic_index):
        print(f"ERROR: {thematic_index} not found", file=sys.stderr)
        return 1

    stats = extract_metadata(thematic_index, json_dir, out_gz)
    print(
        f"Extracted {stats['total']} thematic passages -> {out_gz} "
        f"({stats['output_bytes'] / (1024 * 1024):.2f} MB) "
        f"[coords={stats['matched_coords']}, qnum={stats['matched_question']}, fallback={stats['fallback_kept']}]"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
