#!/usr/bin/env python3
"""Pruebas de herramientas/marketing_app_store.py con una API de Apple FALSA (no toca Apple ni el panel de QF).

  python3 herramientas/pruebas/probar_marketing.py

Cubre: no publica si "aprobado" no es true, modo seco sin escrituras, idempotencia (no duplica), eventos pasados
o ya empezados, fuente remota caida / sin token / version mala, limites de caracteres y precios, imagenes
(validacion, generadas, host no permitido), envio a revision separado de las versiones, borrar, cambios en
eventos aprobados, paginas personalizadas y el POST de estado al panel.
"""
import copy
import datetime
import io
import json
import os
import re
import shutil
import sys
import tempfile

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(AQUI))
import asc  # noqa: E402
import imagen_evento  # noqa: E402
import marketing_app_store as m  # noqa: E402
from PIL import Image  # noqa: E402

AHORA = datetime.datetime(2026, 11, 29, 15, 0, tzinfo=datetime.timezone.utc)
AID = "6834634456"
BIEN = [0]
MAL = []


def revisar(cond, que):
    if cond:
        BIEN[0] += 1
        print("  bien: " + que)
    else:
        MAL.append(que)
        print("  MAL:  " + que)


# ---------------------------------------------------------------- API de Apple falsa

class AppleFalsa:
    def __init__(self):
        self.llamadas = []
        self.n = 0
        self.eventos = {}       # id -> {"attributes":..., "app": aid}
        self.ev_locs = {}       # id -> {"attributes":..., "evento": id}
        self.ev_imgs = {}       # id -> {"attributes":..., "loc": id}
        self.paginas = {}
        self.pag_versiones = {}
        self.pag_locs = {}
        self.conjuntos = {}
        self.capturas = {}
        self.envios = {}
        self.items = {}
        self.ver_locs = {"vl1": {"locale": "es-MX", "promotionalText": "viejo"}}
        self.palabras = ["futbol", "ecuador", "ligapro", "goles", "resultados"]
        self.subidas = []
        self.fallar = {}        # (metodo, patron) -> (codigo, json)

    def nuevo(self, prefijo):
        self.n += 1
        return "%s%d" % (prefijo, self.n)

    def escrituras(self):
        return [(mt, r) for mt, r, _ in self.llamadas if mt != "GET"]

    def pedir(self, metodo, ruta, cuerpo=None):
        self.llamadas.append((metodo, ruta, copy.deepcopy(cuerpo)))
        for (mt, patron), resp in self.fallar.items():
            if mt == metodo and re.search(patron, ruta):
                return resp
        p = ruta.split("?")[0]
        d = (cuerpo or {}).get("data") or {}
        # --- app y version a la venta
        if metodo == "GET" and p == "/v1/apps":
            return 200, {"data": [{"type": "apps", "id": AID}]}
        if metodo == "GET" and re.fullmatch(r"/v1/apps/\w+/appStoreVersions", p):
            return 200, {"data": [{"type": "appStoreVersions", "id": "v1", "attributes": {
                "versionString": "1.0.0", "appVersionState": "READY_FOR_DISTRIBUTION", "appStoreState": "READY_FOR_SALE"}}]}
        if metodo == "GET" and p == "/v1/appStoreVersions/v1/appStoreVersionLocalizations":
            return 200, {"data": [{"type": "appStoreVersionLocalizations", "id": k, "attributes": dict(v)}
                                  for k, v in self.ver_locs.items()]}
        if metodo == "PATCH" and p.startswith("/v1/appStoreVersionLocalizations/"):
            self.ver_locs[p.rsplit("/", 1)[1]].update(d["attributes"])
            return 200, {"data": d}
        if metodo == "GET" and re.fullmatch(r"/v1/apps/\w+/appAvailabilityV2", p):
            return 200, {"data": {"type": "appAvailabilities", "id": "disp1"}}
        if metodo == "GET" and p == "/v2/appAvailabilities/disp1/territoryAvailabilities":
            return 200, {"data": [
                {"id": "t1", "attributes": {"available": True}, "relationships": {"territory": {"data": {"id": "ECU"}}}},
                {"id": "t2", "attributes": {"available": True}, "relationships": {"territory": {"data": {"id": "USA"}}}},
                {"id": "t3", "attributes": {"available": False}, "relationships": {"territory": {"data": {"id": "CHN"}}}}],
                "links": {}}
        # --- eventos
        if metodo == "GET" and re.fullmatch(r"/v1/apps/\w+/appEvents", p):
            return 200, {"data": [self._ev(i) for i in self.eventos]}
        if metodo == "POST" and p == "/v1/appEvents":
            i = self.nuevo("ev")
            a = dict(d["attributes"], eventState="DRAFT")
            self.eventos[i] = {"attributes": a}
            return 201, {"data": self._ev(i)}
        mm = re.fullmatch(r"/v1/appEvents/(\w+)", p)
        if mm:
            i = mm.group(1)
            if i not in self.eventos:
                return 404, {"errors": [{"title": "no existe", "detail": "NOT_FOUND"}]}
            if metodo == "GET":
                return 200, {"data": self._ev(i)}
            if metodo == "PATCH":
                self.eventos[i]["attributes"].update(d["attributes"])
                return 200, {"data": self._ev(i)}
            if metodo == "DELETE":
                if self.eventos[i]["attributes"]["eventState"] not in ("DRAFT", "APPROVED", "ARCHIVED"):
                    return 409, {"errors": [{"title": "STATE_ERROR", "detail": "no se puede borrar"}]}
                del self.eventos[i]
                return 204, {}
        mm = re.fullmatch(r"/v1/appEvents/(\w+)/localizations", p)
        if mm and metodo == "GET":
            return 200, {"data": [{"type": "appEventLocalizations", "id": k, "attributes": v["attributes"]}
                                  for k, v in self.ev_locs.items() if v["evento"] == mm.group(1)]}
        if metodo == "POST" and p == "/v1/appEventLocalizations":
            i = self.nuevo("evl")
            self.ev_locs[i] = {"attributes": dict(d["attributes"]),
                               "evento": d["relationships"]["appEvent"]["data"]["id"]}
            return 201, {"data": {"type": "appEventLocalizations", "id": i}}
        if metodo == "PATCH" and p.startswith("/v1/appEventLocalizations/"):
            self.ev_locs[p.rsplit("/", 1)[1]]["attributes"].update(d["attributes"])
            return 200, {"data": d}
        mm = re.fullmatch(r"/v1/appEventLocalizations/(\w+)/appEventScreenshots", p)
        if mm and metodo == "GET":
            return 200, {"data": [{"type": "appEventScreenshots", "id": k, "attributes": v["attributes"]}
                                  for k, v in self.ev_imgs.items() if v["loc"] == mm.group(1)]}
        if metodo == "POST" and p == "/v1/appEventScreenshots":
            i = self.nuevo("img")
            self.ev_imgs[i] = {"attributes": dict(d["attributes"]),
                               "loc": d["relationships"]["appEventLocalization"]["data"]["id"]}
            return 201, {"data": {"type": "appEventScreenshots", "id": i, "attributes": {
                "uploadOperations": [{"url": "https://falso/subir/" + i, "method": "PUT", "offset": 0,
                                      "length": d["attributes"]["fileSize"], "requestHeaders": []}]}}}
        if p.startswith("/v1/appEventScreenshots/"):
            i = p.rsplit("/", 1)[1]
            if metodo == "PATCH":
                self.ev_imgs[i]["attributes"].update(d["attributes"])
                return 200, {"data": d}
            if metodo == "DELETE":
                self.ev_imgs.pop(i, None)
                return 204, {}
        # --- paginas personalizadas
        if metodo == "GET" and re.fullmatch(r"/v1/apps/\w+/appCustomProductPages", p):
            return 200, {"data": [self._pag(i) for i in self.paginas]}
        if metodo == "POST" and p == "/v1/appCustomProductPages":
            i = self.nuevo("pag")
            self.paginas[i] = {"name": d["attributes"]["name"], "visible": False}
            vi = self.nuevo("pv")
            self.pag_versiones[vi] = {"pagina": i, "state": "PREPARE_FOR_SUBMISSION", "version": "1"}
            loc = next(x for x in cuerpo["included"] if x["type"] == "appCustomProductPageLocalizations")
            li = self.nuevo("pl")
            self.pag_locs[li] = {"version": vi, "attributes": dict(loc["attributes"])}
            return 201, {"data": self._pag(i)}
        mm = re.fullmatch(r"/v1/appCustomProductPages/(\w+)", p)
        if mm:
            if mm.group(1) not in self.paginas:
                return 404, {"errors": [{"title": "no existe"}]}
            if metodo == "PATCH":
                self.paginas[mm.group(1)].update(d["attributes"])
            return 200, {"data": self._pag(mm.group(1))}
        mm = re.fullmatch(r"/v1/appCustomProductPages/(\w+)/appCustomProductPageVersions", p)
        if mm:
            return 200, {"data": [{"type": "appCustomProductPageVersions", "id": k,
                                   "attributes": {"state": v["state"], "version": v["version"]}}
                                  for k, v in self.pag_versiones.items() if v["pagina"] == mm.group(1)]}
        if metodo == "POST" and p == "/v1/appCustomProductPageVersions":
            vi = self.nuevo("pv")
            pg = d["relationships"]["appCustomProductPage"]["data"]["id"]
            n = len([v for v in self.pag_versiones.values() if v["pagina"] == pg]) + 1
            self.pag_versiones[vi] = {"pagina": pg, "state": "PREPARE_FOR_SUBMISSION", "version": str(n)}
            return 201, {"data": {"type": "appCustomProductPageVersions", "id": vi,
                                  "attributes": {"state": "PREPARE_FOR_SUBMISSION", "version": str(n)}}}
        if metodo == "PATCH" and p.startswith("/v1/appCustomProductPageVersions/"):
            return 200, {"data": d}
        mm = re.fullmatch(r"/v1/appCustomProductPageVersions/(\w+)/appCustomProductPageLocalizations", p)
        if mm:
            return 200, {"data": [{"type": "appCustomProductPageLocalizations", "id": k, "attributes": v["attributes"]}
                                  for k, v in self.pag_locs.items() if v["version"] == mm.group(1)]}
        if metodo == "POST" and p == "/v1/appCustomProductPageLocalizations":
            li = self.nuevo("pl")
            self.pag_locs[li] = {"version": d["relationships"]["appCustomProductPageVersion"]["data"]["id"],
                                 "attributes": dict(d["attributes"])}
            return 201, {"data": {"type": "appCustomProductPageLocalizations", "id": li}}
        if metodo == "PATCH" and p.startswith("/v1/appCustomProductPageLocalizations/"):
            self.pag_locs[p.rsplit("/", 1)[1]]["attributes"].update(d["attributes"])
            return 200, {"data": d}
        mm = re.fullmatch(r"/v1/appCustomProductPageLocalizations/(\w+)/appScreenshotSets", p)
        if mm:
            datos, incl = [], []
            for k, c in self.conjuntos.items():
                if c["loc"] == mm.group(1):
                    datos.append({"type": "appScreenshotSets", "id": k,
                                  "attributes": {"screenshotDisplayType": c["tipo"]},
                                  "relationships": {"appScreenshots": {"data": [{"id": s} for s in c["capturas"]]}}})
                    incl += [{"type": "appScreenshots", "id": s, "attributes": self.capturas[s]} for s in c["capturas"]]
            return 200, {"data": datos, "included": incl}
        if metodo == "POST" and p == "/v1/appScreenshotSets":
            k = self.nuevo("set")
            self.conjuntos[k] = {"loc": d["relationships"]["appCustomProductPageLocalization"]["data"]["id"],
                                 "tipo": d["attributes"]["screenshotDisplayType"], "capturas": []}
            return 201, {"data": {"type": "appScreenshotSets", "id": k}}
        if metodo == "POST" and p == "/v1/appScreenshots":
            s = self.nuevo("cap")
            self.capturas[s] = dict(d["attributes"])
            self.conjuntos[d["relationships"]["appScreenshotSet"]["data"]["id"]]["capturas"].append(s)
            return 201, {"data": {"type": "appScreenshots", "id": s, "attributes": {"uploadOperations": [
                {"url": "https://falso/subir/" + s, "method": "PUT", "offset": 0, "length": d["attributes"]["fileSize"],
                 "requestHeaders": []}]}}}
        if p.startswith("/v1/appScreenshots/"):
            s = p.rsplit("/", 1)[1]
            if metodo == "PATCH":
                self.capturas[s].update(d["attributes"])
            elif metodo == "DELETE":
                self.capturas.pop(s, None)
                for c in self.conjuntos.values():
                    if s in c["capturas"]:
                        c["capturas"].remove(s)
            return 200, {}
        if metodo == "GET" and re.fullmatch(r"/v1/apps/\w+/searchKeywords", p):
            return 200, {"data": [{"type": "appKeywords", "id": k} for k in self.palabras]}
        if re.fullmatch(r"/v1/appCustomProductPageLocalizations/\w+/relationships/searchKeywords", p):
            return 204, {}
        # --- envios a revision
        if metodo == "GET" and p == "/v1/reviewSubmissions":
            estado = re.search(r"filter\[state\]=(\w+)", ruta)
            return 200, {"data": [{"type": "reviewSubmissions", "id": k, "attributes": {"state": v["state"]}}
                                  for k, v in self.envios.items() if not estado or v["state"] == estado.group(1)]}
        if metodo == "POST" and p == "/v1/reviewSubmissions":
            k = self.nuevo("env")
            self.envios[k] = {"state": "READY_FOR_REVIEW", "items": []}
            return 201, {"data": {"type": "reviewSubmissions", "id": k}}
        mm = re.fullmatch(r"/v1/reviewSubmissions/(\w+)/items", p)
        if mm:
            return 200, {"data": [{"type": "reviewSubmissionItems", "id": it["id"],
                                   "relationships": {it["rel"]: {"data": {"id": it["obj"]}}}}
                                  for it in self.envios[mm.group(1)]["items"]]}
        if metodo == "POST" and p == "/v1/reviewSubmissionItems":
            rels = d["relationships"]
            env = rels.pop("reviewSubmission")["data"]["id"]
            rel, val = next(iter(rels.items()))
            it = {"id": self.nuevo("item"), "rel": rel, "obj": val["data"]["id"]}
            self.envios[env]["items"].append(it)
            return 201, {"data": {"type": "reviewSubmissionItems", "id": it["id"]}}
        mm = re.fullmatch(r"/v1/reviewSubmissions/(\w+)", p)
        if mm and metodo == "PATCH":
            env = self.envios[mm.group(1)]
            env["state"] = "WAITING_FOR_REVIEW"
            for it in env["items"]:
                if it["rel"] == "appEvent":
                    self.eventos[it["obj"]]["attributes"]["eventState"] = "WAITING_FOR_REVIEW"
                if it["rel"] == "appCustomProductPageVersion":
                    self.pag_versiones[it["obj"]]["state"] = "WAITING_FOR_REVIEW"
            return 200, {"data": {"id": mm.group(1)}}
        return 404, {"errors": [{"title": "ruta no simulada", "detail": "%s %s" % (metodo, ruta)}]}

    def _ev(self, i):
        return {"type": "appEvents", "id": i, "attributes": self.eventos[i]["attributes"]}

    def _pag(self, i):
        return {"type": "appCustomProductPages", "id": i, "attributes": dict(self.paginas[i])}

    def subir(self, operaciones, contenido):
        self.subidas.append(len(contenido))


