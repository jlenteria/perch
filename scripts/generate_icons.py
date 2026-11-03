#!/usr/bin/env python3
"""Render Perch's app icon and splash artwork.

The mark is the name made literal: a small bird perched on top of a TV. It
follows the app's "Obsidian Signal" look: a dark slate tile, the TV as a cool
white outline with a blue glow and a blue-tinted screen, and the bird as the
one warm accent.

One glyph is drawn once, in a 1024 px design space, and every asset is built
from it:

* iOS        full-bleed square, no alpha (iOS applies its own mask).
* macOS      rounded tile inset on the Big Sur grid, with a soft shadow.
* Android    adaptive icon (gradient background + glyph foreground + themed
             monochrome) plus legacy rounded-square PNGs for older launchers.
* Splash     the glyph alone on the solid brand colour. The glyph fits the
             circle Android 12+ masks splash icons to, so the system splash and
             the legacy/iOS launch screens show exactly the same picture.

Everything is drawn at 4x and downsampled with Lanczos so the exported PNGs
stay clean at 16 px and at 1024 px alike.

Usage:
    python3 scripts/generate_icons.py
    python3 scripts/generate_icons.py --preview /tmp/perch-preview

Requires Pillow (`python3 -m pip install pillow`).
"""

from __future__ import annotations

import json
import math
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent

# Brand palette, mirroring PerchColors in lib/core/theme/perch_theme.dart.
SLATE_TOP = (30, 37, 54)
SLATE_BOTTOM = (11, 14, 20)
SIGNAL_BLUE = (75, 112, 226)
AMBER = (255, 184, 64)
AMBER_DARK = (236, 128, 32)
INK = (14, 17, 23)
WHITE = (255, 255, 255)
TV_WHITE = (236, 241, 255)

# The launch screens' backdrop, mirrored in android .../values/colors.xml and in
# LaunchScreen.storyboard. It is the app's canvas colour, so launching fades
# straight into the first screen.
SPLASH_BACKGROUND = (14, 17, 23)

CANVAS = 1024
SUPERSAMPLE = 4
SCALE = CANVAS * SUPERSAMPLE

# Geometry in the 1024 px design space. Everything stays inside a circle of
# radius ~300 around the centre: the safe zone of an Android adaptive icon
# (66/108) and of the Android 12 splash icon (192/288).
TV_OUTER = (262, 414, 762, 714)
TV_RADIUS = 72
TV_STROKE = 48
STAND_NECK = (484, 708, 540, 746)
STAND_BASE = (392, 740, 632, 774, 17)

# The bird, facing left, in coordinates relative to where it perches on the
# TV's top edge. Its belly dips below the edge and is hidden by the TV.
# BIRD_SCALE shrinks it about that point so the TV leads and the bird accents.
PERCH = (604, 414)
BIRD_SCALE = 0.86
BIRD_BODY = (-86, -112, 86, 14)
BIRD_HEAD = (-56, -114, 52)
BIRD_CHEST = (-104, -116, -6, 14)
# Wing and tail are teardrops: (centre x, centre y, radius, tip x, tip y).
BIRD_TAIL = (132, -118, 26, 34, -38)
BIRD_WING = (0, -62, 32, 80, -30)
BIRD_BEAK = ((-90, -134), (-148, -108), (-88, -86))
BIRD_EYE = (-68, -124, 10)

# The screen's blue tint, so it reads as lit glass rather than a hole.
SCREEN_GLASS = 90

# Gap between the bird and the TV in the single-colour themed icon.
MONO_GAP = 16

# The square icons (iOS, macOS, legacy Android) have no mask safe zone to
# respect, so the mark is drawn larger there.
TILE_GLYPH_SCALE = 1.14

# macOS: Apple's grid puts an 824 px tile in the 1024 px canvas.
MAC_TILE = 824
MAC_RADIUS = 185

# Legacy Android and the in-app logo: a rounded square with a little margin.
LEGACY_INSET = 0.92
LEGACY_RADIUS = 0.22

