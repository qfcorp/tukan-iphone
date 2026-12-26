#!/bin/bash
# Arma los iconos y el proyecto de Xcode de TuBroadcast (app nativa, no es cascaron web).
# Uso (en la Mac de GitHub): bash nativas/tubroadcast/preparar.sh
# NDI: baja el SDK con bajar_ndi.sh. TB_NDI=obligatorio -> si no se puede, falla (asi publica TestFlight);
#      TB_NDI=no -> no lo baja; sin nada -> lo intenta y, si no se puede, arma la app sin NDI y lo avisa.
set -euo pipefail
AQUI="$(cd "$(dirname "$0")" && pwd)"
RAIZ="$(cd "$AQUI/../.." && pwd)"
SALIDA="$RAIZ/construir/tubroadcast"
rm -rf "$SALIDA"; mkdir -p "$SALIDA"
cp -R "$AQUI/Sources" "$AQUI/OMT" "$AQUI/NDI" "$AQUI/Recursos" "$AQUI/Tests" "$AQUI/TuBroadcast.storekit" "$AQUI/project.yml" "$SALIDA/"
A="$SALIDA/Assets.xcassets"; mkdir -p "$A/AppIcon.appiconset" "$A/ColorFondo.colorset"
echo '{"info":{"author":"xcode","version":1}}' > "$A/Contents.json"
# Apple exige el icono sin transparencia: se pasa por JPEG y vuelve a PNG
sips -s format jpeg -z 1024 1024 "$AQUI/icono.png" --out "$SALIDA/ic.jpg" >/dev/null
sips -s format png "$SALIDA/ic.jpg" --out "$A/AppIcon.appiconset/AppIcon.png" >/dev/null
rm "$SALIDA/ic.jpg"
cat > "$A/AppIcon.appiconset/Contents.json" <<'J'
{"images":[{"filename":"AppIcon.png","idiom":"universal","platform":"ios","size":"1024x1024"}],"info":{"author":"xcode","version":1}}
J
cat > "$A/ColorFondo.colorset/Contents.json" <<'J'
{"colors":[{"idiom":"universal","color":{"color-space":"srgb","components":{"red":"0.000","green":"0.000","blue":"0.000","alpha":"1.000"}}}],"info":{"author":"xcode","version":1}}
J
cat > "$SALIDA/datos.env" <<'J'
PRODUCTO=TuBroadcast
BUNDLE_ID=com.tukansoftware.tubroadcast
URL_APP='(app nativa: camara + RTMP/SRT)'
VERSION=1.0.5
COMPILACION=1
J
# --- NDI (solo para el iPhone de verdad: la libreria del SDK no trae arm64 de simulador) ---
if [ "${TB_NDI:-}" != "no" ]; then
  # En un proceso aparte: dentro de un «if», bash no aplica «set -e» a los subprocesos de este mismo script.
  if ! bash "$AQUI/bajar_ndi.sh"; then
    if [ "${TB_NDI:-}" = "obligatorio" ]; then echo "::error::No se pudo bajar el SDK de NDI: no se arma la app sin el."; exit 1; fi
    echo "::warning::No se pudo bajar el SDK de NDI: esta compilacion NO trae NDI."
  fi
fi
mkdir -p "$SALIDA/Licencias"
if [ "${TB_NDI:-}" != "no" ] && [ -f "$RAIZ/terceros/ndi/listo" ]; then
  cp "$RAIZ/terceros/ndi/libndi_licenses.txt" "$SALIDA/Licencias/"
  cat > "$SALIDA/NDI.xcconfig" <<'J'
NDI_DIR = $(PROJECT_DIR)/../../terceros/ndi
GCC_PREPROCESSOR_DEFINITIONS[sdk=iphoneos*] = $(inherited) TB_CON_NDI=1
HEADER_SEARCH_PATHS[sdk=iphoneos*] = $(inherited) "$(NDI_DIR)/include"
OTHER_LDFLAGS[sdk=iphoneos*] = $(inherited) "$(NDI_DIR)/lib/iOS/libndi_ios.a" -lc++ -framework Accelerate -framework AudioToolbox -framework CoreMedia -framework CoreVideo -framework Foundation -framework Network -framework Security -framework SystemConfiguration -framework UIKit -framework VideoToolbox
J
  echo "NDI: SI (iPhone de verdad)"
else
  echo "// Sin el SDK de NDI" > "$SALIDA/NDI.xcconfig"
  echo "NDI: NO"
fi
cd "$SALIDA" && xcodegen generate
echo "Listo: construir/tubroadcast"
