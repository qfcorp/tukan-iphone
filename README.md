# Tukán iPhone — apps de iPhone de Tukán Software

Aquí se hacen las apps de **iPhone** de los programas Tukán, **sin tener una Mac**:
GitHub presta una Mac en la nube que compila, prueba y (más adelante) sube cada app a Apple.

> Este repositorio es **público** a propósito: en repositorios públicos los minutos de Mac
> de GitHub Actions son **gratis**. Aquí **solo** va el "cascarón" de cada app
> (nombre, ícono, color y la dirección web que abre). El código de los programas,
> las bases de datos y las claves **no** van aquí. Las claves de Apple se guardan en
> **Settings → Secrets**, que quedan ocultas aunque el repo sea público.

## Cómo funciona cada app

Cada app abre la página web del programa a pantalla completa (como en Android con `qfcorp/tukan-apps`).
Lo que se cambia en la web se ve en la app **sin subir nada a Apple**. Solo se compila otra versión
si cambia el nombre, el ícono, el color o la dirección.

La app trae, además: botón **Reintentar** si no hay internet, jalar hacia abajo para recargar,
deslizar para volver atrás, los enlaces de WhatsApp/teléfono/correo y de otros sitios se abren fuera
de la app, permisos de cámara/fotos/ubicación con su explicación, y la marca `TukanIOS` en el
navegador para que el servidor sepa que es la app de iPhone.

## Apps

| App | Carpeta | Identificador (bundle) | Dirección |
|---|---|---|---|
| Flota Tukán | `apps/tuflota` | `com.tukansoftware.flotatukan` | https://tuflota.tukanec.com/ |
| TuDron | `apps/tudron` | `com.tukansoftware.tudron` | https://tudron.tukanec.com/?r=inicio&app=1 |
| TuConsultorio | `apps/tuconsultorio` | `com.tukansoftware.tuconsultorio` | https://tuconsultorio.tukanec.com/?r=inicio&app=ios |
| TuGym | `apps/tugym` | `com.tukansoftware.tugym` | https://tugym.tukanec.com/?r=inicio&app=ios |
| TuCondominio | `apps/tucondominio` | `com.tukansoftware.tucondominio` | https://tucondominio.tukanec.com/?r=inicio&app=ios |

## Compilar y probar (desde el celular)

1. Abre **https://github.com/qfcorp/tukan-iphone/actions**
2. Toca **Compilar y probar apps de iPhone** → **Run workflow**.
3. En **App** escribe `todas`, `tuflota` o `tudron` → **Run workflow**.
4. Espera unos 10 minutos. Debe salir el ✅ verde y en el resumen **ABRE BIEN**.
   La foto de la app en el simulador queda en **Artifacts** (`prueba-<app>`) por 3 días.

También se compila solo cada vez que se cambia algo en `apps/`, `plantilla/` o `herramientas/`.

## Agregar una app nueva

1. Crea la carpeta `apps/<app>/` con un `app.json` como el de `apps/tuflota/app.json`.
2. (Opcional) pon un `icono.png` cuadrado de 1024×1024. Si no hay, se toma el ícono más grande
   de la página web; si tampoco hay, se usa un cuadro del color de la app.
3. Sube el cambio a `main`: se compila y se prueba sola.

Campos de `app.json`: `nombre`, `nombre_corto` (lo que sale debajo del ícono), `producto`
(solo letras y números), `bundle_id`, `url`, `color_fondo` (`#RRGGBB`), `version`, `compilacion`,
`permisos` (`camara`, `fotos`, `ubicacion`: el texto que ve el cliente cuando la app pide permiso).

## Archivos

| Carpeta | Qué hay |
|---|---|
| `apps/` | Los datos de cada app |
| `plantilla/Sources/` | El código Swift común a todas las apps |
| `herramientas/generar.py` | Arma el proyecto de Xcode de una app |
| `herramientas/probar_simulador.sh` | Abre la app en el simulador de iPhone y revisa que cargue |
| `.github/workflows/` | La compilación en la Mac de GitHub |
| `appstore/TEXTOS_APP_STORE.md` | Textos de la ficha en la App Store (nombre, subtítulo, descripción, palabras clave) de cada app, en español e inglés |
| `appstore/TEXTOS_TUCONSULTORIO_TUGYM_TUCONDOMINIO.md` | Fichas de TuConsultorio, TuGym y TuCondominio (en espera) con los pasos para App Store Connect y la privacidad |
| `publicacion/marketing/` | Marketing de la App Store por app: texto promocional, eventos dentro de la app y páginas personalizadas (`"aprobado": true` para publicar). Lo publica `.github/workflows/marketing-app-store.yml` con `herramientas/marketing_app_store.py`; guía en `docs/MARKETING_APP_STORE.md` |
| `docs/` | Guía de primeros pasos y manual corto de las apps de iPhone (`.md` y `.pdf`; los PDF se rehacen con `python3 herramientas/hacer_pdf_docs.py`) |
| `NOTAS.md` | Bloc de notas: plan, lo hecho y lo que falta |

> **Regla siempre:** en las apps de iPhone no se muestran precios ni botones o enlaces de pago, y los textos de la ficha, la guía y el manual no hablan de eso.

## Idiomas (español por defecto, inglés)
- El idioma de lo que se ve dentro de cada app lo decide la web. Aquí solo se traducen las partes nativas:
  `plantilla/Recursos/{es,en}.lproj/Localizable.strings` (sin conexión / reintentar), los avisos de permisos
  (`herramientas/generar.py`, diccionario `PERMISOS_EN`) y TuBroadcast nativa (`nativas/tubroadcast/Recursos/`).
- Para agregar un texto de TuBroadcast: escribirlo con `tx("texto en español")` (o en una vista de SwiftUI), ponerlo en
  `es.lproj` y `en.lproj` y correr `python3 nativas/tubroadcast/comprobar_textos.py`.