class PanelFalso:
    def __init__(self, respuesta=None, codigo=200, codigo_estado=200):
        self.respuesta = respuesta
        self.codigo = codigo
        self.codigo_estado = codigo_estado
        self.llamadas = []

    def http_json(self, metodo, url, token, cuerpo=None, timeout=30):
        self.llamadas.append((metodo, url, token, copy.deepcopy(cuerpo)))
        if metodo == "GET":
            if self.codigo == 0:
                return 0, {"error": "Connection refused"}
            return self.codigo, copy.deepcopy(self.respuesta)
        return self.codigo_estado, {"ok": True}


# ---------------------------------------------------------------- arnes

class Escenario:
    def __init__(self, archivos, panel=None, token="tok-de-prueba", apple=None):
        self.tmp = tempfile.mkdtemp(prefix="mkt_")
        self.apple = apple or AppleFalsa()
        self.panel = panel or PanelFalso({"version": 1, "app": "qfdeportes", "texto_promocional": None, "eventos": []})
        self.token = token
        self.archivos = archivos
        self.descargas = {}

    def __enter__(self):
        m.MKT = os.path.join(self.tmp, "marketing")
        m.EST = os.path.join(m.MKT, "estado")
        os.makedirs(m.EST)
        for app, datos in self.archivos.items():
            with open(os.path.join(m.MKT, app + ".json"), "w", encoding="utf-8") as f:
                json.dump(datos, f, ensure_ascii=False)
        asc.pedir = self.apple.pedir
        asc.subir_archivo = self.apple.subir
        m.http_json = self.panel.http_json
        m.ahora = lambda: AHORA
        m.descargar = self.bajar
        if self.token is None:
            os.environ.pop(m.TOKEN_VAR, None)
        else:
            os.environ[m.TOKEN_VAR] = self.token
        return self

    def bajar(self, url):
        if url not in self.descargas:
            raise ValueError("404")
        return self.descargas[url]

    def correr(self, modo, apps="qfdeportes"):
        salida = io.StringIO()
        viejo = sys.stdout
        sys.stdout = salida
        try:
            codigo = m.main(["x", modo, apps])
        finally:
            sys.stdout = viejo
        self.texto = salida.getvalue()
        return codigo

    def estado(self, app="qfdeportes"):
        return m.leer(os.path.join(m.EST, app + ".json"), {})

    def __exit__(self, *a):
        shutil.rmtree(self.tmp, ignore_errors=True)


