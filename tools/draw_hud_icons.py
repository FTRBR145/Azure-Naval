"""Adds the multiplayer icons to the HUD sheet: hud_sheet_v1.png -> hud_sheet_v2.png.

White shapes on transparent cells of 96x96 with a pitch of 112; the game tints them.
Cells and names must match HudRects in src/shared/AssetIds.lua.
Usage: python tools/draw_hud_icons.py [preview.png]
"""
import math, pathlib, sys
from PIL import Image, ImageDraw

IMAGES = pathlib.Path(__file__).resolve().parent.parent / "assets" / "images"
S, W, CLEAR = 4, (255, 255, 255, 255), (255, 255, 255, 0)
ROWS = [["Attack", "Help", "Rally", "Nice", "Chat", "Plus", "Squad", "Person", "Bot"], ["Check", "Helm", "Star", "Cross"]]


def cell(draw):
    layer = Image.new("RGBA", (96 * S, 96 * S), CLEAR)
    draw(Pen(layer))
    return layer.resize((96, 96), Image.LANCZOS)


class Pen:
    def __init__(self, layer): self.d = ImageDraw.Draw(layer)
    def poly(self, points, fill=W): self.d.polygon([(x * S, y * S) for x, y in points], fill=fill)
    def disc(self, x, y, r, fill=W): self.d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=fill)
    def box(self, x0, y0, x1, y1, round=0, fill=W): self.d.rounded_rectangle([x0 * S, y0 * S, x1 * S, y1 * S], round * S, fill=fill)
    def spoke(self, angle, r0, r1, width, fill=W):
        a = math.radians(angle); ux, uy = math.sin(a), -math.cos(a); px, py = -uy * width / 2, ux * width / 2
        self.poly([(48 + ux * r0 + px, 48 + uy * r0 + py), (48 + ux * r1 + px, 48 + uy * r1 + py), (48 + ux * r1 - px, 48 + uy * r1 - py), (48 + ux * r0 - px, 48 + uy * r0 - py)], fill)


def attack(p):
    p.disc(48, 48, 34); p.disc(48, 48, 25, CLEAR)
    for a in range(0, 360, 90): p.spoke(a, 18, 46, 9)
    p.disc(48, 48, 7)

def help_(p):
    p.disc(48, 48, 44); p.disc(48, 48, 19, CLEAR)
    for a in range(45, 360, 90): p.spoke(a, 15, 37, 13, CLEAR)

def rally(p):
    p.disc(48, 48, 11)
    for a in range(0, 360, 90):
        r = math.radians(a); ux, uy = math.sin(r), -math.cos(r)
        at = lambda along, side: (48 + ux * along - uy * side, 48 + uy * along + ux * side)
        p.poly([at(17, 0), at(34, 17), at(34, 7), at(46, 7), at(46, -7), at(34, -7), at(34, -17)])

def nice(p):
    p.box(8, 42, 26, 88, 4)
    p.poly([(32, 46), (46, 22), (48, 8), (58, 6), (65, 14), (64, 26), (59, 38), (84, 38), (91, 45), (87, 54), (90, 61), (84, 68), (85, 75), (78, 81), (76, 87), (68, 90), (44, 90), (32, 84)])

def chat(p):
    p.box(5, 14, 91, 70, 14); p.poly([(24, 66), (24, 90), (50, 66)])
    for x in (28, 48, 68): p.disc(x, 42, 6.5, CLEAR)

def plus(p):
    p.box(40, 14, 56, 82, 4); p.box(14, 40, 82, 56, 4)

def body(p, x, y, k, fill=W):
    p.disc(x, y - 17 * k, 15 * k, fill)
    p.d.pieslice([(x - 28 * k) * S, (y + 2 * k) * S, (x + 28 * k) * S, (y + 66 * k) * S], 180, 360, fill=fill)

def squad(p):
    body(p, 20, 46, 0.7); body(p, 76, 46, 0.7)
    body(p, 48, 44, 1.22, CLEAR); body(p, 48, 46, 1)

def person(p): body(p, 48, 47, 1.36)

def bot(p):
    p.box(45, 6, 51, 24); p.disc(48, 9, 7); p.box(14, 24, 82, 82, 14); p.box(3, 42, 11, 64, 3); p.box(85, 42, 93, 64, 3)
    p.disc(34, 46, 8.5, CLEAR); p.disc(62, 46, 8.5, CLEAR); p.box(32, 63, 64, 70, 3, CLEAR)

def check(p): p.poly([(8, 50), (22, 36), (39, 53), (74, 18), (88, 32), (39, 82)])

def helm(p):
    p.disc(48, 48, 33); p.disc(48, 48, 24, CLEAR)
    for a in range(0, 360, 45): p.spoke(a, 0, 46, 7)
    p.disc(48, 48, 11)

def star(p):
    p.poly([(48 + math.sin(math.radians(i * 36)) * (45 if i % 2 == 0 else 19), 51 - math.cos(math.radians(i * 36)) * (45 if i % 2 == 0 else 19)) for i in range(10)])

def cross(p):
    p.spoke(45, -36, 36, 15); p.spoke(135, -36, 36, 15)


DRAW = dict(Attack=attack, Help=help_, Rally=rally, Nice=nice, Chat=chat, Plus=plus, Squad=squad, Person=person, Bot=bot, Check=check, Helm=helm, Star=star, Cross=cross)
sheet = Image.open(IMAGES / "hud_sheet_v1.png").convert("RGBA")
for row, names in enumerate(ROWS):
    for column, name in enumerate(names):
        x, y = 8 + column * 112, 600 + row * 112
        sheet.paste(cell(DRAW[name]), (x, y))
        print(f'{name} = {{ Vector2.new({x}, {y}), Vector2.new(96, 96) }},')
sheet.save(IMAGES / "hud_sheet_v2.png")
if len(sys.argv) > 1:
    back = Image.new("RGBA", sheet.size, (12, 30, 48, 255)); back.alpha_composite(sheet)
    back.crop((0, 590, 1024, 820)).save(sys.argv[1])
