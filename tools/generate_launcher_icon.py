"""Génère l'icône Android de RetouLink (T18).

Carré bleu #1D4ED8 aux coins arrondis et pictogramme blanc de colis
(couvercle + caisse avec poignée), aux cinq densités Android.

Usage (depuis la racine du projet) : python tools/generate_launcher_icon.py
Dépendance : Pillow (pip install pillow).
"""

from pathlib import Path

from PIL import Image, ImageDraw

BLUE = (29, 78, 216, 255)  # #1D4ED8, couleur primaire de la maquette
WHITE = (255, 255, 255, 255)
SIZE = 1024
DENSITIES = {
    'mipmap-mdpi': 48,
    'mipmap-hdpi': 72,
    'mipmap-xhdpi': 96,
    'mipmap-xxhdpi': 144,
    'mipmap-xxxhdpi': 192,
}
RES = Path(__file__).resolve().parent.parent / 'android' / 'app' / 'src' / 'main' / 'res'


def draw_icon() -> Image.Image:
    img = Image.new('RGBA', (SIZE, SIZE), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((0, 0, SIZE - 1, SIZE - 1), radius=224, fill=BLUE)
    # Couvercle du colis.
    d.rounded_rectangle((232, 282, 792, 402), radius=36, fill=WHITE)
    # Caisse.
    d.rounded_rectangle((276, 436, 748, 760), radius=40, fill=WHITE)
    # Poignée (fente bleue).
    d.rounded_rectangle((420, 506, 604, 562), radius=28, fill=BLUE)
    return img


def main() -> None:
    icon = draw_icon()
    for folder, px in DENSITIES.items():
        out = RES / folder / 'ic_launcher.png'
        icon.resize((px, px), Image.LANCZOS).save(out, optimize=True)
        print(f'{out.relative_to(RES.parents[4]).as_posix()} ({px} px)')


if __name__ == '__main__':
    main()