def evento(**cambios):
    ev = {"id": "qf-1", "nombre": "Final de LigaPro", "descripcion_corta": "Sigue la final en vivo",
          "descripcion_larga": "Partido, goles y tabla al instante en QF Deportes.", "badge": "LIVE_EVENT",
          "inicio": "2026-12-10T19:00:00-05:00", "fin": "2026-12-10T21:30:00-05:00", "prioridad": "HIGH",
          "enlace": "https://qfproducciones.com/final"}
    ev.update(cambios)
    return ev


def local(aprobado, **extra):
    d = {"app": "qfdeportes", "apple_id": AID, "aprobado": aprobado,
         "texto_promocional": "Las noticias del fútbol ecuatoriano al día.", "eventos": [evento()],
         "paginas_personalizadas": [{"id": "pag-goles", "nombre": "Avisos de goles",
                                     "texto_promocional": "Cada gol al instante.",
                                     "capturas": ["01.png", "02.png"], "palabras_clave": ["goles", "ligapro", "noexiste"]}]}
    d.update(extra)
    return d


def png(ancho, alto, modo="RGB"):
    b = io.BytesIO()
    Image.new(modo, (ancho, alto), (200, 80, 40, 255) if modo == "RGBA" else (200, 80, 40)).save(b, "PNG")
    return b.getvalue()


