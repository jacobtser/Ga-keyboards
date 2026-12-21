"""Draw the iOS app icon for Gã Keyboard (1024 x 1024, no transparency).

Usage: python tools/make_ios_icon.py [output.png]
Needs Pillow. Uses the bundled Noto Sans variable font in bold.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "ios" / "GaKeyboard" / "Assets.xcassets" / "AppIcon.appiconset" / "AppIcon-1024.png"
FONT = ROOT / "NotoSans-VF.ttf"

S = 1024
INK = (11, 31, 42)
TEAL = (16, 96, 108)
CREAM = (250, 241, 225)
GOLD = (238, 174, 41)
GREEN = (22, 122, 74)
RED = (196, 42, 36)
BLACK = (18, 18, 18)


def background():
    image = Image.new("RGB", (S, S), INK)
    px = image.load()
    for y in range(S):
        for x in range(S):
            t = min(1.0, max(0.0, (x * 0.45 + y * 0.9) / (S * 1.35)))
            px[x, y] = tuple(round(TEAL[i] * (1 - t) + INK[i] * t) for i in range(3))
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse([-260, -300, 620, 520], fill=(238, 174, 41, 46))
    glow = glow.filter(ImageFilter.GaussianBlur(120))
    image = image.convert("RGBA")
    image.alpha_composite(glow)
    return image


def font(size, weight="Bold"):
    f = ImageFont.truetype(str(FONT), size)
    try:
        f.set_variation_by_name(weight)
    except Exception:
        pass
    return f


def main(out: Path):
    image = background()
    cap = [212, 238, 812, 742]
    radius = 92

    shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle([cap[0], cap[1] + 34, cap[2], cap[3] + 34], radius, fill=(0, 0, 0, 120))
    image.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(34)))

    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    draw.rounded_rectangle(cap, radius, fill=CREAM)

    # Kente stripe along the bottom of the key cap.
    stripe = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sdraw = ImageDraw.Draw(stripe)
    colors = [GOLD, GREEN, GOLD, RED, BLACK]
    seg = 40
    x = cap[0]
    i = 0
    while x < cap[2]:
        sdraw.rectangle([x, cap[3] - 70, x + seg, cap[3]], fill=colors[i % len(colors)])
        x += seg
        i += 1
    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).rounded_rectangle(cap, radius, fill=255)
    layer.paste(stripe, (0, 0), Image.composite(stripe, Image.new("RGBA", (S, S)), mask).split()[3])
    image.alpha_composite(layer)

    draw = ImageDraw.Draw(image)
    text = "G\u00e3"
    f = font(300)
    box = draw.textbbox((0, 0), text, font=f)
    w, h = box[2] - box[0], box[3] - box[1]
    cx = (cap[0] + cap[2]) / 2
    cy = cap[1] + (cap[3] - 70 - cap[1]) / 2
    draw.text((cx - w / 2 - box[0], cy - h / 2 - box[1]), text, font=f, fill=INK)

    image.convert("RGB").save(out, "PNG")
    print(f"wrote {out}")


if __name__ == "__main__":
    main(Path(sys.argv[1]) if len(sys.argv) > 1 else OUT)
