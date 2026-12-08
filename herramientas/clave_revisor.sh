#!/usr/bin/env bash
# clave_revisor.sh - pone la MISMA clave del revisor de Apple y Google en todos los programas Tukan de ESTE servidor.
#
# Uso (una sola linea, en cualquier servidor: Tukan, Erp, VPS de correos, Laptop qf):
#   curl -fsSL https://raw.githubusercontent.com/qfcorp/tukan-iphone/main/herramientas/clave_revisor.sh -o /tmp/clave_revisor.sh && sudo bash /tmp/clave_revisor.sh
#
# - Pide la clave UNA vez (no se ve al escribirla; 8 caracteres o mas; si es corta, sale sin tocar nada).
# - Recorre los programas conocidos. Solo corre los que estan instalados en este servidor (existe su script o su contenedor).
# - Cada programa rehace SOLO su empresa/cuenta DE EJEMPLO del revisor (los scripts se niegan si el correo es de una empresa real).
# - La clave va por la variable de entorno REVISOR_CLAVE (nunca en la linea de comandos) y nunca se imprime.
# - Si el programa del servidor es viejo (su codigo no conoce REVISOR_CLAVE) no se corre: sale "VIEJO" (actualizarlo y repetir).
# - Al final: "OK x", "NO INSTALADO x", "VIEJO x (...)" o "ERROR x (mensaje)". Mensajes sin tildes a proposito (SSH desde el celular).
#
# Pruebas (entorno simulado, sin tocar nada real): bash herramientas/pruebas/probar_clave_revisor.sh
set -u

WWW="${CLAVE_REVISOR_WWW:-/var/www}"            # las pruebas usan una carpeta falsa
TTY="${CLAVE_REVISOR_TTY:-/dev/tty}"            # de donde se lee la clave
SOLO="${1:-}"                                    # opcional: solo esos programas, separados por coma (ej. tudron,tufactura)

if [ "$(id -u)" != 0 ] && [ "${CLAVE_REVISOR_PRUEBA:-0}" != 1 ]; then
  echo "Correlo con sudo: sudo bash /tmp/clave_revisor.sh"
  exit 1
fi

# id|modo|script|archivo que debe conocer REVISOR_CLAVE|contenedor
#   modo www    = sudo -u www-data php SCRIPT crear
#   modo root   = php SCRIPT crear (como root, igual que su manual)
#   modo docker = docker exec -u www-data CONTENEDOR php SCRIPT crear (rutas dentro del contenedor)
PROGRAMAS="tudron|www|tudron/deploy/demo_google.php|tudron/deploy/demo_google.php|
tufactura|www|tufactura/deploy/demo_google.php|tufactura/deploy/demo_google.php|
tuflota|www|tuflota/deploy/demo_google.php|tuflota/deploy/demo_google.php|
tusalon|www|tusalon/deploy/demo_google.php|tusalon/src/DemoGoogle.php|
tuspa|www|tuspa/deploy/demo_google.php|tuspa/deploy/demo_google.php|
tugroomer|www|tugroomer/bin/revisor_google.php|tugroomer/bin/revisor_google.php|
tuguarderia|root|tuguarderia/db/revisor_google.php|tuguarderia/db/revisor_google.php|
tulavadora|www|tulavadora/deploy/demo_google.php|tulavadora/bin/demo.php|
tumecanica|www|tumecanica/deploy/demo_google.php|tumecanica/bin/demo.php|
tuevento|www|tuevento/deploy/demo_google.php|tuevento/src/DemoGoogle.php|
tuplanner|www|tuplanner/deploy/demo_google.php|tuplanner/src/DemoGoogle.php|
tuhospedaje|www|tuhospedaje/deploy/demo_google.php|tuhospedaje/src/DemoGoogle.php|
tuwhatsapp|www|tuwhatsapp/deploy/demo_google.php|tuwhatsapp/src/DemoGoogle.php|
tuconsultorio|www|tuconsultorio/deploy/demo_google.php|tuconsultorio/deploy/demo_google.php|
tugym|www|tugym/deploy/demo_google.php|tugym/deploy/demo_google.php|
tucondominio|www|tucondominio/deploy/demo_google.php|tucondominio/deploy/demo_google.php|
tuguarderiainfantil|root|tuguarderiainfantil/db/revisor_google.php|tuguarderiainfantil/db/revisor_google.php|
tuveterinaria|www|tuveterinaria/deploy/demo_google.php|tuveterinaria/deploy/demo_google.php|
tuconsultoriodental|www|tuconsultoriodental/deploy/demo_google.php|tuconsultoriodental/deploy/demo_google.php|
tuoptica|www|tuoptica/deploy/demo_google.php|tuoptica/deploy/demo_google.php|
tuabogado|www|tuabogado/deploy/demo_google.php|tuabogado/deploy/demo_google.php|
tutour|www|tutour/deploy/demo_google.php|tutour/deploy/demo_google.php|
tuinmobiliaria|www|tuinmobiliaria/deploy/demo_google.php|tuinmobiliaria/deploy/demo_google.php|
jdlogistica|root|jdlogistica/deploy/demo_google.php|jdlogistica/deploy/demo_google.php|
tuacademia|docker|/var/www/tuacademia/app/revisor_google.php|/var/www/tuacademia/app/play.php|tuacademia-php
tuvocalia|docker|/var/www/ligas/app/revisor_google.php|/var/www/ligas/app/app_android.php|tuvocalia-php"

