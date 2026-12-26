#!/usr/bin/env python3
"""Unified marketing & store-listing asset pipeline for Twelve Stars.

Reads verbatim raw captures from `marketing/raw_screenshots/` and the single
source of truth in `marketing/manifest.json`, then produces:

1. Notification-trimmed, clean full-resolution captures (`marketing/dist/clean/`)
2. Google Play Store promo screenshots (`1080x1920` phone, `450x450` Wear OS),
   Feature Graphic (`1024x500`), and validated `en-US` text listings
   (`marketing/dist/play_store/`)
3. Static marketing website for `https://twelvestars.app/` (`marketing/site/`),
   including optimized WebP/PNG real screenshots, OpenGraph banner (`1200x630`),
   Illuminated Vellum landing page (`index.html`), Privacy Policy
   (`privacy/index.html`), `robots.txt`, and `sitemap.xml`
4. Optional `--assemble-web <build_web_dir>` mode (stdlib-only) to overlay
   `marketing/site/` onto a `flutter build web` output directory while moving
   Flutter's entrypoint to `app.html` for clean single-domain Firebase Hosting.
"""

from __future__ import annotations

import argparse
import html
import json
import math
import shutil
import sys
from pathlib import Path
from typing import Any

REPO_ROOT = Path(__file__).resolve().parent.parent
MARKETING_DIR = REPO_ROOT / "marketing"
MANIFEST_PATH = MARKETING_DIR / "manifest.json"
RAW_DIR = MARKETING_DIR / "raw_screenshots"
DIST_DIR = MARKETING_DIR / "dist"
CLEAN_DIR = DIST_DIR / "clean"
PLAY_DIR = DIST_DIR / "play_store"
SITE_DIR = MARKETING_DIR / "site"
SITE_ASSETS_DIR = SITE_DIR / "marketing-assets"

# Calibrated to the 1080x2410 native Android captures (scales proportionally).
DEFAULT_TOP_CROP_RATIO = 148 / 2410
DEFAULT_BOTTOM_CROP_RATIO = 74 / 2410

# Google Play official metadata character limits.
PLAY_TITLE_MAX = 30
PLAY_SHORT_DESC_MAX = 80
PLAY_FULL_DESC_MAX = 4000

# Illuminated Vellum palette (matches the real Christmas Gold app theme & Direction A).
VELLUM_BG = (250, 246, 238)
VELLUM_EDGE = (241, 233, 218)
INK_DARK = (24, 21, 17)
INK_MUTED = (84, 75, 63)
GOLD_ACCENT = (143, 107, 36)
GOLD_LINE = (212, 194, 158)
NAVY_ACCENT = (30, 58, 109)
BEZEL_DARK = (26, 29, 36)
BEZEL_RIM = (62, 67, 79)


def load_manifest(path: Path = MANIFEST_PATH) -> dict[str, Any]:
    with path.open("r", encoding="utf-8") as fh:
        return json.load(fh)


def validate_play_store_metadata(manifest: dict[str, Any]) -> None:
    ps = manifest["play_store"]
    title = ps["title"].strip()
    short_desc = ps["short_description"].strip()
    full_desc = ps["full_description"].strip()

    if not title or len(title) > PLAY_TITLE_MAX:
        raise ValueError(
            f"Play Store title length {len(title)} outside 1..{PLAY_TITLE_MAX}"
        )
    if not short_desc or len(short_desc) > PLAY_SHORT_DESC_MAX:
        raise ValueError(
            f"Play Store short_description length {len(short_desc)} outside 1..{PLAY_SHORT_DESC_MAX}"
        )
    if not full_desc or len(full_desc) > PLAY_FULL_DESC_MAX:
        raise ValueError(
            f"Play Store full_description length {len(full_desc)} outside 1..{PLAY_FULL_DESC_MAX}"
        )


def _find_font(candidates: list[str], size: int):
    from PIL import ImageFont

    for rel_or_abs in candidates:
        p = Path(rel_or_abs)
        if not p.is_absolute():
            p = REPO_ROOT / p
        if p.exists():
            return ImageFont.truetype(str(p), size=size)
    return ImageFont.load_default()


def _serif_bold(size: int):
    return _find_font(
        [
            "/usr/share/fonts/truetype/liberation/LiberationSerif-Bold.ttf",
            "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf",
            "app/android/watchface/src/main/res/font/classic_serif.ttf",
            "/System/Library/Fonts/Supplemental/Georgia Bold.ttf",
        ],
        size,
    )


def _serif_display(size: int):
    return _find_font(
        [
            "app/assets/fonts/cinzel_decorative/CinzelDecorative-Bold.ttf",
            "/usr/share/fonts/truetype/liberation/LiberationSerif-Bold.ttf",
            "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf",
        ],
        size,
    )


def _sans_regular(size: int):
    return _find_font(
        [
            "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf",
            "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
            "/System/Library/Fonts/Helvetica.ttc",
        ],
        size,
    )


def _sans_bold(size: int):
    return _find_font(
        [
            "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf",
            "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
            "/System/Library/Fonts/Helvetica.ttc",
        ],
        size,
    )


def clean_phone_screenshot(
    src_path: Path,
    top_crop_ratio: float = DEFAULT_TOP_CROP_RATIO,
    bottom_crop_ratio: float = DEFAULT_BOTTOM_CROP_RATIO,
):
    """Trim Android status bar (notifications/clock/battery) and gesture pill."""
    from PIL import Image

    with Image.open(src_path) as raw:
        im = raw.convert("RGB")
    w, h = im.size
    top = int(round(h * top_crop_ratio))
    bottom = h - int(round(h * bottom_crop_ratio))
    if bottom <= top:
        raise ValueError(f"Invalid crop bounds ({top}..{bottom}) for {src_path}")
    return im.crop((0, top, w, bottom))


def clean_wear_screenshot(src_path: Path, clean_bottom_dot: bool = False):
    """Clean optional Wear OS bottom notification indicator and apply crisp circle mask."""
    from PIL import Image, ImageDraw

    with Image.open(src_path) as raw:
        im = raw.convert("RGBA")
    w, h = im.size
    px = im.load()

    if clean_bottom_dot:
        # Remove the tiny white Wear OS unread-notification pill at the bottom rim
        # (centered horizontally, last ~2.2% of dial height) without touching the
        # gold 6-o'clock hour tick above it.
        x_lo = int(round(w * 0.44))
        x_hi = int(round(w * 0.56))
        y_lo = int(round(h * 0.976))
        for y in range(y_lo, h):
            for x in range(x_lo, x_hi):
                r, g, b, a = px[x, y]
                if a > 0 and r > 130 and g > 130 and b > 130 and abs(r - b) < 35:
                    px[x, y] = (0, 0, 0, a)

    # 4x supersampled anti-aliased circular mask for razor-sharp edges.
    scale = 4
    mask_hi = Image.new("L", (w * scale, h * scale), 0)
    draw = ImageDraw.Draw(mask_hi)
    pad = scale
    draw.ellipse((pad, pad, w * scale - pad - 1, h * scale - pad - 1), fill=255)
    mask = mask_hi.resize((w, h), Image.Resampling.LANCZOS)

    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out.paste(im, (0, 0), mask)
    return out


def _make_vellum_background(width: int, height: int):
    """Create a subtle warm Illuminated Vellum gradient background."""
    from PIL import Image

    # Build low-res radial gradient then upscale smoothly for speed & zero banding.
    gw, gh = 160, max(80, int(round(160 * height / width)))
    grad = Image.new("RGB", (gw, gh))
    px = grad.load()
    cx, cy = gw * 0.5, gh * 0.34
    max_d = math.hypot(gw * 0.72, gh * 0.78)
    for y in range(gh):
        for x in range(gw):
            t = min(1.0, math.hypot(x - cx, y - cy) / max_d)
            t = t * t
            r = int(round(VELLUM_BG[0] * (1 - t) + VELLUM_EDGE[0] * t))
            g = int(round(VELLUM_BG[1] * (1 - t) + VELLUM_EDGE[1] * t))
            b = int(round(VELLUM_BG[2] * (1 - t) + VELLUM_EDGE[2] * t))
            px[x, y] = (r, g, b)
    return grad.resize((width, height), Image.Resampling.BICUBIC)