# Android 12+ sizes splash icons at 288 dp; the legacy and iOS launch screens
# draw the same file at the same size, so the three match.
SPLASH_DP = 288

ANDROID_DENSITIES = {
    "mdpi": 1,
    "hdpi": 1.5,
    "xhdpi": 2,
    "xxhdpi": 3,
    "xxxhdpi": 4,
}


def _s(v: float) -> int:
    return round(v * SUPERSAMPLE)


def _box(rect: tuple[float, ...]) -> tuple[int, int, int, int]:
    return tuple(_s(v) for v in rect[:4])


def _circle(cx: float, cy: float, radius: float) -> tuple[int, int, int, int]:
    return _box((cx - radius, cy - radius, cx + radius, cy + radius))


def _points(points: tuple[tuple[float, float], ...]) -> list[tuple[int, int]]:
    return [(_s(x), _s(y)) for x, y in points]


def gradient(size: int) -> Image.Image:
    """Top-to-bottom slate gradient with a slight diagonal lean."""
    small = Image.new("RGB", (256, 256))
    pixels = small.load()
    for y in range(256):
        for x in range(256):
            t = min(1.0, max(0.0, (y * 0.85 + x * 0.15) / 255))
            pixels[x, y] = tuple(
                round(a + (b - a) * t) for a, b in zip(SLATE_TOP, SLATE_BOTTOM)
            )
    return small.resize((size, size), Image.Resampling.BICUBIC)


def backdrop() -> Image.Image:
    """The full-bleed slate with a faint top light and a blue pool of light
    behind the TV, at supersampled size."""
    image = gradient(SCALE).convert("RGBA")
    light = Image.new("RGBA", (SCALE, SCALE), (0, 0, 0, 0))
    ImageDraw.Draw(light).ellipse(
        _box((-260, -560, 1284, 360)), fill=(255, 255, 255, 16)
    )
    image = Image.alpha_composite(
        image, light.filter(ImageFilter.GaussianBlur(_s(90)))
    )
    pool = Image.new("RGBA", (SCALE, SCALE), (0, 0, 0, 0))
    ImageDraw.Draw(pool).ellipse(
        _box((212, 330, 812, 830)), fill=(*SIGNAL_BLUE, 120)
    )
    return Image.alpha_composite(
        image, pool.filter(ImageFilter.GaussianBlur(_s(110)))
    )


def _at(x: float, y: float) -> tuple[float, float]:
    return (PERCH[0] + x * BIRD_SCALE, PERCH[1] + y * BIRD_SCALE)


def _rel_box(rect: tuple[float, ...]) -> tuple[int, int, int, int]:
    return _box((*_at(*rect[:2]), *_at(*rect[2:4])))


def _rel_points(points: tuple[tuple[float, float], ...]) -> list[tuple[int, int]]:
    return _points(tuple(_at(*p) for p in points))


def teardrop(
    cx: float, cy: float, radius: float, tx: float, ty: float, steps: int = 96
) -> tuple[tuple[float, float], ...]:
    """A circle drawn out to a point, its sides tangent to the circle."""
    distance = math.hypot(tx - cx, ty - cy)
    heading = math.atan2(ty - cy, tx - cx)
    spread = math.acos(radius / distance)
    start, end = heading + spread, heading - spread + 2 * math.pi
    arc = tuple(
        (
            cx + radius * math.cos(start + (end - start) * i / steps),
            cy + radius * math.sin(start + (end - start) * i / steps),
        )
        for i in range(steps + 1)
    )
    return (*arc, (tx, ty))