C=""
if ! IFS= read -r -s -p "Clave: " C < "$TTY"; then
  echo; echo "No se pudo leer la clave. No se cambio nada."; exit 1
fi
echo
if [ "${#C}" -lt 8 ]; then
  echo "La clave debe tener 8 caracteres o mas. No se cambio nada."
  exit 1
fi
# (29 nov 2026) Se pide dos veces: el 28 nov ninguna app entro porque la clave quedo escrita distinta
C2=""
IFS= read -r -s -p "Repite la clave: " C2 < "$TTY" || true
echo
if [ "$C" != "$C2" ]; then
  echo "Las dos claves no son iguales. No se cambio nada. Vuelve a correrlo."
  exit 1
fi
unset C2
# Pista sin mostrar la clave: largo, primera y ultima letra, y aviso de espacios
ESP=""; case "$C" in *" "*) ESP=" (OJO: tiene espacios)";; esac
echo "Clave de ${#C} caracteres, empieza con '${C:0:1}' y termina con '${C: -1}'${ESP}."
export REVISOR_CLAVE="$C"

# Quita la clave (y tildes) de cualquier texto antes de mostrarlo
limpiar() {
  local t="$1"
  t="${t//"$C"/[clave]}"
  printf '%s' "$t" | tr '\n\r\t' '   ' | sed -e 's/  */ /g;s/^ //;s/ $//' \
    -e 's/á/a/g;s/é/e/g;s/í/i/g;s/ó/o/g;s/ú/u/g;s/ñ/n/g;s/Á/A/g;s/É/E/g;s/Í/I/g;s/Ó/O/g;s/Ú/U/g;s/Ñ/N/g' | cut -c1-160
}

docker_activo() {   # el contenedor existe y esta corriendo
  command -v docker > /dev/null 2>&1 && docker ps --format '{{.Names}}' < /dev/null 2>/dev/null | grep -qx "$1"
}

RESUMEN=()
FALLAS=0
while IFS='|' read -r id modo script soporte contenedor; do
  [ -n "$id" ] || continue
  if [ -n "$SOLO" ] && ! printf ',%s,' "$SOLO" | grep -q ",$id,"; then continue; fi
  if [ "$modo" = docker ]; then
    if ! docker_activo "$contenedor"; then RESUMEN+=("NO INSTALADO $id"); continue; fi
    if ! docker exec "$contenedor" test -f "$script" < /dev/null 2>/dev/null; then RESUMEN+=("NO INSTALADO $id"); continue; fi
    if ! docker exec "$contenedor" grep -q REVISOR_CLAVE "$soporte" < /dev/null 2>/dev/null; then
      RESUMEN+=("VIEJO $id (no conoce REVISOR_CLAVE: actualizarlo y repetir)"); FALLAS=$((FALLAS+1)); continue
    fi
    echo "== $id"
    salida=$(docker exec -e REVISOR_CLAVE -u www-data "$contenedor" php "$script" crear < /dev/null 2>&1); rc=$?
  else
    if [ ! -f "$WWW/$script" ]; then RESUMEN+=("NO INSTALADO $id"); continue; fi
    if ! grep -q REVISOR_CLAVE "$WWW/$soporte" 2>/dev/null; then
      RESUMEN+=("VIEJO $id (no conoce REVISOR_CLAVE: correr actualizar $id y repetir)"); FALLAS=$((FALLAS+1)); continue
    fi
    echo "== $id"
    if [ "$modo" = www ]; then
      # La clave entra por la entrada estandar (no depende de la politica de sudo con el entorno y no sale en la lista de procesos)
      salida=$(cd / && printf '%s\n' "$C" | sudo -u www-data bash -c 'IFS= read -r REVISOR_CLAVE; export REVISOR_CLAVE; exec php "$0" crear < /dev/null' "$WWW/$script" 2>&1); rc=$?
    else
      salida=$(cd / && php "$WWW/$script" crear < /dev/null 2>&1); rc=$?
    fi
  fi
  if [ "$rc" != 0 ]; then
    RESUMEN+=("ERROR $id ($(limpiar "$(printf '%s\n' "$salida" | grep -v '^[[:space:]]*$' | tail -2)"))"); FALLAS=$((FALLAS+1))
  elif printf '%s' "$salida" | grep -Eq '(Demo|Revisor)-[0-9]{6}'; then
    # Puso una clave al azar: ese programa no tomo REVISOR_CLAVE
    RESUMEN+=("ERROR $id (puso una clave al azar, no la suya: actualizar $id y repetir)"); FALLAS=$((FALLAS+1))
  else
    RESUMEN+=("OK $id")
  fi
done <<< "$PROGRAMAS"

unset REVISOR_CLAVE C
echo
echo "RESUMEN (usuario del revisor en las apps: el de siempre; clave: la que acaba de escribir)"
for l in "${RESUMEN[@]}"; do echo "  $l"; done
[ "$FALLAS" = 0 ] && echo "Listo." || echo "Hay $FALLAS con problemas (ver arriba)."
[ "$FALLAS" = 0 ]