def _round_corners(im, radius: int):
    from PIL import Image, ImageDraw

    w, h = im.size
    scale = 3
    mask_hi = Image.new("L", (w * scale, h * scale), 0)
    draw = ImageDraw.Draw(mask_hi)
    draw.rounded_rectangle(
        (0, 0, w * scale - 1, h * scale - 1),
        radius=radius * scale,
        fill=255,
    )
    mask = mask_hi.resize((w, h), Image.Resampling.LANCZOS)
    rgba = im.convert("RGBA")
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out.paste(rgba, (0, 0), mask)
    return out


def _wrap_text(draw, text: str, font, max_width: int) -> list[str]:
    words = text.split()
    lines: list[str] = []
    cur: list[str] = []
    for word in words:
        trial = " ".join(cur + [word])
        bbox = draw.textbbox((0, 0), trial, font=font)
        if bbox[2] - bbox[0] <= max_width or not cur:
            cur.append(word)
        else:
            lines.append(" ".join(cur))
            cur = [word]
    if cur:
        lines.append(" ".join(cur))
    return lines


def _render_framed_phone_layer(
    screen_im,
    target_screen_width: int,
    bezel_pad: int = 18,
    outer_radius: int = 56,
    inner_radius: int = 42,
):
    """Wrap a cleaned phone screenshot in a sleek minimal dark bezel with shadow."""
    from PIL import Image, ImageDraw, ImageFilter

    sw, sh = screen_im.size
    new_sw = target_screen_width
    new_sh = int(round(sh * (new_sw / sw)))
    resized = screen_im.resize((new_sw, new_sh), Image.Resampling.LANCZOS)
    rounded_screen = _round_corners(resized, inner_radius)

    frame_w = new_sw + bezel_pad * 2
    frame_h = new_sh + bezel_pad * 2

    shadow_pad = 60
    canvas = Image.new(
        "RGBA", (frame_w + shadow_pad * 2, frame_h + shadow_pad * 2), (0, 0, 0, 0)
    )

    # Soft elevated shadow
    shadow = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    sdraw = ImageDraw.Draw(shadow)
    sdraw.rounded_rectangle(
        (
            shadow_pad,
            shadow_pad + 18,
            shadow_pad + frame_w,
            shadow_pad + frame_h + 18,
        ),
        radius=outer_radius,
        fill=(24, 21, 17, 72),
    )
    shadow = shadow.filter(ImageFilter.GaussianBlur(26))
    canvas.alpha_composite(shadow)

    # Metallic bezel
    bezel = Image.new("RGBA", (frame_w, frame_h), (0, 0, 0, 0))
    bdraw = ImageDraw.Draw(bezel)
    bdraw.rounded_rectangle(
        (0, 0, frame_w - 1, frame_h - 1),
        radius=outer_radius,
        fill=(*BEZEL_DARK, 255),
        outline=(*BEZEL_RIM, 255),
        width=3,
    )
    bezel.alpha_composite(rounded_screen, (bezel_pad, bezel_pad))
    canvas.alpha_composite(bezel, (shadow_pad, shadow_pad))
    return canvas, shadow_pad


def render_play_phone_promo(screen_im, meta: dict[str, Any]):
    """Render a 1080x1920 Illuminated Vellum Play Store promo screenshot."""
    from PIL import Image, ImageDraw

    W, H = 1080, 1920
    canvas = _make_vellum_background(W, H).convert("RGBA")
    draw = ImageDraw.Draw(canvas)

    # Subtle antique-gold top accent rule
    draw.rectangle((460, 74, 620, 78), fill=(*GOLD_LINE, 255))

    # Kicker (strip leading "01 · " numeric prefix for crisp store framing)
    raw_kicker = meta["section_kicker"]
    kicker = raw_kicker.split("·", 1)[-1].strip() if "·" in raw_kicker else raw_kicker
    kicker_font = _sans_bold(24)
    kb = draw.textbbox((0, 0), kicker, font=kicker_font)
    draw.text(
        ((W - (kb[2] - kb[0])) / 2, 102),
        kicker,
        font=kicker_font,
        fill=(*GOLD_ACCENT, 255),
    )

    # Headline (Serif Bold, 1–2 lines)
    headline_font = _serif_bold(62)
    h_lines = _wrap_text(draw, meta["headline"], headline_font, max_width=W - 140)
    y = 152
    for line in h_lines:
        lb = draw.textbbox((0, 0), line, font=headline_font)
        draw.text(
            ((W - (lb[2] - lb[0])) / 2, y),
            line,
            font=headline_font,
            fill=(*INK_DARK, 255),
        )
        y += 74

    # Subheadline (Sans Regular)
    sub_font = _sans_regular(31)
    s_lines = _wrap_text(draw, meta["subheadline"], sub_font, max_width=W - 160)
    y += 14
    for line in s_lines:
        lb = draw.textbbox((0, 0), line, font=sub_font)
        draw.text(
            ((W - (lb[2] - lb[0])) / 2, y),
            line,
            font=sub_font,
            fill=(*INK_MUTED, 255),
        )
        y += 42

    # Framed real phone capture centered cleanly with full bottom bezel visible
    phone_top = max(y + 30, 405)
    avail_h = H - phone_top - 48
    # Maintain exact aspect ratio of cleaned screenshot inside bezel_pad=18
    bezel_pad = 18
    max_screen_h = avail_h - bezel_pad * 2
    target_w = min(700, int(round(max_screen_h * (screen_im.width / screen_im.height))))
    phone_layer, shadow_pad = _render_framed_phone_layer(
        screen_im,
        target_screen_width=target_w,
        bezel_pad=bezel_pad,
        outer_radius=56,
        inner_radius=40,
    )
    px = (W - phone_layer.width) // 2
    py = phone_top - shadow_pad
    canvas.alpha_composite(phone_layer, (px, py))

    return canvas.convert("RGB")


def render_play_wear_square(wear_rgba, size: int = 450):
    """Export a 450x450 opaque RGB PNG on pure OLED black for Google Play Wear OS."""
    from PIL import Image

    out = Image.new("RGB", (size, size), (0, 0, 0))
    dial_size = int(round(size * 0.96))
    resized = wear_rgba.resize((dial_size, dial_size), Image.Resampling.LANCZOS)
    offset = (size - dial_size) // 2
    out.paste(resized, (offset, offset), resized)
    return out


