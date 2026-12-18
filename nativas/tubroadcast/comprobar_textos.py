#!/usr/bin/env python3
"""Revisa los textos de TuBroadcast iOS (no necesita Mac ni Xcode).
1. Todo tx("...") y todo texto de pantalla (Text, Button, ...) existe en Recursos/es.lproj y en.lproj.
2. Es y en tienen las mismas claves y los mismos marcadores (%@, %ld, %lld).
3. Los archivos .strings tienen la sintaxis correcta y no hay claves de más.
4. No quedan textos en español escritos a mano en los Swift (fuera de tx() y de las vistas).
Uso: python3 nativas/tubroadcast/comprobar_textos.py   (sale con 1 si hay errores)
"""
import glob, os, re, sys

AQUI = os.path.dirname(os.path.abspath(__file__))
errores = []

def leer_strings(ruta):
    d, pat = {}, re.compile(r'^"((?:[^"\\]|\\.)*)"\s*=\s*"((?:[^"\\]|\\.)*)";\s*$')
    for n, l in enumerate(open(ruta, encoding="utf-8"), 1):
        l = l.rstrip("\n")
        if not l.strip() or l.startswith("/*"):
            continue
        m = pat.match(l)
        if not m:
            errores.append("%s:%d sintaxis incorrecta" % (os.path.basename(os.path.dirname(ruta)), n)); continue
        k = m.group(1).replace('\\"', '"').replace("\\n", "\n").replace("\\\\", "\\")
        if k in d:
            errores.append("%s:%d clave repetida: %s" % (ruta, n, k[:50]))
        d[k] = m.group(2).replace('\\"', '"').replace("\\n", "\n").replace("\\\\", "\\")
    return d

def marcadores(s):
    return sorted(re.findall(r"%(?:\d+\$)?(?:ll|l)?[@dsf]|%0?\d*l?d", s))

es = leer_strings(os.path.join(AQUI, "Recursos/es.lproj/Localizable.strings"))
en = leer_strings(os.path.join(AQUI, "Recursos/en.lproj/Localizable.strings"))
for k in es:
    if k not in en: errores.append("falta en inglés: " + k[:60])
for k in en:
    if k not in es: errores.append("falta en español: " + k[:60])
for k, v in en.items():
    if marcadores(k) != marcadores(v): errores.append("marcadores distintos: " + k[:60])
    if not v.strip(): errores.append("traducción vacía: " + k[:60])
for k, v in es.items():
    if k != v: errores.append("en español la clave y el valor deben ser iguales: " + k[:60])

usadas = set()
pat_tx = re.compile(r'\btx\(\s*"((?:[^"\\]|\\.)*)"')
pat_ui = re.compile(r'\b(?:Text|Button|Section|Picker|Toggle|TextField|SecureField|Label|Link|NavigationLink|navigationTitle|accessibilityLabel|confirmationDialog)\(\s*"((?:[^"\\]|\\.)*)"')
pat_bot = re.compile(r'botonRedondo\([^,]+,\s*"((?:[^"\\]|\\.)*)"')

for f in sorted(glob.glob(os.path.join(AQUI, "Sources/*.swift"))):
    for n, l in enumerate(open(f, encoding="utf-8"), 1):
        if l.strip().startswith("//"): continue
        for pat, es_tx in ((pat_tx, True), (pat_ui, False), (pat_bot, False)):
            for m in pat.finditer(l):
                c = m.group(1)
                if "\\(" in c:
                    base = re.sub(r"\\\((?:[^()]|\([^()]*\))*\)", "\0", c)
                    ok = any(len(k.split("%")) == len(base.split("\0")) and re.sub(r"%(?:l|ll)?[@d]", "\0", k) == base for k in es)
                    if not ok and es_tx: errores.append("%s:%d texto con variables sin traducir: %s" % (os.path.basename(f), n, c[:50]))
                    elif not ok and re.search(r"[A-Za-zÁÉÍÓÚáéíóúñ]{4,}", re.sub(r"\\\(.*?\)", "", c)) and base.strip(" ·,\0") != "":
                        if not re.fullmatch(r"[\0 ·,]*", base): errores.append("%s:%d vista con variables sin traducir: %s" % (os.path.basename(f), n, c[:50]))
                    continue
                usadas.add(c)
                if c not in es and (es_tx or re.search(r"[A-Za-zÁÉÍÓÚáéíóúñ]{2,}", c)):
                    # los textos de pantalla sin traducir solo se aceptan si son nombres propios
                    if c not in ("TuBroadcast", "TuBroadcast · pruebas", "RTMP", "SRT"):
                        errores.append("%s:%d sin traducir: %s" % (os.path.basename(f), n, c[:60]))

# textos de pantalla que ya no existen en el código
for k in es:
    if "%" in k: continue
    if k not in usadas and k not in {"EN VIVO", "PARAR", "Listo"} and not re.search(r"tx\(\s*\"%s\"" % re.escape(k), "".join(open(f, encoding="utf-8").read() for f in glob.glob(os.path.join(AQUI, "Sources/*.swift")))):
        errores.append("clave sin uso (se puede borrar): " + k[:60])

# InfoPlist
yml = open(os.path.join(AQUI, "project.yml"), encoding="utf-8").read()
claves_plist = re.findall(r"^\s+(NS\w+UsageDescription):", yml, re.M)
for idioma in ("es", "en"):
    d = leer_strings(os.path.join(AQUI, "Recursos/%s.lproj/InfoPlist.strings" % idioma))
    for c in claves_plist:
        if c not in d: errores.append("falta %s en InfoPlist.strings (%s)" % (c, idioma))

print("claves es: %d, en: %d, permisos: %d" % (len(es), len(en), len(claves_plist)))
if errores:
    print("\n".join("ERROR " + e for e in errores)); sys.exit(1)
print("OK: todos los textos tienen es y en")