# ---------------------------------------------------------------- pruebas

def prueba_no_aprobado():
    print("1. No publica nada si \"aprobado\" no es true")
    for valor in (False, "true", 1, None):
        with Escenario({"qfdeportes": local(valor)}) as e:
            codigo = e.correr("publicar")
            revisar(e.apple.escrituras() == [], "aprobado=%r: ninguna escritura en Apple" % (valor,))
            revisar(not e.apple.eventos and e.apple.ver_locs["vl1"]["promotionalText"] == "viejo",
                    "aprobado=%r: ni evento ni texto promocional" % (valor,))
            revisar(codigo == 0, "aprobado=%r: termina sin error" % (valor,))
    with Escenario({"tuvocalia": dict(local(False), app="tuvocalia")}) as e:
        e.correr("publicar", "tuvocalia")
        revisar(e.apple.llamadas == [], "app sin fuente remota y sin aprobar: ni siquiera llama a Apple")


def prueba_seco():
    print("2. Modo seco: muestra lo que haria y nunca escribe")
    panel = PanelFalso({"version": 1, "app": "qfdeportes", "texto_promocional": "Texto del panel",
                        "eventos": [evento(id="qf-9")]})
    with Escenario({"qfdeportes": local(True)}, panel=panel) as e:
        codigo = e.correr("seco")
        revisar(e.apple.escrituras() == [], "seco con aprobado=true y fuente remota: cero escrituras en Apple")
        revisar("[seco] se crearia" in e.texto and "[seco] cambiaria el texto promocional" in e.texto,
                "seco explica lo que haria")
        revisar(not [c for c in panel.llamadas if c[0] == "POST"], "seco no avisa al panel")
        revisar(not os.path.exists(os.path.join(m.EST, "qfdeportes.json")), "seco no escribe el estado")
        revisar(codigo == 0, "seco termina sin error")
    with Escenario({"qfdeportes": local(False)}) as e:
        e.correr("seco")
        revisar(e.apple.escrituras() == [] and "vista previa" in e.texto and "[seco] se crearia" in e.texto,
                "seco con borrador sin aprobar: vista previa sin escribir")
    t = m.Trabajo("qfdeportes", "seco")
    try:
        t.pedir("POST", "/v1/appEvents", {})
        revisar(False, "la puerta de Apple bloquea POST en seco")
    except RuntimeError:
        revisar(True, "la puerta de Apple bloquea POST en seco")


