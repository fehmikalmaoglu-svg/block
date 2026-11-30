"""PNG simgeyi Windows .ico dosyasına çevirir (256, 128, 64, 48, 32, 16 piksel).

    python tests/tools/make_ico.py icon.png icon.ico

Pillow gerekir.
"""
import sys

from PIL import Image

img = Image.open(sys.argv[1]).convert("RGBA")
box = img.getbbox()
if box:
    # Saydam kenarları kırp, kare yap, biraz boşluk bırak.
    img = img.crop(box)
    side = int(max(img.size) * 1.06)
    sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    sq.paste(img, ((side - img.width) // 2, (side - img.height) // 2))
    img = sq
img = img.resize((256, 256), Image.LANCZOS)
img.save(sys.argv[2], sizes=[(s, s) for s in (256, 128, 64, 48, 32, 16)])
if len(sys.argv) > 3:
    img.save(sys.argv[3])  # isteğe bağlı: kırpılmış 256 px PNG
print("ok", sys.argv[2])
