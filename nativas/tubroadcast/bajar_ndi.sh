#!/bin/bash
# Baja el SDK GRATIS de NDI para Apple y deja lo de iPhone en terceros/ndi/ (en .gitignore: NUNCA se sube a GitHub).
# NDI® is a registered trademark of Vizrt NDI AB. https://ndi.video
# En el registro (es publico) solo van nombres de archivos, version y arquitecturas; nunca el contenido del SDK.
# Uso (en la Mac de GitHub): bash nativas/tubroadcast/bajar_ndi.sh
set -euo pipefail
RAIZ="$(cd "$(dirname "$0")/../.." && pwd)"
DEST="$RAIZ/terceros/ndi"
URL="https://downloads.ndi.tv/SDK/NDI_SDK_Mac/Install_NDI_SDK_v6_Apple.pkg"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
curl -fsSL --retry 3 --max-time 600 "$URL" -o "$TMP/ndi.pkg"
ls -l "$TMP/ndi.pkg" | awk '{print $5}'
pkgutil --check-signature "$TMP/ndi.pkg" | head -6
pkgutil --expand-full "$TMP/ndi.pkg" "$TMP/sdk" >/dev/null
cd "$TMP/sdk"
find . -maxdepth 9 | grep -v -i -E "Resources/.*lproj|\.nib|\.html$" | head -400
echo "=== librerias"
find . -name "*.a" -o -name "*.dylib" -o -name "*.xcframework" -o -name "*.tbd" | while read -r f; do echo "$f $(stat -f %z "$f")"; lipo -info "$f" 2>/dev/null | sed 's/.*: //' || true; done