def prueba_publicar_e_idempotencia():
    print("3. Publicar lo aprobado y no duplicar (idempotencia)")
    with Escenario({"qfdeportes": local(True)}) as e:
        codigo = e.correr("publicar")
        ap = e.apple
        revisar(codigo == 0, "publicar termina sin error")
        revisar(len(ap.eventos) == 1, "crea 1 evento")
        ev = next(iter(ap.eventos.values()))["attributes"]
        revisar(ev["referenceName"].startswith("qf-1 ") and ev["badge"] == "LIVE_EVENT" and ev["priority"] == "HIGH",
                "nombre de referencia con el id propio, badge y prioridad")
        sch = ev["territorySchedules"][0]
        revisar(sch["eventStart"] == "2026-12-11T00:00:00Z" and sch["eventEnd"] == "2026-12-11T02:30:00Z",
                "horas de Ecuador pasadas a UTC")
        revisar(sch["publishStart"] == "2026-11-29T15:10:00Z", "se publica lo antes posible (max 14 dias antes)")
        revisar(sch["territories"] == ["ECU", "USA"], "paises = los de la app (sin los apagados)")
        loc = next(iter(ap.ev_locs.values()))["attributes"]
        revisar(loc["locale"] == "es-MX" and loc["name"] == "Final de LigaPro", "texto del evento en es-MX")
        tipos = sorted(i["attributes"]["appEventAssetType"] for i in ap.ev_imgs.values())
        revisar(tipos == ["EVENT_CARD", "EVENT_DETAILS_PAGE"], "sube tarjeta y detalle")
        revisar(all(i["attributes"].get("uploaded") for i in ap.ev_imgs.values()), "confirma las imagenes subidas")
        revisar(ap.ver_locs["vl1"]["promotionalText"] == "Las noticias del fútbol ecuatoriano al día.",
                "texto promocional en la version a la venta")
        revisar(not any(r == "/v1/appStoreVersions" for mt, r in ap.escrituras() if mt == "POST"),
                "no crea version nueva de la app")
        revisar(len(ap.paginas) == 1 and len(ap.capturas) == 2, "pagina personalizada con 2 capturas")
        kw = [c for c in ap.llamadas if "relationships/searchKeywords" in c[1]]
        revisar(kw and [d["id"] for d in kw[0][2]["data"]] == ["goles", "ligapro"],
                "palabras clave: solo las que estan en la ficha aprobada")
        revisar(len(ap.envios) == 1, "un solo envio a revision")
        env = next(iter(ap.envios.values()))
        rels = sorted(it["rel"] for it in env["items"])
        revisar(rels == ["appCustomProductPageVersion", "appEvent"] and env["state"] == "WAITING_FOR_REVIEW",
                "envio solo de marketing (evento + pagina, sin version) y enviado")
        est = e.estado()
        revisar(est["eventos"]["qf-1"]["apple_id"] in ap.eventos, "estado guarda id propio -> id de Apple")
        escrituras_1 = len(ap.escrituras())
        # segunda corrida
        e.correr("publicar")
        revisar(len(ap.eventos) == 1 and len(ap.paginas) == 1 and len(ap.envios) == 1,
                "segunda corrida: no duplica evento, pagina ni envio")
        nuevas = ap.escrituras()[escrituras_1:]
        revisar(nuevas == [], "segunda corrida: cero escrituras (todo sin cambios)")
        # se pierde el archivo de estado: lo encuentra por el nombre de referencia
        os.remove(os.path.join(m.EST, "qfdeportes.json"))
        e.correr("publicar")
        revisar(len(ap.eventos) == 1 and len(ap.paginas) == 1, "sin archivo de estado: lo encuentra en Apple, no duplica")
        revisar(e.estado()["eventos"]["qf-1"]["apple_id"] in ap.eventos, "vuelve a escribir el mapa de ids")


def prueba_pasados():
    print("4. Eventos pasados o ya empezados")
    eventos = [evento(id="qf-pasado", inicio="2026-11-20T19:00:00-05:00", fin="2026-11-20T21:00:00-05:00"),
               evento(id="qf-empezado", inicio="2026-11-29T09:00:00-05:00", fin="2026-11-29T23:00:00-05:00"),
               evento(id="qf-pronto", inicio="2026-11-30T19:00:00-05:00", fin="2026-11-30T21:00:00-05:00")]
    with Escenario({"qfdeportes": local(True, eventos=eventos, paginas_personalizadas=[])}) as e:
        e.correr("publicar")
        refs = sorted(v["attributes"]["referenceName"].split()[0] for v in e.apple.eventos.values())
        revisar(refs == ["qf-pronto"], "solo se crea el futuro (no el pasado ni el ya empezado)")
        revisar("ya paso" in e.texto and "ya empezo" in e.texto, "explica por que no se envian")
        revisar("menos de 48 h" in e.texto, "avisa si empieza muy pronto para la revision")
        items = [it["obj"] for env in e.apple.envios.values() for it in env["items"]]
        revisar(len(items) == 1, "a revision solo va el futuro")


