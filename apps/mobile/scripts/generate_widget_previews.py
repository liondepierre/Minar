from PIL import Image, ImageDraw, ImageFont

OUT = "android/app/src/main/res/drawable-nodpi"
BG = "#0B1322"
GOLD = "#E8C582"
TEXT = "#F3F5F8"
MUTED = "#93A1B5"
ACTIVE = "#241C10"


def font(size, bold=False):
    candidates = [
        "/System/Library/Fonts/Supplemental/Arial Bold.ttf" if bold else "/System/Library/Fonts/Supplemental/Arial.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf" if bold else "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
    ]
    for path in candidates:
        try:
            return ImageFont.truetype(path, size)
        except OSError:
            pass
    return ImageFont.load_default()


def rounded(draw, box, radius, fill, outline=None, width=1):
    draw.rounded_rectangle(box, radius=radius, fill=fill, outline=outline, width=width)


def next_preview():
    im = Image.new("RGB", (420, 320), BG)
    d = ImageDraw.Draw(im)
    rounded(d, (8, 8, 412, 312), 22, BG, "#243047", 2)
    d.text((28, 28), "Minar • Tokyo", fill=GOLD, font=font(20, True))
    d.text((330, 31), "18 Jumada", fill=MUTED, font=font(16))
    d.rounded_rectangle((28, 78, 90, 104), 10, fill="#2F2818")
    d.text((40, 82), "NEXT", fill=GOLD, font=font(15, True))
    d.text((100, 76), "IMSAK", fill="#F4DC9F", font=font(22, True))
    d.text((28, 112), "06:05", fill=TEXT, font=font(54, True))
    d.rounded_rectangle((28, 248, 180, 282), 14, fill="#302817")
    d.text((42, 257), "in 9h 17m", fill="#F4DC9F", font=font(17, True))
    return im


def timetable_preview():
    im = Image.new("RGB", (560, 220), BG)
    d = ImageDraw.Draw(im)
    rounded(d, (7, 7, 553, 213), 18, BG, "#243047", 2)
    d.text((24, 22), "14:32", fill=TEXT, font=font(24, True))
    d.text((420, 22), "Minar • Tokyo", fill=GOLD, font=font(16, True))
    d.text((376, 43), "29 Nov • 18 Jumada", fill=MUTED, font=font(14))
    names = ["IMSAK", "SUNRISE", "DHUHR", "ASR", "MAGHRIB", "ISHA"]
    times = ["06:05", "08:15", "12:15", "13:45", "16:05", "17:25"]
    for i in range(6):
        x = 16 + i * 88
        active = i == 0
        rounded(d, (x, 78, x + 82, 174), 10, ACTIVE if active else "#101827", GOLD if active else "#202A3A", 2 if active else 1)
        d.text((x + 41 - d.textlength(names[i], font=font(12, True))/2, 96), names[i], fill="#F4DC9F" if active else MUTED, font=font(12, True))
        d.text((x + 41 - d.textlength(times[i], font=font(18, True))/2, 128), times[i], fill=TEXT, font=font(18, True))
    d.rounded_rectangle((16, 182, 544, 204), 11, fill="#302817")
    d.text((188, 187), "Imsak: 9h 17m remaining", fill="#F4DC9F", font=font(13, True))
    return im


def vertical_preview():
    im = Image.new("RGB", (420, 500), BG)
    d = ImageDraw.Draw(im)
    rounded(d, (8, 8, 412, 492), 22, BG, "#243047", 2)
    d.text((24, 24), "Minar • Tokyo", fill=GOLD, font=font(17, True))
    d.text((258, 27), "29 Nov", fill=MUTED, font=font(14))
    names = ["Imsak", "Güneş", "Öğle", "İkindi", "Akşam", "Yatsı"]
    arabic = ["الفجر", "الشروق", "الظهر", "العصر", "المغرب", "العشاء"]
    times = ["06:05", "08:15", "12:15", "13:45", "16:05", "17:25"]
    for i in range(6):
        y = 62 + i * 66
        if i == 0:
            rounded(d, (18, y, 402, y + 58), 9, ACTIVE, GOLD, 2)
        d.ellipse((31, y + 26, 39, y + 34), fill=GOLD if i == 0 else MUTED)
        d.text((50, y + 13), names[i], fill="#F4DC9F" if i == 0 else TEXT, font=font(16, True))
        d.text((130, y + 16), arabic[i], fill=MUTED, font=font(15))
        d.text((330, y + 13), times[i], fill="#F4DC9F" if i == 0 else TEXT, font=font(17, True))
    return im


def bar_preview():
    im = Image.new("RGB", (560, 100), BG)
    d = ImageDraw.Draw(im)
    rounded(d, (7, 7, 553, 93), 16, BG, "#243047", 2)
    names = ["IMS", "SUN", "DHU", "ASR", "MAG", "ISH"]
    times = ["06:05", "08:15", "12:15", "13:45", "16:05", "17:25"]
    for i in range(6):
        x = 14 + i * 90
        active = i == 0
        rounded(d, (x, 16, x + 84, 84), 9, ACTIVE if active else "#101827", GOLD if active else "#202A3A", 2 if active else 1)
        d.text((x + 42 - d.textlength(names[i], font=font(12, True))/2, 29), names[i], fill="#F4DC9F" if active else MUTED, font=font(12, True))
        d.text((x + 42 - d.textlength(times[i], font=font(15, True))/2, 50), times[i], fill=TEXT, font=font(15, True))
    return im


import os
os.makedirs(OUT, exist_ok=True)
next_preview().save(f"{OUT}/widget_preview_next_prayer.png")
timetable_preview().save(f"{OUT}/widget_preview_timetable.png")
vertical_preview().save(f"{OUT}/widget_preview_vertical.png")
bar_preview().save(f"{OUT}/widget_preview_bar.png")
