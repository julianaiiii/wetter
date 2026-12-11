"""Erzeugt das App-Icon (1024x1024) – Sonne hinter Wolke auf Verlaufshintergrund."""
from PIL import Image, ImageDraw, ImageFilter
import sys

S = 1024
img = Image.new("RGB", (S, S))
d = ImageDraw.Draw(img)
top, bottom = (24, 70, 160), (90, 170, 245)
for y in range(S):
    t = y / S
    d.line([(0, y), tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3))][0:1] + [(S, y)],
           fill=tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)))

# Sonnen-Glow
glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
g = ImageDraw.Draw(glow)
g.ellipse((330, 150, 850, 670), fill=(255, 200, 60, 150))
glow = glow.filter(ImageFilter.GaussianBlur(70))
img.paste(glow, (0, 0), glow)

sun = Image.new("RGBA", (S, S), (0, 0, 0, 0))
sd = ImageDraw.Draw(sun)
sd.ellipse((420, 240, 760, 580), fill=(255, 205, 70, 255))
sd.ellipse((450, 270, 730, 550), fill=(255, 220, 100, 255))
img.paste(sun, (0, 0), sun)

# Wolke mit Schatten
cloud = Image.new("RGBA", (S, S), (0, 0, 0, 0))
c = ImageDraw.Draw(cloud)
parts = [(190, 540, 470, 820), (330, 380, 690, 740), (570, 500, 850, 780)]
shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
sh = ImageDraw.Draw(shadow)
for (a, b, cc, dd) in parts:
    sh.ellipse((a + 10, b + 30, cc + 10, dd + 30), fill=(10, 30, 80, 120))
sh.rounded_rectangle((200, 650, 860, 850), radius=100, fill=(10, 30, 80, 120))
shadow = shadow.filter(ImageFilter.GaussianBlur(25))
img.paste(shadow, (0, 0), shadow)
for box in parts:
    c.ellipse(box, fill=(255, 255, 255, 255))
c.rounded_rectangle((190, 620, 850, 820), radius=100, fill=(255, 255, 255, 255))
img.paste(cloud, (0, 0), cloud)

img.save(sys.argv[1] if len(sys.argv) > 1 else "icon.png")