def prueba_fuente_remota():
    print("5. Fuente remota (panel de QF): caida, sin token, version mala, y todo lo de alli va aprobado")
    with Escenario({"qfdeportes": local(True, eventos=[], paginas_personalizadas=[])},
                   panel=PanelFalso(codigo=0)) as e:
        codigo = e.correr("publicar")
        revisar("no respondio bien" in e.texto, "fuente caida: avisa")
        revisar(e.apple.ver_locs["vl1"]["promotionalText"] == "Las noticias del fútbol ecuatoriano al día.",
                "fuente caida: sigue con lo local aprobado")
        revisar(codigo == 0, "fuente caida: no es error")
    with Escenario({"qfdeportes": local(False)}, token=None) as e:
        codigo = e.correr("publicar")
        revisar("falta el secreto QF_MARKETING_TOKEN" in e.texto and e.panel.llamadas == [],
                "sin token: se salta la fuente con aviso y no llama al panel")
        revisar(codigo == 0 and e.apple.escrituras() == [], "sin token y sin aprobar: nada")
    with Escenario({"qfdeportes": local(False)},
                   panel=PanelFalso({"version": 2, "app": "qfdeportes", "eventos": [evento()]})) as e:
        e.correr("publicar")
        revisar("otra version" in e.texto and not e.apple.eventos, "version distinta de 1: se ignora")
    remoto = {"version": 1, "app": "qfdeportes", "texto_promocional": "Hoy juega la Tri: síguelo en QF Deportes.",
              "eventos": [evento(id="qf-123")]}
    with Escenario({"qfdeportes": local(False)}, panel=PanelFalso(remoto)) as e:
        e.correr("publicar")
        refs = [v["attributes"]["referenceName"] for v in e.apple.eventos.values()]
        revisar(len(refs) == 1 and refs[0].startswith("qf-123"), "lo remoto se publica aunque lo local no este aprobado")
        revisar(e.apple.ver_locs["vl1"]["promotionalText"] == remoto["texto_promocional"], "texto promocional remoto")
        revisar(not e.apple.paginas, "la pagina local sin aprobar no se publica")
        get = [c for c in e.panel.llamadas if c[0] == "GET"][0]
        revisar(get[1] == "https://qfproducciones.com/api/appstore_marketing.php" and get[2] == "tok-de-prueba",
                "GET a la URL del contrato con el token")


def prueba_limites():
    print("6. Limites de caracteres, badge, duracion y precios")
    casos = [("nombre de 31", evento(nombre="x" * 31)), ("corta de 51", evento(descripcion_corta="x" * 51)),
             ("larga de 121", evento(descripcion_larga="x" * 121)), ("badge malo", evento(badge="FIESTA")),
             ("dura 10 min", evento(fin="2026-12-10T19:10:00-05:00")),
             ("dura 40 dias", evento(fin="2027-01-19T19:00:00-05:00")),
             ("precio", evento(descripcion_corta="Solo $2,99 al mes")), ("id malo", evento(id="qf 1/../x"))]
    for nombre, ev in casos:
        revisar(m.errores_evento(ev, "qfdeportes") != [], "rechaza: " + nombre)
    revisar(m.errores_evento(evento(nombre="x" * 30, descripcion_corta="y" * 50, descripcion_larga="z" * 120),
                             "qfdeportes") == [], "acepta justo en el limite (30/50/120)")
    revisar(m.errores_texto_promocional("x" * 171, "qfdeportes") != [], "texto promocional de 171: rechaza")
    revisar(m.errores_texto_promocional("x" * 170, "qfdeportes") == [], "texto promocional de 170: acepta")
    revisar(m.errores_texto_promocional("Plan mensual por USD 5", "qfdeportes") != [], "precios en QF Deportes: rechaza")
    revisar(m.errores_texto_promocional("Pase 24 h y plan Completo con compras de Apple", "tubroadcast") == [],
            "TuBroadcast puede nombrar sus planes de Apple")
    with Escenario({"qfdeportes": local(True, texto_promocional="x" * 171,
                                        eventos=[evento(nombre="x" * 31)], paginas_personalizadas=[])}) as e:
        codigo = e.correr("publicar")
        revisar(not e.apple.eventos and e.apple.ver_locs["vl1"]["promotionalText"] == "viejo",
                "con errores no se manda nada a Apple")
        revisar(codigo == 1, "con errores el resultado es 1 (rojo en GitHub)")


