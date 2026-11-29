#!/usr/bin/env python3
"""Arma las imagenes de un evento de la App Store (In-App Event) cuando el evento no trae las suyas.

  tarjeta  1920x1080 (16:9)  -> la tarjeta del evento en la App Store
  detalle  1080x1920 (9:16)  -> la pagina de detalle del evento

Solo formas, colores, el titulo del evento y el logo de la app. NUNCA fotos de personas.
Colores: fondo #111A23 y naranja #E5532E (QF); en las apps Tukan el acento es el color de la app
(apps/<app>/app.json "color_fondo") si no es muy oscuro.

Uso:
  python3 herramientas/imagen_evento.py <app> "Titulo del evento" [carpeta_salida] ["descripcion corta"]
"""
import io
import json
import os
import sys

from PIL import Image, ImageDraw, ImageFont

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONDO = (0x11, 0x1A, 0x23)
NARANJA = (0xE5, 0x53, 0x2E)
BLANCO = (0xFF, 0xFF, 0xFF)
TAMANOS = {"tarjeta": (1920, 1080), "detalle": (1080, 1920)}
FUENTES = ["/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
           "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf",
           "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
           "/Library/Fonts/Arial Bold.ttf"]


def _hex(color):
    color = color.lstrip("#")
    return tuple(int(color[i:i + 2], 16) for i in (0, 2, 4))


def _config(app):
    try:
        with open(os.path.join(RAIZ, "apps", app, "app.json"), encoding="utf-8") as f:
            return json.load(f)
    except (FileNotFoundError, ValueError):
        return {}


def acento_de(app):
    """Naranja QF para las apps QF; en Tukan el color de la app si se ve sobre fondo oscuro."""
    if app.startswith("qf"):
        return NARANJA
    cfg = _config(app)
    try:
        c = _hex(cfg.get("color_fondo", ""))
    except ValueError:
        return NARANJA
    luz = 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]
    return c if luz > 70 else NARANJA


def _fuente(tam):
    for ruta in FUENTES:
        if os.path.exists(ruta):
            return ImageFont.truetype(ruta, tam)
    try:
        return ImageFont.load_default(size=tam)
    except TypeError:  # Pillow viejo
        return ImageFont.load_default()


def _partir(dibujo, texto, fuente, ancho_max):
    palabras, lineas, actual = texto.split(), [], ""
    for p in palabras:
        prueba = (actual + " " + p).strip()
        if dibujo.textlength(prueba, font=fuente) <= ancho_max or not actual:
            actual = prueba
        else:
            lineas.append(actual)
            actual = p
    if actual:
        lineas.append(actual)
    return lineas


def _titulo(dibujo, texto, ancho_max, alto_max, tam_inicial):
    """Busca el tamano de letra mas grande en que el titulo cabe (max 4 lineas)."""
    tam = tam_inicial
    while tam > 28:
        f = _fuente(tam)
        lineas = _partir(dibujo, texto, f, ancho_max)
        alto = len(lineas) * int(tam * 1.18)
        if len(lineas) <= 4 and alto <= alto_max and all(dibujo.textlength(l, font=f) <= ancho_max for l in lineas):
            return f, lineas, tam
        tam -= 4
    f = _fuente(28)
    return f, _partir(dibujo, texto, f, ancho_max)[:4], 28


def _logo(app, lado, acento):
    """Icono de la app (apps/<app>/icono.png) con esquinas redondeadas; si no hay, un monograma."""
    ruta = os.path.join(RAIZ, "apps", app, "icono.png")
    if os.path.exists(ruta):
        ico = Image.open(ruta).convert("RGB").resize((lado, lado), Image.LANCZOS)
    else:
        ico = Image.new("RGB", (lado, lado), acento)
        d = ImageDraw.Draw(ico)
        cfg = _config(app)
        nombre = cfg.get("nombre_corto") or cfg.get("nombre") or app
        letras = "QF" if app.startswith("qf") else "".join(w[0] for w in nombre.split()[:2]).upper()
        f = _fuente(int(lado * 0.42))
        an = d.textlength(letras, font=f)
        d.text(((lado - an) / 2, lado * 0.26), letras, font=f, fill=BLANCO)
    mascara = Image.new("L", (lado, lado), 0)
    ImageDraw.Draw(mascara).rounded_rectangle((0, 0, lado - 1, lado - 1), radius=int(lado * 0.22), fill=255)
    return ico, mascara


