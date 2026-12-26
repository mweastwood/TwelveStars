"""Unit tests for the Twelve Stars unified marketing & Play Store asset pipeline."""

from __future__ import annotations

import copy
import json
import re
import subprocess
import sys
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

        expected_phone_files: set[str] = set()
        expected_wear_files: set[str] = set()
        expected_web_files: set[str] = set()

        for entry in manifest["screenshots"]:
            slug = entry["slug"]
            order = int(entry["play_store_order"])
            used_on_web = bool(entry.get("featured_web", False)) or entry["device"] == "wear"
            if entry["device"] == "phone":
                fname = f"{order:02d}_{slug}.png"
                expected_phone_files.add(fname)
                with Image.open(pipeline.PLAY_DIR / "phone" / fname) as promo:
                    self.assertEqual(promo.size, (1080, 1920))
                    self.assertEqual(promo.mode, "RGB")
            else:
                fname = f"{order:02d}_{slug}.png"
                expected_wear_files.add(fname)
                with Image.open(pipeline.PLAY_DIR / "wear" / fname) as wear:
                    self.assertEqual(wear.size, (450, 450))
                    self.assertEqual(wear.mode, "RGB")
            if used_on_web:
                expected_web_files.add(f"{slug}.webp")
                expected_web_files.add(f"{slug}.png")

        # Verify exact file sets (no stale/extra files) and Google Play <= 8 screenshot limit.
        actual_phone_files = {p.name for p in (pipeline.PLAY_DIR / "phone").iterdir()}
        actual_wear_files = {p.name for p in (pipeline.PLAY_DIR / "wear").iterdir()}
        actual_web_files = {
            p.name for p in (pipeline.SITE_ASSETS_DIR / "screenshots").iterdir()
        }
        self.assertEqual(actual_phone_files, expected_phone_files)
        self.assertEqual(actual_wear_files, expected_wear_files)
        self.assertEqual(actual_web_files, expected_web_files)
        self.assertLessEqual(len(actual_phone_files), 8)
        self.assertLessEqual(len(actual_wear_files), 8)
        self.assertNotIn("bible-study.png", actual_web_files)
        self.assertNotIn("bible-study.webp", actual_web_files)

    def test_checked_in_text_and_html_outputs_are_fresh(self) -> None:
        manifest = pipeline.load_manifest()
        ps = manifest["play_store"]
        self.assertEqual(
            (pipeline.PLAY_DIR / "en-US" / "title.txt").read_text(encoding="utf-8"),
            ps["title"].strip() + "\n",
        )
        self.assertEqual(
            (pipeline.PLAY_DIR / "en-US" / "short_description.txt").read_text(encoding="utf-8"),
            ps["short_description"].strip() + "\n",
        )
        self.assertEqual(
            (pipeline.PLAY_DIR / "en-US" / "full_description.txt").read_text(encoding="utf-8"),
            ps["full_description"].strip() + "\n",
        )

        # Measure actual web screenshot dimensions to assert exact index.html freshness.
        dims: dict[str, tuple[int, int]] = {}
        for p in (pipeline.SITE_ASSETS_DIR / "screenshots").glob("*.png"):
            with Image.open(p) as im:
                dims[p.stem] = im.size
        self.assertEqual(
            (pipeline.SITE_DIR / "index.html").read_text(encoding="utf-8"),
            pipeline.render_site_html(manifest, image_dims=dims),
        )
        self.assertEqual(
            (pipeline.SITE_DIR / "privacy.html").read_text(encoding="utf-8"),
            pipeline.render_privacy_html(manifest, pipeline.REPO_ROOT / "docs/index.html"),
        )
        # Ensure legacy directory index was removed so /privacy returns HTTP 200 directly.
        self.assertFalse((pipeline.SITE_DIR / "privacy").exists())

    def test_generated_site_html_structure_accessibility_and_privacy(self) -> None:
        index_html = (pipeline.SITE_DIR / "index.html").read_text(encoding="utf-8")
        # Single H1, canonical domain, all 4 CTAs, sequential 01..07 numbering, WAI-ARIA tabpanel
        self.assertEqual(len(re.findall(r"<h1\b", index_html)), 1)
        self.assertIn('rel="canonical" href="https://twelvestars.app/"', index_html)
        self.assertIn('href="/missal"', index_html)
        self.assertIn(
            "play.google.com/store/apps/details?id=com.mweastwood.twelve_stars",
            index_html,
        )
        self.assertIn("Coming Soon", index_html)
        self.assertIn("github.com/mweastwood/TwelveStars", index_html)
        self.assertIn("07 · WEAR OS COMPANION", index_html)
        self.assertNotIn("08 · WEAR OS COMPANION", index_html)
        self.assertIn('aria-controls="preview-stage"', index_html)
        self.assertIn('role="tabpanel"', index_html)
        self.assertNotIn("innerHTML", index_html)

        # Privacy Policy checks: H1 inside <main>, actionable contact link, no Analytics contradiction
        privacy_html = (pipeline.SITE_DIR / "privacy.html").read_text(encoding="utf-8")
        self.assertRegex(privacy_html, r"<main[^>]*>\s*<h1>Privacy Policy</h1>")
        self.assertIn("github.com/mweastwood/TwelveStars/issues", privacy_html)
        self.assertNotIn("Firebase Analytics", privacy_html)
        self.assertNotIn("Firebase Crashlytics", privacy_html)
        self.assertTrue((pipeline.SITE_DIR / "robots.txt").exists())
        self.assertTrue((pipeline.SITE_DIR / "sitemap.xml").exists())

    def test_render_site_html_escapes_quotes_html_and_script_breakouts(self) -> None:
        manifest = copy.deepcopy(pipeline.load_manifest())
        evil = 'Quote "test" <b>bold</b> & </script><script>alert(1)</script>'
        manifest["screenshots"][0]["alt"] = evil
        manifest["screenshots"][0]["subheadline"] = evil

        rendered = pipeline.render_site_html(manifest)
        self.assertNotIn("innerHTML", rendered)
        # Raw </script> breakout must never appear inside the inline script data
        script_blocks = re.findall(r"<script>(.*?)</script>", rendered, flags=re.S)
        self.assertEqual(len(script_blocks), 1)
        self.assertNotIn("</script>", script_blocks[0])
        self.assertIn("\\u003c/script\\u003e", script_blocks[0])
        self.assertIn("&quot;test&quot;", rendered)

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
            self.assertIn(
                "flutter_bootstrap.js", (build_dir / "app.html").read_text(encoding="utf-8")
            )
            self.assertIn(
                "twelvestars.app", (build_dir / "index.html").read_text(encoding="utf-8")
            )
            self.assertTrue((build_dir / "privacy.html").exists())
            self.assertTrue((build_dir / "marketing-assets" / "og-banner.png").exists())
            self.assertTrue((build_dir / "assets" / "AssetManifest.json").exists())

            # Idempotent on repeat invocation
            pipeline.assemble_web_hosting(build_dir)
            self.assertIn(
                "flutter_bootstrap.js", (build_dir / "app.html").read_text(encoding="utf-8")
            )

    def test_assemble_web_hosting_runs_stdlib_only_without_pillow(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            build_dir = Path(tmp) / "build_web"
            build_dir.mkdir()
            (build_dir / "index.html").write_text(
                '<script src="flutter_bootstrap.js"></script>', encoding="utf-8"
            )
            code = (
                "import sys; sys.modules['PIL'] = None; "
                "from marketing import build_marketing_assets as m; "
                f"raise SystemExit(m.main(['--assemble-web', {str(build_dir)!r}]))"
            )
            res = subprocess.run(
                [sys.executable, "-c", code],
                cwd=str(pipeline.REPO_ROOT),
                capture_output=True,
                text=True,
                check=False,
            )
            self.assertEqual(res.returncode, 0, msg=res.stderr)
            self.assertTrue((build_dir / "app.html").exists())
            self.assertTrue((build_dir / "privacy.html").exists())

    def test_assemble_web_hosting_blocks_flutter_runtime_collisions(self) -> None:
        for colliding in ("assets", "canvaskit", "icons", "version.json", "favicon.png"):
            with tempfile.TemporaryDirectory() as tmp:
                build_dir = Path(tmp) / "build_web"
                site_dir = Path(tmp) / "bad_site"
                build_dir.mkdir()
                site_dir.mkdir()
                (build_dir / "index.html").write_text("flutter_bootstrap.js", encoding="utf-8")
                (site_dir / "index.html").write_text("<html>marketing</html>", encoding="utf-8")
                target = site_dir / colliding
                if "." in colliding:
                    target.write_text("x", encoding="utf-8")
                else:
                    target.mkdir()

                with self.assertRaises(RuntimeError):
                    pipeline.assemble_web_hosting(build_dir, site_dir=site_dir)

    def test_firebase_json_hosting_rules(self) -> None:
        cfg = json.loads(
            (pipeline.REPO_ROOT / "app/firebase.json").read_text(encoding="utf-8")
        )
        hosting = cfg["hosting"]
        self.assertEqual(hosting["rewrites"], [{"source": "**", "destination": "/app.html"}])
        self.assertTrue(hosting["cleanUrls"])
        self.assertIs(hosting["trailingSlash"], False)

        # Unhashed /marketing-assets/** must not set immutable 1-year caching
        marketing_headers = [
            h for h in hosting["headers"] if h.get("source") == "/marketing-assets/**"
        ]
        self.assertEqual(len(marketing_headers), 1)
        cache_val = marketing_headers[0]["headers"][0]["value"]
        self.assertNotIn("immutable", cache_val)

        # Clean URLs & rewritten SPA routes must match a pure RE2 regex no-cache rule
        regex_rules = [h for h in hosting["headers"] if "regex" in h]
        self.assertEqual(len(regex_rules), 1)
        raw_regex = regex_rules[0]["regex"]
        # Firebase Hosting uses RE2, which rejects lookarounds and backreferences.
        for forbidden in ("(?=", "(?!", "(?<=", "(?<!"):
            self.assertNotIn(forbidden, raw_regex)
        self.assertIsNone(re.search(r"\\[1-9]", raw_regex))

        pattern = re.compile(raw_regex)
        for route in (
            "/",
            "/privacy",
            "/missal",
            "/prayers",
            "/prayers/rosary",
            "/bible/JHN/3",
            "/library",
            "/library/themes/sacraments.eucharist",
            "/search",
            "/saints",
            "/notes",
            "/discernment",
            "/settings",
        ):
            self.assertRegex(route, pattern)
        for static_asset in (
            "/marketing-assets/og-banner.png",
            "/assets/AssetManifest.json",
            "/canvaskit/canvaskit.wasm",
            "/icons/Icon-192.png",
            "/flutter_bootstrap.js",
            "/sqlite3.wasm",
            "/drift_worker.js",
            "/manifest.json",
            "/version.json",
            "/favicon.png",
        ):
            self.assertNotRegex(static_asset, pattern)

    def test_copy_is_evergreen_without_brittle_counts(self) -> None:
        index_html = (pipeline.SITE_DIR / "index.html").read_text(encoding="utf-8")
        short_desc = (
            pipeline.PLAY_DIR / "en-US" / "short_description.txt"
        ).read_text(encoding="utf-8")
        full_desc = (
            pipeline.PLAY_DIR / "en-US" / "full_description.txt"
        ).read_text(encoding="utf-8")
        for text in (index_html, short_desc, full_desc):
            for brittle in ("122", "257,000", "257k+", "223"):
                self.assertNotIn(brittle, text)
        self.assertNotIn("parallel", short_desc.lower())


if __name__ == "__main__":
    unittest.main()