def bird() -> Image.Image:
    image = Image.new("RGBA", (SCALE, SCALE), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    draw.polygon(_rel_points(teardrop(*BIRD_TAIL)), fill=(*AMBER_DARK, 255))
    draw.ellipse(_rel_box(BIRD_BODY), fill=(*AMBER, 255))
    draw.ellipse(_rel_box(BIRD_CHEST), fill=(*AMBER, 255))
    draw.ellipse(
        _circle(*_at(*BIRD_HEAD[:2]), BIRD_HEAD[2] * BIRD_SCALE),
        fill=(*AMBER, 255),
    )
    draw.polygon(_rel_points(teardrop(*BIRD_WING)), fill=(*AMBER_DARK, 255))
    draw.polygon(_rel_points(BIRD_BEAK), fill=(*AMBER_DARK, 255))
    draw.ellipse(
        _circle(*_at(*BIRD_EYE[:2]), BIRD_EYE[2] * BIRD_SCALE), fill=(*INK, 255)
    )
    return image


def _tv_inner() -> tuple[float, float, float, float]:
    return (
        TV_OUTER[0] + TV_STROKE,
        TV_OUTER[1] + TV_STROKE,
        TV_OUTER[2] - TV_STROKE,
        TV_OUTER[3] - TV_STROKE,
    )


def tv(glass: int = 0, colour: tuple[int, int, int] = WHITE) -> Image.Image:
    """A rounded TV outline with its screen punched out, optionally tinted."""
    image = Image.new("RGBA", (SCALE, SCALE), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    draw.rounded_rectangle(_box(TV_OUTER), radius=_s(TV_RADIUS), fill=(*colour, 255))
    draw.rounded_rectangle(
        _box(_tv_inner()),
        radius=_s(TV_RADIUS - TV_STROKE * 0.6),
        fill=(*SIGNAL_BLUE, glass),
    )
    draw.rectangle(_box(STAND_NECK), fill=(*colour, 255))
    draw.rounded_rectangle(
        _box(STAND_BASE), radius=_s(STAND_BASE[4]), fill=(*colour, 255)
    )
    return image


def glow(layer: Image.Image, colour: tuple[int, int, int], blur: int, alpha: int) -> Image.Image:
    """A soft halo in [colour] following the layer's shape."""
    halo = Image.new("RGBA", layer.size, (*colour, 0))
    halo.putalpha(layer.getchannel("A").point(lambda a: a * alpha // 255))
    return halo.filter(ImageFilter.GaussianBlur(_s(blur)))


def glyph() -> Image.Image:
    """The full-colour mark: the bird sits behind the TV's top edge, and the
    TV gives off the same blue glow as the remote's OK key."""
    screen = tv(glass=SCREEN_GLASS, colour=TV_WHITE)
    mark = Image.alpha_composite(bird(), screen)
    return Image.alpha_composite(glow(tv(), SIGNAL_BLUE, blur=26, alpha=150), mark)


def silhouette() -> Image.Image:
    """The single-colour mark for Android themed icons.

    Tinting by alpha alone would fuse the bird into the TV, so a thin gap is
    cut around the TV's edge and the eye is punched through.
    """
    gap = Image.new("L", (SCALE, SCALE), 0)
    ImageDraw.Draw(gap).rounded_rectangle(
        _box(
            (
                TV_OUTER[0] - MONO_GAP,
                TV_OUTER[1] - MONO_GAP,
                TV_OUTER[2] + MONO_GAP,
                TV_OUTER[3] + MONO_GAP,
            )
        ),
        radius=_s(TV_RADIUS + MONO_GAP),
        fill=255,
    )
    eye = Image.new("L", (SCALE, SCALE), 0)
    ImageDraw.Draw(eye).ellipse(
        _circle(*_at(*BIRD_EYE[:2]), BIRD_EYE[2] + 2), fill=255
    )
    bird_alpha = bird().getchannel("A")
    bird_alpha = ImageChops.subtract(bird_alpha, gap)
    bird_alpha = ImageChops.subtract(bird_alpha, eye)
    alpha = ImageChops.lighter(tv().getchannel("A"), bird_alpha)
    mono = Image.new("RGBA", (SCALE, SCALE), (*WHITE, 0))
    mono.putalpha(alpha)
    return mono


def shadowed(layer: Image.Image, offset: int = 14, blur: int = 18, alpha: int = 70) -> Image.Image:
    """The layer over a soft drop shadow of itself, so it lifts off the tile."""
    shadow = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    shadow.putalpha(layer.getchannel("A").point(lambda a: a * alpha // 255))
    shadow = shadow.transform(
        shadow.size, Image.Transform.AFFINE, (1, 0, 0, 0, 1, -_s(offset))
    ).filter(ImageFilter.GaussianBlur(_s(blur)))
    return Image.alpha_composite(shadow, layer)


def rounded_mask(size: int, inset: int, radius: int) -> Image.Image:
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (inset, inset, size - 1 - inset, size - 1 - inset), radius=radius, fill=255
    )
    return mask


def scaled(layer: Image.Image, factor: float) -> Image.Image:
    """The layer scaled about the centre, on a canvas of the same size."""
    size = round(layer.width * factor)
    resized_layer = layer.resize((size, size), Image.Resampling.LANCZOS)
    if factor >= 1:
        offset = (size - layer.width) // 2
        return resized_layer.crop(
            (offset, offset, offset + layer.width, offset + layer.height)
        )
    canvas = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    offset = (layer.width - size) // 2
    canvas.alpha_composite(resized_layer, (offset, offset))
    return canvas


class Art:
    """Every master image, rendered once at supersampled size."""

    def __init__(self) -> None:
        self.mark = glyph()
        self.lifted = shadowed(self.mark, alpha=110)
        self.square = Image.alpha_composite(
            backdrop(), scaled(self.lifted, TILE_GLYPH_SCALE)
        )

    def ios(self) -> Image.Image:
        return self.square.convert("RGB")

    def tile(self, inset_factor: float, radius_factor: float) -> Image.Image:
        content = scaled(self.square, inset_factor)
        inset = round(SCALE * (1 - inset_factor) / 2)
        radius = round(SCALE * inset_factor * radius_factor)
        content.putalpha(rounded_mask(SCALE, inset, radius))
        return content

    def macos(self) -> Image.Image:
        factor = MAC_TILE / CANVAS
        tile = self.tile(factor, MAC_RADIUS / MAC_TILE)
        shadow = Image.new("RGBA", tile.size, (0, 0, 0, 0))
        shadow.putalpha(tile.getchannel("A").point(lambda a: a * 80 // 255))
        shadow = shadow.transform(
            shadow.size, Image.Transform.AFFINE, (1, 0, 0, 0, 1, -_s(10))
        ).filter(ImageFilter.GaussianBlur(_s(14)))
        return Image.alpha_composite(shadow, tile)

    def legacy(self) -> Image.Image:
        return self.tile(LEGACY_INSET, LEGACY_RADIUS)

    def adaptive_background(self) -> Image.Image:
        return backdrop().convert("RGB")

    def adaptive_foreground(self) -> Image.Image:
        # The 1024 design maps onto the 108 dp adaptive canvas as is: the glyph
        # already sits inside the 66 dp safe circle.
        return self.lifted

    def monochrome(self) -> Image.Image:
        return silhouette()

    def splash(self) -> Image.Image:
        return self.mark


def resized(image: Image.Image, size: int) -> Image.Image:
    return image.resize((size, size), Image.Resampling.LANCZOS)


def write(image: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path, optimize=True)
    print(f"  {path.relative_to(ROOT)}  {image.width}x{image.height}")


def render_icons(art: Art) -> None:
    print("iOS")
    ios = art.ios()
    ios_dir = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
    contents = json.loads((ios_dir / "Contents.json").read_text())
    for entry in contents["images"]:
        points = float(entry["size"].split("x")[0])
        pixels = round(points * int(entry["scale"].rstrip("x")))
        write(resized(ios, pixels), ios_dir / entry["filename"])

    print("macOS")
    macos = art.macos()
    macos_dir = ROOT / "macos/Runner/Assets.xcassets/AppIcon.appiconset"
    for size in (16, 32, 64, 128, 256, 512, 1024):
        write(resized(macos, size), macos_dir / f"app_icon_{size}.png")

    print("Android")
    res = ROOT / "android/app/src/main/res"
    legacy = art.legacy()
    background = art.adaptive_background()
    foreground = art.adaptive_foreground()
    monochrome = art.monochrome()
    for density, factor in ANDROID_DENSITIES.items():
        write(resized(legacy, round(48 * factor)), res / f"mipmap-{density}/ic_launcher.png")
        adaptive = round(108 * factor)
        write(resized(background, adaptive), res / f"mipmap-{density}/ic_launcher_background.png")
        write(resized(foreground, adaptive), res / f"mipmap-{density}/ic_launcher_foreground.png")
        write(resized(monochrome, adaptive), res / f"mipmap-{density}/ic_launcher_monochrome.png")

    print("Flutter")
    write(resized(legacy, 1024), ROOT / "assets/logo.png")


def render_splash(art: Art) -> None:
    splash = art.splash()

    print("Android splash")
    for density, factor in ANDROID_DENSITIES.items():
        write(
            resized(splash, round(SPLASH_DP * factor)),
            ROOT / f"android/app/src/main/res/drawable-{density}/splash_logo.png",
        )

    print("iOS splash")
    for scale, suffix in ((1, ""), (2, "@2x"), (3, "@3x")):
        write(
            resized(splash, SPLASH_DP * scale),
            ROOT / f"ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage{suffix}.png",
        )


def preview(art: Art, directory: Path) -> None:
    """Contact sheets for eyeballing the artwork before it is written."""
    directory.mkdir(parents=True, exist_ok=True)

    width, height, size = 1080, 2340, SPLASH_DP * 3
    phone = Image.new("RGBA", (width, height), (*SPLASH_BACKGROUND, 255))
    phone.alpha_composite(
        resized(art.splash(), size), ((width - size) // 2, (height - size) // 2)
    )
    phone.resize((width // 3, height // 3), Image.Resampling.LANCZOS).convert(
        "RGB"
    ).save(directory / "splash.png")

    sheet = Image.new("RGBA", (1400, 560), (238, 240, 245, 255))
    x = 40
    for image, size in (
        (art.ios(), 300),
        (art.legacy(), 180),
        (art.macos(), 120),
        (art.ios(), 60),
        (art.ios(), 29),
        (art.macos(), 16),
    ):
        thumb = resized(image.convert("RGBA"), size)
        sheet.alpha_composite(thumb, (x, 40))
        x += size + 40

    # Android adaptive icon under a circle mask, and the themed variant.
    adaptive = Image.alpha_composite(
        art.adaptive_background().convert("RGBA"), art.adaptive_foreground()
    )
    circle = Image.new("L", adaptive.size, 0)
    inset = round(SCALE * (1 - 72 / 108) / 2)
    ImageDraw.Draw(circle).ellipse(
        (inset, inset, SCALE - inset, SCALE - inset), fill=255
    )
    adaptive.putalpha(circle)
    sheet.alpha_composite(resized(adaptive, 300).crop((50, 50, 250, 250)), (40, 360 - 20))
    themed = Image.new("RGBA", (SCALE, SCALE), (210, 228, 255, 255))
    tint = Image.new("RGBA", (SCALE, SCALE), (30, 60, 140, 255))
    tint.putalpha(art.monochrome().getchannel("A"))
    themed = Image.alpha_composite(themed, tint)
    themed.putalpha(circle)
    sheet.alpha_composite(resized(themed, 300).crop((50, 50, 250, 250)), (280, 340))

    sheet.convert("RGB").save(directory / "icons.png")
    print(f"  preview -> {directory}")


def main() -> None:
    art = Art()
    if "--preview" in sys.argv:
        preview(art, Path(sys.argv[sys.argv.index("--preview") + 1]))
        if "--write" not in sys.argv:
            return
    render_icons(art)
    render_splash(art)


if __name__ == "__main__":
    main()