def render_wide_banner(
    width: int,
    height: int,
    missal_im,
    search_im,
    watch_rgba,
    icon_path: Path,
):
    """Render both the 1024x500 Play Store Feature Graphic and 1200x630 OG Banner."""
    from PIL import Image, ImageDraw, ImageFilter

    canvas = _make_vellum_background(width, height).convert("RGBA")
    draw = ImageDraw.Draw(canvas)
    s = width / 1024.0

    # Hairline editorial border inset
    inset = int(round(18 * s))
    draw.rounded_rectangle(
        (inset, inset, width - inset - 1, height - inset - 1),
        radius=int(round(14 * s)),
        outline=(*GOLD_LINE, 180),
        width=max(1, int(round(1.5 * s))),
    )

    # Left typography & authentic Sacred Heart icon
    left_x = int(round(58 * s))
    icon_size = int(round(70 * s))
    if icon_path.exists():
        icon = Image.open(icon_path).convert("RGBA").resize(
            (icon_size, icon_size), Image.Resampling.LANCZOS
        )
        icon_round = _round_corners(icon, int(round(16 * s)))
        canvas.alpha_composite(icon_round, (left_x, int(round(62 * s))))

    title_font = _serif_display(int(round(48 * s)))
    draw.text(
        (left_x + icon_size + int(round(18 * s)), int(round(72 * s))),
        "Twelve Stars",
        font=title_font,
        fill=(*INK_DARK, 255),
    )

    lead_font = _serif_bold(int(round(27 * s)))
    lead_lines = _wrap_text(
        draw,
        "Daily Roman Missal, Catholic Bible & 122-Volume Library.",
        lead_font,
        max_width=int(round(445 * s)),
    )
    ly = int(round(166 * s))
    for line in lead_lines:
        draw.text((left_x, ly), line, font=lead_font, fill=(*NAVY_ACCENT, 255))
        ly += int(round(36 * s))

    body_font = _sans_regular(int(round(19 * s)))
    body_lines = _wrap_text(
        draw,
        "7 parallel Bible translations · Unified offline search across 257,000+ passages · Bilingual prayers & Rosary · Wear OS.",
        body_font,
        max_width=int(round(445 * s)),
    )
    by = ly + int(round(16 * s))
    for line in body_lines:
        draw.text((left_x, by), line, font=body_font, fill=(*INK_MUTED, 255))
        by += int(round(27 * s))

    # Footer badge line
    foot_font = _sans_bold(int(round(15 * s)))
    draw.text(
        (left_x, height - int(round(68 * s))),
        "FREE  ·  OFFLINE  ·  OPEN SOURCE  ·  TWELVESTARS.APP",
        font=foot_font,
        fill=(*GOLD_ACCENT, 255),
    )

    # Right showcase: layered real Search phone + Missal phone + Christmas Watch Face
    phone_w = int(round(182 * s))
    back_phone, sp1 = _render_framed_phone_layer(
        search_im,
        target_screen_width=phone_w,
        bezel_pad=int(round(7 * s)),
        outer_radius=int(round(20 * s)),
        inner_radius=int(round(14 * s)),
    )
    front_phone, sp2 = _render_framed_phone_layer(
        missal_im,
        target_screen_width=int(round(192 * s)),
        bezel_pad=int(round(7 * s)),
        outer_radius=int(round(22 * s)),
        inner_radius=int(round(15 * s)),
    )

    canvas.alpha_composite(
        back_phone,
        (int(round(568 * s)) - sp1, int(round(58 * s)) - sp1),
    )
    canvas.alpha_composite(
        front_phone,
        (int(round(736 * s)) - sp2, int(round(36 * s)) - sp2),
    )

    # Watch face foreground medallion with realistic dark bezel + drop shadow
    watch_d = int(round(166 * s))
    w_pad = int(round(32 * s))
    w_canvas = Image.new("RGBA", (watch_d + w_pad * 2, watch_d + w_pad * 2), (0, 0, 0, 0))
    w_shadow = Image.new("RGBA", w_canvas.size, (0, 0, 0, 0))
    ws_draw = ImageDraw.Draw(w_shadow)
    ws_draw.ellipse(
        (w_pad, w_pad + int(round(8 * s)), w_pad + watch_d, w_pad + watch_d + int(round(8 * s))),
        fill=(15, 13, 10, 115),
    )
    w_shadow = w_shadow.filter(ImageFilter.GaussianBlur(int(round(14 * s))))
    w_canvas.alpha_composite(w_shadow)

    wb_draw = ImageDraw.Draw(w_canvas)
    wb_draw.ellipse(
        (w_pad - 3, w_pad - 3, w_pad + watch_d + 3, w_pad + watch_d + 3),
        fill=(22, 24, 30, 255),
        outline=(84, 76, 62, 255),
        width=max(2, int(round(2.5 * s))),
    )
    w_resized = watch_rgba.resize((watch_d, watch_d), Image.Resampling.LANCZOS)
    w_canvas.alpha_composite(w_resized, (w_pad, w_pad))
    canvas.alpha_composite(
        w_canvas,
        (int(round(624 * s)) - w_pad, height - watch_d - int(round(38 * s)) - w_pad),
    )

    return canvas.convert("RGB")


def _safe_json_for_script(obj: Any) -> str:
    """Serialize JSON safely for inline <script> blocks (prevents </script> breakouts)."""
    raw = json.dumps(obj, ensure_ascii=False)
    return (
        raw.replace("&", "\\u0026")
        .replace("<", "\\u003c")
        .replace(">", "\\u003e")
        .replace("\u2028", "\\u2028")
        .replace("\u2029", "\\u2029")
    )


def _extract_privacy_inner_html(docs_index: Path) -> str:
    """Extract inner HTML of docs/index.html's <main> so privacy.html keeps <h1> inside <main>."""
    if docs_index.exists():
        text = docs_index.read_text(encoding="utf-8")
        start_tag = text.find("<main")
        end_tag = text.find("</main>")
        if start_tag != -1 and end_tag != -1:
            inner_start = text.find(">", start_tag)
            if inner_start != -1 and inner_start < end_tag:
                return text[inner_start + 1 : end_tag].strip()
    return """<h2>Privacy Policy</h2>
        <p>Twelve Stars is an offline-first application. Your bookmarks, notes, reading history, and preferences stay locally on your device. No account is required and no advertisements or tracking SDKs are included.</p>"""


