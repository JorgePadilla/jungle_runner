from PIL import Image, ImageDraw, ImageFilter
import math, os

S = 1024
SS = 4
W = S * SS

# background gradient navy -> teal
bg = Image.new("RGB", (W, W))
top = (28, 36, 70)
bot = (16, 78, 82)
d = ImageDraw.Draw(bg)
for y in range(W):
    t = y / (W - 1)
    d.line([(0, y), (W, y)], fill=(
        int(top[0] + (bot[0] - top[0]) * t),
        int(top[1] + (bot[1] - top[1]) * t),
        int(top[2] + (bot[2] - top[2]) * t),
    ))

# radial gold glow
glow = Image.new("L", (W, W), 0)
ImageDraw.Draw(glow).ellipse([W * 0.16, W * 0.16, W * 0.84, W * 0.84], fill=255)
glow = glow.filter(ImageFilter.GaussianBlur(W // 12))
goldlay = Image.new("RGB", (W, W), (255, 205, 90))
bg = Image.composite(goldlay, bg, glow.point(lambda p: int(p * 0.40)))
base = bg.convert("RGBA")


def draw_coin(cx, cy, r):
    eh = 0.84  # vertical squash for slight 3D tilt
    # drop shadow
    sh = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    ImageDraw.Draw(sh).ellipse(
        [cx - r, cy - r * 0.42 + int(r * 0.18), cx + r, cy + r * 0.42 + int(r * 0.18)],
        fill=(0, 0, 0, 120))
    sh = sh.filter(ImageFilter.GaussianBlur(r // 12))
    base.alpha_composite(sh)

    layer = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    dd = ImageDraw.Draw(layer)
    rim = int(r * 0.16)
    # edge / thickness
    dd.ellipse([cx - r, cy - r * eh + rim, cx + r, cy + r * eh + rim], fill=(176, 120, 18, 255))
    # top face
    dd.ellipse([cx - r, cy - r * eh, cx + r, cy + r * eh], fill=(245, 186, 38, 255))
    # inner ring
    ir = int(r * 0.80)
    dd.ellipse([cx - ir, cy - ir * eh, cx + ir, cy + ir * eh], outline=(206, 148, 20, 255), width=max(2, r // 22))
    # inner disc
    fr = int(r * 0.62)
    dd.ellipse([cx - fr, cy - fr * eh, cx + fr, cy + fr * eh], fill=(255, 212, 74, 255))
    # star emblem (geometric, not text)
    pts = []
    spikes = 5
    outer = r * 0.40
    inner = r * 0.17
    for i in range(spikes * 2):
        ang = -math.pi / 2 + i * math.pi / spikes
        rad = outer if i % 2 == 0 else inner
        pts.append((cx + rad * math.cos(ang), cy + rad * math.sin(ang) * eh))
    dd.polygon(pts, fill=(255, 236, 150, 255))
    # glint
    gl = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    ImageDraw.Draw(gl).ellipse([cx - r * 0.55, cy - r * 0.62, cx - r * 0.05, cy - r * 0.18], fill=(255, 255, 255, 90))
    gl = gl.filter(ImageFilter.GaussianBlur(r // 16))
    layer.alpha_composite(gl)
    base.alpha_composite(layer)


cx = W // 2
draw_coin(int(cx - W * 0.16), int(W * 0.40), int(W * 0.20))
draw_coin(int(cx + W * 0.16), int(W * 0.40), int(W * 0.20))
draw_coin(int(cx), int(W * 0.30), int(W * 0.205))
draw_coin(int(cx - W * 0.18), int(W * 0.60), int(W * 0.225))
draw_coin(int(cx + W * 0.18), int(W * 0.60), int(W * 0.225))
draw_coin(int(cx), int(W * 0.66), int(W * 0.245))

# vignette
vig = Image.new("L", (W, W), 0)
ImageDraw.Draw(vig).ellipse([-W * 0.12, -W * 0.12, W * 1.12, W * 1.12], fill=255)
vig = vig.filter(ImageFilter.GaussianBlur(W // 6))
dark = Image.new("RGBA", (W, W), (0, 0, 0, 80))
base = Image.composite(base, Image.alpha_composite(base, dark), vig)

out = base.resize((S, S), Image.LANCZOS).convert("RGBA")
p = "/Users/jorgepadilla/Downloads/coins_small_5000_icon.png"
out.save(p, "PNG")
print("saved", p, out.size, out.mode, round(os.path.getsize(p) / 1024, 1), "KB")
