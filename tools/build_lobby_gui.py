"""Build Uma Musume-inspired Warship Academy 9-slice UI kit & category icons for Azure Naval.

Outputs into assets/gui/:
- Individual transparent PNGs: panel_frame_1024x512.png, slot_frame_128x128.png,
  btn_primary_teal.png, btn_secondary_amber.png, btn_disabled.png, btn_pressed.png,
  tab_selected.png, tab_unselected.png, icons/icon_<name>.png
- Shared sprite sheets (<=1024x1024): sheet_ui_kit.png (1024x1024), sheet_icons.png (1024x512)
- Exact rectangles & 9-slice centers: sprite_sheet.json
"""
import json
import math
import os
from PIL import Image, ImageDraw

OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(__file__)), "assets", "gui")
ICON_DIR = os.path.join(OUT_DIR, "icons")
os.makedirs(ICON_DIR, exist_ok=True)


def chamfer_poly(x0, y0, x1, y1, c):
    return [
        (x0 + c, y0), (x1 - c, y0),
        (x1, y0 + c), (x1, y1 - c),
        (x1 - c, y1), (x0 + c, y1),
        (x0, y1 - c), (x0, y0 + c),
    ]


def vgrad(w, h, top_rgb, bot_rgb, alpha=255):
    img = Image.new("RGBA", (w, h))
    px = img.load()
    for y in range(h):
        t = y / max(h - 1, 1)
        r = int(top_rgb[0] + (bot_rgb[0] - top_rgb[0]) * t)
        g = int(top_rgb[1] + (bot_rgb[1] - top_rgb[1]) * t)
        b = int(top_rgb[2] + (bot_rgb[2] - top_rgb[2]) * t)
        for x in range(w):
            px[x, y] = (r, g, b, alpha)
    return img


