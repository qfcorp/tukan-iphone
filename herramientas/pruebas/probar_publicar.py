#!/usr/bin/env python3
"""Pruebas de herramientas/publicar_app_store.py (sin red): PIN del portal de padres y marcas de las notas del revisor.

  python3 herramientas/pruebas/probar_publicar.py
"""
import json
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(AQUI))
import publicar_app_store as p  # noqa: E402

FALLOS = []


def chequear(nombre, cond):
    print(("ok   " if cond else "FALLA ") + nombre)
    if not cond:
        FALLOS.append(nombre)


def con_clave(valor, f):
    anterior = os.environ.pop("REVISOR_CLAVE", None)
    if valor is not None:
        os.environ["REVISOR_CLAVE"] = valor
    try:
        return f()
    finally:
        os.environ.pop("REVISOR_CLAVE", None)
        if anterior is not None:
            os.environ["REVISOR_CLAVE"] = anterior


# regla del PIN (igual que el servidor): ultimos 6 digitos si hay 4 o mas, si no "2580"
chequear("pin: ultimos 6 digitos", p.pin_padres("Abc1234567xyz89") == "456789")
chequear("pin: justo 6 digitos", p.pin_padres("a123456b") == "123456")
chequear("pin: 4 digitos", p.pin_padres("x1y2z3w4") == "1234")
chequear("pin: 5 digitos", p.pin_padres("12345") == "12345")
chequear("pin: menos de 4 digitos -> 2580", p.pin_padres("abc12def3") == "2580")
chequear("pin: sin digitos -> 2580", p.pin_padres("sinnumeros") == "2580")
chequear("pin: vacia -> 2580", p.pin_padres("") == "2580" and p.pin_padres(None) == "2580")

ficha = json.load(open(os.path.join(p.PUB, "fichas", "tuacademia.json"), encoding="utf-8"))
notas0 = ficha["notas_revisor"]
f = dict(ficha, video_revisor="https://ejemplo.test/video")
n = con_clave("Zz9876543210", lambda: p.poner_marcas_revisor(notas0, f))
chequear("marcas: cedula", "0999999999" in n and "{padre_cedula}" not in n)
chequear("marcas: pin (ultimos 6)", "Clave (PIN): 543210" in n and "{padre_pin}" not in n)
chequear("marcas: profesor", "profesor.revisor@tukanec.com" in n and "{profesor_usuario}" not in n)
chequear("marcas: video", "https://ejemplo.test/video" in n and "{video}" not in n)
chequear("marcas: la clave completa no sale en las notas", "Zz9876543210" not in n)
chequear("marcas: caben en 4000 caracteres", len(n) <= 4000)
chequear("marcas: menciona las 3 entradas",
         all(t in n for t in ("Ingresar (academia y profesores)", "Soy padre o madre: portal de padres", "Ver academias")))

try:
    con_clave(None, lambda: p.poner_marcas_revisor(notas0, f))
    chequear("sin REVISOR_CLAVE -> NoLista", False)
except p.NoLista as e:
    chequear("sin REVISOR_CLAVE -> NoLista", "REVISOR_CLAVE" in str(e))
try:
    con_clave("", lambda: p.poner_marcas_revisor(notas0, f))
    chequear("REVISOR_CLAVE vacia -> NoLista", False)
except p.NoLista:
    chequear("REVISOR_CLAVE vacia -> NoLista", True)

# notas sin {padre_pin}: no exigen REVISOR_CLAVE
chequear("sin {padre_pin} no pide clave", con_clave(None, lambda: p.poner_marcas_revisor("hola {padre_cedula}", {})) == "hola 0999999999")
try:
    con_clave("x1234", lambda: p.poner_marcas_revisor("{video}", {}))
    chequear("sin video -> NoLista", False)
except p.NoLista:
    chequear("sin video -> NoLista", True)

# fichas en otros idiomas (TuBroadcast en ingles, 22 dic 2026): Apple de mentira, sin red
tb = json.load(open(os.path.join(p.PUB, "fichas", "tubroadcast.json"), encoding="utf-8"))
en = tb["otros_idiomas"]["en-US"]
llamadas = []


def pedir_falso(metodo, ruta, cuerpo=None):
    llamadas.append((metodo, ruta, cuerpo))
    return (201 if metodo == "POST" else 200), {"data": {"id": "nuevo"}}


pedir_real, p.pedir = p.pedir, pedir_falso
try:
    p.poner_nombres_idiomas("info1", [], tb)
    m, ruta, c = llamadas.pop()
    chequear("en-US: crea nombre y subtitulo", m == "POST" and ruta == "/v1/appInfoLocalizations"
             and c["data"]["attributes"]["locale"] == "en-US" and c["data"]["attributes"]["name"] == en["nombre"]
             and c["data"]["relationships"]["appInfo"]["data"]["id"] == "info1")
    p.poner_nombres_idiomas("info1", [{"id": "l9", "attributes": {"locale": "en-US"}}], tb)
    m, ruta, c = llamadas.pop()
    chequear("en-US: si ya existe lo cambia (sin mandar locale)", m == "PATCH" and ruta.endswith("/l9")
             and "locale" not in c["data"]["attributes"])
    p.poner_textos_idiomas({"id": "v1"}, "1.0.3", [], tb)
    m, ruta, c = llamadas.pop()
    chequear("en-US: crea los textos de la version", m == "POST" and ruta == "/v1/appStoreVersionLocalizations"
             and c["data"]["attributes"]["description"] == en["descripcion"] and c["data"]["attributes"]["whatsNew"])
    p.poner_nombres_idiomas("info1", [], ficha)
    p.poner_textos_idiomas({"id": "v1"}, "1", [], ficha)
    chequear("sin otros_idiomas no llama a Apple", not llamadas)
finally:
    p.pedir = pedir_real
try:
    p.otros_idiomas({"otros_idiomas": {"en-US": dict(en, nombre="x" * 31)}})
    chequear("nombre muy largo -> NoLista", False)
except p.NoLista:
    chequear("nombre muy largo -> NoLista", True)

if FALLOS:
    print("\n%d FALLAS" % len(FALLOS))
    sys.exit(1)
print("\nTODO BIEN")
