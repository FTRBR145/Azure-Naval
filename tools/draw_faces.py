"""Draws the bot captains' faces (assets/images/face_*.png): simple anime eyes, brows and mouth on transparency."""
from PIL import Image, ImageDraw, ImageFilter

S = 2048  # drawn large, saved at 512

def face(path, iris, light, mouth, brow):
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    line = (38, 30, 48, 255)
    for side in (-1, 1):
        cx, cy = S // 2 + side * 430, 1010
        w, h = 185, 270
        eye = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        e = ImageDraw.Draw(eye)
        e.ellipse((cx - w - 25, cy - h, cx + w + 25, cy + h), fill=(255, 255, 255, 255))
        ix = cx - side * 14
        e.ellipse((ix - 150, cy - 235, ix + 150, cy + 245), fill=iris)
        glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        ImageDraw.Draw(glow).ellipse((ix - 115, cy + 40, ix + 115, cy + 235), fill=light)
        eye.alpha_composite(glow.filter(ImageFilter.GaussianBlur(34)))
        e = ImageDraw.Draw(eye)
        e.ellipse((ix - 72, cy - 120, ix + 72, cy + 95), fill=(22, 20, 38, 255))
        e.ellipse((ix - 105, cy - 175, ix - 15, cy - 60), fill=(255, 255, 255, 255))
        e.ellipse((ix + 40, cy + 85, ix + 92, cy + 145), fill=(255, 255, 255, 235))
        mask = Image.new("L", (S, S), 0)
        ImageDraw.Draw(mask).ellipse((cx - w - 25, cy - h, cx + w + 25, cy + h), fill=255)
        img.paste(eye, (0, 0), Image.composite(eye.getchannel("A"), Image.new("L", (S, S), 0), mask))
        d = ImageDraw.Draw(img)
        d.arc((cx - w - 50, cy - h - 20, cx + w + 50, cy + h + 60), 196, 344, fill=line, width=62)
        out = cx + side * (w + 38)
        d.polygon([(out - side * 70, cy - 150), (out + side * 62, cy - 175), (out - side * 6, cy - 40)], fill=line)
        d.arc((cx - w + 40, cy - h + 60, cx + w - 40, cy + h + 14), 50, 130, fill=(120, 84, 96, 255), width=16)
        d.line([(cx - side * 130, cy - 385 + brow), (cx + side * 40, cy - 420), (cx + side * 190, cy - 375)], fill=line, width=30, joint="curve")
        blush = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        ImageDraw.Draw(blush).ellipse((cx + side * 60 - 150, cy + 300, cx + side * 60 + 150, cy + 410), fill=(255, 120, 130, 110))
        img.alpha_composite(blush.filter(ImageFilter.GaussianBlur(36)))
    d = ImageDraw.Draw(img)
    c = S // 2
    if mouth == "smile":
        d.arc((c - 150, 1330, c + 150, 1520), 25, 155, fill=line, width=26)
    elif mouth == "open":
        d.chord((c - 120, 1330, c + 120, 1610), 0, 180, fill=(150, 48, 62, 255), outline=line, width=22)
    else:
        d.line([(c - 95, 1500), (c + 95, 1486)], fill=line, width=26)
    img.resize((512, 512), Image.LANCZOS).save(path)

face("assets/images/face_blue.png", (46, 116, 214, 255), (130, 226, 255, 255), "smile", 0)
face("assets/images/face_amber.png", (190, 104, 34, 255), (255, 216, 120, 255), "firm", 45)
face("assets/images/face_teal.png", (24, 140, 132, 255), (150, 255, 220, 255), "open", 0)
