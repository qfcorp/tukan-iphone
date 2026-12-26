#!/bin/bash
# Baja el SDK GRATIS de NDI para Apple y deja lo necesario en terceros/ndi/ (en .gitignore: NUNCA se sube a GitHub).
# NDI® is a registered trademark of Vizrt NDI AB. https://ndi.video
# Este repositorio y sus registros son PUBLICOS: aqui solo se muestran nombres, version y arquitecturas, nunca el
# contenido del SDK. Tampoco guardarlo como artifact ni en la cache de Actions.
# Uso (en una Mac): bash nativas/tubroadcast/bajar_ndi.sh
set -euo pipefail
RAIZ="$(cd "$(dirname "$0")/../.." && pwd)"
DEST="$RAIZ/terceros/ndi"
URL="https://downloads.ndi.tv/SDK/NDI_SDK_Mac/Install_NDI_SDK_v6_Apple.pkg"
if [ -f "$DEST/listo" ]; then echo "NDI ya esta en terceros/ndi"; exit 0; fi
rm -rf "$DEST"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
echo "Bajando el SDK de NDI para Apple (unos 470 MB)..."
curl -fsSL --retry 3 --connect-timeout 30 --max-time 900 "$URL" -o "$TMP/ndi.pkg"
# Debe venir firmado por NDI (NewTek) y notarizado por Apple.
FIRMA="$(pkgutil --check-signature "$TMP/ndi.pkg")"
grep -q "Developer ID Installer: NewTek, Inc. (W8U66ET244)" <<<"$FIRMA" || { echo "ERROR: el paquete no trae la firma de NDI"; exit 1; }
# Se abre sin instalar nada.
pkgutil --expand-full "$TMP/ndi.pkg" "$TMP/abierto" >/dev/null
SDK="$TMP/abierto/NDI_SDK_Component.pkg/Payload/NDI SDK for Apple"
mkdir -p "$DEST/lib/iOS" "$DEST/lib/macOS"
cp -R "$SDK/include" "$DEST/include"
cp "$SDK/lib/iOS/libndi_ios.a" "$DEST/lib/iOS/"
cp "$SDK/lib/macOS/libndi.dylib" "$DEST/lib/macOS/"        # solo para la prueba del puente en la Mac
cp "$SDK/licenses/libndi_licenses.txt" "$DEST/"            # va dentro de la app
cp "$SDK/NDI SDK License Agreement.pdf" "$SDK/documentation/NDI SDK Documentation.pdf" "$SDK/Version.txt" "$DEST/"
touch "$DEST/listo"
echo "Version: $(head -c 200 "$DEST/Version.txt" | head -2 | tr '\n\r' '  ')"
lipo -info "$DEST/lib/iOS/libndi_ios.a" | sed 's/.*are: /libndi_ios.a: /'
echo "Listo: terceros/ndi"