def generar(app, titulo, tipo, subtitulo=None):
    """Devuelve los bytes PNG (RGB, sin transparencia) de la imagen 'tarjeta' o 'detalle'."""
    ancho, alto = TAMANOS[tipo]
    acento = acento_de(app)
    im = Image.new("RGB", (ancho, alto), FONDO)
    d = ImageDraw.Draw(im)
    # Franjas diagonales y circulos de acento (solo formas)
    paso = max(ancho, alto) // 9
    tenue = tuple(int(c * 0.10 + f * 0.90) for c, f in zip(acento, FONDO))
    for i in range(-alto, ancho + alto, paso):
        d.polygon([(i, alto), (i + paso // 3, alto), (i + paso // 3 + alto, 0), (i + alto, 0)], fill=tenue)
    r = int(min(ancho, alto) * 0.55)
    if tipo == "detalle":
        r = int(ancho * 0.48)
    cx, cy = (int(ancho * 0.86), int(alto * 0.18)) if tipo == "tarjeta" else (int(ancho * 0.92), int(alto * 0.07))
    d.ellipse((cx - r, cy - r, cx + r, cy + r), outline=acento, width=max(8, r // 18))
    r2 = int(r * 0.62)
    d.ellipse((cx - r2, cy - r2, cx + r2, cy + r2), outline=tuple(int(c * 0.5 + f * 0.5) for c, f in zip(acento, FONDO)),
              width=max(6, r2 // 18))
    margen = int(min(ancho, alto) * 0.08)
    cfg = _config(app)
    nombre_app = cfg.get("nombre") or app
    sub = subtitulo if subtitulo and subtitulo != nombre_app else ""
    if tipo == "tarjeta":
        lado = int(alto * 0.16)
        y_logo = alto - margen - lado
        area = (margen, int(alto * 0.20), int(ancho * 0.52), int(alto * 0.50))
    else:
        lado = int(ancho * 0.20)
        y_logo = alto - margen - lado - int(alto * 0.04)
        area = (margen, int(alto * 0.34), ancho - 2 * margen, int(alto * 0.36))
    # Barra de acento y titulo
    x, y, an_max, al_max = area
    if sub:
        # deja sitio para 2 lineas de subtitulo antes del logo
        al_max = min(al_max, y_logo - y - int(min(ancho, alto) * 0.20))
    d.rectangle((x, y - int(margen * 0.55), x + int(margen * 1.6), y - int(margen * 0.40)), fill=acento)
    f, lineas, tam = _titulo(d, titulo, an_max, al_max, int(min(ancho, alto) * 0.13))
    for i, linea in enumerate(lineas):
        d.text((x, y + i * int(tam * 1.18)), linea, font=f, fill=BLANCO)
    if sub:
        fsub = _fuente(int(min(ancho, alto) * 0.045))
        y_sub = y + len(lineas) * int(tam * 1.18) + int(tam * 0.30)
        for j, linea in enumerate(_partir(d, sub, fsub, an_max)[:2]):
            d.text((x, y_sub + j * int(min(ancho, alto) * 0.056)), linea, font=fsub, fill=acento)
    ico, mascara = _logo(app, lado, acento)
    im.paste(ico, (margen, y_logo), mascara)
    fnom = _fuente(int(lado * 0.34))
    d.text((margen + lado + int(lado * 0.25), y_logo + int(lado * 0.30)), nombre_app, font=fnom, fill=BLANCO)
    salida = io.BytesIO()
    im.save(salida, "PNG", optimize=True)
    return salida.getvalue()


if __name__ == "__main__":
    if len(sys.argv) < 3:
        print(__doc__)
        sys.exit(2)
    app, titulo = sys.argv[1], sys.argv[2]
    carpeta = sys.argv[3] if len(sys.argv) > 3 else "."
    subt = sys.argv[4] if len(sys.argv) > 4 else None
    os.makedirs(carpeta, exist_ok=True)
    for tipo in TAMANOS:
        ruta = os.path.join(carpeta, "%s_%s.png" % (app, tipo))
        with open(ruta, "wb") as fh:
            fh.write(generar(app, titulo, tipo, subt))
        print(ruta)
