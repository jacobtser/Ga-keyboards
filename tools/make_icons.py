"""Generate Android launcher icons and the iOS app icon for Ga Keyboard."""
from PIL import Image, ImageDraw, ImageFilter, ImageFont
import os
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ANDROID_RES = ROOT / "android" / "app" / "src" / "main" / "res"
IOS_ICON = ROOT / "ios" / "GaKeyboard" / "Assets.xcassets" / "AppIcon.appiconset"

# "Kente" palette: ivory key cap on kente green, with gold Ga letters.
KEY = (255, 253, 248, 255)
KEY_EDGE = (207, 198, 182, 255)
INK = (27, 26, 23, 255)
GOLD = (242, 177, 60, 255)
BG_TOP = (19, 138, 102, 255)
BG_BOTTOM = (10, 77, 57, 255)

SEGOE_SEMIBOLD = r"C:\Windows\Fonts\seguisb.ttf"
SEGOE_BOLD = r"C:\Windows\Fonts\segoeuib.ttf"
GA_FONT = ROOT / "NotoSans-Ga.ttf"


def font_path():
    for candidate in (SEGOE_SEMIBOLD, SEGOE_BOLD):
        if os.path.exists(candidate):
            return candidate
    return str(GA_FONT)


def vertical_gradient(size, top, bottom):
    image = Image.new("RGBA", (size, size), top)
    draw = ImageDraw.Draw(image)
    for y in range(size):
        t = y / max(1, size - 1)
        color = tuple(round(top[i] * (1 - t) + bottom[i] * t) for i in range(4))
        draw.line([(0, y), (size, y)], fill=color)
    return image


def draw_content(image, size, scale=1.0):
    """Draw the key cap, Ga text and accent row centered in the image."""
    draw = ImageDraw.Draw(image)
    s = size

    key_left = s * (0.5 - 0.26 * scale)
    key_right = s * (0.5 + 0.26 * scale)
    key_top = s * (0.5 - 0.16 * scale)
    key_bottom = s * (0.5 + 0.13 * scale)
    radius = s * 0.045 * scale

    # A soft shadow under the key.
    shadow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    shadow_draw = ImageDraw.Draw(shadow)
    shadow_draw.rounded_rectangle(
        [key_left, key_top + s * 0.018, key_right, key_bottom + s * 0.018],
        radius=radius,
        fill=(0, 0, 0, 90),
    )
    shadow = shadow.filter(ImageFilter.GaussianBlur(s * 0.012))
    image.alpha_composite(shadow)

    draw.rounded_rectangle(
        [key_left, key_top, key_right, key_bottom],
        radius=radius,
        fill=KEY,
        outline=KEY_EDGE,
        width=max(1, int(s * 0.003)),
    )

    title_font = ImageFont.truetype(font_path(), int(s * 0.18 * scale))
    title = "Ga"
    bbox = draw.textbbox((0, 0), title, font=title_font)
    tw = bbox[2] - bbox[0]
    th = bbox[3] - bbox[1]
    draw.text(
        ((s - tw) / 2 - bbox[0], key_top + ((key_bottom - key_top) - th) / 2 - bbox[1]),
        title,
        font=title_font,
        fill=INK,
    )

    accent_font = ImageFont.truetype(str(GA_FONT), int(s * 0.085 * scale))
    accent = "ɛ   ɔ   ŋ"
    bbox = draw.textbbox((0, 0), accent, font=accent_font)
    aw = bbox[2] - bbox[0]
    ah = bbox[3] - bbox[1]
    draw.text(
        ((s - aw) / 2 - bbox[0], s * 0.69 * scale - bbox[1] + (1 - scale) * s * 0.05),
        accent,
        font=accent_font,
        fill=GOLD,
    )


def legacy_icon(size, rounded=True):
    scale = 4
    s = size * scale
    image = Image.new("RGBA", (s, s), (0, 0, 0, 0))

    background = vertical_gradient(s, BG_TOP, BG_BOTTOM)
    mask = Image.new("L", (s, s), 0)
    mask_draw = ImageDraw.Draw(mask)
    if rounded:
        mask_draw.rounded_rectangle([0, 0, s - 1, s - 1], radius=s * 0.22, fill=255)
    else:
        mask_draw.ellipse([0, 0, s - 1, s - 1], fill=255)
    image.paste(background, (0, 0), mask)

    # Clip the content to the icon shape as well.
    content = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    draw_content(content, s)
    content.putalpha(Image.composite(content.getchannel("A"), Image.new("L", (s, s), 0), mask))
    image.alpha_composite(content)

    return image.resize((size, size), Image.LANCZOS)


def adaptive_foreground(size):
    scale = 4
    s = size * scale
    image = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    draw_content(image, s, scale=0.92)
    return image.resize((size, size), Image.LANCZOS)


def ios_icon(size):
    scale = 4
    s = size * scale
    image = vertical_gradient(s, BG_TOP, BG_BOTTOM)
    draw_content(image, s, scale=0.95)
    return image.convert("RGB").resize((size, size), Image.LANCZOS)


DENSITIES = {
    "mdpi": 48,
    "hdpi": 72,
    "xhdpi": 96,
    "xxhdpi": 144,
    "xxxhdpi": 192,
}

ADAPTIVE = {
    "mdpi": 108,
    "hdpi": 162,
    "xhdpi": 216,
    "xxhdpi": 324,
    "xxxhdpi": 432,
}


def main():
    for density, size in DENSITIES.items():
        folder = ANDROID_RES / f"mipmap-{density}"
        folder.mkdir(parents=True, exist_ok=True)
        legacy_icon(size, rounded=True).save(folder / "ic_launcher.png")
        legacy_icon(size, rounded=False).save(folder / "ic_launcher_round.png")

    for density, size in ADAPTIVE.items():
        folder = ANDROID_RES / f"mipmap-{density}"
        folder.mkdir(parents=True, exist_ok=True)
        adaptive_foreground(size).save(folder / "ic_launcher_foreground.png")

    IOS_ICON.mkdir(parents=True, exist_ok=True)
    ios_icon(1024).save(IOS_ICON / "AppIcon-1024.png")

    print("Icons generated.")


if __name__ == "__main__":
    main()