def prueba_estado_panel():
    print("7. POST de estado al panel de QF")
    remoto = {"version": 1, "app": "qfdeportes", "texto_promocional": "Hoy juega la Tri.",
              "eventos": [evento(id="qf-123"), evento(id="qf-mal", nombre="x" * 40)]}
    panel = PanelFalso(remoto)
    with Escenario({"qfdeportes": local(False)}, panel=panel) as e:
        e.correr("publicar")
        posts = [c for c in panel.llamadas if c[0] == "POST"]
        revisar(len(posts) == 1 and posts[0][1] == "https://qfproducciones.com/api/appstore_estado.php",
                "un POST a appstore_estado.php")
        cuerpo = posts[0][3]
        revisar(posts[0][2] == "tok-de-prueba", "con el mismo token Bearer")
        revisar(set(cuerpo) == {"app", "fecha", "resultados", "texto_promocional"} and cuerpo["app"] == "qfdeportes",
                "cuerpo con app, fecha, resultados y texto_promocional")
        revisar(cuerpo["texto_promocional"] == "actualizado", "texto_promocional: actualizado")
        res = {r["id"]: r for r in cuerpo["resultados"]}
        revisar(res["qf-123"]["estado"] == "enviado a revision" and res["qf-123"]["apple_id"],
                "evento bueno: enviado a revision con apple_id")
        revisar(res["qf-mal"]["estado"] == "error" and "nombre" in res["qf-mal"]["mensaje"], "evento malo: error con motivo")
        validos = {"creado", "actualizado", "enviado a revision", "aprobado", "rechazado", "error"}
        revisar(all(r["estado"] in validos for r in cuerpo["resultados"]), "estados solo del contrato")
        revisar(re.match(r"^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\dZ$", cuerpo["fecha"]), "fecha ISO")
        # segunda corrida: sin cambios -> estado de Apple
        e.correr("publicar")
        cuerpo2 = [c for c in panel.llamadas if c[0] == "POST"][-1][3]
        r2 = {r["id"]: r for r in cuerpo2["resultados"]}
        revisar(r2["qf-123"]["estado"] == "enviado a revision" and cuerpo2["texto_promocional"] == "sin cambios",
                "segunda corrida: informa el estado de Apple y texto sin cambios")
        # Apple lo aprueba -> modo estado
        for v in e.apple.eventos.values():
            v["attributes"]["eventState"] = "APPROVED"
        antes = len(e.apple.escrituras())
        e.correr("estado")
        cuerpo3 = [c for c in panel.llamadas if c[0] == "POST"][-1][3]
        revisar({r["id"]: r["estado"] for r in cuerpo3["resultados"]}.get("qf-123") == "aprobado",
                "modo estado: avisa aprobado")
        revisar(len(e.apple.escrituras()) == antes, "modo estado no escribe en Apple")
    panel_caido = PanelFalso(remoto, codigo_estado=500)
    with Escenario({"qfdeportes": local(False)}, panel=panel_caido) as e:
        codigo = e.correr("publicar")
        revisar("no recibio el estado" in e.texto, "si el POST falla: solo avisa")
        revisar(codigo == 1, "(el error del evento malo sigue contando)")
    panel_caido = PanelFalso({"version": 1, "app": "qfdeportes", "eventos": [evento(id="qf-123")]}, codigo_estado=500)
    with Escenario({"qfdeportes": local(False)}, panel=panel_caido) as e:
        codigo = e.correr("publicar")
        revisar(codigo == 0, "POST de estado caido no vuelve rojo el trabajo")


def prueba_imagenes():
    print("8. Imagenes del evento")
    for tipo, (an, al) in (("tarjeta", (1920, 1080)), ("detalle", (1080, 1920))):
        im = Image.open(io.BytesIO(imagen_evento.generar("qfdeportes", "Final de LigaPro", tipo, "Sigue la final")))
        revisar(im.size == (an, al) and im.mode == "RGB", "generada %s %dx%d RGB" % (tipo, an, al))
    remoto = {"version": 1, "app": "qfdeportes", "eventos": [
        evento(id="qf-a", imagen_tarjeta="https://qfproducciones.com/t.png", imagen_detalle="https://qfproducciones.com/d.png"),
        evento(id="qf-b", imagen_tarjeta="https://otro-sitio.com/t.png", imagen_detalle="https://qfproducciones.com/mal.png")]}
    with Escenario({"qfdeportes": local(False)}, panel=PanelFalso(remoto)) as e:
        e.descargas = {"https://qfproducciones.com/t.png": png(3840, 2160, "RGBA"),
                       "https://qfproducciones.com/d.png": png(1080, 1920),
                       "https://qfproducciones.com/mal.png": png(1000, 1000)}
        e.correr("publicar")
        revisar(len(e.apple.eventos) == 2, "los dos eventos se crean")
        revisar(len(e.apple.subidas) == 4, "4 imagenes subidas")
        revisar("otro-sitio" not in str([c for c in e.panel.llamadas]) and "solo se aceptan imagenes de" in e.texto,
                "imagen de otro dominio en lo remoto: no se baja, se usa la generada")
        revisar("mide 1000x1000" in e.texto, "imagen cuadrada: se avisa y se usa la generada")
        res = [r for r in e.panel.llamadas if r[0] == "POST"][0][3]["resultados"]
        revisar(any("se usa la generada" in r["mensaje"] for r in res if r["id"] == "qf-b"),
                "el aviso de la imagen llega al panel")


def prueba_borrar_y_cambios():
    print("9. Borrar, cambios en eventos aprobados y envio borrador ajeno")
    remoto = {"version": 1, "app": "qfdeportes", "eventos": [evento(id="qf-1")]}
    panel = PanelFalso(remoto)
    with Escenario({"qfdeportes": local(False)}, panel=panel) as e:
        e.correr("publicar")
        apple_id = next(iter(e.apple.eventos))
        e.apple.eventos[apple_id]["attributes"]["eventState"] = "APPROVED"
        panel.respuesta = {"version": 1, "app": "qfdeportes",
                           "eventos": [evento(id="qf-1", nombre="Otro nombre", fin="2026-12-10T22:00:00-05:00")]}
        e.correr("publicar")
        attrs = e.apple.eventos[apple_id]["attributes"]
        revisar(attrs["territorySchedules"][0]["eventEnd"] == "2026-12-11T03:00:00Z", "aprobado: cambia la fecha de fin")
        revisar("Apple no deja cambiar textos" in e.texto, "aprobado: avisa que los textos no se pueden cambiar")
        revisar(e.apple.ev_locs[next(iter(e.apple.ev_locs))]["attributes"]["name"] == "Final de LigaPro",
                "aprobado: el texto en Apple no se toca")
        panel.respuesta = {"version": 1, "app": "qfdeportes", "eventos": [evento(id="qf-1", borrar=True)]}
        e.correr("publicar")
        revisar(apple_id not in e.apple.eventos and "qf-1" not in e.estado()["eventos"], "borrar: lo borra de Apple y del estado")
    with Escenario({"qfdeportes": local(False)}, panel=PanelFalso(remoto)) as e:
        e.correr("publicar")
        apple_id = next(iter(e.apple.eventos))
        e.apple.eventos[apple_id]["attributes"]["eventState"] = "PUBLISHED"
        e.panel.respuesta = {"version": 1, "app": "qfdeportes", "eventos": [evento(id="qf-1", borrar=True)]}
        codigo = e.correr("publicar")
        revisar(apple_id in e.apple.eventos and "Apple no dejo borrarlo" in e.texto, "publicado: Apple no deja borrar, se avisa")
        revisar(codigo == 1, "y cuenta como error")
    apple = AppleFalsa()
    apple.envios["envX"] = {"state": "READY_FOR_REVIEW", "items": [{"id": "i0", "rel": "appStoreVersion", "obj": "v2"}]}
    with Escenario({"qfdeportes": local(False)}, panel=PanelFalso(remoto), apple=apple) as e:
        e.correr("publicar")
        revisar(apple.envios["envX"]["state"] == "READY_FOR_REVIEW" and len(apple.envios) == 1,
                "envio borrador con una version: no se toca ni se envia")
        revisar("NO se toca" in e.texto, "lo explica")
        e.apple.envios.clear()
        e.correr("publicar")
        revisar(len(apple.envios) == 1 and next(iter(apple.envios.values()))["state"] == "WAITING_FOR_REVIEW",
                "cuando ya no hay borrador ajeno: lo envia en la siguiente corrida")


