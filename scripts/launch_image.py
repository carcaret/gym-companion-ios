#!/usr/bin/env python3
"""Hace la imagen de la pantalla de arranque (App/Assets.xcassets/LaunchImage.imageset) a partir de
una captura de Entrenar: deja la cabecera, «Lo que toca» y la barra de pestañas tal cual, borra la
barra de estado (la pinta iOS encima) y la nube (su estado no se sabe al arrancar), y pone bandas
grises en el sitio de lo que depende del día: los botones de los días, el rótulo, el nombre, el
resumen, «Empezar» y los ejercicios. Así, al cargar, solo aparecen el texto y el color.

iOS no escala la imagen: la pone a su tamaño en puntos en el centro de la pantalla. Por eso la
captura tiene que ser de un iPhone como el del usuario (un iPhone Air, 1260×2736) y hay que rehacerla
si cambia de iPhone o si cambian la cabecera, las filas o las barras. Vale la del CI, que usa ese
simulador: `10-hoy-entrenar.png`, con los datos de la demo.

Uso: scripts/launch_image.py <captura.png> [<salida.png>]
Necesita Pillow; sin ella, en el NAS:
  docker run --rm -i -v "$PWD:/repo" -w /repo python:3.12-slim \
    sh -c 'pip -q install pillow && python scripts/launch_image.py captura.png'
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
OUTPUT = ROOT / "App/Assets.xcassets/LaunchImage.imageset/LaunchImage.png"

SCALE = 3           # la captura va a @3x
MARGIN = 16         # pt: el margen de la pantalla
STATUS_BAR = 60     # pt: lo que ocupa la barra de estado, con la Dynamic Island
BAR_BOTTOM = 118    # pt: dónde acaba la barra de los días y la nube
CLOUD = 72          # pt: lo que ocupa la nube, desde la derecha
TAB_BAR = 100       # pt: lo que ocupa la barra de pestañas, desde abajo
THUMBNAIL = 46      # pt: la miniatura de cada ejercicio
TEXT_X = 74         # pt: dónde empieza el texto de cada ejercicio
BAND = (42, 44, 51)  # las bandas: un poco más claras que la cabecera
# Los anchos, en pt, del nombre y del detalle de cada ejercicio: distintos, para que no parezcan un
# patrón. Se pintan los que quepan por encima de la barra de pestañas.
ROWS = [(150, 96), (112, 80), (176, 104), (128, 88), (160, 96), (120, 84), (144, 100)]


def px(value):
    return round(value * SCALE)


def differs(a, b, tolerance=12):
    return sum(abs(x - y) for x, y in zip(a, b)) > tolerance


def runs(flags, gap):
    """Los tramos seguidos de True, juntando los que separan menos de `gap`: (inicio, fin)."""
    found = []
    for i, flag in enumerate(flags):
        if not flag:
            continue
        if found and i - found[-1][1] < gap:
            found[-1][1] = i + 1
        else:
            found.append([i, i + 1])
    return [tuple(run) for run in found]


def lines(image, top, bottom, background, gap):
    """Las líneas con algo pintado entre `top` y `bottom`, sin los márgenes: (arriba, abajo)."""
    columns = range(px(MARGIN), image.width - px(MARGIN), 2)
    flags = [any(differs(image.getpixel((x, y)), background) for x in columns) for y in range(top, bottom)]
    return [(top + a, top + b) for a, b in runs(flags, gap)]


def boxes(image, top, bottom, background, gap):
    """Lo pintado en una línea, de izquierda a derecha y sin los márgenes: (izquierda, derecha)."""
    start = px(MARGIN)
    flags = [any(differs(image.getpixel((x, y)), background) for y in range(top, bottom))
             for x in range(start, image.width - start)]
    return [(start + a, start + b) for a, b in runs(flags, gap)]


def main():
    if len(sys.argv) not in (2, 3):
        sys.exit(__doc__)
    image = Image.open(sys.argv[1]).convert("RGB")
    output = Path(sys.argv[2]) if len(sys.argv) == 3 else OUTPUT
    header = image.getpixel((image.width // 2, px(BAR_BOTTOM)))
    page = image.getpixel((5, image.height // 2))
    # Hasta dónde llega la cabecera a la altura del margen: las esquinas de abajo son redondas.
    header_bottom = next(y for y in range(px(BAR_BOTTOM), image.height)
                         if not differs(image.getpixel((px(MARGIN), y)), page, 3))
    draw = ImageDraw.Draw(image)

    def band(left, top, right, bottom):
        draw.rounded_rectangle((left, top, right - 1, bottom - 1), (bottom - top) / 2, fill=BAND)

    # Los días, en la barra, y la cabecera: el rótulo, el nombre, el resumen y el botón.
    draw.rectangle((0, 0, image.width, px(STATUS_BAR)), fill=header)
    draw.rectangle((image.width - px(CLOUD), 0, image.width, px(BAR_BOTTOM)), fill=header)
    parts = lines(image, px(STATUS_BAR), header_bottom, header, px(4))
    if len(parts) != 5:
        sys.exit(f"La cabecera tiene {len(parts)} líneas y deberían ser 5: ¿es una captura de Entrenar?")
    for index, (top, bottom) in enumerate(parts):
        # En los días y en el botón, cada forma por separado; en los textos, la línea entera.
        found = boxes(image, top, bottom, header, px(4) if index == 0 else image.width)
        draw.rectangle((found[0][0], top, found[-1][1] - 1, bottom - 1), fill=header)
        # La primera, desde el margen: las letras empiezan un poco más adentro.
        for left, right in [(px(MARGIN), found[0][1])] + found[1:]:
            band(left, top, right, bottom)

    # Los ejercicios, repetidos con la separación que hay entre los dos primeros.
    limit = image.height - px(TAB_BAR)
    title, *content = lines(image, header_bottom + px(4), limit, page, px(3))
    thumbnails = [top for top, bottom in content if abs(bottom - top - px(THUMBNAIL)) <= px(1)]
    if len(thumbnails) < 2:
        sys.exit("Hacen falta al menos dos ejercicios para medir la separación.")
    step = thumbnails[1] - thumbnails[0]
    line_y = next(top for top, bottom in content if bottom - top <= px(2))
    line = image.getpixel((image.width // 2, line_y))
    line_offset = line_y - thumbnails[0]
    draw.rectangle((0, title[1] + px(2), image.width, limit), fill=page)
    count = 0
    for index, (name, detail) in enumerate(ROWS):
        top = thumbnails[0] + index * step
        if top + px(THUMBNAIL) > limit:
            break
        if index:
            y = top - step + line_offset
            draw.rectangle((px(MARGIN), y, image.width - px(MARGIN) - 1, y + SCALE - 1), fill=line)
        draw.ellipse((px(MARGIN), top, px(MARGIN + THUMBNAIL) - 1, top + px(THUMBNAIL) - 1), fill=BAND)
        band(px(TEXT_X), top + px(8), px(TEXT_X + name), top + px(20))
        band(px(TEXT_X), top + px(29), px(TEXT_X + detail), top + px(39))
        count += 1
    image.save(output, optimize=True)
    print(f"{output}: {image.width}×{image.height}, {count} ejercicios")


if __name__ == "__main__":
    main()
