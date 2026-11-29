#!/usr/bin/env python3
"""Crecimiento y marketing en la App Store, automatizado (todas las apps).

Uso:
  python3 herramientas/marketing_app_store.py seco     [apps]   # solo muestra lo que haria (no escribe en Apple)
  python3 herramientas/marketing_app_store.py publicar [apps]   # publica lo aprobado
  python3 herramientas/marketing_app_store.py estado   [apps]   # como va cada evento y pagina en Apple

  apps: lista separada por comas; vacio o "todas" = todas las que tienen publicacion/marketing/<app>.json;
        "remotas" = solo las que tienen fuente remota (QF Deportes).

Que hace, por app (publicacion/marketing/<app>.json):
  - Texto promocional (<= 170): PATCH en la localizacion es-MX / es-ES de la version A LA VENTA (sin version nueva).
  - Eventos dentro de la app (In-App Events): crea/actualiza el evento, su texto en espanol y sus 2 imagenes
    (tarjeta 16:9 y detalle 9:16; si no trae, las arma herramientas/imagen_evento.py) y los envia a revision
    en un envio SOLO de marketing (nunca junto con una version de la app).
  - Paginas de producto personalizadas: pagina + version + texto + capturas (+ palabras clave) y a revision.

REGLA: lo del archivo local solo se publica si tiene "aprobado": true (lo pone Claude cuando Dimitry dice si).
Lo que llega de la fuente remota (panel de qfproducciones.com) ya viene aprobado por Dimitry.

Idempotente: publicacion/marketing/estado/<app>.json guarda id propio -> id de Apple y una huella de lo enviado.

Secretos (variables): ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_P8 (como publicar_app_store.py) y QF_MARKETING_TOKEN
(fuente remota de QF Deportes; si falta, se salta con aviso). Nunca se imprimen.
"""
import datetime
import hashlib
import io
import json
import os
import re
import sys
import urllib.error
import urllib.parse
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import asc  # noqa: E402
from asc import error_corto  # noqa: E402

try:
    from zoneinfo import ZoneInfo
    ZONA = ZoneInfo("America/Guayaquil")
except Exception:  # noqa: BLE001  (sin base de zonas: Ecuador no tiene horario de verano)
    ZONA = datetime.timezone(datetime.timedelta(hours=-5))

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PUB = os.path.join(RAIZ, "publicacion")
MKT = os.path.join(PUB, "marketing")
EST = os.path.join(MKT, "estado")
IDIOMA = "es-MX"
IDIOMAS_PROMO = ("es-MX", "es-ES")
TIPO_CAPTURA = "APP_IPHONE_67"

# Limites de Apple (ver docs/MARKETING_APP_STORE.md)
LIM = {"nombre": 30, "descripcion_corta": 50, "descripcion_larga": 120, "referencia": 64,
       "texto_promocional": 170, "nombre_pagina": 64}
BADGES = {"LIVE_EVENT", "PREMIERE", "CHALLENGE", "COMPETITION", "NEW_SEASON", "MAJOR_UPDATE", "SPECIAL_EVENT"}
PRIORIDADES = {"HIGH", "NORMAL"}
PROPOSITOS = {"APPROPRIATE_FOR_ALL_USERS", "ATTRACT_NEW_USERS", "KEEP_ACTIVE_USERS_INFORMED",
              "BRING_BACK_LAPSED_USERS"}
DURACION_MIN = datetime.timedelta(minutes=15)
DURACION_MAX = datetime.timedelta(days=31)
ANTES_MAX = datetime.timedelta(days=14)        # se puede mostrar hasta 14 dias antes de empezar
AVISO_REVISION = datetime.timedelta(hours=48)  # menos de esto: puede que Apple no alcance a revisar
MAX_APROBADOS = 15                              # eventos aprobados por app a la vez
IMAGENES = {"EVENT_CARD": ("imagen_tarjeta", "tarjeta", (1920, 1080)),
            "EVENT_DETAILS_PAGE": ("imagen_detalle", "detalle", (1080, 1920))}
MAX_DESCARGA = 25 * 1024 * 1024
ID_VALIDO = re.compile(r"^[A-Za-z0-9][A-Za-z0-9_.-]{0,39}$")
# Precios o planes de Tukan: no van (solo TuBroadcast y EN VIVO venden con compras de Apple)
PRECIOS = re.compile(r"(\$|\busd\b|\bd[oó]lar|\bprecio|\bplan(es)?\b|\bplux\b|\bsuscrip|\bmensualidad|"
                     r"\bal mes\b|\bpor mes\b|\bal a[nñ]o\b|\bc[oó]digo de activaci|\bpago con tarjeta|\bcuesta\b)",
                     re.IGNORECASE)
COMPRAS_APPLE = {"tubroadcast", "envivo"}

# Fuente remota: el panel admin de qfproducciones.com publica "lo que viene" (contrato v1)
FUENTES = {
    "qfdeportes": {
        "url": "https://qfproducciones.com/api/appstore_marketing.php",
        "estado": "https://qfproducciones.com/api/appstore_estado.php",
        "hosts": ("qfproducciones.com", "www.qfproducciones.com"),
    },
}
TOKEN_VAR = "QF_MARKETING_TOKEN"

# Estado de Apple -> estado para el panel
A_PANEL = {"DRAFT": "creado", "READY_FOR_REVIEW": "creado", "WAITING_FOR_REVIEW": "enviado a revision",
           "IN_REVIEW": "enviado a revision", "REJECTED": "rechazado", "ACCEPTED": "aprobado",
           "APPROVED": "aprobado", "PUBLISHED": "aprobado", "PAST": "aprobado", "ARCHIVED": "aprobado",
           "PREPARE_FOR_SUBMISSION": "creado", "REPLACED_WITH_NEW_VERSION": "aprobado"}
EDITABLE_EVENTO = {"DRAFT", "READY_FOR_REVIEW", "REJECTED"}
PARA_ENVIAR_EVENTO = {"DRAFT", "REJECTED", "READY_FOR_REVIEW"}
EDITABLE_PAGINA = {"PREPARE_FOR_SUBMISSION", "REJECTED", "READY_FOR_REVIEW"}


# ---------------------------------------------------------------- utilidades

def leer(ruta, defecto):
    try:
        with open(ruta, encoding="utf-8") as f:
            return json.load(f)
    except FileNotFoundError:
        return defecto


def guardar(ruta, datos):
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    with open(ruta, "w", encoding="utf-8") as f:
        json.dump(datos, f, ensure_ascii=False, indent=2)
        f.write("\n")


def ahora():
    return datetime.datetime.now(datetime.timezone.utc)


