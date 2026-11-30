#!/usr/bin/env python3
"""Портреты-заглушки героев (ADR-0055), пока нет нарисованных.

Рисует тёмный «камень» с мазками, виньетку, двойную кайму и букву героя
серо-золотым — в тон летописному окну (ADR-0053). Палитра у каждого своя.
Запуск: python3 tools/make_placeholder_portraits.py
Результат: modules/base/assets/portraits/<id>.png (512×512).
Замена на настоящие портреты — файлами PNG по docs/mockups/portrait_prompts.md.
"""
import random
from PIL import Image, ImageDraw, ImageFilter, ImageFont

SIZE = 512
OUT = "modules/base/assets/portraits"
FONT_CANDIDATES = [
    "/System/Library/Fonts/Supplemental/Times New Roman.ttf",
    "/System/Library/Fonts/Supplemental/Georgia.ttf",
    "/System/Library/Fonts/Times.ttc",
]
# id → (фон, мазки, буква): тёмный камень в тоне героя.
HEROES = {
    "ratnik": ((30, 34, 26), (52, 66, 44), "Э"),        # Эймунд: сталь и зелень варяга
    "lovchiy": ((34, 28, 19), (80, 60, 32), "Г"),       # Горазд: коричневый охотничий
    "volkhv": ((23, 26, 36), (58, 52, 82), "В"),        # Велемир: тёмная синь старой веры
    "tat": ((27, 27, 29), (64, 64, 68), "Т"),           # Тать: серая кожа и тень
    "yaryy": ((40, 22, 16), (118, 52, 26), "Я"),        # Ярый: медь и угли
    "svyashchennik": ((20, 20, 22), (88, 76, 38), "С"),  # Священник: чёрное и золото
}
GOLD = (200, 165, 92)
FONT_SIZE = 300


def _font() -> ImageFont.FreeTypeFont:
    for path in FONT_CANDIDATES:
        try:
            return ImageFont.truetype(path, FONT_SIZE)
        except OSError:
            continue
    raise SystemExit("не найден шрифт с кириллицей: " + ", ".join(FONT_CANDIDATES))


def _paint(id_: str) -> Image.Image:
    bg, tint, letter = HEROES[id_]
    random.seed(id_)  # «рандомные», но воспроизводимые: один и тот же id — та же картина.
    img = Image.new("RGB", (SIZE, SIZE), bg)
    # Мазки: полупрозрачные штрихи двух тонов, чуть размазанные.
    strokes = Image.new("RGB", (SIZE, SIZE), bg)
    d = ImageDraw.Draw(strokes)
    for _ in range(420):
        x, y = random.randint(-40, SIZE + 40), random.randint(-40, SIZE + 40)
        w, h = random.randint(30, 160), random.randint(4, 18)
        shade = random.choice([tint, bg])
        d.ellipse((x, y, x + w, y + h), fill=shade)
    strokes = strokes.filter(ImageFilter.GaussianBlur(6))
    img = Image.blend(img, strokes, 0.55)
    # Виньетка по краям.
    veil = Image.new("L", (SIZE, SIZE), 0)
    ImageDraw.Draw(veil).ellipse((-SIZE // 3, -SIZE // 3, SIZE * 4 // 3, SIZE * 4 // 3), fill=110)
    veil = veil.filter(ImageFilter.GaussianBlur(80)).point(lambda p: 255 - p * 2)
    img = Image.composite(Image.new("RGB", (SIZE, SIZE), (6, 6, 8)), img, veil)
    # Буква героя: золото с тёмной обводкой.
    font = _font()
    box = ImageDraw.Draw(img).textbbox((0, 0), letter, font=font)
    at = ((SIZE - box[2] - box[0]) / 2, (SIZE - box[3] - box[1]) / 2 - 10)
    for dx, dy in ((2, 0), (-2, 0), (0, 2), (0, -2), (2, 2)):
        ImageDraw.Draw(img).text((at[0] + dx, at[1] + dy), letter, font=font, fill=(10, 9, 8))
    ImageDraw.Draw(img).text(at, letter, font=font, fill=GOLD)
    # Двойная кайма: золотая и тёмная внутри.
    d = ImageDraw.Draw(img)
    d.rectangle((6, 6, SIZE - 7, SIZE - 7), outline=(106, 86, 56), width=3)
    d.rectangle((14, 14, SIZE - 15, SIZE - 15), outline=(52, 44, 32), width=1)
    return img


def main() -> None:
    for id_ in HEROES:
        path = f"{OUT}/{id_}.png"
        _paint(id_).save(path, "PNG")
        print(path)


if __name__ == "__main__":
    main()
