"""Unit tests for the Twelve Stars unified marketing & Play Store asset pipeline."""

from __future__ import annotations

import copy
import json
import re
import tempfile
import unittest
from pathlib import Path

from PIL import Image

from marketing import build_marketing_assets as pipeline


class MarketingPipelineTests(unittest.TestCase):
    def test_manifest_play_store_metadata_limits(self) -> None:
        manifest = pipeline.load_manifest()
        pipeline.validate_play_store_metadata(manifest)

        too_long_title = copy.deepcopy(manifest)
        too_long_title["play_store"]["title"] = "X" * (pipeline.PLAY_TITLE_MAX + 1)
        with self.assertRaises(ValueError):
            pipeline.validate_play_store_metadata(too_long_title)

        too_long_short = copy.deepcopy(manifest)
        too_long_short["play_store"]["short_description"] = "X" * (
            pipeline.PLAY_SHORT_DESC_MAX + 1
        )
        with self.assertRaises(ValueError):
            pipeline.validate_play_store_metadata(too_long_short)

        too_long_full = copy.deepcopy(manifest)
        too_long_full["play_store"]["full_description"] = "X" * (
            pipeline.PLAY_FULL_DESC_MAX + 1
        )
        with self.assertRaises(ValueError):
            pipeline.validate_play_store_metadata(too_long_full)

    def test_all_manifest_raw_screenshots_exist_verbatim(self) -> None:
        manifest = pipeline.load_manifest()
        self.assertGreaterEqual(len(manifest["screenshots"]), 8)
        for entry in manifest["screenshots"]:
            raw_path = pipeline.RAW_DIR / entry["raw_file"]
            self.assertTrue(raw_path.exists(), f"Missing raw screenshot: {raw_path}")

    def test_clean_phone_screenshot_trims_status_and_gesture_bars(self) -> None:
        raw_path = pipeline.RAW_DIR / "Screenshot_20261225-153555.png"
        with Image.open(raw_path) as raw_im:
            raw_w, raw_h = raw_im.size
        cleaned = pipeline.clean_phone_screenshot(raw_path)

        self.assertEqual(cleaned.mode, "RGB")
        self.assertEqual(cleaned.width, raw_w)
        self.assertLess(cleaned.height, raw_h)
        expected_h = (
            raw_h
            - int(round(raw_h * pipeline.DEFAULT_TOP_CROP_RATIO))
            - int(round(raw_h * pipeline.DEFAULT_BOTTOM_CROP_RATIO))
        )
        self.assertEqual(cleaned.height, expected_h)

        # Verify top border after trim is clean uniform AppBar background (no notification icons).
        top_bg = cleaned.getpixel((10, 4))
        for x in range(0, cleaned.width, 8):
            self.assertEqual(cleaned.getpixel((x, 4)), top_bg)

    def test_clean_wear_screenshot_removes_bottom_notification_dot(self) -> None:
        raw_path = pipeline.RAW_DIR / "watch_media_2026-12-25_15_34_59.png"
        cleaned = pipeline.clean_wear_screenshot(raw_path, clean_bottom_dot=True)
        self.assertEqual(cleaned.mode, "RGBA")
        self.assertEqual(cleaned.size, (426, 426))

        # Corners must be fully transparent outside circular dial.
        self.assertEqual(cleaned.getpixel((0, 0))[3], 0)
        self.assertEqual(cleaned.getpixel((425, 425))[3], 0)

        # Former white notification indicator around (213, 421) must now be dark/transparent.
        r, g, b, _ = cleaned.getpixel((213, 421))
        self.assertLess(max(r, g, b), 60)

    def test_checked_in_generated_assets_match_store_and_web_specs(self) -> None:
        manifest = pipeline.load_manifest()

        # Feature graphic & OG banner dimensions
        with Image.open(pipeline.PLAY_DIR / "feature_graphic.png") as fg:
            self.assertEqual(fg.size, (1024, 500))
            self.assertEqual(fg.mode, "RGB")

        with Image.open(pipeline.SITE_ASSETS_DIR / "og-banner.png") as og:
            self.assertEqual(og.size, (1200, 630))
            self.assertEqual(og.mode, "RGB")

        # Play Store phone & wear screenshots
        for entry in manifest["screenshots"]:
            slug = entry["slug"]
            order = int(entry["play_store_order"])
            if entry["device"] == "phone":
                with Image.open(
                    pipeline.PLAY_DIR / "phone" / f"{order:02d}_{slug}.png"
                ) as promo:
                    self.assertEqual(promo.size, (1080, 1920))
                    self.assertEqual(promo.mode, "RGB")
            else:
                with Image.open(
                    pipeline.PLAY_DIR / "wear" / f"{order:02d}_{slug}.png"
                ) as wear:
                    self.assertEqual(wear.size, (450, 450))
                    self.assertEqual(wear.mode, "RGB")
            self.assertTrue(
                (pipeline.SITE_ASSETS_DIR / "screenshots" / f"{slug}.webp").exists()
            )
            self.assertTrue(
                (pipeline.SITE_ASSETS_DIR / "screenshots" / f"{slug}.png").exists()
            )

        # Play Store en-US text exports
        for name in ("title.txt", "short_description.txt", "full_description.txt"):
            self.assertTrue((pipeline.PLAY_DIR / "en-US" / name).exists())

    def test_generated_site_html_structure_and_links(self) -> None:
        index_html = (pipeline.SITE_DIR / "index.html").read_text(encoding="utf-8")
        # Single H1, canonical domain, all 4 CTAs, sequential 01..07 numbering
        self.assertEqual(len(re.findall(r"<h1\b", index_html)), 1)
        self.assertIn('rel="canonical" href="https://twelvestars.app/"', index_html)
        self.assertIn('href="/missal"', index_html)
        self.assertIn("play.google.com/store/apps/details?id=com.mweastwood.twelve_stars", index_html)
        self.assertIn("Coming Soon", index_html)
        self.assertIn("github.com/mweastwood/TwelveStars", index_html)
        self.assertIn("07 · WEAR OS COMPANION", index_html)
        self.assertNotIn("08 · WEAR OS COMPANION", index_html)
        self.assertTrue((pipeline.SITE_DIR / "privacy" / "index.html").exists())
        self.assertTrue((pipeline.SITE_DIR / "robots.txt").exists())
        self.assertTrue((pipeline.SITE_DIR / "sitemap.xml").exists())

    def test_assemble_web_hosting_moves_flutter_index_and_is_idempotent(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            build_dir = Path(tmp) / "build_web"
            build_dir.mkdir()
            (build_dir / "index.html").write_text(
                '<!doctype html><script src="flutter_bootstrap.js" async></script>',
                encoding="utf-8",
            )
            (build_dir / "flutter_bootstrap.js").write_text("// flutter", encoding="utf-8")
            (build_dir / "assets").mkdir()
            (build_dir / "assets" / "AssetManifest.json").write_text("{}", encoding="utf-8")

            pipeline.assemble_web_hosting(build_dir)
            # Flutter SPA moved to app.html; marketing site now at index.html
            self.assertIn("flutter_bootstrap.js", (build_dir / "app.html").read_text(encoding="utf-8"))
            self.assertIn("twelvestars.app", (build_dir / "index.html").read_text(encoding="utf-8"))
            self.assertTrue((build_dir / "privacy" / "index.html").exists())
            self.assertTrue((build_dir / "marketing-assets" / "og-banner.png").exists())
            self.assertTrue((build_dir / "assets" / "AssetManifest.json").exists())

            # Idempotent on repeat invocation
            pipeline.assemble_web_hosting(build_dir)
            self.assertIn("flutter_bootstrap.js", (build_dir / "app.html").read_text(encoding="utf-8"))

    def test_assemble_web_hosting_blocks_flutter_asset_collision(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            build_dir = Path(tmp) / "build_web"
            site_dir = Path(tmp) / "bad_site"
            build_dir.mkdir()
            site_dir.mkdir()
            (build_dir / "index.html").write_text("flutter_bootstrap.js", encoding="utf-8")
            (site_dir / "index.html").write_text("<html>marketing</html>", encoding="utf-8")
            (site_dir / "assets").mkdir()

            with self.assertRaises(RuntimeError):
                pipeline.assemble_web_hosting(build_dir, site_dir=site_dir)

    def test_firebase_json_rewrites_to_app_html(self) -> None:
        cfg = json.loads((pipeline.REPO_ROOT / "app/firebase.json").read_text(encoding="utf-8"))
        rewrites = cfg["hosting"]["rewrites"]
        self.assertEqual(rewrites, [{"source": "**", "destination": "/app.html"}])
        self.assertTrue(cfg["hosting"]["cleanUrls"])


if __name__ == "__main__":
    unittest.main()