def prueba_mas_casos():
    print("9b. Evento publicado (fecha de publicacion) y envio borrador propio")
    remoto = {"version": 1, "app": "qfdeportes", "eventos": [evento(id="qf-1")]}
    with Escenario({"qfdeportes": local(False)}, panel=PanelFalso(remoto)) as e:
        e.correr("publicar")
        apple_id = next(iter(e.apple.eventos))
        attrs = e.apple.eventos[apple_id]["attributes"]
        attrs["eventState"] = "PUBLISHED"
        attrs["territorySchedules"][0]["publishStart"] = "2026-11-28T00:00:00Z"
        e.panel.respuesta = {"version": 1, "app": "qfdeportes", "eventos": [evento(id="qf-1", fin="2026-12-10T23:00:00-05:00")]}
        e.correr("publicar")
        sch = e.apple.eventos[apple_id]["attributes"]["territorySchedules"][0]
        revisar(sch["publishStart"] == "2026-11-28T00:00:00Z" and sch["eventEnd"] == "2026-12-11T04:00:00Z",
                "publicado: cambia el fin y deja la fecha de publicacion que ya paso")
    apple = AppleFalsa()
    with Escenario({"qfdeportes": local(False)}, panel=PanelFalso(remoto), apple=apple) as e:
        # primera corrida: el envio falla al mandarse (queda borrador con el evento adentro)
        apple.fallar[("PATCH", r"^/v1/reviewSubmissions/")] = (409, {"errors": [{"title": "falla de prueba"}]})
        e.correr("publicar")
        revisar(len(apple.envios) == 1 and next(iter(apple.envios.values()))["state"] == "READY_FOR_REVIEW",
                "si Apple no deja enviar: queda el borrador y se reporta error")
        apple.fallar.clear()
        e.correr("publicar")
        env = next(iter(apple.envios.values()))
        revisar(len(apple.envios) == 1 and len(env["items"]) == 1 and env["state"] == "WAITING_FOR_REVIEW",
                "siguiente corrida: reusa ese borrador sin repetir el evento y lo envia")


def prueba_secretos():
    print("10. No imprime secretos")
    with Escenario({"qfdeportes": local(True)}, token="SECRETO-NO-IMPRIMIR") as e:
        e.correr("publicar")
        revisar("SECRETO-NO-IMPRIMIR" not in e.texto, "el token no sale en el registro")


def prueba_archivos_del_repo():
    print("11. Los archivos de marketing del repo")
    raiz = os.path.dirname(os.path.dirname(AQUI))
    carpeta = os.path.join(raiz, "publicacion", "marketing")
    fichas = sorted(f[:-5] for f in os.listdir(os.path.join(raiz, "publicacion", "fichas")) if f.endswith(".json"))
    archivos = sorted(f[:-5] for f in os.listdir(carpeta) if f.endswith(".json"))
    revisar(archivos == fichas, "hay un archivo de marketing por cada app (%d)" % len(archivos))
    for app in archivos:
        with open(os.path.join(carpeta, app + ".json"), encoding="utf-8") as f:
            d = json.load(f)
        malos = []
        if d.get("texto_promocional"):
            malos += m.errores_texto_promocional(d["texto_promocional"], app)
        for ev in d.get("eventos") or []:
            malos += m.errores_evento(ev, app)
        viejo = m.PUB
        for pag in d.get("paginas_personalizadas") or []:
            malos += m.errores_pagina(pag, app)
        m.PUB = viejo
        revisar(d.get("app") == app and "aprobado" in d and not malos, "%s: valido%s" % (app, (" " + str(malos)) if malos else ""))


if __name__ == "__main__":
    for prueba in (prueba_no_aprobado, prueba_seco, prueba_publicar_e_idempotencia, prueba_pasados,
                   prueba_fuente_remota, prueba_limites, prueba_estado_panel, prueba_imagenes,
                   prueba_borrar_y_cambios, prueba_mas_casos, prueba_secretos, prueba_archivos_del_repo):
        prueba()
    print("\n%d bien, %d mal" % (BIEN[0], len(MAL)))
    for x in MAL:
        print("  MAL: " + x)
    sys.exit(1 if MAL else 0)