def render_site_html(
    manifest: dict[str, Any],
    image_dims: dict[str, tuple[int, int]] | None = None,
) -> str:
    brand = manifest["brand"]
    screenshots = manifest["screenshots"]
    featured = [s for s in screenshots if s.get("featured_web", False)]
    if not featured:
        raise ValueError("Manifest must mark at least one screenshot with featured_web=true")

    dims = image_dims or {}

    def _dims_for(slug: str, device: str) -> tuple[int, int]:
        if slug in dims:
            return dims[slug]
        return (426, 426) if device == "wear" else (720, 1459)

    wear_items = [
        {
            "slug": s["slug"],
            "alt": s["alt"],
            "width": _dims_for(s["slug"], "wear")[0],
            "height": _dims_for(s["slug"], "wear")[1],
        }
        for s in sorted(
            (s for s in screenshots if s["device"] == "wear"),
            key=lambda x: int(x["play_store_order"]),
        )
    ]

    tab_buttons_html = []
    panel_data = []
    for idx, s in enumerate(featured):
        active_cls = " active" if idx == 0 else ""
        slug = s["slug"]
        raw_kicker = s["section_kicker"]
        kicker_label = (
            raw_kicker.split("·", 1)[-1].strip() if "·" in raw_kicker else raw_kicker
        )
        numbered_kicker = f"{idx + 1:02d} · {kicker_label}"
        w, h = _dims_for(slug, s["device"])
        tab_buttons_html.append(
            f"""            <button class="tab-item{active_cls}" type="button" role="tab"
              aria-selected="{'true' if idx == 0 else 'false'}"
              aria-controls="preview-stage"
              tabindex="{'0' if idx == 0 else '-1'}"
              data-slug="{html.escape(slug)}"
              id="tab-{html.escape(slug)}">
              <div class="t-num">{html.escape(numbered_kicker)}</div>
              <h3>{html.escape(s['headline'])}</h3>
              <p>{html.escape(s['web_summary'])}</p>
            </button>"""
        )
        entry_payload: dict[str, Any] = {
            "slug": slug,
            "device": s["device"],
            "alt": s["alt"],
            "headline": s["headline"],
            "subheadline": s["subheadline"],
            "width": w,
            "height": h,
        }
        if s["device"] == "wear":
            entry_payload["wearItems"] = wear_items
        panel_data.append(entry_payload)

    first = featured[0]
    first_slug = html.escape(first["slug"])
    first_w, first_h = _dims_for(first["slug"], first["device"])
    if first["device"] == "wear":
        bezel_items = []
        for wi in wear_items:
            ws = html.escape(wi["slug"])
            bezel_items.append(
                f"""            <div class="wear-bezel">
              <picture>
                <source srcset="/marketing-assets/screenshots/{ws}.webp" type="image/webp">
                <img src="/marketing-assets/screenshots/{ws}.png" alt="{html.escape(wi['alt'])}" width="{wi['width']}" height="{wi['height']}">
              </picture>
            </div>"""
            )
        initial_preview_html = (
            '<div class="wear-pair">\n' + "\n".join(bezel_items) + "\n          </div>"
        )
    else:
        initial_preview_html = f"""<div class="device-bezel">
            <picture>
              <source srcset="/marketing-assets/screenshots/{first_slug}.webp" type="image/webp">
              <img src="/marketing-assets/screenshots/{first_slug}.png" alt="{html.escape(first['alt'])}" width="{first_w}" height="{first_h}">
            </picture>
          </div>"""

    panel_json = _safe_json_for_script(panel_data)

    return f"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>{html.escape(brand['name'])} — Daily Roman Missal, Catholic Bible &amp; Offline Library</title>
  <meta name="description" content="{html.escape(manifest['play_store']['short_description'])}">
  <link rel="canonical" href="{html.escape(brand['domain'])}/">

  <!-- Open Graph & Social Previews -->
  <meta property="og:type" content="website">
  <meta property="og:url" content="{html.escape(brand['domain'])}/">
  <meta property="og:title" content="{html.escape(brand['name'])} — Daily Roman Missal, Catholic Bible &amp; Library">
  <meta property="og:description" content="{html.escape(brand['hero_lead'])}">
  <meta property="og:image" content="{html.escape(brand['domain'])}/marketing-assets/og-banner.png">
  <meta property="og:image:width" content="1200">
  <meta property="og:image:height" content="630">
  <meta name="twitter:card" content="summary_large_image">
  <meta name="twitter:title" content="{html.escape(brand['name'])} — Catholic Missal, Bible &amp; Library">
  <meta name="twitter:description" content="{html.escape(manifest['play_store']['short_description'])}">
  <meta name="twitter:image" content="{html.escape(brand['domain'])}/marketing-assets/og-banner.png">

  <meta name="theme-color" content="#faf6ee">
  <link rel="icon" type="image/png" href="/marketing-assets/favicon.png">
  <link rel="apple-touch-icon" href="/marketing-assets/icon-192.png">

  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=Cormorant+Garamond:ital,wght@0,600;0,700;1,500&family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet">

  <style>
    *, *::before, *::after {{ box-sizing: border-box; margin: 0; padding: 0; }}
    :root {{
      --bg: #faf6ee;
      --surface: #fffdf8;
      --surface-warm: #f2eadb;
      --ink: #181511;
      --ink-secondary: #4e463b;
      --ink-muted: #6c6254;
      --navy: #1e3a6d;
      --navy-hover: #152b54;
      --gold: #8f6b24;
      --border: #e4dac7;
      --border-strong: #d3c5aa;
      --serif: 'Cormorant Garamond', 'Iowan Old Style', 'Palatino Linotype', Georgia, serif;
      --sans: 'Inter', -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
    }}

    html {{ scroll-behavior: smooth; }}
    body {{
      font-family: var(--sans);
      background: var(--bg);
      color: var(--ink);
      line-height: 1.6;
      -webkit-font-smoothing: antialiased;
    }}

    /* Navigation */
    .nav-wrap {{
      border-bottom: 1px solid var(--border);
      background: rgba(250, 246, 238, 0.92);
      backdrop-filter: blur(10px);
      position: sticky;
      top: 0;
      z-index: 40;
    }}
    .nav {{
      max-width: 1120px;
      margin: 0 auto;
      padding: 16px 24px;
      display: flex;
      align-items: center;
      justify-content: space-between;
      gap: 16px;
    }}
    .nav-brand {{
      display: inline-flex;
      align-items: center;
      gap: 11px;
      text-decoration: none;
      color: var(--ink);
      font-family: var(--serif);
      font-size: 24px;
      font-weight: 700;
      letter-spacing: -0.01em;
    }}
    .nav-brand img {{
      width: 34px;
      height: 34px;
      border-radius: 9px;
      border: 1px solid var(--border-strong);
    }}
    .nav-links {{
      display: flex;
      align-items: center;
      gap: 24px;
      font-size: 14px;
      color: var(--ink-secondary);
    }}
    .nav-links a {{
      color: inherit;
      text-decoration: none;
      font-weight: 500;
      transition: color 0.15s ease;
    }}
    .nav-links a:hover {{ color: var(--navy); }}
    .nav-cta {{
      padding: 9px 16px;
      border-radius: 8px;
      background: var(--navy);
      color: var(--bg) !important;
      font-weight: 600 !important;
    }}
    .nav-cta:hover {{ background: var(--navy-hover); }}

    /* Hero */
    .hero {{
      max-width: 860px;
      margin: 0 auto;
      padding: 68px 24px 44px;
      text-align: center;
    }}
    .eyebrow {{
      font-family: var(--serif);
      font-style: italic;
      font-size: 18px;
      color: var(--gold);
      margin-bottom: 14px;
      letter-spacing: 0.01em;
    }}
    .hero h1 {{
      font-family: var(--serif);
      font-size: clamp(40px, 5.4vw, 64px);
      font-weight: 700;
      line-height: 1.04;
      letter-spacing: -0.02em;
      color: var(--ink);
      margin-bottom: 20px;
    }}
    .hero-lead {{
      font-size: 17px;
      line-height: 1.65;
      color: var(--ink-secondary);
      max-width: 650px;
      margin: 0 auto 30px;
    }}
    .btn-row {{
      display: flex;
      flex-wrap: wrap;
      justify-content: center;
      gap: 10px;
    }}
    .cta {{
      display: inline-flex;
      align-items: center;
      gap: 8px;
      padding: 12px 19px;
      border-radius: 9px;
      font-size: 14px;
      font-weight: 600;
      text-decoration: none;
      border: 1px solid transparent;
      transition: transform 0.15s ease, box-shadow 0.15s ease, border-color 0.15s ease, background 0.15s ease;
    }}
    .cta:hover {{ transform: translateY(-1px); }}
    .cta svg {{ width: 16px; height: 16px; flex-shrink: 0; }}
    .cta-primary {{
      background: var(--navy);
      color: var(--bg);
      box-shadow: 0 8px 22px rgba(30, 58, 109, 0.2);
    }}
    .cta-primary:hover {{ background: var(--navy-hover); }}
    .cta-secondary {{
      background: var(--surface);
      color: var(--ink);
      border-color: var(--border-strong);
    }}
    .cta-secondary:hover {{ border-color: var(--gold); background: #fff; }}
    .cta-muted {{
      background: transparent;
      color: var(--ink-secondary);
      border-color: var(--border);
    }}
    .cta-muted:hover {{ border-color: var(--border-strong); color: var(--ink); }}
    .cta-soon {{
      background: var(--surface);
      color: var(--ink-muted);
      border-color: var(--border);
      cursor: default;
    }}
    .cta-soon:hover {{ transform: none; }}
    .sub-pill {{
      font-size: 11px;
      font-weight: 600;
      opacity: 0.72;
      margin-left: 2px;
    }}

    /* At-a-Glance Corpus Numbers */
    .metrics {{
      max-width: 980px;
      margin: 8px auto 40px;
      padding: 20px 24px;
      border-top: 1px solid var(--border);
      border-bottom: 1px solid var(--border);
      display: grid;
      grid-template-columns: repeat(5, 1fr);
      gap: 16px;
      text-align: center;
    }}
    .metric-val {{
      font-family: var(--serif);
      font-size: 32px;
      font-weight: 700;
      color: var(--navy);
      line-height: 1.05;
    }}
    .metric-lbl {{
      font-size: 12.5px;
      color: var(--ink-muted);
      margin-top: 4px;
    }}

    /* Interactive Real-Screenshot Showcase */
    .showcase-section {{
      max-width: 1120px;
      margin: 0 auto;
      padding: 12px 24px 72px;
    }}
    .showcase-frame {{
      background: var(--surface-warm);
      border: 1px solid var(--border);
      border-radius: 22px;
      padding: 28px;
      display: grid;
      grid-template-columns: 1.08fr 0.92fr;
      gap: 32px;
      align-items: center;
    }}
    .tab-list {{
      display: flex;
      flex-direction: column;
      gap: 6px;
    }}
    .tab-item {{
      width: 100%;
      text-align: left;
      padding: 14px 16px;
      border-radius: 12px;
      border: 1px solid transparent;
      background: transparent;
      cursor: pointer;
      font-family: inherit;
      transition: background 0.16s ease, border-color 0.16s ease, box-shadow 0.16s ease;
    }}
    .tab-item:hover {{ background: rgba(255, 253, 248, 0.7); }}
    .tab-item.active {{
      background: var(--surface);
      border-color: var(--border-strong);
      box-shadow: 0 8px 20px rgba(24, 21, 17, 0.06);
    }}
    .tab-item .t-num {{
      font-size: 11px;
      font-weight: 700;
      letter-spacing: 0.08em;
      color: var(--gold);
      margin-bottom: 3px;
    }}
    .tab-item h3 {{
      font-family: var(--serif);
      font-size: 22px;
      font-weight: 700;
      color: var(--ink);
      line-height: 1.18;
      margin-bottom: 4px;
    }}
    .tab-item p {{
      font-size: 13.5px;
      color: var(--ink-secondary);
      line-height: 1.5;
    }}

    /* Real Screenshot Stage */
    .preview-col {{
      display: flex;
      flex-direction: column;
      align-items: center;
      justify-content: center;
      min-height: 620px;
      position: sticky;
      top: 96px;
      align-self: start;
    }}
    .device-bezel {{
      width: 100%;
      max-width: 312px;
      padding: 10px;
      border-radius: 34px;
      background: #1a1d24;
      border: 1.5px solid #3c414d;
      box-shadow: 0 28px 54px rgba(24, 21, 17, 0.22), 0 4px 12px rgba(24, 21, 17, 0.1);
    }}
    .device-bezel img {{
      display: block;
      width: 100%;
      height: auto;
      border-radius: 24px;
    }}
    .wear-pair {{
      display: flex;
      flex-wrap: wrap;
      justify-content: center;
      gap: 24px;
      align-items: center;
    }}
    .wear-bezel {{
      width: 210px;
      height: 210px;
      padding: 6px;
      border-radius: 50%;
      background: #14171d;
      border: 2px solid #484239;
      box-shadow: 0 22px 44px rgba(24, 21, 17, 0.28);
    }}
    .wear-bezel img {{
      display: block;
      width: 100%;
      height: 100%;
      border-radius: 50%;
    }}
    .preview-caption {{
      margin-top: 16px;
      font-size: 13px;
      color: var(--ink-muted);
      text-align: center;
      max-width: 340px;
    }}

    /* Usage & Capabilities Grid */
    .usage-section {{
      max-width: 1120px;
      margin: 0 auto;
      padding: 56px 24px 64px;
      border-top: 1px solid var(--border);
    }}
    .section-head {{
      max-width: 680px;
      margin-bottom: 36px;
    }}
    .section-head .kicker {{
      font-size: 12px;
      font-weight: 700;
      letter-spacing: 0.1em;
      text-transform: uppercase;
      color: var(--gold);
      margin-bottom: 8px;
    }}
    .section-head h2 {{
      font-family: var(--serif);
      font-size: clamp(30px, 3.8vw, 42px);
      line-height: 1.1;
      color: var(--ink);
      margin-bottom: 10px;
    }}
    .section-head p {{
      font-size: 15.5px;
      color: var(--ink-secondary);
    }}
    .usage-grid {{
      display: grid;
      grid-template-columns: repeat(3, 1fr);
      gap: 22px;
    }}
    .usage-card {{
      background: var(--surface);
      border: 1px solid var(--border);
      border-radius: 16px;
      padding: 24px;
    }}
    .usage-card .roman {{
      font-family: var(--serif);
      font-size: 15px;
      font-weight: 700;
      color: var(--gold);
      letter-spacing: 0.08em;
      margin-bottom: 8px;
    }}
    .usage-card h3 {{
      font-family: var(--serif);
      font-size: 24px;
      font-weight: 700;
      color: var(--ink);
      margin-bottom: 8px;
      line-height: 1.15;
    }}
    .usage-card p {{
      font-size: 14.5px;
      color: var(--ink-secondary);
      line-height: 1.6;
    }}

    /* Deep-Link Try Strip */
    .try-strip {{
      max-width: 1120px;
      margin: 0 auto 64px;
      padding: 0 24px;
    }}
    .try-box {{
      background: var(--navy);
      color: var(--bg);
      border-radius: 20px;
      padding: 36px 34px;
      display: flex;
      flex-wrap: wrap;
      align-items: center;
      justify-content: space-between;
      gap: 24px;
    }}
    .try-box h2 {{
      font-family: var(--serif);
      font-size: 32px;
      line-height: 1.12;
      margin-bottom: 8px;
    }}
    .try-box p {{
      font-size: 15px;
      color: #d6e0f0;
      max-width: 560px;
    }}
    .try-links {{
      display: flex;
      flex-wrap: wrap;
      gap: 10px;
    }}
    .try-links a {{
      padding: 10px 16px;
      border-radius: 8px;
      text-decoration: none;
      font-size: 14px;
      font-weight: 600;
      transition: background 0.15s ease;
    }}
    .try-links a.solid {{
      background: var(--bg);
      color: var(--navy);
    }}
    .try-links a.solid:hover {{ background: #ffffff; }}
    .try-links a.ghost {{
      border: 1px solid rgba(250, 246, 238, 0.34);
      color: var(--bg);
    }}
    .try-links a.ghost:hover {{ background: rgba(250, 246, 238, 0.1); }}

    /* Footer */
    .footer {{
      border-top: 1px solid var(--border);
      max-width: 1120px;
      margin: 0 auto;
      padding: 28px 24px 40px;
      display: flex;
      flex-wrap: wrap;
      justify-content: space-between;
      align-items: center;
      gap: 14px;
      font-size: 13.5px;
      color: var(--ink-muted);
    }}
    .footer-links {{
      display: flex;
      flex-wrap: wrap;
      gap: 20px;
    }}
    .footer a {{
      color: var(--navy);
      text-decoration: none;
      font-weight: 500;
    }}
    .footer a:hover {{ text-decoration: underline; }}

    @media (max-width: 900px) {{
      .showcase-frame {{ grid-template-columns: 1fr; padding: 20px; }}
      .preview-col {{ order: -1; min-height: auto; position: static; padding-bottom: 8px; }}
      .usage-grid {{ grid-template-columns: 1fr; }}
      .metrics {{ grid-template-columns: repeat(2, 1fr); }}
      .metrics > div:last-child {{ grid-column: 1 / -1; }}
      .hide-sm {{ display: none; }}
    }}
  </style>
</head>
<body>
  <svg style="display:none" aria-hidden="true">
    <symbol id="ic-globe" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
      <circle cx="12" cy="12" r="10"/><path d="M2 12h20"/><path d="M12 2a15.3 15.3 0 0 1 4 10 15.3 15.3 0 0 1-4 10 15.3 15.3 0 0 1-4-10 15.3 15.3 0 0 1 4-10z"/>
    </symbol>
    <symbol id="ic-play" viewBox="0 0 24 24" fill="currentColor">
      <path d="M3.6 2.3c-.4.4-.6 1-.6 1.8v15.8c0 .8.2 1.4.6 1.8l.1.1 8.9-8.9v-.2L3.7 2.2l-.1.1zm11.9 11.9-3-3v-.2l3-3 .1.1 3.5 2c1 .6 1 1.5 0 2.1l-3.5 2-.1 0zM15.6 14.3 12.5 11.2 3.7 20c.4.4 1 .5 1.7.1l10.2-5.8zm0-4.6L5.4 3.9c-.7-.4-1.3-.3-1.7.1l8.8 8.8 3.1-3.1z"/>
    </symbol>
    <symbol id="ic-apple" viewBox="0 0 24 24" fill="currentColor">
      <path d="M18.7 19.5c-.8 1.2-1.7 2.4-3 2.4-1.3 0-1.7-.8-3.2-.8-1.5 0-2 .8-3.2.8-1.3 0-2.3-1.3-3.1-2.5-1.7-2.5-3-7-1.2-10 .9-1.5 2.4-2.4 4.1-2.4 1.3 0 2.5.9 3.3.9.8 0 2.2-1.1 3.8-.9.6 0 2.5.3 3.7 2-3.2 1.9-2.7 6.1.5 7.4-.5 1.2-1 2.2-1.7 3.1zM15.5 5.4c.7-.8 1.1-2 1-3.1-1 .1-2.2.7-2.9 1.5-.6.7-1.2 1.9-1 3 1.1.1 2.2-.6 2.9-1.4z"/>
    </symbol>
    <symbol id="ic-github" viewBox="0 0 24 24" fill="currentColor">
      <path d="M12 2C6.48 2 2 6.58 2 12.26c0 4.53 2.87 8.37 6.84 9.73.5.1.68-.22.68-.49 0-.24-.01-.88-.01-1.73-2.78.62-3.37-1.37-3.37-1.37-.45-1.18-1.11-1.5-1.11-1.5-.91-.64.07-.63.07-.63 1 .07 1.53 1.06 1.53 1.06.9 1.57 2.36 1.12 2.94.86.09-.67.35-1.12.64-1.38-2.22-.26-4.56-1.14-4.56-5.07 0-1.12.39-2.03 1.03-2.75-.1-.26-.45-1.3.1-2.71 0 0 .84-.28 2.75 1.05A9.38 9.38 0 0 1 12 6.84c.85 0 1.71.12 2.51.35 1.91-1.33 2.75-1.05 2.75-1.05.55 1.41.2 2.45.1 2.71.64.72 1.03 1.63 1.03 2.75 0 3.94-2.34 4.81-4.57 5.06.36.32.68.94.68 1.9 0 1.37-.01 2.48-.01 2.82 0 .27.18.6.69.49A10.26 10.26 0 0 0 22 12.26C22 6.58 17.52 2 12 2z"/>
    </symbol>
  </svg>

  <div class="nav-wrap">
    <nav class="nav" aria-label="Primary navigation">
      <a class="nav-brand" href="/">
        <img src="/marketing-assets/icon-192.png" alt="Twelve Stars icon" width="34" height="34">
        <span>{html.escape(brand['name'])}</span>
      </a>
      <div class="nav-links">
        <a class="hide-sm" href="#features">Features</a>
        <a class="hide-sm" href="#daily-use">Daily Use</a>
        <a class="hide-sm" href="{html.escape(brand['privacy_path'])}">Privacy</a>
        <a class="hide-sm" href="{html.escape(brand['github_url'])}" target="_blank" rel="noopener noreferrer">GitHub</a>
        <a class="nav-cta" href="{html.escape(brand['web_app_path'])}">Open Web App</a>
      </div>
    </nav>
  </div>

  <main>
    <header class="hero">
      <p class="eyebrow">{html.escape(brand['eyebrow'])}</p>
      <h1>{html.escape(brand['hero_headline'])}</h1>
      <p class="hero-lead">{html.escape(brand['hero_lead'])}</p>
      <div class="btn-row">
        <a id="cta-web-app" class="cta cta-primary" href="{html.escape(brand['web_app_path'])}">
          <svg aria-hidden="true"><use href="#ic-globe"/></svg> Launch Web App
        </a>
        <a id="cta-google-play" class="cta cta-secondary" href="{html.escape(brand['google_play_url'])}" target="_blank" rel="noopener noreferrer">
          <svg aria-hidden="true"><use href="#ic-play"/></svg> Google Play <span class="sub-pill">Android + Wear OS</span>
        </a>
        <span id="cta-ios" class="cta cta-soon" aria-disabled="true">
          <svg aria-hidden="true"><use href="#ic-apple"/></svg> iOS <span class="sub-pill">Coming Soon</span>
        </span>
        <a id="cta-github" class="cta cta-muted" href="{html.escape(brand['github_url'])}" target="_blank" rel="noopener noreferrer">
          <svg aria-hidden="true"><use href="#ic-github"/></svg> GitHub
        </a>
      </div>
    </header>

    <section class="metrics" aria-label="Bundled offline content">
      <div><div class="metric-val">7</div><div class="metric-lbl">Bible Translations</div></div>
      <div><div class="metric-val">122</div><div class="metric-lbl">Library Volumes</div></div>
      <div><div class="metric-val">257k+</div><div class="metric-lbl">Searchable Passages</div></div>
      <div><div class="metric-val">223</div><div class="metric-lbl">Saints &amp; Doctors</div></div>
      <div><div class="metric-val">$0</div><div class="metric-lbl">Free &amp; Offline</div></div>
    </section>

    <section id="features" class="showcase-section" aria-label="App feature showcase">
      <div class="showcase-frame">
        <div class="tab-list" role="tablist" aria-label="Twelve Stars features">
{chr(10).join(tab_buttons_html)}
        </div>
        <div class="preview-col" id="preview-stage" role="tabpanel" aria-labelledby="tab-{first_slug}" aria-live="polite">
          {initial_preview_html}
          <p class="preview-caption">{html.escape(first['subheadline'])}</p>
        </div>
      </div>
    </section>

    <section id="daily-use" class="usage-section">
      <div class="section-head">
        <div class="kicker">Built for Daily Prayer &amp; Study</div>
        <h2>Everything you need for Mass, Scripture, and the Fathers—without distractions.</h2>
        <p>Every text, translation, liturgical calculation, and full-text search index is bundled locally on your device.</p>
      </div>
      <div class="usage-grid">
        <article class="usage-card">
          <div class="roman">I. OFFLINE BY VOCATION</div>
          <h3>Zero accounts. Zero paywalls.</h3>
          <p>Read in a chapel, on a retreat, or on a flight without connectivity. No subscription tiers, no advertisements, and no third-party tracking SDKs.</p>
        </article>
        <article class="usage-card">
          <div class="roman">II. CONNECTED STUDY</div>
          <h3>Missal, Scripture &amp; Fathers linked together.</h3>
          <p>Jump from any Mass reading into its full Bible chapter, compare translations side by side, mark passages with four ribbons, and see which Church Fathers cite the text.</p>
        </article>
        <article class="usage-card">
          <div class="roman">III. OPEN SOURCE &amp; CROSS-PLATFORM</div>
          <h3>Phone, wrist, and browser in sync with the liturgy.</h3>
          <p>Use Twelve Stars instantly in your browser, natively on Android, and on Wear OS with a liturgical watch face, daily Gospel reader, and Rosary—with source code open on GitHub.</p>
        </article>
      </div>
    </section>

    <section class="try-strip" aria-label="Open directly in the web app">
      <div class="try-box">
        <div>
          <h2>Start reading right in your browser.</h2>
          <p>Jump straight into today's Mass readings, compare Bible translations, browse the Library, or search across 257,000+ passages—no install or sign-in required.</p>
        </div>
        <div class="try-links">
          <a class="solid" href="/missal">Today's Missal</a>
          <a class="ghost" href="/bible">Bible</a>
          <a class="ghost" href="/library">Library</a>
          <a class="ghost" href="/search">Search</a>
        </div>
      </div>
    </section>
  </main>

  <footer class="footer">
    <span>© 2026 {html.escape(brand['name'])} · Free &amp; Open-Source Catholic Missal, Bible &amp; Library</span>
    <div class="footer-links">
      <a href="{html.escape(brand['web_app_path'])}">Open Web App</a>
      <a href="{html.escape(brand['google_play_url'])}" target="_blank" rel="noopener noreferrer">Google Play</a>
      <a href="{html.escape(brand['privacy_path'])}">Privacy Policy</a>
      <a href="{html.escape(brand['github_url'])}" target="_blank" rel="noopener noreferrer">GitHub</a>
    </div>
  </footer>

  <script>
    (function() {{
      const screens = {panel_json};
      const bySlug = Object.fromEntries(screens.map(s => [s.slug, s]));
      const stage = document.getElementById('preview-stage');
      const tabs = Array.from(document.querySelectorAll('.tab-item[data-slug]'));

      function buildPicture(slug, alt, width, height) {{
        const pic = document.createElement('picture');
        const src = document.createElement('source');
        src.srcset = '/marketing-assets/screenshots/' + encodeURIComponent(slug) + '.webp';
        src.type = 'image/webp';
        const img = document.createElement('img');
        img.src = '/marketing-assets/screenshots/' + encodeURIComponent(slug) + '.png';
        img.alt = alt;
        img.width = width;
        img.height = height;
        pic.append(src, img);
        return pic;
      }}

      function renderPreview(item) {{
        const nodes = [];
        if (item.device === 'wear') {{
          const pair = document.createElement('div');
          pair.className = 'wear-pair';
          const items = Array.isArray(item.wearItems) && item.wearItems.length
            ? item.wearItems
            : [{{ slug: item.slug, alt: item.alt, width: item.width, height: item.height }}];
          for (const wi of items) {{
            const bezel = document.createElement('div');
            bezel.className = 'wear-bezel';
            bezel.append(buildPicture(wi.slug, wi.alt, wi.width, wi.height));
            pair.append(bezel);
          }}
          nodes.push(pair);
        }} else {{
          const bezel = document.createElement('div');
          bezel.className = 'device-bezel';
          bezel.append(buildPicture(item.slug, item.alt, item.width, item.height));
          nodes.push(bezel);
        }}
        const caption = document.createElement('p');
        caption.className = 'preview-caption';
        caption.textContent = item.subheadline;
        nodes.push(caption);
        stage.setAttribute('aria-labelledby', 'tab-' + item.slug);
        stage.replaceChildren(...nodes);
      }}

      function activateTab(btn, shouldFocus) {{
        tabs.forEach(t => {{
          const active = t === btn;
          t.classList.toggle('active', active);
          t.setAttribute('aria-selected', active ? 'true' : 'false');
          t.setAttribute('tabindex', active ? '0' : '-1');
        }});
        if (shouldFocus) btn.focus();
        const item = bySlug[btn.dataset.slug];
        if (item) renderPreview(item);
      }}

      tabs.forEach((btn, idx) => {{
        btn.addEventListener('click', () => activateTab(btn, false));
        btn.addEventListener('keydown', (e) => {{
          let next = -1;
          if (e.key === 'ArrowDown' || e.key === 'ArrowRight') next = (idx + 1) % tabs.length;
          else if (e.key === 'ArrowUp' || e.key === 'ArrowLeft') next = (idx - 1 + tabs.length) % tabs.length;
          else if (e.key === 'Home') next = 0;
          else if (e.key === 'End') next = tabs.length - 1;
          if (next !== -1) {{
            e.preventDefault();
            activateTab(tabs[next], true);
          }}
        }});
      }});
    }})();
  </script>
</body>
</html>
"""


def render_privacy_html(manifest: dict[str, Any], docs_index: Path) -> str:
    brand = manifest["brand"]
    inner_html = _extract_privacy_inner_html(docs_index)
    return f"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Privacy Policy — {html.escape(brand['name'])}</title>
  <meta name="description" content="Privacy Policy for Twelve Stars across Android, Wear OS, and twelvestars.app.">
  <link rel="canonical" href="{html.escape(brand['domain'])}/privacy">
  <meta name="theme-color" content="#faf6ee">
  <link rel="icon" type="image/png" href="/marketing-assets/favicon.png">
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=Cormorant+Garamond:wght@600;700&family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet">
  <style>
    *, *::before, *::after {{ box-sizing: border-box; margin: 0; padding: 0; }}
    :root {{
      --bg: #faf6ee;
      --surface: #fffdf8;
      --ink: #181511;
      --ink-secondary: #4e463b;
      --ink-muted: #6c6254;
      --navy: #1e3a6d;
      --gold: #8f6b24;
      --border: #e4dac7;
      --serif: 'Cormorant Garamond', Georgia, serif;
      --sans: 'Inter', -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
    }}
    body {{
      font-family: var(--sans);
      background: var(--bg);
      color: var(--ink);
      line-height: 1.7;
    }}
    .nav-wrap {{
      border-bottom: 1px solid var(--border);
      background: var(--bg);
    }}
    .nav {{
      max-width: 860px;
      margin: 0 auto;
      padding: 16px 24px;
      display: flex;
      align-items: center;
      justify-content: space-between;
    }}
    .nav-brand {{
      display: inline-flex;
      align-items: center;
      gap: 10px;
      text-decoration: none;
      color: var(--ink);
      font-family: var(--serif);
      font-size: 22px;
      font-weight: 700;
    }}
    .nav-brand img {{ width: 30px; height: 30px; border-radius: 8px; border: 1px solid var(--border); }}
    .nav a.back {{ color: var(--navy); text-decoration: none; font-size: 14px; font-weight: 600; }}
    .container {{
      max-width: 860px;
      margin: 0 auto;
      padding: 44px 24px 64px;
    }}
    h1 {{
      font-family: var(--serif);
      font-size: 42px;
      line-height: 1.1;
      margin-bottom: 8px;
    }}
    .lead {{ color: var(--ink-muted); margin-bottom: 32px; }}
    .card {{
      background: var(--surface);
      border: 1px solid var(--border);
      border-radius: 16px;
      padding: 28px;
      margin-bottom: 20px;
    }}
    h2 {{
      font-family: var(--serif);
      font-size: 26px;
      color: var(--navy);
      margin-bottom: 12px;
    }}
    h3 {{ font-size: 16px; margin: 16px 0 8px; }}
    p {{ color: var(--ink-secondary); margin-bottom: 12px; }}
    ul {{ margin: 0 0 12px 22px; color: var(--ink-secondary); }}
    li {{ margin-bottom: 6px; }}
    a {{ color: var(--navy); }}
    .badge, .last-updated {{
      display: inline-block;
      font-size: 12.5px;
      color: var(--gold);
      font-weight: 600;
      margin-bottom: 10px;
    }}
    footer {{
      border-top: 1px solid var(--border);
      padding-top: 24px;
      margin-top: 32px;
      font-size: 13.5px;
      color: var(--ink-muted);
      display: flex;
      justify-content: space-between;
      flex-wrap: wrap;
      gap: 12px;
    }}
  </style>
</head>
<body>
  <div class="nav-wrap">
    <nav class="nav">
      <a class="nav-brand" href="/">
        <img src="/marketing-assets/icon-192.png" alt="Twelve Stars icon" width="30" height="30">
        <span>{html.escape(brand['name'])}</span>
      </a>
      <a class="back" href="{html.escape(brand['web_app_path'])}">Open Web App →</a>
    </nav>
  </div>
  <main class="container">
    <h1>Privacy Policy</h1>
    <p class="lead">Twelve Stars — twelvestars.app</p>
    <div class="card">
      {inner_html}
    </div>
    <footer>
      <span>© 2026 {html.escape(brand['name'])}</span>
      <a href="/">Back to twelvestars.app</a>
    </footer>
  </main>
</body>
</html>
"""


def _reset_dir(path: Path) -> None:
    if path.exists():
        shutil.rmtree(path)
    path.mkdir(parents=True, exist_ok=True)


def build_all(manifest_path: Path = MANIFEST_PATH) -> None:
    manifest = load_manifest(manifest_path)
    validate_play_store_metadata(manifest)

    play_phone_dir = PLAY_DIR / "phone"
    play_wear_dir = PLAY_DIR / "wear"
    play_text_dir = PLAY_DIR / "en-US"
    web_shots_dir = SITE_ASSETS_DIR / "screenshots"

    # Prune generated asset directories so reordered/removed entries never leave stale files.
    for d in (CLEAN_DIR, play_phone_dir, play_wear_dir, play_text_dir, web_shots_dir):
        _reset_dir(d)
    # Remove any legacy /privacy/ directory now that privacy.html serves /privacy directly.
    legacy_privacy_dir = SITE_DIR / "privacy"
    if legacy_privacy_dir.is_dir():
        shutil.rmtree(legacy_privacy_dir)
    SITE_ASSETS_DIR.mkdir(parents=True, exist_ok=True)

    # 1. Write validated Play Store text listing files
    ps = manifest["play_store"]
    (play_text_dir / "title.txt").write_text(ps["title"].strip() + "\n", encoding="utf-8")
    (play_text_dir / "short_description.txt").write_text(
        ps["short_description"].strip() + "\n", encoding="utf-8"
    )
    (play_text_dir / "full_description.txt").write_text(
        ps["full_description"].strip() + "\n", encoding="utf-8"
    )

    # 2. Clean raw captures & generate web + Play Store screenshots
    cleaned_by_slug: dict[str, Any] = {}
    web_dims_by_slug: dict[str, tuple[int, int]] = {}
    for entry in manifest["screenshots"]:
        raw_path = RAW_DIR / entry["raw_file"]
        if not raw_path.exists():
            raise FileNotFoundError(f"Missing raw screenshot: {raw_path}")

        slug = entry["slug"]
        device = entry["device"]
        order = int(entry["play_store_order"])
        used_on_web = bool(entry.get("featured_web", False)) or device == "wear"

        if device == "phone":
            cleaned = clean_phone_screenshot(raw_path)
            cleaned.save(CLEAN_DIR / f"{slug}.png", format="PNG", optimize=True)
            cleaned_by_slug[slug] = cleaned

            if used_on_web:
                # Web-optimized retina capture (720px wide WebP + PNG fallback)
                web_w = 720
                web_h = int(round(cleaned.height * (web_w / cleaned.width)))
                from PIL import Image

                web_im = cleaned.resize((web_w, web_h), Image.Resampling.LANCZOS)
                web_im.save(
                    web_shots_dir / f"{slug}.webp", format="WEBP", quality=90, method=6
                )
                web_im.save(web_shots_dir / f"{slug}.png", format="PNG", optimize=True)
                web_dims_by_slug[slug] = (web_w, web_h)

            # Framed 1080x1920 Google Play promo screenshot
            promo = render_play_phone_promo(cleaned, entry)
            promo.save(
                play_phone_dir / f"{order:02d}_{slug}.png", format="PNG", optimize=True
            )
        elif device == "wear":
            cleaned = clean_wear_screenshot(
                raw_path,
                clean_bottom_dot=bool(entry.get("clean_bottom_notification_dot", False)),
            )
            cleaned.save(CLEAN_DIR / f"{slug}.png", format="PNG", optimize=True)
            cleaned_by_slug[slug] = cleaned

            if used_on_web:
                cleaned.save(
                    web_shots_dir / f"{slug}.webp", format="WEBP", quality=92, method=6
                )
                cleaned.save(web_shots_dir / f"{slug}.png", format="PNG", optimize=True)
                web_dims_by_slug[slug] = cleaned.size

            wear_sq = render_play_wear_square(cleaned, size=450)
            wear_sq.save(
                play_wear_dir / f"{order:02d}_{slug}.png", format="PNG", optimize=True
            )
        else:
            raise ValueError(f"Unknown device type {device!r} for {slug}")

    # 3. Feature Graphic (1024x500) & Social OpenGraph Banner (1200x630)
    icon_src = REPO_ROOT / "app/web/icons/Icon-192.png"
    favicon_src = REPO_ROOT / "app/web/favicon.png"
    if icon_src.exists():
        shutil.copy2(icon_src, SITE_ASSETS_DIR / "icon-192.png")
    if favicon_src.exists():
        shutil.copy2(favicon_src, SITE_ASSETS_DIR / "favicon.png")

    feature_graphic = render_wide_banner(
        1024,
        500,
        cleaned_by_slug["missal"],
        cleaned_by_slug["search"],
        cleaned_by_slug["wear-watchface"],
        icon_src,
    )
    feature_graphic.save(PLAY_DIR / "feature_graphic.png", format="PNG", optimize=True)

    og_banner = render_wide_banner(
        1200,
        630,
        cleaned_by_slug["missal"],
        cleaned_by_slug["search"],
        cleaned_by_slug["wear-watchface"],
        icon_src,
    )
    og_banner.save(SITE_ASSETS_DIR / "og-banner.png", format="PNG", optimize=True)

    # 4. Generate static website HTML (privacy.html for clean HTTP 200 at /privacy)
    (SITE_DIR / "index.html").write_text(
        render_site_html(manifest, image_dims=web_dims_by_slug), encoding="utf-8"
    )
    (SITE_DIR / "privacy.html").write_text(
        render_privacy_html(manifest, REPO_ROOT / "docs/index.html"), encoding="utf-8"
    )

    domain = manifest["brand"]["domain"].rstrip("/")
    (SITE_DIR / "robots.txt").write_text(
        f"User-agent: *\nAllow: /\n\nSitemap: {domain}/sitemap.xml\n",
        encoding="utf-8",
    )
    (SITE_DIR / "sitemap.xml").write_text(
        f"""<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
  <url><loc>{domain}/</loc><priority>1.0</priority></url>
  <url><loc>{domain}/missal</loc><priority>0.9</priority></url>
  <url><loc>{domain}/bible</loc><priority>0.9</priority></url>
  <url><loc>{domain}/library</loc><priority>0.9</priority></url>
  <url><loc>{domain}/prayers</loc><priority>0.8</priority></url>
  <url><loc>{domain}/search</loc><priority>0.8</priority></url>
  <url><loc>{domain}/privacy</loc><priority>0.4</priority></url>
</urlset>
""",
        encoding="utf-8",
    )
    print(f"Built marketing & Play Store assets in {DIST_DIR} and {SITE_DIR}")


def assemble_web_hosting(build_web_dir: Path, site_dir: Path = SITE_DIR) -> None:
    """Overlay static marketing site onto Flutter `build/web` for Firebase Hosting.

    Moves Flutter's SPA entrypoint from `index.html` to `app.html` so Firebase
    Hosting serves `/` from the static marketing `index.html` and rewrites all
    app routes (`/missal`, `/bible/**`, `/library/**`, `/search`, etc.) to
    `/app.html` with zero `--base-href` changes or Flutter asset collisions.
    """
    build_web_dir = build_web_dir.resolve()
    site_dir = site_dir.resolve()

    flutter_index = build_web_dir / "index.html"
    flutter_app_html = build_web_dir / "app.html"
    site_index = site_dir / "index.html"

    if not site_index.exists():
        raise FileNotFoundError(
            f"Marketing site not found at {site_index}. Run build_marketing_assets.py first."
        )
    if not flutter_index.exists() and not flutter_app_html.exists():
        raise FileNotFoundError(
            f"Flutter web build index.html not found in {build_web_dir}"
        )

    # Only move index.html -> app.html if index.html is still Flutter's SPA shell
    # (making repeated runs idempotent).
    if flutter_index.exists():
        content = flutter_index.read_text(encoding="utf-8")
        if "flutter_bootstrap.js" in content:
            shutil.move(str(flutter_index), str(flutter_app_html))

    if not flutter_app_html.exists():
        raise RuntimeError(
            f"Expected Flutter SPA shell at {flutter_app_html} after assembly"
        )

    # Guard against colliding with Flutter's reserved runtime paths.
    reserved = {
        "app.html",
        "assets",
        "canvaskit",
        "icons",
        "flutter.js",
        "flutter_bootstrap.js",
        "flutter_service_worker.js",
        "main.dart.js",
        "main.dart.wasm",
        "main.dart.mjs",
        "sqlite3.wasm",
        "drift_worker.js",
        "manifest.json",
        "version.json",
        "favicon.png",
    }
    for child in site_dir.iterdir():
        if child.name in reserved:
            raise RuntimeError(
                f"Marketing site path {child.name!r} collides with Flutter web runtime!"
            )
        dest = build_web_dir / child.name
        if child.is_dir():
            if dest.is_dir():
                shutil.rmtree(dest)
            elif dest.exists() or dest.is_symlink():
                dest.unlink()
            shutil.copytree(child, dest)
        else:
            if dest.is_dir():
                shutil.rmtree(dest)
            shutil.copy2(child, dest)

    print(
        f"Assembled Firebase Hosting bundle in {build_web_dir} "
        f"(marketing at /, Flutter SPA at /app.html)"
    )


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--assemble-web",
        type=Path,
        default=None,
        help="Overlay marketing/site/ onto a `flutter build web` directory (stdlib-only).",
    )
    args = parser.parse_args(argv)

    if args.assemble_web is not None:
        assemble_web_hosting(args.assemble_web)
        return 0

    build_all()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
