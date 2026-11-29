# Crecimiento y marketing en la App Store (todas las apps)

Módulo automático desde GitHub: `herramientas/marketing_app_store.py` + `.github/workflows/marketing-app-store.yml`.
Hace tres cosas en App Store Connect, por app:

1. **Texto promocional** de la versión que está a la venta (sin versión nueva).
2. **Eventos dentro de la app** (In-App Events): tarjeta en la App Store con imagen 16:9 y página de detalle 9:16.
3. **Páginas de producto personalizadas** (otra portada de la app con su texto, capturas y palabras clave).

> **Regla:** lo del archivo `publicacion/marketing/<app>.json` **solo se publica si tiene `"aprobado": true`**
> (lo pone Claude cuando Dimitry dice «sí»). Lo que llega del panel de qfproducciones.com (QF Deportes) ya viene
> aprobado: Dimitry lo aprueba al pulsar «Enviar a Apple» en su panel.

## Lo que dice Apple (investigado el 29 nov 2026)

### Texto promocional
- Máximo **170 caracteres**; se puede cambiar **sin enviar una versión nueva** («without requiring an updated
  submission»); sale encima de la descripción.
  [Platform version information](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information)
- Por la API es el campo `promotionalText` de `appStoreVersionLocalizations` (PATCH).
  [App Store Version Localizations](https://developer.apple.com/documentation/appstoreconnectapi/app-store-version-localizations)

### Eventos dentro de la app (In-App Events)
- API: `appEvents` (crear, leer, cambiar, borrar), `appEventLocalizations` (nombre y descripciones por idioma),
  `appEventScreenshots` / `appEventVideoClips` (imágenes y videos).
  [App Events](https://developer.apple.com/documentation/appstoreconnectapi/app-events) ·
  [App Event Localizations](https://developer.apple.com/documentation/appstoreconnectapi/app-event-localizations) ·
  [App Event Screenshots](https://developer.apple.com/documentation/appstoreconnectapi/app-event-screenshots)
- Campos del evento (especificación OpenAPI 4.6.1 de Apple): `referenceName`, `badge`, `deepLink`, `primaryLocale`,
  `priority` (HIGH / NORMAL), `purpose` y `territorySchedules` (países, `publishStart`, `eventStart`, `eventEnd`).
  Estados: DRAFT, READY_FOR_REVIEW, WAITING_FOR_REVIEW, IN_REVIEW, REJECTED, ACCEPTED, APPROVED, PUBLISHED, PAST, ARCHIVED.
  [Especificación OpenAPI](https://developer.apple.com/sample-code/app-store-connect/app-store-connect-openapi-specification.zip)
- **Límites de texto:** nombre de referencia **64** (no se muestra), nombre del evento **30**, descripción corta **50**,
  descripción larga **120**.
  [Offer In-App Events](https://developer.apple.com/help/app-store-connect/offer-in-app-events/offer-in-app-events)
- **Duración:** mínimo **15 minutos**, máximo **31 días**. Se puede mostrar en la App Store hasta **14 días antes** de empezar.
- **Cuántos a la vez:** hasta **10 publicados** en la App Store, **15 aprobados** por app en App Store Connect y
  **10** con horario que se cruce (aprobados o en borrador).
- **Prioridad:** salen por fecha de inicio; los «High» van antes que los «Normal».
- **Enlace profundo:** enlace universal (recomendado) o URL propia; sin acortadores.
- **Distintivos (badge):** `LIVE_EVENT` (en tiempo real, ej. un partido), `COMPETITION` (torneo), `CHALLENGE` (reto),
  `NEW_SEASON` (temporada nueva, ej. un gran evento deportivo), `PREMIERE` (estreno), `MAJOR_UPDATE` (novedad grande),
  `SPECIAL_EVENT` (por tiempo limitado, que no cabe en los otros).
  [In-App Events (Apple Developer)](https://developer.apple.com/app-store/in-app-events/)
- **Propósito** (no se muestra; ayuda a recomendar): para todos, atraer usuarios nuevos, informar a los activos,
  recuperar a los que dejaron la app.
- **Medios** — [In-App Event media specifications](https://developer.apple.com/help/app-store-connect/reference/in-app-event-media-and-audio-specifications):

  | Medio | Formato | Proporción | Mínimo | Máximo |
  |---|---|---|---|---|
  | Imagen de la tarjeta | .jpg .jpeg .png | 16:9 | 1920×1080 | 3840×2160 |
  | Imagen de la página de detalle | .jpg .jpeg .png | 9:16 | 1080×1920 | 2160×3840 |
  | Video de la tarjeta / detalle | .mov .m4v .mp4, 30 o 60 fps | 16:9 / 9:16 | 1920×1080 / 1080×1920 | 4K |

  Máximo 500 MB. Apple **recomienda** evitar textos y logos en las imágenes «cuando sea posible», no poner bordes ni
  degradados (Apple recorta y aplica degradados) y **no poner precios**.
- **Revisión:** si la app ya está aprobada, el evento se puede enviar **con o sin versión** de la app (se revisa junto
  con la última versión de la plataforma). Si la app aún no tiene versión aprobada, el evento debe ir con la primera
  versión. Roles que pueden enviar: Account Holder, Admin, App Manager y Marketing.
  [Submit an In-App Event](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-in-app-event)
- **Cuánto antes enviarlo:** Apple **no da un plazo fijo**. El script avisa si el evento empieza en menos de 48 horas.
- **Cambios después de aprobado:** solo países, prioridad, inicio, fin y fecha de publicación (si son futuras). Publicado:
  solo inicio y fin; ya empezado: solo el fin. En revisión: hay que sacarlo de revisión para cambiarlo.
  **Borrar:** solo en borrador, aprobado o archivado.
  [Manage events](https://developer.apple.com/help/app-store-connect/offer-in-app-events/manage-events)

### Páginas de producto personalizadas
- API: `appCustomProductPages`, `appCustomProductPageVersions`, `appCustomProductPageLocalizations` (texto promocional),
  capturas con `appScreenshotSets` ligados a la localización de la página y palabras clave con
  `appCustomProductPageLocalizations/{id}/relationships/searchKeywords`.
  [App Custom Product Pages](https://developer.apple.com/documentation/appstoreconnectapi/app-custom-product-pages)
- Hasta **70 páginas** por app; cada una con sus capturas, videos, **texto promocional** y **palabras clave**
  (solo de las palabras clave de la última versión aprobada) y enlace profundo opcional (iOS 18+). La app debe estar
  **lista para distribución** en al menos un país. La página debe ser **aprobada** y además estar **visible** para salir
  en búsquedas; el script la pone visible cuando Apple la aprueba.
  [Configure multiple product page versions](https://developer.apple.com/help/app-store-connect/create-custom-product-pages/configure-multiple-product-page-versions)

### Lo que la API NO permite o hay que vigilar
- **Biblioteca de medios nueva:** en 2026 Apple marcó como *obsoletos* `appEventScreenshots`, `appScreenshotSets`
  y compañía y recomienda la **App Asset Library** (subir una vez y «colocar»). Siguen funcionando (en noviembre de 2026
  `publicar_app_store.py` sigue subiendo capturas así). El script usa los recursos de siempre; si Apple los apaga, hay que pasar a
  la biblioteca.
  [Migrating to the App Asset Library](https://developer.apple.com/documentation/appstoreconnectapi/migrating-to-the-app-asset-library)
- **Archivar** un evento: no hay campo en la API (solo «Archive Event» en la web). Por API solo se **borra** (en
  borrador, aprobado o archivado). Un evento **publicado** no se puede borrar por API: el script lo avisa.
- **Textos e imágenes** de un evento aprobado no se pueden cambiar: hay que borrarlo y crear otro con id nuevo.
- **Palabras clave** de una página personalizada: solo las que ya están en la ficha aprobada de la app.
- La **vista previa** de cómo se recorta la imagen solo está en la web de App Store Connect.

## Archivos

`publicacion/marketing/<app>.json` (uno por app):

```json
{
  "app": "qfdeportes",
  "apple_id": "6834634456",
  "aprobado": false,
  "texto_promocional": "<= 170, sin precios ni planes (salvo compras de Apple en TuBroadcast / EN VIVO)",
  "eventos": [{
    "id": "qfd-final-2026",
    "nombre": "<= 30", "descripcion_corta": "<= 50", "descripcion_larga": "<= 120",
    "badge": "LIVE_EVENT | SPECIAL_EVENT | COMPETITION | PREMIERE | NEW_SEASON | CHALLENGE | MAJOR_UPDATE",
    "inicio": "2026-12-10T19:00:00-05:00", "fin": "2026-12-10T21:30:00-05:00",
    "publicar_desde": "opcional (por defecto lo antes posible, max 14 días antes)",
    "prioridad": "HIGH | NORMAL", "proposito": "APPROPRIATE_FOR_ALL_USERS (opcional)",
    "enlace": "https://... (opcional)",
    "imagen_tarjeta": "ruta del repo o https (16:9)", "imagen_detalle": "ruta del repo o https (9:16)",
    "borrar": false
  }],
  "paginas_personalizadas": [{
    "id": "qfd-goles", "nombre": "Avisos de goles", "texto_promocional": "<= 170",
    "capturas": ["01.png", "02.png"], "palabras_clave": ["goles", "ligapro"], "enlace": null
  }]
}
```

- Horas sin zona = hora de Ecuador (`America/Guayaquil`).
- Sin imágenes: `herramientas/imagen_evento.py` arma la tarjeta 1920×1080 y el detalle 1080×1920 con fondo `#111A23`,
  naranja `#E5532E` (QF) o el color de la app Tukán, el título del evento y el logo. Nunca fotos de personas.
  Una imagen que no sea 16:9 / 9:16 se reemplaza por la generada (y se avisa). Las imágenes válidas se pasan a RGB y al
  tamaño base.
- `publicacion/marketing/estado/<app>.json`: lo escribe el workflow (id propio → id de Apple, huellas, estado de Apple).
  El nombre de referencia en Apple empieza con el id propio, así que aunque se pierda este archivo no se duplica.

## Fuente remota (QF Deportes)

El panel de qfproducciones.com (repo `qfcorp/qfproducciones-web`) publica «lo que viene»:

- `GET https://qfproducciones.com/api/appstore_marketing.php` con `Authorization: Bearer <QF_MARKETING_TOKEN>` →
  `{"version":1,"app":"qfdeportes","texto_promocional":"..." | null,"eventos":[{...,"borrar":false}]}`.
  Sin el secreto, o si falla, se sigue sin ella (con aviso). Imágenes remotas: solo `https://qfproducciones.com/...`.
- Al terminar: `POST https://qfproducciones.com/api/appstore_estado.php` (mismo Bearer) con
  `{"app","fecha","resultados":[{"id","estado","mensaje","apple_id","apple_estado"}],"texto_promocional"}`;
  `estado` ∈ creado | actualizado | enviado a revision | aprobado | rechazado | error. Si falla, solo avisa.

## Cómo se corre

| Cuándo | Modo |
|---|---|
| A mano (Actions → «Marketing App Store») | `seco` (solo muestra), `publicar` o `estado`; `apps` vacío = todas |
| Cada 3 horas (minuto 41) | `publicar` solo de las apps con fuente remota (QF Deportes) |
| `repository_dispatch` tipo `marketing_qfdeportes` (botón del panel) | `publicar` QF Deportes |

```bash
unset GH_TOKEN; gh api -X POST repos/qfcorp/tukan-iphone/actions/workflows/marketing-app-store.yml/dispatches \
  -f ref=main -f 'inputs[modo]=seco' -f 'inputs[apps]='
```

- Envío a revisión: en un envío **solo de marketing** (eventos + páginas, sin versión de la app). Si ya hay un envío
  borrador con una versión u otras cosas, no se toca y se reintenta en la próxima corrida.
- Eventos que ya pasaron o ya empezaron: no se crean ni se envían.
- Pruebas: `python3 herramientas/pruebas/probar_marketing.py` (API de Apple y panel falsos). Corren solas en cada PR.

## Secretos

| Secreto | Dónde | Para qué |
|---|---|---|
| `ASC_KEY_P8` | ya existe (Settings → Secrets → Actions de `qfcorp/tukan-iphone`) | clave de la API de App Store Connect |
| `QF_MARKETING_TOKEN` | **crear** en Settings → Secrets and variables → Actions de `qfcorp/tukan-iphone`; el mismo valor en el panel de qfproducciones.com | leer «lo que viene» y avisar el estado |

Para que el panel dispare el workflow (`repository_dispatch`), el panel necesita un token de GitHub con permiso
**Contents: write** sobre `qfcorp/tukan-iphone` (token fino) y hace
`POST https://api.github.com/repos/qfcorp/tukan-iphone/dispatches` con `{"event_type":"marketing_qfdeportes"}`.