def make_beveled_box(
    w, h, *,
    chamfer,
    outer_col=(7, 20, 34, 255),
    rim_top=(255, 224, 130, 255),
    rim_bot=(170, 122, 42, 255),
    fill_top=(18, 52, 84),
    fill_bot=(10, 29, 50),
    fill_alpha=240,
    outer_w=5,
    rim_w=6,
    shadow_h=8,
    gloss=True,
    stripe=False,
    inset_shine=True,
):
    """Draw a 2x-supersampled Uma Musume-inspired beveled chamfered frame/button."""
    S = 2
    W, H, C = w * S, h * S, chamfer * S
    OW, RW, SH = outer_w * S, rim_w * S, shadow_h * S

    canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(canvas)

    # Bottom drop-shadow thickness (tactile arcade depth)
    if SH > 0:
        sh_poly = chamfer_poly(OW // 2, SH, W - OW // 2, H - 1, C)
        draw.polygon(sh_poly, fill=(5, 13, 24, 165))

    body_bot = H - max(SH, 1)
    # Outer dark inked outline
    draw.polygon(chamfer_poly(0, 0, W - 1, body_bot, C), fill=outer_col)

    # Metallic rim gradient
    rim_mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(rim_mask).polygon(chamfer_poly(OW, OW, W - 1 - OW, body_bot - OW, max(C - OW, 2)), fill=255)
    rim_img = vgrad(W, H, rim_top[:3], rim_bot[:3], rim_top[3] if len(rim_top) > 3 else 255)
    canvas.paste(rim_img, (0, 0), rim_mask)

    # Inner fill gradient
    pad = OW + RW
    in_c = max(C - pad, 2)
    in_mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(in_mask).polygon(chamfer_poly(pad, pad, W - 1 - pad, body_bot - pad, in_c), fill=255)
    fill_img = vgrad(W, H, fill_top, fill_bot, fill_alpha)

    if stripe:
        ov = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        sd = ImageDraw.Draw(ov)
        step = 32 * S
        for x in range(-H, W + H, step):
            sd.polygon([(x, 0), (x + 12 * S, 0), (x + 12 * S - H // 2, H), (x - H // 2, H)], fill=(255, 255, 255, 28))
        fill_img = Image.alpha_composite(fill_img, ov)

    if gloss:
        ov = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        gd = ImageDraw.Draw(ov)
        gh = int((body_bot - pad * 2) * 0.42)
        if gh > 4:
            gd.rectangle([pad, pad, W - pad, pad + gh], fill=(255, 255, 255, 42))
            gd.rectangle([pad, pad, W - pad, pad + 3 * S], fill=(255, 255, 255, 92))
        fill_img = Image.alpha_composite(fill_img, ov)

    canvas.paste(fill_img, (0, 0), in_mask)

    if inset_shine:
        line_col = (255, 255, 255, 70)
        d2 = ImageDraw.Draw(canvas)
        d2.line([(pad + in_c, pad + 1), (W - 1 - pad - in_c, pad + 1)], fill=line_col, width=max(S, 1))
        d2.line([(pad + in_c, body_bot - pad - 2), (W - 1 - pad - in_c, body_bot - pad - 2)], fill=(0, 0, 0, 65), width=max(S, 1))

    # Crisp corner rivets for big panels
    if w >= 240 and h >= 180:
        d2 = ImageDraw.Draw(canvas)
        r = 5 * S
        for cx, cy in [
            (pad + 18 * S, pad + 18 * S),
            (W - pad - 18 * S, pad + 18 * S),
            (pad + 18 * S, body_bot - pad - 18 * S),
            (W - pad - 18 * S, body_bot - pad - 18 * S),
        ]:
            d2.ellipse([cx - r, cy - r, cx + r, cy + r], fill=rim_top, outline=outer_col, width=2 * S)

    return canvas.resize((w, h), Image.Resampling.LANCZOS)


def make_tab(w, h, selected):
    S = 2
    W, H = w * S, h * S
    skew = 18 * S
    canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(canvas)
    outer = [(skew, 0), (W - 2, 0), (W - 2 - skew, H - 4), (2, H - 4)]
    inner = [(skew + 5 * S, 5 * S), (W - 2 - 6 * S, 5 * S), (W - 2 - skew - 5 * S, H - 4 - 5 * S), (2 + 6 * S, H - 4 - 5 * S)]
    d.polygon([(p[0], p[1] + 4 * S) for p in outer], fill=(5, 13, 24, 150))
    d.polygon(outer, fill=(7, 20, 34, 255))
    rim = (110, 252, 214, 255) if selected else (96, 146, 178, 255)
    d.polygon([(skew + 2 * S, 2 * S), (W - 2 - 3 * S, 2 * S), (W - 2 - skew - 2 * S, H - 4 - 2 * S), (2 + 3 * S, H - 4 - 2 * S)], fill=rim)
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).polygon(inner, fill=255)
    fill = vgrad(W, H, (57, 227, 180) if selected else (20, 56, 88), (24, 168, 138) if selected else (11, 32, 54))
    ov = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(ov).rectangle([0, 0, W, int(H * 0.42)], fill=(255, 255, 255, 58 if selected else 26))
    fill = Image.alpha_composite(fill, ov)
    canvas.paste(fill, (0, 0), mask)
    return canvas.resize((w, h), Image.Resampling.LANCZOS)


def make_medallion(kind, size=128):
    """Crisp 2x-supersampled round naval badge icon."""
    S = 2
    N = size * S
    canvas = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    d = ImageDraw.Draw(canvas)

    palette = {
        "destroyer":   ((56, 166, 255), (20, 88, 170),  (226, 246, 255)),
        "cruiser":     ((57, 227, 180), (18, 128, 112), (230, 255, 248)),
        "battleship":  ((255, 114, 96), (168, 42, 42),  (255, 238, 234)),
        "carrier":     ((255, 204, 92), (182, 116, 22), (255, 248, 222)),
        "paint":       ((255, 138, 182),(168, 54, 112), (255, 240, 248)),
        "wake":        ((86, 226, 255), (24, 122, 178), (232, 252, 255)),
        "trail":       ((255, 146, 72), (178, 66, 28),  (255, 242, 220)),
        "explosion":   ((255, 184, 72), (186, 62, 34),  (255, 248, 220)),
        "title":       ((255, 212, 98), (168, 114, 24), (255, 250, 228)),
        "banner":      ((96, 198, 255), (30, 84, 162),  (234, 248, 255)),
        "pose":        ((130, 242, 196),(28, 132, 108), (236, 255, 246)),
        "captain_set": ((88, 204, 224), (26, 98, 134),  (236, 252, 255)),
        "aircraft":    ((166, 196, 255),(46, 78, 168),  (240, 246, 255)),
    }
    top_c, bot_c, fg = palette[kind]
    out_c = (7, 20, 34, 255)
    gold_c = (255, 214, 112, 255)

    # Outer drop shadow + inked circle + gold rim + inner disc
    d.ellipse([8*S, 12*S, N-8*S, N-4*S], fill=(5, 13, 24, 160))
    d.ellipse([6*S, 6*S, N-6*S, N-6*S], fill=out_c)
    d.ellipse([12*S, 12*S, N-12*S, N-12*S], fill=gold_c)
    d.ellipse([16*S, 16*S, N-16*S, N-16*S], fill=out_c)

    disc_mask = Image.new("L", (N, N), 0)
    ImageDraw.Draw(disc_mask).ellipse([18*S, 18*S, N-18*S, N-18*S], fill=255)
    disc = vgrad(N, N, top_c, bot_c)
    ov = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    ImageDraw.Draw(ov).ellipse([10*S, 8*S, N-10*S, int(N*0.56)], fill=(255, 255, 255, 58))
    disc = Image.alpha_composite(disc, ov)
    canvas.paste(disc, (0, 0), disc_mask)

    cx, cy = N // 2, N // 2
    g = ImageDraw.Draw(canvas)
    sh = (7, 20, 34, 220)

    def draw_ship(hull_pts, tower_rect, barrel_lines):
        # Shadow
        g.polygon([(x, y + 4*S) for x, y in hull_pts], fill=sh)
        g.polygon(hull_pts, fill=fg, outline=out_c, width=3*S)
        if tower_rect:
            x0, y0, x1, y1 = tower_rect
            g.rectangle([x0, y0, x1, y1], fill=fg, outline=out_c, width=3*S)
        for p1, p2, w in barrel_lines:
            g.line([p1, p2], fill=out_c, width=(w + 4)*S)
            g.line([p1, p2], fill=fg, width=w*S)

    if kind == "destroyer":
        # Sleek fast hull + forward gun
        draw_ship(
            [(26*S, 76*S), (92*S, 76*S), (104*S, 62*S), (72*S, 62*S), (64*S, 54*S), (46*S, 54*S), (42*S, 64*S), (28*S, 64*S)],
            (50*S, 42*S, 62*S, 56*S),
            [((74*S, 58*S), (92*S, 53*S), 3)],
        )
        g.line([(56*S, 32*S), (56*S, 43*S)], fill=fg, width=4*S)
        g.line([(28*S, 84*S), (96*S, 84*S)], fill=(190, 238, 255, 220), width=4*S)
    elif kind == "cruiser":
        # Balanced mid hull + dual turrets
        draw_ship(
            [(24*S, 78*S), (94*S, 78*S), (104*S, 62*S), (78*S, 62*S), (70*S, 50*S), (44*S, 50*S), (38*S, 62*S), (24*S, 62*S)],
            (50*S, 38*S, 66*S, 52*S),
            [((76*S, 58*S), (94*S, 52*S), 3), ((42*S, 58*S), (26*S, 52*S), 3)],
        )
        g.line([(58*S, 28*S), (58*S, 39*S)], fill=fg, width=4*S)
    elif kind == "battleship":
        # Heavy wide citadel + big triple barrels
        draw_ship(
            [(20*S, 80*S), (98*S, 80*S), (108*S, 60*S), (80*S, 60*S), (72*S, 46*S), (40*S, 46*S), (34*S, 60*S), (20*S, 60*S)],
            (46*S, 34*S, 68*S, 48*S),
            [((78*S, 56*S), (102*S, 48*S), 4), ((78*S, 60*S), (100*S, 54*S), 3), ((40*S, 56*S), (20*S, 48*S), 4)],
        )
        g.line([(57*S, 24*S), (57*S, 35*S)], fill=fg, width=5*S)
    elif kind == "carrier":
        # Flat flight deck + side island + tiny jet
        draw_ship(
            [(22*S, 76*S), (104*S, 76*S), (108*S, 60*S), (20*S, 60*S)],
            (66*S, 40*S, 82*S, 60*S),
            [],
        )
        g.line([(28*S, 66*S), (96*S, 66*S)], fill=gold_c, width=3*S)
        # Tiny jet taking off above
        g.polygon([(40*S, 44*S), (62*S, 32*S), (54*S, 44*S), (60*S, 50*S)], fill=fg, outline=out_c, width=2*S)
    elif kind == "paint":
        # Crisp glossy droplet
        pts = [(cx, 28*S)]
        for a in range(20, 161, 8):
            rad = math.radians(a)
            pts.append((cx + math.cos(rad) * 28*S, 68*S + math.sin(rad) * 28*S))
        g.polygon([(x, y + 4*S) for x, y in pts], fill=sh)
        g.polygon(pts, fill=fg, outline=out_c, width=4*S)
        g.ellipse([cx - 12*S, 58*S, cx - 2*S, 72*S], fill=(255, 255, 255, 220))
    elif kind == "wake":
        # Top-down arrowhead hull with crisp sweeping V-wake ribbons
        g.line([(82*S, 64*S), (28*S, 38*S)], fill=out_c, width=15*S)
        g.line([(82*S, 64*S), (28*S, 38*S)], fill=fg, width=8*S)
        g.line([(82*S, 64*S), (28*S, 90*S)], fill=out_c, width=15*S)
        g.line([(82*S, 64*S), (28*S, 90*S)], fill=(180, 248, 255, 255), width=8*S)
        g.line([(76*S, 64*S), (26*S, 64*S)], fill=(220, 252, 255, 230), width=4*S)
        g.polygon([(66*S, 48*S), (102*S, 64*S), (66*S, 80*S), (74*S, 64*S)], fill=fg, outline=out_c, width=4*S)
    elif kind == "trail":
        # Diagonal missile + twin flame streak
        g.line([(26*S, 92*S), (68*S, 56*S)], fill=out_c, width=18*S)
        g.line([(26*S, 92*S), (68*S, 56*S)], fill=(255, 224, 112, 255), width=11*S)
        g.line([(36*S, 84*S), (68*S, 56*S)], fill=fg, width=5*S)
        g.polygon([(58*S, 48*S), (96*S, 32*S), (76*S, 68*S), (66*S, 58*S)], fill=fg, outline=out_c, width=4*S)
    elif kind == "explosion":
        # Starburst blast
        pts = []
        for i in range(12):
            ang = math.radians(i * 30 - 90)
            rad = (40 if i % 2 == 0 else 20) * S
            pts.append((cx + math.cos(ang) * rad, cy + math.sin(ang) * rad))
        g.polygon([(x, y + 4*S) for x, y in pts], fill=sh)
        g.polygon(pts, fill=fg, outline=out_c, width=4*S)
        g.ellipse([cx - 12*S, cy - 12*S, cx + 12*S, cy + 12*S], fill=(255, 210, 88, 255))
    elif kind == "title":
        # Admiral anchor (dark outlined) + horizontal gold ribbon
        g.ellipse([cx - 11*S, 27*S, cx + 11*S, 47*S], outline=out_c, width=11*S)
        g.ellipse([cx - 11*S, 27*S, cx + 11*S, 47*S], outline=fg, width=6*S)
        g.line([(cx, 44*S), (cx, 76*S)], fill=out_c, width=12*S)
        g.line([(cx, 44*S), (cx, 76*S)], fill=fg, width=7*S)
        g.line([(cx - 20*S, 54*S), (cx + 20*S, 54*S)], fill=out_c, width=11*S)
        g.line([(cx - 20*S, 54*S), (cx + 20*S, 54*S)], fill=fg, width=6*S)
        g.polygon([(22*S, 68*S), (106*S, 68*S), (98*S, 80*S), (106*S, 92*S), (22*S, 92*S), (30*S, 80*S)], fill=gold_c, outline=out_c, width=4*S)
    elif kind == "banner":
        # Swallowtail fleet pennant flag
        g.line([(36*S, 28*S), (36*S, 98*S)], fill=out_c, width=10*S)
        g.line([(36*S, 28*S), (36*S, 98*S)], fill=fg, width=5*S)
        flag = [(38*S, 32*S), (98*S, 42*S), (80*S, 58*S), (98*S, 74*S), (38*S, 78*S)]
        g.polygon(flag, fill=fg, outline=out_c, width=4*S)
        g.polygon([(42*S, 48*S), (82*S, 52*S), (72*S, 58*S), (82*S, 64*S), (42*S, 64*S)], fill=(57, 227, 180, 255))
    elif kind == "pose":
        # Crisp saluting captain badge silhouette (head + shoulders + raised hand)
        g.ellipse([cx - 14*S, 28*S, cx + 14*S, 56*S], fill=fg, outline=out_c, width=4*S)
        g.polygon([(36*S, 92*S), (42*S, 62*S), (86*S, 62*S), (92*S, 92*S)], fill=fg, outline=out_c, width=4*S)
        g.line([(82*S, 74*S), (90*S, 44*S), (74*S, 36*S)], fill=out_c, width=11*S)
        g.line([(82*S, 74*S), (90*S, 44*S), (74*S, 36*S)], fill=gold_c, width=5*S)
    elif kind == "captain_set":
        # Tactical visor + swept wings emblem
        g.polygon([(18*S, 54*S), (56*S, 64*S), (44*S, 80*S), (24*S, 70*S)], fill=fg, outline=out_c, width=4*S)
        g.polygon([(110*S, 54*S), (72*S, 64*S), (84*S, 80*S), (104*S, 70*S)], fill=fg, outline=out_c, width=4*S)
        g.rounded_rectangle([cx - 20*S, 42*S, cx + 20*S, 66*S], radius=8*S, fill=(24, 58, 86, 255), outline=out_c, width=4*S)
        g.rounded_rectangle([cx - 15*S, 48*S, cx + 15*S, 58*S], radius=4*S, fill=(96, 232, 255, 255))
    elif kind == "aircraft":
        # Sleek stealth delta jet top-down
        pts = [(cx, 24*S), (cx + 12*S, 52*S), (98*S, 76*S), (76*S, 82*S), (cx + 10*S, 74*S),
               (cx + 14*S, 94*S), (cx, 86*S), (cx - 14*S, 94*S), (cx - 10*S, 74*S),
               (52*S, 82*S), (30*S, 76*S), (cx - 12*S, 52*S)]
        g.polygon([(x, y + 4*S) for x, y in pts], fill=sh)
        g.polygon(pts, fill=fg, outline=out_c, width=4*S)
        g.polygon([(cx, 40*S), (cx + 5*S, 58*S), (cx, 62*S), (cx - 5*S, 58*S)], fill=(30, 84, 136, 255))

    return canvas.resize((size, size), Image.Resampling.LANCZOS)


# ---- Build individual UI pieces ----
pieces = {
    "panel_frame_1024x512.png": (
        make_beveled_box(1024, 512, chamfer=28, rim_top=(255, 224, 130, 255), rim_bot=(186, 130, 44, 255),
                         fill_top=(16, 46, 76), fill_bot=(9, 25, 44), fill_alpha=242, outer_w=6, rim_w=8, shadow_h=12, gloss=False, stripe=False),
        [64, 64, 960, 436],
    ),
    "slot_frame_128x128.png": (
        make_beveled_box(128, 128, chamfer=14, rim_top=(112, 186, 222, 255), rim_bot=(56, 102, 132, 255),
                         fill_top=(14, 38, 64), fill_bot=(8, 22, 38), fill_alpha=235, outer_w=3, rim_w=3, shadow_h=5, gloss=False),
        [24, 24, 104, 100],
    ),
    "btn_primary_teal.png": (
        make_beveled_box(256, 96, chamfer=14, rim_top=(162, 255, 232, 255), rim_bot=(20, 148, 122, 255),
                         fill_top=(64, 235, 188), fill_bot=(28, 180, 144), fill_alpha=255, outer_w=4, rim_w=5, shadow_h=9, gloss=True, stripe=True),
        [32, 24, 224, 64],
    ),
    "btn_secondary_amber.png": (
        make_beveled_box(256, 96, chamfer=14, rim_top=(255, 242, 186, 255), rim_bot=(188, 118, 24, 255),
                         fill_top=(255, 212, 102), fill_bot=(232, 158, 42), fill_alpha=255, outer_w=4, rim_w=5, shadow_h=9, gloss=True, stripe=True),
        [32, 24, 224, 64],
    ),
    "btn_disabled.png": (
        make_beveled_box(256, 96, chamfer=14, rim_top=(120, 142, 156, 255), rim_bot=(66, 82, 94, 255),
                         fill_top=(76, 94, 108), fill_bot=(50, 62, 74), fill_alpha=245, outer_w=4, rim_w=4, shadow_h=6, gloss=False),
        [32, 24, 224, 64],
    ),
    "btn_pressed.png": (
        make_beveled_box(256, 96, chamfer=14, rim_top=(112, 226, 198, 255), rim_bot=(18, 112, 94, 255),
                         fill_top=(26, 158, 130), fill_bot=(22, 128, 108), fill_alpha=255, outer_w=4, rim_w=5, shadow_h=2, gloss=False),
        [32, 24, 224, 70],
    ),
    "tab_selected.png": (make_tab(256, 72, True), [40, 18, 216, 52]),
    "tab_unselected.png": (make_tab(256, 72, False), [40, 18, 216, 52]),
}

for fname, (img, _slice) in pieces.items():
    img.save(os.path.join(OUT_DIR, fname))

# ---- Pack shared UI kit sprite sheet (1024x1024) ----
ui_sheet = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
ui_rects = {}

panel_small = make_beveled_box(
    512, 256, chamfer=22, rim_top=(255, 224, 130, 255), rim_bot=(186, 130, 44, 255),
    fill_top=(16, 46, 76), fill_bot=(9, 25, 44), fill_alpha=242, outer_w=5, rim_w=6, shadow_h=10, gloss=False
)
placements = [
    ("Panel", panel_small, 16, 16, [48, 48, 464, 200]),
    ("Slot", pieces["slot_frame_128x128.png"][0], 548, 16, pieces["slot_frame_128x128.png"][1]),
    ("ButtonPrimaryTeal", pieces["btn_primary_teal.png"][0], 16, 296, pieces["btn_primary_teal.png"][1]),
    ("ButtonSecondaryAmber", pieces["btn_secondary_amber.png"][0], 292, 296, pieces["btn_secondary_amber.png"][1]),
    ("ButtonDisabled", pieces["btn_disabled.png"][0], 568, 296, pieces["btn_disabled.png"][1]),
    ("ButtonPressed", pieces["btn_pressed.png"][0], 16, 412, pieces["btn_pressed.png"][1]),
    ("TabSelected", pieces["tab_selected.png"][0], 292, 412, pieces["tab_selected.png"][1]),
    ("TabUnselected", pieces["tab_unselected.png"][0], 568, 412, pieces["tab_unselected.png"][1]),
]

for name, img, x, y, sc in placements:
    ui_sheet.paste(img, (x, y))
    ui_rects[name] = {
        "x": x, "y": y, "w": img.width, "h": img.height,
        "sliceCenter": sc,
        "sliceCenterAbs": [x + sc[0], y + sc[1], x + sc[2], y + sc[3]],
    }

ui_sheet_path = os.path.join(OUT_DIR, "sheet_ui_kit.png")
ui_sheet.save(ui_sheet_path)

# ---- Build & pack 13 round category icons (1024x512 sheet) ----
icon_names = [
    "destroyer", "cruiser", "battleship", "carrier",
    "paint", "wake", "trail", "explosion",
    "title", "banner", "pose", "captain_set", "aircraft",
]
icon_sheet = Image.new("RGBA", (1024, 512), (0, 0, 0, 0))
icon_rects = {}
cell = 128
gap = 12
cols = 7

for idx, name in enumerate(icon_names):
    ic = make_medallion(name, cell)
    ic.save(os.path.join(ICON_DIR, f"icon_{name}.png"))
    col = idx % cols
    row = idx // cols
    x = gap + col * (cell + gap)
    y = gap + row * (cell + gap)
    icon_sheet.paste(ic, (x, y))
    icon_rects[name] = {"x": x, "y": y, "w": cell, "h": cell}

icon_sheet_path = os.path.join(OUT_DIR, "sheet_icons.png")
icon_sheet.save(icon_sheet_path)

meta = {
    "style": "Uma Musume Warship Academy v2 (matches assets/ui/season-pass-v2-umamusume.png)",
    "sheets": {
        "sheet_ui_kit.png": {"width": 1024, "height": 1024, "items": ui_rects},
        "sheet_icons.png": {"width": 1024, "height": 512, "items": icon_rects},
    },
    "standalone": {
        "panel_frame_1024x512.png": {"width": 1024, "height": 512, "sliceCenter": [64, 64, 960, 436]},
        "slot_frame_128x128.png": {"width": 128, "height": 128, "sliceCenter": [24, 24, 104, 100]},
    },
}
with open(os.path.join(OUT_DIR, "sprite_sheet.json"), "w", encoding="utf-8") as f:
    json.dump(meta, f, indent=2)

print("BUILT ALL UI KIT & ICONS:", len(placements), "UI pieces,", len(icon_names), "icons")
