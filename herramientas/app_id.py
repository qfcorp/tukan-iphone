#!/usr/bin/env python3
"""Registra el App ID (bundle) de una app si falta y dice si ya existe en App Store Connect.
Uso: python3 herramientas/app_id.py <bundle> <nombre>
Crear la APP no se puede por programa: App Store Connect > Apps > + > Nueva app."""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from asc import error_corto, pedir  # noqa: E402

bundle, nombre = sys.argv[1], sys.argv[2]
st, r = pedir("GET", "/v1/bundleIds?filter[identifier]=%s&limit=50" % bundle)
if st != 200:
    sys.exit("No pude leer los App ID (%s): %s" % (st, error_corto(r)))
if any(b["attributes"]["identifier"] == bundle for b in r["data"]):
    print("App ID: ya estaba", bundle)
else:
    st, r = pedir("POST", "/v1/bundleIds", {"data": {"type": "bundleIds", "attributes": {
        "identifier": bundle, "name": nombre, "platform": "IOS"}}})
    if st != 201:
        sys.exit("No pude registrar el App ID (%s): %s" % (st, error_corto(r)))
    print("App ID: registrado", bundle)
st, r = pedir("GET", "/v1/apps?filter[bundleId]=" + bundle)
existe = st == 200 and bool(r["data"])
print("App en App Store Connect:", "si, " + r["data"][0]["id"] if existe else "NO (Apps > + > Nueva app)")
if os.environ.get("GITHUB_OUTPUT"):
    with open(os.environ["GITHUB_OUTPUT"], "a") as f:
        f.write("existe=%s\n" % ("si" if existe else "no"))
