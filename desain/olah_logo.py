"""Buat ulang semua gambar logo dari desain/logo_jagal.png.

Jalankan dari folder mana saja (butuh Python 3 + Pillow):

    python desain/olah_logo.py

Logo sumber: gambar satu warna (merah marun) di atas putih, dengan bingkai kotak
bulat. Hasilnya:
  assets/logo/logo_jagal.png     logo lengkap, luar bingkai transparan (dipakai di aplikasi)
  assets/logo/gambar_jagal.png   gambar saja tanpa bingkai, latar transparan (untuk hiasan)
  android/.../mipmap-*/ic_launcher.png             ikon Android 7 (logo lengkap)
  android/.../mipmap-*/ic_launcher_foreground.png  ikon adaptif Android 8+ (gambar saja)
  android/.../drawable-*/logo_pembuka.png          logo layar pembuka Android 11 ke bawah
"""
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageStat

akar = Path(__file__).resolve().parent.parent
src = Image.open(akar / "desain" / "logo_jagal.png").convert("RGB")
W, H = src.size
_, g, _ = src.split()

# Kepekatan tinta 0..255 dari kanal hijau (putih ~254, marun ~0).
tinta = g.point(lambda v: 0 if v >= 246 else min(255, round((254 - v) * 255 / 254)))

# Warna tinta: rata-rata piksel paling pekat.
marun = tuple(round(c) for c in ImageStat.Stat(src, mask=g.point(lambda v: 255 if v < 25 else 0)).mean)

# Peta biner: 0 = tinta, 255 = kertas.
biner = g.point(lambda v: 0 if v < 140 else 255)

# Kertas di luar bingkai: diisi dari pojok kiri atas.
luar = biner.copy()
ImageDraw.floodfill(luar, (0, 0), 128)
masker_luar = luar.point(lambda v: 255 if v == 128 else 0)

# Bingkai: diisi dari garis bingkai sisi kiri, di tengah tinggi gambar.
x = 0
while biner.getpixel((x, H // 2)) != 0:
    x += 1
bingkai = biner.copy()
ImageDraw.floodfill(bingkai, (x + 4, H // 2), 64)
masker_bingkai = bingkai.point(lambda v: 255 if v == 64 else 0).filter(ImageFilter.MaxFilter(9))

nol = Image.new("L", (W, H), 0)

# Logo lengkap: luar bingkai transparan, tepi tetap halus, dipotong pas bingkai.
alpha_logo = Image.composite(tinta, Image.new("L", (W, H), 255), masker_luar)
logo = Image.composite(Image.new("RGB", (W, H), marun), src, masker_luar)
logo.putalpha(alpha_logo)
logo = logo.crop(alpha_logo.point(lambda v: 255 if v > 0 else 0).getbbox())
sisi = max(logo.size)
logo_persegi = Image.new("RGBA", (sisi, sisi), (0, 0, 0, 0))
logo_persegi.paste(logo, ((sisi - logo.width) // 2, (sisi - logo.height) // 2))

# Gambar saja: tinta tanpa bingkai dan tanpa bagian luar.
alpha_gambar = Image.composite(nol, Image.composite(nol, tinta, masker_luar), masker_bingkai)
gambar = Image.new("RGBA", (W, H), marun + (0,))
gambar.putalpha(alpha_gambar)
kotak = alpha_gambar.point(lambda v: 255 if v > 20 else 0).getbbox()
cx, cy = (kotak[0] + kotak[2]) / 2, (kotak[1] + kotak[3]) / 2

# Jarak terjauh piksel gambar dari pusat, untuk zona aman ikon adaptif.
kecil = alpha_gambar.resize((W // 4, H // 4), Image.BOX)
jauh = max(
    math.hypot(i * 4 + 2 - cx, j * 4 + 2 - cy)
    for j in range(kecil.height)
    for i in range(kecil.width)
    if kecil.getpixel((i, j)) > 20
)

aset = akar / "assets" / "logo"
aset.mkdir(parents=True, exist_ok=True)
logo_persegi.resize((512, 512), Image.LANCZOS).save(aset / "logo_jagal.png", optimize=True)
sisi_g = round(max(kotak[2] - kotak[0], kotak[3] - kotak[1]) * 1.06)
gambar.crop(
    (round(cx - sisi_g / 2), round(cy - sisi_g / 2), round(cx + sisi_g / 2), round(cy + sisi_g / 2))
).resize((512, 512), Image.LANCZOS).save(aset / "gambar_jagal.png", optimize=True)

res = akar / "android" / "app" / "src" / "main" / "res"
potong = gambar.crop((round(cx - jauh), round(cy - jauh), round(cx + jauh), round(cy + jauh)))
for nama, k in {"mdpi": 1.0, "hdpi": 1.5, "xhdpi": 2.0, "xxhdpi": 3.0, "xxxhdpi": 4.0}.items():
    (res / f"mipmap-{nama}").mkdir(parents=True, exist_ok=True)
    (res / f"drawable-{nama}").mkdir(parents=True, exist_ok=True)
    # Ikon Android 7: logo lengkap 48dp.
    n = round(48 * k)
    logo_persegi.resize((n, n), Image.LANCZOS).save(res / f"mipmap-{nama}" / "ic_launcher.png", optimize=True)
    # Ikon adaptif: kanvas 108dp, gambar di tengah, titik terjauh 31dp (zona aman 33dp).
    s = round(108 * k)
    u = round(62 * k)
    kanvas = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    isi = potong.resize((u, u), Image.LANCZOS)
    kanvas.paste(isi, ((s - u) // 2, (s - u) // 2), isi)
    kanvas.save(res / f"mipmap-{nama}" / "ic_launcher_foreground.png", optimize=True)
    # Logo layar pembuka (Android 11 ke bawah): logo lengkap 128dp.
    p = round(128 * k)
    logo_persegi.resize((p, p), Image.LANCZOS).save(res / f"drawable-{nama}" / "logo_pembuka.png", optimize=True)

print("warna logo #%02X%02X%02X, selesai." % marun)
