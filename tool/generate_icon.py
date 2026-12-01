from __future__ import annotations

import os
from PIL import Image, ImageDraw, ImageFilter, ImageFont

S = 2048
OUT = 1024
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "assets", "icon")
FONT_PATH = os.path.join(ROOT, "assets", "fonts", "Manrope-ExtraBold.ttf")


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(len(a)))


def vertical_gradient(size, top, bottom):
    image = Image.new("RGB", (size, size), top)
    draw = ImageDraw.Draw(image)
    for y in range(size):
        color = lerp(top, bottom, y / max(1, size - 1))
        draw.line([(0, y), (size, y)], fill=color)
    return image.convert("RGBA")


def soft_blob(base, center, radius, color):
    layer = Image.new("RGBA", base.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    cx, cy = center
    draw.ellipse(
        [cx - radius, cy - radius, cx + radius, cy + radius],
        fill=color,
    )
    layer = layer.filter(ImageFilter.GaussianBlur(radius * 0.42))
    return Image.alpha_composite(base, layer)


def star(draw, cx, cy, outer, inner, fill):
    points = []
    for index in range(8):
        angle = -1.5707963267948966 + index * 0.7853981633974483
        radius = outer if index % 2 == 0 else inner
        points.append((cx + radius * __import__("math").cos(angle), cy + radius * __import__("math").sin(angle)))
    draw.polygon(points, fill=fill)


def build_background():
    background = vertical_gradient(S, (255, 249, 240), (243, 232, 255))
    background = soft_blob(background, (int(S * 0.86), int(S * 0.1)), int(S * 0.4), (255, 209, 193, 105))
    background = soft_blob(background, (int(S * 0.08), int(S * 0.88)), int(S * 0.42), (197, 246, 232, 115))
    background = soft_blob(background, (int(S * 0.52), int(S * 0.48)), int(S * 0.34), (226, 211, 255, 50))
    # A very faint inner glow keeps the icon from looking flat.
    background = soft_blob(background, (int(S * 0.5), int(S * 0.5)), int(S * 0.53), (255, 255, 255, 40))
    return background


def build_coin(radius: int):
    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    cx, cy = S // 2, S // 2

    # Drop shadow.
    shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.ellipse(
        [cx - radius * 1.01, cy - radius * 0.95 + 34, cx + radius * 1.01, cy + radius * 1.08 + 34],
        fill=(80, 49, 8, 105),
    )
    shadow = shadow.filter(ImageFilter.GaussianBlur(radius * 0.08))
    layer = Image.alpha_composite(layer, shadow)

    # Soft gold aura.
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse(
        [cx - radius * 1.08, cy - radius * 1.08, cx + radius * 1.08, cy + radius * 1.08],
        fill=(255, 196, 83, 54),
    )
    glow = glow.filter(ImageFilter.GaussianBlur(radius * 0.12))
    layer = Image.alpha_composite(layer, glow)

    # Outer bevel.
    outer = vertical_gradient(radius * 2, (255, 230, 147), (220, 151, 45))
    mask = Image.new("L", (radius * 2, radius * 2), 0)
    ImageDraw.Draw(mask).ellipse([0, 0, radius * 2, radius * 2], fill=255)
    layer.paste(outer, (cx - radius, cy - radius), mask)
    draw = ImageDraw.Draw(layer)
    draw.ellipse(
        [cx - radius, cy - radius, cx + radius, cy + radius],
        outline=(183, 115, 25, 170),
        width=max(4, radius // 48),
    )

    # Raised rim.
    rim_radius = int(radius * 0.9)
    rim = vertical_gradient(rim_radius * 2, (255, 244, 190), (238, 178, 63))
    rim_mask = Image.new("L", (rim_radius * 2, rim_radius * 2), 0)
    ImageDraw.Draw(rim_mask).ellipse([0, 0, rim_radius * 2, rim_radius * 2], fill=255)
    layer.paste(rim, (cx - rim_radius, cy - rim_radius), rim_mask)
    draw.ellipse(
        [cx - rim_radius, cy - rim_radius, cx + rim_radius, cy + rim_radius],
        outline=(198, 132, 29, 190),
        width=max(3, radius // 60),
    )

    # Inner face.
    face_radius = int(radius * 0.78)
    face = vertical_gradient(face_radius * 2, (255, 245, 196), (255, 202, 91))
    face_mask = Image.new("L", (face_radius * 2, face_radius * 2), 0)
    ImageDraw.Draw(face_mask).ellipse([0, 0, face_radius * 2, face_radius * 2], fill=255)
    layer.paste(face, (cx - face_radius, cy - face_radius), face_mask)

    # Inner shadow at the bottom and highlight at the top left.
    inner_shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    isd = ImageDraw.Draw(inner_shadow)
    isd.ellipse(
        [cx - face_radius, cy - face_radius + face_radius * 0.22,
         cx + face_radius, cy + face_radius + face_radius * 0.25],
        fill=(145, 82, 9, 38),
    )
    inner_shadow = inner_shadow.filter(ImageFilter.GaussianBlur(radius * 0.09))
    layer = Image.alpha_composite(layer, inner_shadow)

    highlight = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    hd = ImageDraw.Draw(highlight)
    hd.ellipse(
        [cx - face_radius * 0.8, cy - face_radius * 0.9,
         cx + face_radius * 0.2, cy - face_radius * 0.1],
        fill=(255, 255, 238, 72),
    )
    highlight = highlight.filter(ImageFilter.GaussianBlur(radius * 0.12))
    layer = Image.alpha_composite(layer, highlight)

    # Rim highlight.
    draw = ImageDraw.Draw(layer)
    draw.arc(
        [cx - radius * 0.94, cy - radius * 0.94, cx + radius * 0.94, cy + radius * 0.94],
        196,
        318,
        fill=(255, 255, 255, 150),
        width=max(5, radius // 38),
    )

    # Embossed ruble sign.
    font_size = int(radius * 1.18)
    font = ImageFont.truetype(FONT_PATH, font_size)
    symbol = "₽"
    text_bbox = font.getbbox(symbol)
    text_width = text_bbox[2] - text_bbox[0]
    text_height = text_bbox[3] - text_bbox[1]
    tx = cx - text_width // 2 - text_bbox[0]
    ty = cy - text_height // 2 - text_bbox[1] + int(radius * 0.015)

    # Light bevel behind the dark symbol.
    draw.text(
        (tx - 7, ty - 9),
        symbol,
        font=font,
        fill=(255, 249, 211, 125),
    )
    draw.text(
        (tx + 7, ty + 9),
        symbol,
        font=font,
        fill=(117, 69, 10, 95),
    )
    draw.text((tx, ty), symbol, font=font, fill=(82, 49, 8, 255))

    # Sparkles.
    star(draw, int(cx + radius * 0.86), int(cy - radius * 0.7), radius * 0.14, radius * 0.046, (255, 255, 255, 225))
    star(draw, int(cx + radius * 1.02), int(cy - radius * 0.48), radius * 0.06, radius * 0.02, (255, 248, 205, 210))
    return layer


def compose():
    os.makedirs(ASSETS, exist_ok=True)
    background = build_background()
    coin = build_coin(int(S * 0.305))

    full = Image.alpha_composite(background, coin)
    full = full.convert("RGB").resize((OUT, OUT), Image.Resampling.LANCZOS)
    full.save(os.path.join(ASSETS, "app_icon.png"))

    fg = coin.resize((OUT, OUT), Image.Resampling.LANCZOS)
    fg.save(os.path.join(ASSETS, "app_icon_foreground.png"))

    bg = background.convert("RGB").resize((OUT, OUT), Image.Resampling.LANCZOS)
    bg.save(os.path.join(ASSETS, "app_icon_background.png"))

    preview = full.resize((512, 512), Image.Resampling.LANCZOS)
    preview.save(os.path.join(ASSETS, "app_icon_preview.png"))
    print("icon assets written to", ASSETS)


if __name__ == "__main__":
    compose()