def fecha_iso(d):
    return d.astimezone(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def leer_fecha(texto):
    """ISO 8601; sin zona = hora de Ecuador (America/Guayaquil)."""
    if not isinstance(texto, str) or not texto:
        raise ValueError("falta la fecha")
    d = datetime.datetime.fromisoformat(texto.replace("Z", "+00:00"))
    if d.tzinfo is None:
        d = d.replace(tzinfo=ZONA)
    return d


def huella(datos):
    return hashlib.sha1(json.dumps(datos, sort_keys=True, ensure_ascii=False).encode()).hexdigest()[:16]


class ErrorApple(RuntimeError):
    pass


def ok(st, r, que):
    if st not in (200, 201, 204):
        raise ErrorApple("%s (%s): %s" % (que, st, error_corto(r)))
    return r


def http_json(metodo, url, token, cuerpo=None, timeout=30):
    """Pide al panel de QF. Devuelve (codigo, json o None). El token va solo en la cabecera (nunca se imprime)."""
    datos = json.dumps(cuerpo, ensure_ascii=False).encode() if cuerpo is not None else None
    req = urllib.request.Request(url, data=datos, method=metodo, headers={
        "Authorization": "Bearer " + token, "Accept": "application/json",
        "Content-Type": "application/json", "User-Agent": "TukanMarketing/1.0"})
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
            texto = r.read(2 * 1024 * 1024).decode("utf-8", "replace")
            try:
                return r.status, json.loads(texto) if texto.strip() else None
            except ValueError:
                return r.status, None
    except urllib.error.HTTPError as e:
        return e.code, None
    except (urllib.error.URLError, OSError, ValueError) as e:
        return 0, {"error": str(getattr(e, "reason", e))[:200]}


def descargar(url):
    """Baja una imagen (solo https, max 25 MB)."""
    req = urllib.request.Request(url, headers={"User-Agent": "TukanMarketing/1.0"})
    with urllib.request.urlopen(req, timeout=60) as r:
        datos = r.read(MAX_DESCARGA + 1)
    if len(datos) > MAX_DESCARGA:
        raise ValueError("la imagen pesa mas de 25 MB")
    return datos


# ---------------------------------------------------------------- validaciones

def errores_texto_promocional(texto, app):
    errores = []
    if not isinstance(texto, str) or not texto.strip():
        return ["texto promocional vacio"]
    if len(texto) > LIM["texto_promocional"]:
        errores.append("texto promocional de %d caracteres (maximo %d)" % (len(texto), LIM["texto_promocional"]))
    if app not in COMPRAS_APPLE and PRECIOS.search(texto):
        errores.append("el texto promocional habla de precios o planes (\"%s\"): Apple no lo permite en esta app"
                       % PRECIOS.search(texto).group(0))
    return errores


def errores_evento(ev, app):
    """Revisa un evento contra los limites de Apple. Devuelve lista de errores (vacia = bien)."""
    e = []
    eid = str(ev.get("id") or "")
    if not ID_VALIDO.match(eid):
        e.append("id invalido (%r): letras, numeros, - _ . y maximo 40" % eid)
    for campo in ("nombre", "descripcion_corta", "descripcion_larga"):
        valor = ev.get(campo)
        if ev.get("borrar"):
            continue
        if not isinstance(valor, str) or not valor.strip():
            e.append("falta %s" % campo)
        elif len(valor) > LIM[campo]:
            e.append("%s de %d caracteres (maximo %d)" % (campo, len(valor), LIM[campo]))
        elif PRECIOS.search(valor):
            e.append("%s habla de precios o planes (\"%s\"): Apple no deja poner precios en eventos"
                     % (campo, PRECIOS.search(valor).group(0)))
    if ev.get("borrar"):
        return e
    if ev.get("badge") not in BADGES:
        e.append("badge invalido (%r); usar: %s" % (ev.get("badge"), ", ".join(sorted(BADGES))))
    if not (ev.get("enlace") or "").startswith("https://"):
        e.append("falta enlace (https://...): Apple exige el enlace (deepLink) para mandar el evento a revision")
    if (ev.get("prioridad") or "NORMAL") not in PRIORIDADES:
        e.append("prioridad invalida (HIGH o NORMAL)")
    if (ev.get("proposito") or "APPROPRIATE_FOR_ALL_USERS") not in PROPOSITOS:
        e.append("proposito invalido")
    try:
        ini, fin = leer_fecha(ev.get("inicio")), leer_fecha(ev.get("fin"))
        if fin - ini < DURACION_MIN:
            e.append("el evento dura menos de 15 minutos (Apple pide minimo 15)")
        if fin - ini > DURACION_MAX:
            e.append("el evento dura mas de 31 dias (maximo de Apple)")
        if ev.get("publicar_desde"):
            pub = leer_fecha(ev["publicar_desde"])
            if pub > ini:
                e.append("publicar_desde es despues del inicio")
            if ini - pub > ANTES_MAX:
                e.append("publicar_desde mas de 14 dias antes del inicio (maximo de Apple)")
    except (ValueError, TypeError) as x:
        e.append("fecha invalida: %s" % x)
    enlace = ev.get("enlace")
    if enlace:
        p = urllib.parse.urlparse(str(enlace))
        if not p.scheme or (p.scheme in ("http", "https") and not p.netloc):
            e.append("enlace invalido (%s)" % enlace)
    ref = referencia(ev)
    if len(ref) > LIM["referencia"]:
        e.append("nombre de referencia muy largo")
    return e


def referencia(ev):
    """Nombre de referencia en Apple (<= 64, unico): empieza con el id propio para encontrarlo siempre."""
    return ("%s %s" % (ev.get("id", ""), ev.get("nombre") or "")).strip()[:LIM["referencia"]]


def errores_pagina(pag, app):
    e = []
    if not ID_VALIDO.match(str(pag.get("id") or "")):
        e.append("id invalido")
    nombre = pag.get("nombre")
    if not isinstance(nombre, str) or not nombre.strip():
        e.append("falta nombre")
    elif len(nombre) > LIM["nombre_pagina"]:
        e.append("nombre de %d caracteres (maximo %d)" % (len(nombre), LIM["nombre_pagina"]))
    if pag.get("texto_promocional"):
        e += errores_texto_promocional(pag["texto_promocional"], app)
    capturas = pag.get("capturas") or []
    if not capturas:
        e.append("sin capturas")
    for c in capturas:
        if not os.path.isfile(ruta_captura(app, c)):
            e.append("no existe la captura %s en publicacion/capturas/%s/" % (c, app))
    return e


def ruta_captura(app, nombre):
    base = os.path.realpath(os.path.join(PUB, "capturas", app))
    ruta = os.path.realpath(os.path.join(base, str(nombre)))
    return ruta if ruta.startswith(base + os.sep) else os.path.join(base, "__fuera__")


# ---------------------------------------------------------------- archivos y fuente remota

def apps_con_marketing():
    if not os.path.isdir(MKT):
        return []
    return sorted(f[:-5] for f in os.listdir(MKT) if f.endswith(".json"))


def cargar_local(app):
    datos = leer(os.path.join(MKT, app + ".json"), None)
    if datos is None:
        return {"app": app, "aprobado": False, "texto_promocional": None, "eventos": [], "paginas_personalizadas": []}
    return datos


def fuente_remota(app):
    """Devuelve (datos, aviso). datos=None si no hay fuente, falta el token o la fuente fallo."""
    fuente = FUENTES.get(app)
    if not fuente:
        return None, None
    token = os.environ.get(TOKEN_VAR, "").strip()
    if not token:
        return None, "aviso: falta el secreto %s: se salta la fuente remota" % TOKEN_VAR
    st, datos = http_json("GET", fuente["url"], token)
    if st != 200 or not isinstance(datos, dict):
        detalle = (datos or {}).get("error") if isinstance(datos, dict) else None
        return None, "aviso: la fuente remota no respondio bien (%s%s): se sigue sin ella" % (
            st or "sin conexion", ", " + detalle if detalle else "")
    if datos.get("version") != 1 or datos.get("app") != app:
        return None, "aviso: la fuente remota mando otra version o app (%r, %r): se ignora" % (
            datos.get("version"), datos.get("app"))
    if not isinstance(datos.get("eventos", []), list):
        return None, "aviso: la fuente remota mando eventos que no son lista: se ignora"
    return datos, None


def combinar(app, local, remoto, vista_previa=False):
    """Arma el plan: lo local solo si aprobado; lo remoto siempre (ya lo aprobo Dimitry en su panel).
    vista_previa (solo modo seco): incluye tambien el borrador sin aprobar, marcado "borrador", para ver que haria."""
    plan = {"texto_promocional": None, "eventos": [], "paginas": [], "avisos": []}
    aprobado = local.get("aprobado") is True
    if aprobado or vista_previa:
        etiqueta = "local" if aprobado else "borrador"
        if local.get("texto_promocional"):
            plan["texto_promocional"] = (local["texto_promocional"], etiqueta)
        for ev in local.get("eventos") or []:
            plan["eventos"].append((ev, etiqueta))
        for pag in local.get("paginas_personalizadas") or []:
            plan["paginas"].append((pag, etiqueta))
    if not aprobado:
        n = (len(local.get("eventos") or []), len(local.get("paginas_personalizadas") or []),
             "si" if local.get("texto_promocional") else "no")
        if any((n[0], n[1], local.get("texto_promocional"))):
            plan["avisos"].append("borrador SIN aprobar (\"aprobado\": false): no se publica nada local "
                                  "(%d eventos, %d paginas, texto promocional: %s)%s"
                                  % (n + ("; vista previa de lo que haria si se aprueba:" if vista_previa else "",)))
    if remoto:
        if remoto.get("texto_promocional"):
            plan["texto_promocional"] = (remoto["texto_promocional"], "remoto")
        ids_remotos = set()
        for ev in remoto.get("eventos") or []:
            if isinstance(ev, dict):
                ids_remotos.add(str(ev.get("id")))
        plan["eventos"] = [(e, o) for e, o in plan["eventos"] if str(e.get("id")) not in ids_remotos]
        for ev in remoto.get("eventos") or []:
            if isinstance(ev, dict):
                plan["eventos"].append((ev, "remoto"))
    return plan


# ---------------------------------------------------------------- trabajo por app

class Trabajo:
    def __init__(self, app, modo):
        self.app = app
        self.modo = modo
        self.seco = modo == "seco"
        self.estado = leer(os.path.join(EST, app + ".json"), {})
        self.estado.setdefault("eventos", {})
        self.estado.setdefault("paginas", {})
        self.resultados = []          # para el panel de QF
        self.para_revision = []       # (relacion, id_apple, id_propio, tipo)
        self.texto_estado = "sin cambios"
        self.aid = None
        self._territorios = None
        self._eventos_apple = None
        self.errores = 0

    # -- salida
    def decir(self, texto):
        print("   " + texto)

    def resultado(self, eid, estado, mensaje, apple_id="", apple_estado="", cuenta=True):
        if estado == "error" and cuenta:
            self.errores += 1
        self.resultados.append({"id": eid, "estado": estado, "mensaje": mensaje, "apple_id": apple_id or "",
                                "apple_estado": apple_estado or ""})
        print("   [%s] %s: %s" % (estado, eid, mensaje))

    # -- Apple
    def pedir(self, metodo, ruta, cuerpo=None):
        """Unica puerta a Apple. En modo seco solo deja leer (GET): nunca escribe."""
        if self.seco and metodo != "GET":
            raise RuntimeError("modo seco: no se escribe en Apple (%s %s)" % (metodo, ruta.split("?")[0]))
        return asc.pedir(metodo, ruta, cuerpo)

    def leer(self, ruta, que):
        st, r = self.pedir("GET", ruta)
        return ok(st, r, que)

    def escribir(self, metodo, ruta, cuerpo, que):
        st, r = self.pedir(metodo, ruta, cuerpo)
        return ok(st, r, que)

    def app_id(self, local):
        if local.get("apple_id"):
            return str(local["apple_id"])
        ficha = leer(os.path.join(PUB, "fichas", self.app + ".json"), {})
        if not ficha.get("bundle_id"):
            raise ErrorApple("no tiene ficha ni apple_id")
        r = self.leer("/v1/apps?filter[bundleId]=" + ficha["bundle_id"], "buscar app")
        if not r.get("data"):
            raise ErrorApple("no existe en App Store Connect")
        return r["data"][0]["id"]

    def version_a_la_venta(self):
        r = self.leer("/v1/apps/%s/appStoreVersions?filter[platform]=IOS&limit=20" % self.aid, "leer versiones")
        for v in r.get("data", []):
            a = v["attributes"]
            if a.get("appVersionState") == "READY_FOR_DISTRIBUTION" or a.get("appStoreState") == "READY_FOR_SALE":
                return v
        return None

    def territorios(self):
        """Paises donde esta la app (los mismos para el evento)."""
        if self._territorios is not None:
            return self._territorios
        lista = []
        st, r = self.pedir("GET", "/v1/apps/%s/appAvailabilityV2" % self.aid)
        if st == 200 and r.get("data"):
            url = "/v2/appAvailabilities/%s/territoryAvailabilities?include=territory&limit=200" % r["data"]["id"]
            while url:
                r2 = self.leer(url, "leer paises de la app")
                for ta in r2.get("data", []):
                    terr = ((ta.get("relationships") or {}).get("territory") or {}).get("data") or {}
                    if ta["attributes"].get("available") and terr.get("id"):
                        lista.append(terr["id"])
                url = (r2.get("links") or {}).get("next")
        if not lista:
            raise ErrorApple("no pude leer los paises de la app")
        self._territorios = sorted(lista)
        return self._territorios

    def eventos_apple(self):
        if self._eventos_apple is None:
            r = self.leer("/v1/apps/%s/appEvents?limit=200" % self.aid, "leer eventos")
            self._eventos_apple = r.get("data", [])
        return self._eventos_apple

    # ------------------------------------------------------------ texto promocional
    def texto_promocional(self, texto, origen):
        errores = errores_texto_promocional(texto, self.app)
        if errores:
            self.decir("texto promocional (%s): ERROR %s" % (origen, "; ".join(errores)))
            self.texto_estado = "error"
            self.errores += 1
            return
        v = self.version_a_la_venta()
        if not v:
            self.decir("texto promocional: la app no tiene version a la venta: se pondra con la proxima version")
            self.texto_estado = "error"
            return
        r = self.leer("/v1/appStoreVersions/%s/appStoreVersionLocalizations" % v["id"], "leer textos")
        locs = [l for l in r.get("data", []) if l["attributes"].get("locale") in IDIOMAS_PROMO]
        if not locs:
            self.decir("texto promocional: la version a la venta no tiene texto en es-MX ni es-ES")
            self.texto_estado = "error"
            self.errores += 1
            return
        cambio = False
        for loc in locs:
            if (loc["attributes"].get("promotionalText") or "") == texto:
                continue
            cambio = True
            if self.seco:
                self.decir("[seco] cambiaria el texto promocional (%s, version %s): %s"
                           % (loc["attributes"]["locale"], v["attributes"].get("versionString"), texto))
                continue
            try:
                self.escribir("PATCH", "/v1/appStoreVersionLocalizations/" + loc["id"], {"data": {
                    "type": "appStoreVersionLocalizations", "id": loc["id"],
                    "attributes": {"promotionalText": texto}}}, "texto promocional")
            except ErrorApple as x:
                self.decir("texto promocional: ERROR %s" % x)
                self.texto_estado = "error"
                self.errores += 1
                return
        if cambio:
            self.texto_estado = "actualizado"
            if not self.seco:
                self.decir("texto promocional actualizado (%s) en la version %s"
                           % (",".join(l["attributes"]["locale"] for l in locs), v["attributes"].get("versionString")))
                self.estado["texto_promocional"] = {"huella": huella(texto), "fecha": fecha_iso(ahora())}
        else:
            self.decir("texto promocional: sin cambios")

    # ------------------------------------------------------------ imagenes del evento
    def imagen(self, ev, origen, tipo_apple):
        """Devuelve (png_bytes, nota). Valida 16:9 / 9:16, quita transparencia y deja el tamano base."""
        from PIL import Image
        campo, tipo_gen, (ancho, alto) = IMAGENES[tipo_apple]
        fuente = ev.get(campo)
        nota = ""
        datos = None
        if fuente:
            try:
                datos = self._bajar_imagen(str(fuente), origen)
                im = Image.open(io.BytesIO(datos))
                im.load()
                w, h = im.size
                if abs((w / h) - (ancho / alto)) > 0.02 * (ancho / alto):
                    raise ValueError("mide %dx%d y debe ser %s (minimo %dx%d)" % (
                        w, h, "16:9" if ancho > alto else "9:16", ancho, alto))
                if im.mode != "RGB":
                    fondo = Image.new("RGB", im.size, (0x11, 0x1A, 0x23))
                    im = im.convert("RGBA")
                    fondo.paste(im, mask=im.split()[3])
                    im = fondo
                if im.size != (ancho, alto):
                    im = im.resize((ancho, alto), Image.LANCZOS)
                salida = io.BytesIO()
                im.save(salida, "PNG", optimize=True)
                return salida.getvalue(), ""
            except Exception as x:  # noqa: BLE001
                nota = "%s no sirve (%s): se usa la generada" % (campo, str(x)[:160])
        import imagen_evento
        return imagen_evento.generar(self.app, ev.get("nombre", ""), tipo_gen, ev.get("descripcion_corta")), nota

    def _bajar_imagen(self, fuente, origen):
        if fuente.startswith("http://"):
            raise ValueError("solo https")
        if fuente.startswith("https://"):
            host = (urllib.parse.urlparse(fuente).hostname or "").lower()
            permitidos = FUENTES.get(self.app, {}).get("hosts", ())
            if origen == "remoto" and host not in permitidos:
                raise ValueError("de la fuente remota solo se aceptan imagenes de %s" % ", ".join(permitidos))
            return descargar(fuente)
        ruta = os.path.realpath(os.path.join(RAIZ, fuente))
        if not ruta.startswith(RAIZ + os.sep) or not os.path.isfile(ruta):
            raise ValueError("no existe en el repo")
        with open(ruta, "rb") as f:
            return f.read()

    def subir_imagenes(self, loc_id, ev, origen, est, forzar=False):
        medios = est.setdefault("medios", {})
        notas = []
        for tipo_apple in IMAGENES:
            png, nota = self.imagen(ev, origen, tipo_apple)
            if nota:
                notas.append(nota)
            suma = hashlib.md5(png).hexdigest()
            if medios.get(tipo_apple) == suma and not forzar:
                continue
            r = self.leer("/v1/appEventLocalizations/%s/appEventScreenshots" % loc_id, "leer imagenes del evento")
            for viejo in r.get("data", []):
                if viejo["attributes"].get("appEventAssetType") == tipo_apple:
                    self.pedir("DELETE", "/v1/appEventScreenshots/" + viejo["id"])
            r = self.escribir("POST", "/v1/appEventScreenshots", {"data": {
                "type": "appEventScreenshots",
                "attributes": {"fileName": "%s_%s.png" % (ev["id"], tipo_apple.lower()), "fileSize": len(png),
                               "appEventAssetType": tipo_apple},
                "relationships": {"appEventLocalization": {"data": {
                    "type": "appEventLocalizations", "id": loc_id}}}}}, "reservar imagen del evento")
            sid = r["data"]["id"]
            asc.subir_archivo(r["data"]["attributes"]["uploadOperations"], png)
            self.escribir("PATCH", "/v1/appEventScreenshots/" + sid, {"data": {
                "type": "appEventScreenshots", "id": sid, "attributes": {"uploaded": True}}},
                "confirmar imagen del evento")
            medios[tipo_apple] = suma
        return notas

    # ------------------------------------------------------------ eventos
    def atributos_evento(self, ev, solo_fechas=False, actual=None):
        ini, fin = leer_fecha(ev["inicio"]), leer_fecha(ev["fin"])
        if ev.get("publicar_desde"):
            pub = leer_fecha(ev["publicar_desde"])
        else:
            pub = max(ini - ANTES_MAX, ahora() + datetime.timedelta(minutes=10))
        pub = min(pub, ini)
        # Evento ya visible en la App Store: se deja su fecha de publicacion (Apple no deja moverla al pasado)
        for horario in ((actual or {}).get("territorySchedules") or [])[:1]:
            try:
                previa = leer_fecha(horario.get("publishStart"))
                if previa <= ahora():
                    pub = previa
            except (ValueError, TypeError):
                pass
        horario = [{"territories": self.territorios(), "publishStart": fecha_iso(pub),
                    "eventStart": fecha_iso(ini), "eventEnd": fecha_iso(fin)}]
        attrs = {"territorySchedules": horario, "priority": ev.get("prioridad") or "NORMAL"}
        if not solo_fechas:
            attrs.update({"referenceName": referencia(ev), "badge": ev["badge"],
                          "deepLink": ev.get("enlace") or None, "primaryLocale": IDIOMA,
                          "purpose": ev.get("proposito") or "APPROPRIATE_FOR_ALL_USERS",
                          # Apple lo exige para mandar el evento a revision (29 nov 2026: ENTITY_ERROR.ATTRIBUTE.REQUIRED)
                          "purchaseRequirement": ev.get("requisito_compra") or "NO_COST_ASSOCIATED"})
        return attrs

    def textos_evento(self, ev):
        return {"name": ev["nombre"], "shortDescription": ev["descripcion_corta"],
                "longDescription": ev["descripcion_larga"]}

    def buscar_evento(self, eid, est):
        if est.get("apple_id"):
            st, r = self.pedir("GET", "/v1/appEvents/%s" % est["apple_id"])
            if st == 200 and r.get("data"):
                return r["data"]
            if st != 404:
                raise ErrorApple("leer evento (%s): %s" % (st, error_corto(r)))
        prefijo = eid + " "
        for e in self.eventos_apple():
            ref = e["attributes"].get("referenceName") or ""
            if ref == eid or ref.startswith(prefijo):
                return e
        return None

    def localizacion_evento(self, apple_id):
        r = self.leer("/v1/appEvents/%s/localizations" % apple_id, "leer textos del evento")
        return next((l for l in r.get("data", []) if l["attributes"].get("locale") == IDIOMA), None)

    def poner_textos_evento(self, apple_id, ev):
        loc = self.localizacion_evento(apple_id)
        if loc:
            self.escribir("PATCH", "/v1/appEventLocalizations/" + loc["id"], {"data": {
                "type": "appEventLocalizations", "id": loc["id"], "attributes": self.textos_evento(ev)}},
                "textos del evento")
            return loc["id"]
        attrs = dict(self.textos_evento(ev), locale=IDIOMA)
        r = self.escribir("POST", "/v1/appEventLocalizations", {"data": {
            "type": "appEventLocalizations", "attributes": attrs,
            "relationships": {"appEvent": {"data": {"type": "appEvents", "id": apple_id}}}}}, "crear textos del evento")
        return r["data"]["id"]

    def evento(self, ev, origen):
        eid = str(ev.get("id") or "?")
        errores = errores_evento(ev, self.app)
        if errores:
            self.resultado(eid, "error", "; ".join(errores))
            return
        est = self.estado["eventos"].setdefault(eid, {}) if not self.seco else dict(self.estado["eventos"].get(eid, {}))
        apple = self.buscar_evento(eid, est)
        estado_apple = apple["attributes"].get("eventState") if apple else ""
        if apple:
            est["apple_id"] = apple["id"]
        if ev.get("borrar"):
            return self.borrar_evento(eid, apple, est)
        ini, fin = leer_fecha(ev["inicio"]), leer_fecha(ev["fin"])
        momento = ahora()
        if fin <= momento:
            if apple:
                self.resultado(eid, A_PANEL.get(estado_apple, "creado"), "el evento ya paso; no se toca",
                               apple["id"], estado_apple)
            else:
                self.resultado(eid, "error", "el evento ya paso (fin %s): no se envia" % ev["fin"], cuenta=False)
            if not self.seco and not apple:
                self.estado["eventos"].pop(eid, None)
            return
        h_textos = huella({k: ev.get(k) for k in ("nombre", "descripcion_corta", "descripcion_larga", "badge",
                                                  "enlace", "proposito", "imagen_tarjeta", "imagen_detalle")})
        h_fechas = huella({k: ev.get(k) for k in ("inicio", "fin", "publicar_desde", "prioridad")})
        aviso_pronto = ""
        if ini - momento < AVISO_REVISION:
            aviso_pronto = " (ojo: empieza en menos de 48 h; puede que Apple no alcance a revisarlo)"

        if not apple:
            if ini <= momento:
                self.resultado(eid, "error", "el evento ya empezo (%s): Apple no acepta eventos que empiezan en el pasado"
                               % ev["inicio"])
                return
            activos = [e for e in self.eventos_apple() if e["attributes"].get("eventState") in
                       ("APPROVED", "ACCEPTED", "PUBLISHED", "WAITING_FOR_REVIEW", "IN_REVIEW")]
            if len(activos) >= MAX_APROBADOS:
                self.resultado(eid, "error", "la app ya tiene %d eventos aprobados o en revision (maximo %d de Apple)"
                               % (len(activos), MAX_APROBADOS))
                return
            if self.seco:
                self.territorios()
                notas_img = [n for n in (self.imagen(ev, origen, t)[1] for t in IMAGENES) if n]
                if notas_img:
                    aviso_pronto += "; " + "; ".join(notas_img)
                faltan = [IMAGENES[t][0] for t in IMAGENES if not ev.get(IMAGENES[t][0])]
                self.resultado(eid, "creado", "[seco] se crearia «%s» (%s, %s a %s, %s)%s; imagenes: %s; %d paises; y se "
                               "enviaria a revision" % (ev["nombre"], ev["badge"], ev["inicio"], ev["fin"],
                                                        ev.get("prioridad") or "NORMAL", aviso_pronto,
                                                        "generadas para " + ", ".join(faltan) if faltan
                                                        else "las del evento", len(self._territorios or [])))
                return
            try:
                r = self.escribir("POST", "/v1/appEvents", {"data": {
                    "type": "appEvents", "attributes": self.atributos_evento(ev),
                    "relationships": {"app": {"data": {"type": "apps", "id": self.aid}}}}}, "crear evento")
                apple_id = r["data"]["id"]
                est.clear()
                est.update({"apple_id": apple_id, "origen": origen, "creado": fecha_iso(momento)})
                self.eventos_apple().append(r["data"])
                loc_id = self.poner_textos_evento(apple_id, ev)
                est["loc_id"] = loc_id
                notas = self.subir_imagenes(loc_id, ev, origen, est)
                est.update({"huella_textos": h_textos, "huella_fechas": h_fechas, "apple_estado": "DRAFT"})
                self.para_revision.append(("appEvent", apple_id, eid, "appEvents"))
                self.resultado(eid, "creado", "evento creado en Apple%s%s" % (
                    aviso_pronto, ("; " + "; ".join(notas)) if notas else ""), apple_id, "DRAFT")
            except Exception as x:  # noqa: BLE001
                self.resultado(eid, "error", str(x)[:600], est.get("apple_id", ""))
            return

        # Ya existe en Apple
        cambia_textos = est.get("huella_textos") != h_textos
        # Borradores creados antes del arreglo de purchaseRequirement (29 nov): se actualizan para poder enviarlos
        if estado_apple in EDITABLE_EVENTO and not apple["attributes"].get("purchaseRequirement"):
            cambia_textos = True
        cambia_fechas = est.get("huella_fechas") != h_fechas
        mensaje = []
        nuevo_estado = estado_apple
        try:
            if "huella_textos" not in est and estado_apple not in EDITABLE_EVENTO:
                # Encontrado en Apple sin registro local (estado borrado): se toma como esta
                mensaje.append("encontrado en Apple (%s); se registra" % estado_apple)
                if not self.seco:
                    est.update({"huella_textos": h_textos, "huella_fechas": h_fechas})
            elif not cambia_textos and not cambia_fechas:
                mensaje.append("sin cambios")
            elif estado_apple in EDITABLE_EVENTO:
                if self.seco:
                    mensaje.append("[seco] se actualizaria (textos, fechas e imagenes)")
                else:
                    self.escribir("PATCH", "/v1/appEvents/" + apple["id"], {"data": {
                        "type": "appEvents", "id": apple["id"], "attributes": self.atributos_evento(ev)}},
                        "actualizar evento")
                    loc_id = self.poner_textos_evento(apple["id"], ev)
                    est["loc_id"] = loc_id
                    mensaje += self.subir_imagenes(loc_id, ev, origen, est)
                    est.update({"huella_textos": h_textos, "huella_fechas": h_fechas})
                    mensaje.insert(0, "actualizado")
            elif estado_apple in ("APPROVED", "ACCEPTED", "PUBLISHED"):
                if cambia_fechas:
                    if estado_apple == "PUBLISHED" and leer_fecha(ev["inicio"]) <= momento:
                        mensaje.append("Apple solo deja cambiar la fecha de fin de un evento que ya empezo")
                    if self.seco:
                        mensaje.append("[seco] se cambiarian fechas/prioridad")
                    else:
                        self.escribir("PATCH", "/v1/appEvents/" + apple["id"], {"data": {
                            "type": "appEvents", "id": apple["id"],
                            "attributes": self.atributos_evento(ev, solo_fechas=True, actual=apple["attributes"])}},
                            "cambiar fechas del evento")
                        est["huella_fechas"] = h_fechas
                        mensaje.append("fechas/prioridad actualizadas")
                if cambia_textos:
                    mensaje.append("Apple no deja cambiar textos ni imagenes de un evento %s: borralo (\"borrar\": true) "
                                   "y crea otro con id nuevo" % estado_apple)
            elif estado_apple in ("WAITING_FOR_REVIEW", "IN_REVIEW"):
                mensaje.append("esta en revision de Apple: no se puede cambiar hasta que termine")
            else:
                mensaje.append("el evento esta %s en Apple: no se toca" % estado_apple)
        except Exception as x:  # noqa: BLE001
            self.resultado(eid, "error", str(x)[:600], apple["id"], estado_apple)
            return
        est["apple_estado"] = nuevo_estado
        if estado_apple in PARA_ENVIAR_EVENTO and leer_fecha(ev["inicio"]) > momento:
            self.para_revision.append(("appEvent", apple["id"], eid, "appEvents"))
            mensaje.append("se envia a revision" if not self.seco else "[seco] se enviaria a revision")
        hubo_cambio = any(m.startswith(("actualizado", "fechas")) for m in mensaje)
        estado_panel = "actualizado" if hubo_cambio else A_PANEL.get(estado_apple, "creado")
        self.resultado(eid, estado_panel, "; ".join(mensaje) + aviso_pronto, apple["id"], estado_apple)

    def borrar_evento(self, eid, apple, est):
        if not apple:
            self.resultado(eid, "actualizado", "pedido borrar: no existe en Apple (nada que hacer)")
            if not self.seco:
                self.estado["eventos"].pop(eid, None)
            return
        estado_apple = apple["attributes"].get("eventState")
        if self.seco:
            self.resultado(eid, "actualizado", "[seco] se borraria de Apple (esta %s)" % estado_apple,
                           apple["id"], estado_apple)
            return
        st, r = self.pedir("DELETE", "/v1/appEvents/" + apple["id"])
        if st in (200, 204):
            self.estado["eventos"].pop(eid, None)
            self.resultado(eid, "actualizado", "borrado de Apple", apple["id"], "BORRADO")
            return
        self.resultado(eid, "error", "Apple no dejo borrarlo (esta %s; Apple solo borra eventos en borrador, aprobados "
                       "o archivados): %s" % (estado_apple, error_corto(r)), apple["id"], estado_apple)

    # ------------------------------------------------------------ paginas personalizadas
    def pagina(self, pag, origen):
        pid = str(pag.get("id") or "?")
        errores = errores_pagina(pag, self.app)
        if errores:
            self.resultado(pid, "error", "pagina: " + "; ".join(errores))
            return
        est = self.estado["paginas"].setdefault(pid, {}) if not self.seco else dict(self.estado["paginas"].get(pid, {}))
        h = huella({k: pag.get(k) for k in ("nombre", "texto_promocional", "capturas", "palabras_clave", "enlace")})
        h_capt = huella([hashlib.md5(open(ruta_captura(self.app, c), "rb").read()).hexdigest()
                         for c in pag["capturas"]])
        try:
            pagina_apple = self.buscar_pagina(pid, pag, est)
            if not pagina_apple:
                if self.seco:
                    self.resultado(pid, "creado", "[seco] se crearia la pagina «%s» con %d capturas%s y se enviaria a "
                                   "revision" % (pag["nombre"], len(pag["capturas"]),
                                                 self.revisar_palabras(pag.get("palabras_clave") or [])))
                    return
                pagina_apple, version, loc_id = self.crear_pagina(pag)
                est.clear()
                est.update({"apple_id": pagina_apple["id"], "origen": origen, "creado": fecha_iso(ahora())})
                cambiar = True
            else:
                est["apple_id"] = pagina_apple["id"]
                version = self.version_de_pagina(pagina_apple["id"])
                cambiar = est.get("huella") != h or est.get("huella_capturas") != h_capt
                loc_id = None
                if cambiar and version and version["attributes"].get("state") not in EDITABLE_PAGINA:
                    if self.seco:
                        self.resultado(pid, "actualizado", "[seco] se crearia una version nueva de la pagina y se "
                                       "enviaria a revision", pagina_apple["id"], version["attributes"].get("state"))
                        return
                    version = self.nueva_version_pagina(pagina_apple["id"], pag)
            estado_v = version["attributes"].get("state") if version else ""
            if not cambiar:
                if not self.seco:
                    self.hacer_visible(pagina_apple, version)
                msj = "pagina sin cambios"
                if estado_v in ("PREPARE_FOR_SUBMISSION", "REJECTED"):
                    self.para_revision.append(("appCustomProductPageVersion", version["id"], pid,
                                               "appCustomProductPageVersions"))
                    msj += "; se envia a revision" if not self.seco else "; [seco] se enviaria a revision"
                self.resultado(pid, A_PANEL.get(estado_v, "creado"), msj, pagina_apple["id"], estado_v)
                return
            if self.seco:
                self.resultado(pid, "actualizado", "[seco] se actualizaria la pagina (texto, capturas, palabras clave)",
                               pagina_apple["id"], estado_v)
                return
            loc_id = loc_id or self.localizacion_pagina(version["id"], pag)
            if pag.get("texto_promocional"):
                self.escribir("PATCH", "/v1/appCustomProductPageLocalizations/" + loc_id, {"data": {
                    "type": "appCustomProductPageLocalizations", "id": loc_id,
                    "attributes": {"promotionalText": pag["texto_promocional"]}}}, "texto de la pagina")
            if pag.get("enlace"):
                st, r = self.pedir("PATCH", "/v1/appCustomProductPageVersions/" + version["id"], {"data": {
                    "type": "appCustomProductPageVersions", "id": version["id"], "attributes": {"deepLink": pag["enlace"]}}})
                if st not in (200, 201):
                    self.decir("aviso pagina %s: Apple no acepto el enlace: %s" % (pid, error_corto(r)))
            capt = self.capturas_pagina(loc_id, pag["capturas"])
            notas = [capt] + self.palabras_clave(loc_id, pag.get("palabras_clave") or [])
            est.update({"huella": h, "huella_capturas": h_capt, "version_id": version["id"], "loc_id": loc_id})
            self.para_revision.append(("appCustomProductPageVersion", version["id"], pid, "appCustomProductPageVersions"))
            self.resultado(pid, "actualizado", "pagina lista: " + "; ".join(n for n in notas if n),
                           pagina_apple["id"], estado_v)
        except Exception as x:  # noqa: BLE001
            self.resultado(pid, "error", "pagina: %s" % str(x)[:600], est.get("apple_id", ""))

    def buscar_pagina(self, pid, pag, est):
        if est.get("apple_id"):
            st, r = self.pedir("GET", "/v1/appCustomProductPages/%s" % est["apple_id"])
            if st == 200 and r.get("data"):
                return r["data"]
        r = self.leer("/v1/apps/%s/appCustomProductPages?limit=200" % self.aid, "leer paginas personalizadas")
        for p in r.get("data", []):
            if (p["attributes"].get("name") or "") == pag["nombre"]:
                return p
        return None

    def crear_pagina(self, pag):
        attrs_loc = {"locale": IDIOMA}
        if pag.get("texto_promocional"):
            attrs_loc["promotionalText"] = pag["texto_promocional"]
        attrs_ver = {"deepLink": pag["enlace"]} if pag.get("enlace") else {}
        r = self.escribir("POST", "/v1/appCustomProductPages", {
            "data": {"type": "appCustomProductPages", "attributes": {"name": pag["nombre"]},
                     "relationships": {"app": {"data": {"type": "apps", "id": self.aid}},
                                       "appCustomProductPageVersions": {"data": [
                                           {"type": "appCustomProductPageVersions", "id": "${version1}"}]}}},
            "included": [
                {"type": "appCustomProductPageVersions", "id": "${version1}", "attributes": attrs_ver,
                 "relationships": {"appCustomProductPageLocalizations": {"data": [
                     {"type": "appCustomProductPageLocalizations", "id": "${loc1}"}]}}},
                {"type": "appCustomProductPageLocalizations", "id": "${loc1}", "attributes": attrs_loc}]},
            "crear pagina personalizada")
        pagina = r["data"]
        version = self.version_de_pagina(pagina["id"])
        if not version:
            raise ErrorApple("Apple creo la pagina pero no su version")
        loc_id = self.localizacion_pagina(version["id"], pag)
        return pagina, version, loc_id

    def version_de_pagina(self, page_id):
        r = self.leer("/v1/appCustomProductPages/%s/appCustomProductPageVersions?limit=50" % page_id,
                      "leer versiones de la pagina")
        datos = r.get("data", [])
        editables = [v for v in datos if v["attributes"].get("state") in EDITABLE_PAGINA]
        if editables:
            return editables[0]
        try:
            return sorted(datos, key=lambda v: int(v["attributes"].get("version") or 0))[-1]
        except (ValueError, IndexError):
            return datos[-1] if datos else None

    def nueva_version_pagina(self, page_id, pag):
        attrs = {"deepLink": pag["enlace"]} if pag.get("enlace") else {}
        r = self.escribir("POST", "/v1/appCustomProductPageVersions", {"data": {
            "type": "appCustomProductPageVersions", "attributes": attrs,
            "relationships": {"appCustomProductPage": {"data": {"type": "appCustomProductPages", "id": page_id}}}}},
            "version nueva de la pagina")
        return r["data"]

    def localizacion_pagina(self, version_id, pag):
        r = self.leer("/v1/appCustomProductPageVersions/%s/appCustomProductPageLocalizations" % version_id,
                      "leer textos de la pagina")
        loc = next((l for l in r.get("data", []) if l["attributes"].get("locale") == IDIOMA), None)
        if loc:
            return loc["id"]
        attrs = {"locale": IDIOMA}
        if pag.get("texto_promocional"):
            attrs["promotionalText"] = pag["texto_promocional"]
        r = self.escribir("POST", "/v1/appCustomProductPageLocalizations", {"data": {
            "type": "appCustomProductPageLocalizations", "attributes": attrs,
            "relationships": {"appCustomProductPageVersion": {"data": {
                "type": "appCustomProductPageVersions", "id": version_id}}}}}, "crear textos de la pagina")
        return r["data"]["id"]

    def capturas_pagina(self, loc_id, nombres):
        archivos = [ruta_captura(self.app, n) for n in nombres][:10]
        r = self.leer("/v1/appCustomProductPageLocalizations/%s/appScreenshotSets?include=appScreenshots" % loc_id,
                      "leer capturas de la pagina")
        conjunto = next((s for s in r.get("data", []) if s["attributes"].get("screenshotDisplayType") == TIPO_CAPTURA),
                        None)
        locales = [hashlib.md5(open(a, "rb").read()).hexdigest() for a in archivos]
        if conjunto:
            ids = [d["id"] for d in ((conjunto.get("relationships") or {}).get("appScreenshots") or {}).get("data", [])]
            sumas = {i["id"]: i["attributes"].get("sourceFileChecksum") for i in r.get("included", [])
                     if i.get("type") == "appScreenshots"}
            if [sumas.get(i) for i in ids] == locales:
                return "%d capturas (ya estaban)" % len(ids)
            for i in ids:
                self.pedir("DELETE", "/v1/appScreenshots/" + i)
            cid = conjunto["id"]
        else:
            r = self.escribir("POST", "/v1/appScreenshotSets", {"data": {
                "type": "appScreenshotSets", "attributes": {"screenshotDisplayType": TIPO_CAPTURA},
                "relationships": {"appCustomProductPageLocalization": {"data": {
                    "type": "appCustomProductPageLocalizations", "id": loc_id}}}}}, "crear grupo de capturas")
            cid = r["data"]["id"]
        for ruta in archivos:
            contenido = open(ruta, "rb").read()
            r = self.escribir("POST", "/v1/appScreenshots", {"data": {
                "type": "appScreenshots",
                "attributes": {"fileName": os.path.basename(ruta), "fileSize": len(contenido)},
                "relationships": {"appScreenshotSet": {"data": {"type": "appScreenshotSets", "id": cid}}}}},
                "reservar captura")
            sid = r["data"]["id"]
            asc.subir_archivo(r["data"]["attributes"]["uploadOperations"], contenido)
            self.escribir("PATCH", "/v1/appScreenshots/" + sid, {"data": {
                "type": "appScreenshots", "id": sid,
                "attributes": {"uploaded": True, "sourceFileChecksum": hashlib.md5(contenido).hexdigest()}}},
                "confirmar captura")
        return "%d capturas subidas" % len(archivos)

    def revisar_palabras(self, palabras):
        """Solo lectura (modo seco): cuales palabras clave sirven para la pagina."""
        if not palabras:
            return ""
        st, r = self.pedir("GET", "/v1/apps/%s/searchKeywords?filter[platform]=IOS&filter[locale]=%s&limit=200"
                          % (self.aid, IDIOMA))
        if st != 200:
            return "; Apple no dejo leer las palabras clave (%s: %s)" % (st, error_corto(r)[:200])
        disponibles = {k["id"].lower() for k in r.get("data", [])}
        si = [p for p in palabras if p.lower() in disponibles]
        no = [p for p in palabras if p.lower() not in disponibles]
        return "; palabras clave: %s%s" % (", ".join(si) or "ninguna", (" (no estan en la ficha aprobada: %s)"
                                                                        % ", ".join(no)) if no else "")

    def palabras_clave(self, loc_id, palabras):
        """Apple solo deja usar palabras clave que ya estan en la ficha aprobada de la app."""
        if not palabras:
            return []
        st, r = self.pedir("GET", "/v1/apps/%s/searchKeywords?filter[platform]=IOS&filter[locale]=%s&limit=200"
                          % (self.aid, IDIOMA))
        if st != 200:
            return ["Apple no dejo leer las palabras clave de la app (%s): se omiten" % st]
        disponibles = {k["id"].lower(): k["id"] for k in r.get("data", [])}
        usar = [disponibles[p.lower()] for p in palabras if p.lower() in disponibles]
        faltan = [p for p in palabras if p.lower() not in disponibles]
        notas = []
        if faltan:
            notas.append("palabras clave que no estan en la ficha aprobada (se omiten): " + ", ".join(faltan))
        if usar:
            st, r = self.pedir("POST", "/v1/appCustomProductPageLocalizations/%s/relationships/searchKeywords" % loc_id,
                              {"data": [{"type": "appKeywords", "id": k} for k in usar]})
            if st in (200, 201, 204):
                notas.append("%d palabras clave" % len(usar))
            else:
                notas.append("Apple no acepto las palabras clave: %s" % error_corto(r))
        return notas

    def hacer_visible(self, pagina, version):
        if not version or version["attributes"].get("state") not in ("APPROVED", "ACCEPTED"):
            return
        if pagina["attributes"].get("visible"):
            return
        st, r = self.pedir("PATCH", "/v1/appCustomProductPages/" + pagina["id"], {"data": {
            "type": "appCustomProductPages", "id": pagina["id"], "attributes": {"visible": True}}})
        self.decir("pagina %s: %s" % (pagina["attributes"].get("name"), "visible en la App Store" if st in (200, 201)
                                      else "no se pudo hacer visible: " + error_corto(r)))

    # ------------------------------------------------------------ envio a revision (solo marketing)
    def enviar_a_revision(self):
        if not self.para_revision:
            return
        if self.seco:
            self.decir("[seco] se enviarian a revision %d cosas en un envio solo de marketing (sin version de la app)"
                       % len(self.para_revision))
            return
        r = self.leer("/v1/reviewSubmissions?filter[app]=%s&filter[platform]=IOS&filter[state]=READY_FOR_REVIEW&limit=5"
                      % self.aid, "leer envios")
        envio = None
        ya_estan = set()
        for borrador in r.get("data", []):
            items = self.leer("/v1/reviewSubmissions/%s/items?limit=50" % borrador["id"], "leer envio borrador")
            otras = []
            for it in items.get("data", []):
                for rel, v in (it.get("relationships") or {}).items():
                    if (v or {}).get("data") and rel not in ("appEvent", "appCustomProductPageVersion"):
                        otras.append(rel)
                    elif (v or {}).get("data"):
                        ya_estan.add(v["data"].get("id"))
            if otras:
                self.decir("hay un envio borrador con otras cosas (%s): NO se toca para no mandar una version por "
                           "error; los eventos/paginas quedan listos y se envian en la proxima corrida"
                           % ", ".join(sorted(set(otras))))
                for _, aid_item, propio, _ in self.para_revision:
                    self.marcar(propio, "creado", "listo, esperando envio (hay un envio borrador con una version)")
                return
            envio = borrador["id"]
        if not envio:
            try:
                r = self.escribir("POST", "/v1/reviewSubmissions", {"data": {
                    "type": "reviewSubmissions", "attributes": {"platform": "IOS"},
                    "relationships": {"app": {"data": {"type": "apps", "id": self.aid}}}}}, "crear envio de marketing")
                envio = r["data"]["id"]
            except ErrorApple as x:
                self.decir("ERROR al crear el envio: %s" % x)
                for _, _, propio, _ in self.para_revision:
                    self.marcar(propio, "error", "no se pudo crear el envio a revision: %s" % str(x)[:300])
                return
        agregados = []
        for rel, apple_id, propio, tipo in self.para_revision:
            if apple_id in ya_estan:
                agregados.append(propio)
                continue
            st, r = self.pedir("POST", "/v1/reviewSubmissionItems", {"data": {
                "type": "reviewSubmissionItems",
                "relationships": {"reviewSubmission": {"data": {"type": "reviewSubmissions", "id": envio}},
                                  rel: {"data": {"type": tipo, "id": apple_id}}}}})
            if st in (200, 201) or "already" in json.dumps(r).lower():
                agregados.append(propio)
            else:
                self.marcar(propio, "error", "Apple no lo acepto en el envio: %s" % error_corto(r))
        if not agregados:
            return
        st, r = self.pedir("PATCH", "/v1/reviewSubmissions/" + envio, {"data": {
            "type": "reviewSubmissions", "id": envio, "attributes": {"submitted": True}}})
        if st in (200, 201):
            for propio in agregados:
                self.marcar(propio, "enviado a revision", "enviado a revision de Apple (envio solo de marketing)")
                for grupo in ("eventos", "paginas"):
                    if propio in self.estado[grupo]:
                        self.estado[grupo][propio]["enviado"] = fecha_iso(ahora())
        else:
            for propio in agregados:
                self.marcar(propio, "error", "no se pudo enviar a revision: %s" % error_corto(r))

    def marcar(self, propio, estado, mensaje):
        for res in reversed(self.resultados):
            if res["id"] == propio:
                if estado == "error" and res["estado"] != "error":
                    self.errores += 1
                res["estado"] = estado
                res["mensaje"] = (res["mensaje"] + "; " + mensaje) if res["mensaje"] else mensaje
                break
        print("   [%s] %s: %s" % (estado, propio, mensaje))

    # ------------------------------------------------------------ estado
    def refrescar_estado(self):
        """Lee de Apple como va cada evento y pagina conocidos (sin escribir en Apple)."""
        for eid, est in sorted(self.estado["eventos"].items()):
            if not est.get("apple_id"):
                continue
            st, r = self.pedir("GET", "/v1/appEvents/%s" % est["apple_id"])
            if st == 404:
                self.resultado(eid, "error", "ya no existe en Apple", est["apple_id"])
                continue
            if st != 200:
                self.resultado(eid, "error", "no pude leerlo (%s)" % st, est["apple_id"])
                continue
            e = r["data"]["attributes"].get("eventState", "")
            est["apple_estado"] = e
            self.resultado(eid, A_PANEL.get(e, "creado"), "Apple: %s" % e, est["apple_id"], e)
        for pid, est in sorted(self.estado["paginas"].items()):
            if not est.get("apple_id"):
                continue
            try:
                v = self.version_de_pagina(est["apple_id"])
            except ErrorApple as x:
                self.resultado(pid, "error", str(x)[:300], est["apple_id"])
                continue
            e = v["attributes"].get("state", "") if v else ""
            est["apple_estado"] = e
            self.resultado(pid, A_PANEL.get(e, "creado"), "pagina, Apple: %s" % e, est["apple_id"], e)

    def guardar_estado(self):
        if self.seco:
            return
        self.estado["app"] = self.app
        if self.aid:
            self.estado["apple_app_id"] = self.aid
        self.estado["fecha"] = fecha_iso(ahora())
        guardar(os.path.join(EST, self.app + ".json"), self.estado)


def avisar_panel(app, trabajo):
    """POST del resultado al panel de QF (solo apps con fuente remota). Si falla, solo avisa."""
    fuente = FUENTES.get(app)
    if not fuente:
        return
    cuerpo = {"app": app, "fecha": fecha_iso(ahora()),
              "resultados": [{k: r[k] for k in ("id", "estado", "mensaje", "apple_id", "apple_estado")}
                             for r in trabajo.resultados],
              "texto_promocional": trabajo.texto_estado}
    if trabajo.seco:
        print("   [seco] se avisaria al panel de QF: %d resultados, texto promocional: %s"
              % (len(cuerpo["resultados"]), cuerpo["texto_promocional"]))
        return
    token = os.environ.get(TOKEN_VAR, "").strip()
    if not token:
        print("   aviso: sin %s no se avisa el estado al panel de QF" % TOKEN_VAR)
        return
    st, _ = http_json("POST", fuente["estado"], token, cuerpo)
    if st in (200, 201, 204):
        print("   estado enviado al panel de QF (%d resultados)" % len(cuerpo["resultados"]))
    else:
        print("   aviso: el panel de QF no recibio el estado (%s); se sigue igual" % (st or "sin conexion"))


def procesar(app, modo):
    print("== %s (%s)" % (app, modo))
    trabajo = Trabajo(app, modo)
    local = cargar_local(app)
    if modo == "estado":
        if not trabajo.estado["eventos"] and not trabajo.estado["paginas"]:
            print("   nada publicado todavia")
        else:
            trabajo.aid = trabajo.estado.get("apple_app_id") or local.get("apple_id")
            trabajo.refrescar_estado()
            trabajo.guardar_estado()
        avisar_panel(app, trabajo)
        return trabajo
    remoto, aviso = fuente_remota(app)
    if aviso:
        print("   " + aviso)
    if remoto is not None:
        print("   fuente remota: %d eventos, texto promocional: %s" % (
            len(remoto.get("eventos") or []), "si" if remoto.get("texto_promocional") else "no"))
    plan = combinar(app, local, remoto, vista_previa=(modo == "seco"))
    for a in plan["avisos"]:
        print("   " + a)
    if not plan["texto_promocional"] and not plan["eventos"] and not plan["paginas"]:
        print("   nada que publicar")
        if remoto is not None:
            avisar_panel(app, trabajo)
        return trabajo
    try:
        trabajo.aid = trabajo.app_id(local)
    except Exception as x:  # noqa: BLE001
        print("   ERROR: %s" % x)
        trabajo.errores += 1
        return trabajo
    if plan["texto_promocional"]:
        try:
            trabajo.texto_promocional(*plan["texto_promocional"])
        except Exception as x:  # noqa: BLE001
            print("   texto promocional: ERROR %s" % x)
            trabajo.texto_estado = "error"
            trabajo.errores += 1
    if modo != "seco" and any(o == "borrador" for _, o in plan["eventos"] + plan["paginas"]):
        raise RuntimeError("borrador sin aprobar en modo %s (no deberia pasar)" % modo)
    for ev, origen in plan["eventos"]:
        try:
            trabajo.evento(ev, origen)
        except Exception as x:  # noqa: BLE001
            trabajo.resultado(str(ev.get("id")), "error", str(x)[:600])
    for pag, origen in plan["paginas"]:
        trabajo.pagina(pag, origen)
    try:
        trabajo.enviar_a_revision()
    except Exception as x:  # noqa: BLE001
        print("   ERROR al enviar a revision: %s" % x)
        trabajo.errores += 1
    trabajo.guardar_estado()
    avisar_panel(app, trabajo)
    return trabajo


def elegir_apps(texto):
    pedidas = [a.strip() for a in (texto or "").replace(" ", ",").split(",") if a.strip()]
    todas = apps_con_marketing()
    if not pedidas or pedidas == ["todas"]:
        return todas
    if pedidas == ["remotas"]:
        return sorted(FUENTES)
    return pedidas


def main(argv):
    modo = argv[1] if len(argv) > 1 else "seco"
    if modo not in ("seco", "publicar", "estado"):
        print(__doc__)
        return 2
    apps = elegir_apps(",".join(argv[2:]))
    print("Marketing App Store, modo %s, %d apps (%s)" % (modo, len(apps), fecha_iso(ahora())))
    errores = 0
    for app in apps:
        try:
            errores += procesar(app, modo).errores
        except Exception as x:  # noqa: BLE001
            print("   ERROR inesperado en %s: %s" % (app, str(x)[:600]))
            errores += 1
    print("RESUMEN: %d apps, %d errores" % (len(apps), errores))
    return 1 if errores else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
