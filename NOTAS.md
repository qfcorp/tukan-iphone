# Bloc de notas — Tukán iPhone (qfcorp/tukan-iphone)

Última actualización: 29 nov 2026

## Plan

1. ✅ Crear el repo **público** `qfcorp/tukan-iphone` (minutos de Mac gratis).
2. ✅ Cascarón común en Swift (WebView a pantalla completa) + generador + prueba en simulador.
3. ✅ 12 nov: **TuFlota** y **TuDron** compiladas en la Mac de GitHub y probadas en el simulador **iPhone 17**: las dos **ABRE BIEN** (costo $0).
   - ⚠️ TuFlota muestra en su portada «USD 5 per month» y «7-day free trial». Antes de enviar a Apple, el servidor
     debe esconder precios y botones de pago cuando el navegador diga `TukanIOS` (ver «Reglas de Apple»).
   - El simulador está en inglés y la web se muestra en inglés; en un iPhone en español sale en español.
4. ✅ 13 nov (noche): cuenta de Apple Developer **pagada y aprobada** (equipo `2CXYP5A9C9`, Qfcorp S.P.A. Simplificada).
   - Clave de API de App Store Connect guardada en el secreto `ASC_KEY_P8` (ID `L2M6297P3F`).
   - Las **22 fichas** creadas en App Store Connect (desarrollador «Tukán Software», idioma Español (México)).
     TuBroadcast necesitó registrar a mano su App ID `com.tukansoftware.tubroadcast` en developer.apple.com.
   - `.github/workflows/subir-testflight.yml` (app=todas, subir=si): arma sin firmar, firma al exportar con la clave de API
     y sube con `altool`. Run 43542035757: **22/22 UPLOAD SUCCEEDED**.
   - `.github/workflows/grupo-testflight.yml` + `herramientas/testflight_grupo.py`: crea en cada app el grupo interno
     «Tukán» (acceso a todas las versiones) y mete a **todos los usuarios del equipo**. Volver a correrlo cada vez que se
     agregue un usuario nuevo. Probado con API simulada y en real (22/22).
   - Probador del iPhone: correo personal invitado como usuario del equipo con rol **Marketing** (Dimitry debe tocar
     «Invitar» y aceptar el correo en el iPhone; después correr `grupo-testflight.yml`).
   - En TestFlight NO se usa «código de canje»: se entra con el correo de invitación → «Ver en TestFlight».
5. 🚀 14 nov: **publicación en la App Store, 3 cada 3 horas** (pedido de Dimitry).
   - Enviadas a revisión de Apple: **EN VIVO Tycoon** y **QF Deportes** (14 nov ~11:00 Ecuador) y **TuBroadcast** (~11:45).
   - Todo automático en `.github/workflows/publicar-app-store.yml` (cada 3 horas) + `herramientas/publicar_app_store.py`:
     llena textos, capturas, edad, precio gratis, países (sin la UE: falta declaración DSA), revisor y envía.
     Lee `publicacion/fichas/<app>.json`, `publicacion/capturas/<app>/`, `publicacion/cola.json` (orden, pausada,
     `subida_desde`) y guarda en `publicacion/estado.json`. Modos: tanda / preparar / enviar / estado.
   - **Si Apple rechaza una app, la cola se pausa sola** y se abre un issue en GitHub.
   - Capturas: `.github/workflows/capturas-app-store.yml` + `herramientas/sacar_capturas.sh` (iPhone 6.9", español, 9:41).
     En la ficha: `"capturas": [{"espera": 8, "url": "...", "argumentos": [...]}]`.
   - Secretos: `ASC_KEY_P8`, `REVISOR_TELEFONO` (puesto por Dimitry 14 nov), `DEMOS_REVISOR` (opcional, JSON `{"app": {"usuario": "...", "clave": "..."}}`) y **`REVISOR_CLAVE`** (25 nov: la misma
     contraseña del revisor de Google Play en todas las apps; el usuario `revisor.google@tukanec.com` va en `"demo"` de cada ficha).
     Ficha con `"esperar": "motivo"` = no se envía todavía.
   - Privacidad de la app (no hay API): se llena en App Store Connect a mano. Hecha: TuBroadcast y QF Deportes (no recogen
     datos), EN VIVO (nombre, correo, partida, chat, ID, uso y errores; vinculados, sin rastreo). **Falta en las otras 19.**
   - Cambios en la plantilla: apps **solo iPhone** (sin iPad), **bloqueo de anuncios y rastreadores** (Google Ads/Analytics,
     Meta Pixel...) para no necesitar permiso de rastreo, y argumento `-capturaURL` para capturas.
6. ⏳ Probar en el iPhone de Dimitry con **TestFlight** y luego enviar a revisión de Apple (capturas, descripción,
   privacidad, cuenta demo para el revisor, declaración de comerciante UE).
   - Internas (JD Entregas, JD Logística, QF ERP, QF Flota): primero intentar App Store pública; si Apple las rechaza,
     quedan solo en TestFlight y hay que **subir versión nueva cada 90 días** (las versiones de TestFlight vencen a los 90 días:
     las del 13 nov vencen ~11 feb 2027).
6. ✅ 13 nov: agregadas **todas** las apps (18 en total): las 15 de Android que faltaban (mismo nombre, paquete, color e ícono que en
   `qfcorp/tukan-apps`) + el juego **EN VIVO Tycoon** (`apps/envivo`, juego.tukanec.com). La dirección abre con `app=ios`
   (u `origen=ios`) en vez de `app=play`, para que el servidor no muestre el cobro de Google Play.
   - También **QF ERP**, **QF Flota** (erp.tupassec.com, mismos bundle ID que en `erp-qf-patches/apps_ios`) y **QF Deportes**
     (`com.qfproducciones.app`, qfproducciones.com). Dimitry autorizó (13 nov) pasar sus cascarones a este repo público porque
     `erp-qf-patches` es privado y GitHub lo tiene bloqueado hasta el 1 de diciembre. El código del ERP no se publica. Total: **21 apps**.
   - 13 nov: Dimitry dijo que **Android no hace falta compilar ahora**, solo iPhone.
   - **TuBroadcast** no es cascarón web: se escribió una **app nativa en Swift** en `nativas/tubroadcast/` (13 nov) con
     HaishinKit 2.3.0 (RTMP/RTMPS y SRT): cámara trasera/frontal, micrófono on/off, linterna, varias conexiones guardadas,
     resolución 720p/1080p, fps, bitrate y enlaces de configuración `tubroadcast://set/v1?...` (formato Grove de Larix).
     Se compila con `.github/workflows/compilar-nativas.yml` y se prueba con `nativas/probar_nativa.sh`.
     **Falta** (para igualar a Android): licencia del Panel Tukán Central, control remoto (Tuner), overlays, retorno de audio,
     grabación, NDI, HEVC y bitrate adaptable. La cámara real solo se puede probar en un iPhone (TestFlight).
7. ⏳ Actualizar manuales y presentaciones de cada programa con «Disponible en iPhone».

## TuMarcador (2 ene 2027): enviada a revisión de Apple
- App 6855332037, `com.tukansoftware.tumarcador`, versión 0.2.0 (2), suscripción `tumarcador_completo` de US$10 al mes. El código es privado (qfcorp/tumarcador); aquí van los workflows `compilar-tumarcador.yml` y `subir-tumarcador.yml`, la ficha y las capturas.
- Primera suscripción de una app: Apple no deja enviarla por programa (FIRST_SUBSCRIPTION_MUST_BE_SUBMITTED_ON_VERSION). En la web: Suscripciones, grupo, «Añadir a revisión»; luego la suscripción y luego la versión, las tres al mismo borrador; «Enviar a revisión».

## Crecimiento y marketing en la App Store (29 nov 2026)

Módulo para **todas** las apps: `herramientas/marketing_app_store.py` + `.github/workflows/marketing-app-store.yml`
(+ `herramientas/imagen_evento.py`). Guía con lo que permite Apple y enlaces: `docs/MARKETING_APP_STORE.md`.
- `publicacion/marketing/<app>.json`: texto promocional (<= 170), eventos dentro de la app (In-App Events: nombre 30,
  corta 50, larga 120, 15 min a 31 días, máx. 14 días antes, 15 aprobados por app) y páginas personalizadas.
  **Nada local se publica sin `"aprobado": true`** (lo pone Claude cuando Dimitry dice sí).
- Borradores (`"aprobado": false`) de **QF Deportes**, **TuVocalía** y **Tukán Mensajes**; plantillas vacías en las otras 22.
  Las fechas de los eventos de los borradores son de ejemplo: confirmarlas con Dimitry antes de aprobar.
- **Fuente remota de QF Deportes**: `GET https://qfproducciones.com/api/appstore_marketing.php` (Bearer
  `QF_MARKETING_TOKEN`); lo de allí ya va aprobado. Al terminar: `POST .../api/appstore_estado.php` con el resultado.
  Cada 3 horas (minuto 41) y con `repository_dispatch` tipo `marketing_qfdeportes` (botón del panel).
- Modos: `seco` (solo muestra, incluso el borrador sin aprobar como vista previa), `publicar`, `estado`. Idempotente:
  `publicacion/marketing/estado/<app>.json` (id propio → id de Apple); el nombre de referencia en Apple empieza con el id.
- Envío a revisión **solo de marketing** (eventos + páginas, nunca una versión). Si hay un envío borrador con una versión,
  no se toca. Eventos pasados o ya empezados: no se envían.
- Sin imágenes: tarjeta 1920×1080 y detalle 1080×1920 generadas (fondo `#111A23`, naranja `#E5532E`, título y logo; sin fotos).
- **Falta (Dimitry):** crear el secreto `QF_MARKETING_TOKEN` (mismo valor en el panel de qfproducciones.com) y decir sí a
  los borradores. Apple marcó como obsoletos `appEventScreenshots`/`appScreenshotSets` (nueva App Asset Library): siguen
  funcionando; si Apple los apaga, migrar.
- Pruebas: `python3 herramientas/pruebas/probar_marketing.py` (129 bien; API de Apple y panel falsos; corren en cada PR).
- ✅ 29 nov: **modo seco real** contra Apple (run 46287016724): 25 apps, 0 errores, cero escrituras. Leyó bien la versión a la
  venta (1.0.0) de las 3 apps, sus textos es-MX, los países (147-148), los eventos y páginas que ya hay (ninguno) y las
  palabras clave de la ficha (todas las de los borradores existen). Fuente remota saltada: falta `QF_MARKETING_TOKEN`.
  `.gitignore` ahora ignora solo `/pruebas/` de la raíz, para que `herramientas/pruebas/` sí se suba.

## TuGuardería Infantil, TuVeterinaria, TuConsultorio Dental, TuÓptica, TuAbogado, TuTour y TuInmobiliaria (8 dic 2026): listas, SIN enviar

- `apps/<app>/app.json` + `icono.png` (1024), `publicacion/fichas/<app>.json` con `"esperar"`, 5 capturas reales 1320x2868 en `publicacion/capturas/<app>/`, marketing en plantilla y al final de `cola.json` (la cola las salta mientras tengan `esperar`).
- Textos es/en, privacidad de Apple, edad y pasos para crear el App ID y la app: `appstore/TEXTOS_<APP>.md`. El publicador solo maneja es-MX: el inglés se pega a mano.
- Cada programa tiene ahora «Eliminar mi cuenta» real dentro de la app (Apple 5.1.1(v); revisor = simulada) y su revisor en `clave_revisor.sh`.
- **Falta (dimi):** crear App ID + app en App Store Connect (`com.tukansoftware.<app>`), actualizar cada servidor, correr `clave_revisor.sh tuguarderiainfantil,tuveterinaria,tuconsultoriodental,tuoptica,tuabogado,tutour,tuinmobiliaria`, subir a TestFlight con `app=<esas 5>` (no `todas`), grabar el video y ponerlo en `video_revisor`; después quitar `"esperar"`.

## TuConsultorio, TuGym y TuCondominio (28 nov 2026): fichas listas, SIN enviar

Programas nuevos de la familia Tukán (repos qfcorp/tuconsultorio, tugym, tucondominio). Quedaron **listas para la App Store pero en espera**: no se envió nada a Apple.
- `apps/<app>/app.json` (+ `icono.png`), `publicacion/fichas/<app>.json` con **`"esperar"`**, carpeta vacía `publicacion/capturas/<app>/` y al final de `publicacion/cola.json`
  (la cola las salta: «en espera», sin pausar). `estado.json` las marca «pendiente».
- Direcciones `https://<app>.tukanec.com/?r=inicio&app=ios`; colores `#4F46E5` (TuConsultorio), `#65A30D` (TuGym), `#0F766E` (TuCondominio): los de `public/manifest.json` de cada programa.
- Textos, notas del revisor y privacidad: `appstore/TEXTOS_TUCONSULTORIO_TUGYM_TUCONDOMINIO.md`. Sin precios ni códigos de activación (regla 3.1.1). Cuenta del revisor `revisor.google@tukanec.com`, clave en el secreto `REVISOR_CLAVE`.
- Privacidad igual que las otras apps (vinculados, sin seguimiento, solo Funcionalidad de la app) más Salud (TuConsultorio y TuGym), Ubicación precisa (TuCondominio, solo rondas) y dirección/dinero donde corresponde.
- **PENDIENTE (Dimitry):** registrar el App ID y crear la app en App Store Connect (pasos para copiar y pegar en el archivo de textos): nombres `TuConsultorio`, `TuGym`, `TuCondominio`, ids `com.tukansoftware.tuconsultorio`, `com.tukansoftware.tugym`, `com.tukansoftware.tucondominio`.
  Después subir a TestFlight con `app=tuconsultorio,tugym,tucondominio` (**no** `todas`: fallaría en las apps que no existen aún en App Store Connect).
  Faltan también **3 fotos por dentro y el video** de cada una (hoy 0 en `publicacion/capturas/<app>/`). Al tenerlo todo, borrar `"esperar"` de la ficha.
- Ojo: al subir `apps/**` el workflow «Compilar y probar» prueba las tres en el simulador; si los sitios aún no están instalados en el servidor, esa prueba fallará (no es culpa del cascarón).
  Y «Capturas App Store» con `todas` también toma estas tres (solo sacaría la pantalla de entrar: no sirve para Apple; usar fotos reales).

## TuBroadcast iPhone Pro (23 nov 2026, rama `tubroadcast-ios-pro`)

Decisiones de Dimitry (23 nov 2026), hechas en `nativas/tubroadcast`:

- **Gratis** (sin plan): RTMP y SRT, máximo **720p**, marca de agua **«TuBroadcast»** quemada en el video que sale
  (HaishinKit en modo `offscreen` + `TextScreenObject`) y también en la vista; la transmisión **se corta sola a los 5 minutos**
  con el aviso «La versión gratis transmite hasta 5 minutos. Activa un plan para seguir.» (`Sources/Limites.swift`).
- **Planes**: Básico = RTMP/RTMPS sin límites (con Básico, una conexión SRT va con los límites gratis); Completo = RTMP + SRT
  sin límites; Pase 24 h = todo. Se decide por los módulos `rtmp` / `srt` de la licencia firmada.
- **Compra dentro de la app con Apple (StoreKit 2)** (`Sources/Tienda.swift`). 20 productos, precios SOLO de Apple
  (`Product.displayPrice`):
  - Suscripciones auto-renovables, **un solo grupo «TuBroadcast»**: `tubroadcast.basico.N.mes`, `tubroadcast.basico.N.anio`,
    `tubroadcast.completo.N.mes`, `tubroadcast.completo.N.anio`.
  - Consumible: `tubroadcast.pase24.N`. N = 1, 3, 5, 10 celulares.
  - Niveles sugeridos en el grupo (1 = el mayor; mes y año del mismo plan comparten nivel): Completo 10 → 1, Completo 5 → 2,
    Completo 3 → 3, Completo 1 → 4, Básico 10 → 5, Básico 5 → 6, Básico 3 → 7, Básico 1 → 8.
  - La compra lleva `appAccountToken` = UUID guardado en el llavero. Luego la app manda al panel
    `POST https://panel.tukanec.com/tubroadcast_api.php?a=apple_compra` con
    `{dispositivo, modelo, version, versionApp, transaccion: <jwsRepresentation>, app_cuenta: <UUID en minúsculas>}`.
    Respuesta `{ok, mensaje, licencia, token}` (el panel también manda `{codigo, plan, celulares, expira}`: en iPhone **se ignoran**,
    no se muestra ningún código). Paquetes de varios celulares: en cada iPhone se abre la app con la **misma cuenta de Apple** y se
    toca «Restaurar compras». Los mensajes del panel pasan por `GestorLicencia.textoParaIPhone` (quita frases que nombran códigos).
  - La transacción solo se termina (`finish`) cuando el panel la acepta; sin internet queda pendiente y se reintenta al abrir la
    app (`Transaction.unfinished`) o con «Restaurar compras» (`AppStore.sync`). Se escucha `Transaction.updates` (renovaciones).
  - «Gestionar suscripción» abre `AppStore.showManageSubscriptions`.
- **SIN activar con código (27 nov 2026)**: Apple rechazó la 1.0.0 (build 12) por la regla **3.1.1** («the app uses activation
  code to unlock plans»). En iPhone los planes se desbloquean **SOLO con In-App Purchase**: se quitaron la pantalla «Activar con
  código», el campo `TB-XXXX-XXXX`, el bloque para copiar/compartir el código del paquete, `GestorLicencia.activar(codigo:)` y
  `PedidoActivar`. La app no llama nunca `a=activar`. Un token o licencia guardados por una versión anterior que **no** vinieron
  de una compra de Apple (marca `origen=apple` en el llavero) se **borran al abrir** y la app queda gratis. Sin enlaces ni textos
  para comprar fuera (ni web, ni Google Play, ni precios externos, ni Plux).
- **Liberar este celular** (Ajustes > Licencia): `POST a=liberar {dispositivo, token}` → `{ok, mensaje, cambios_restantes}`;
  con 429 se muestra el mensaje del servidor. Al liberar, la app vuelve a la versión gratis y dice que en el otro iPhone se use
  «Restaurar compras» (el texto del panel nombra el código y no se muestra).
- **Licencia** (`Sources/Licencia.swift`, `Sources/GestorLicencia.swift`): firma ECDSA P-256 verificada con CryptoKit y la
  **misma llave pública que Android**; latido cada 30 s con licencia (`a=latido`, 401 = vuelve a gratis); sin internet vale
  hasta 72 h. Id del celular = UUID propio en el llavero (no IDFA).
- **Pantalla Planes**: productos agrupados por 1/3/5/10 celulares, mensual/anual/pase, texto de renovación automática y enlaces a
  [Términos](https://tukansoftware.com/terminos.html) y [Privacidad](https://tuner.tukanec.com/?r=privacidad).
- El video sale vertical u horizontal según cómo se tenga el celular al tocar EN VIVO (antes siempre 1280×720).

**Pruebas** (`nativas/tubroadcast/Tests`, target `TuBroadcastTests`, corren en `compilar-nativas.yml`, paso «Pruebas automaticas»):
StoreKitTest con `TuBroadcast.storekit` (20 productos, precios de ejemplo; también está en el esquema para el simulador),
compra → `apple_compra` (panel falso con `URLProtocol`), pase 24 h, compra sin internet que se reintenta, compra con firma falsa
o rechazada sin mostrar códigos, `PruebasSoloCompraApple` (no existe pantalla/acción para escribir código, token viejo guardado
no da plan, sin compra de StoreKit no hay plan, textos del panel sin códigos, ficha sin códigos), liberar (OK, 429 y 401), latido (renueva, 401, sin internet, más de 72 h), licencia
firmada válida / alterada / otra llave / vencida / otro celular, firma hecha con openssl (como el panel PHP) y límites gratis
(720p, marca de agua, 5 minutos con reloj falso, también en el `Motor`).
Cuando la app corre como anfitriona de las pruebas no arranca latidos, compras ni cámara.
- ✅ 23 nov 2026: run **45210059784** de `compilar-nativas.yml` en la rama: **38 de 38 pruebas pasan** y la app **ABRE BIEN**.
- Ojo 1: error de Apple (FB22237318) con los simuladores **iOS 26.3 a 26.5**: `xcodebuild test` no carga el `.storekit` y
  SKTestSession falla («Error saving configuration file», SKInternalErrorDomain 3). El workflow elige el simulador iOS más
  nuevo que **no** esté en ese rango (hoy iOS 26.2 en la Mac de GitHub). Las pruebas se firman con firma local «-».
- Ojo 2: dentro de XCTest, `Product.purchase()` se queda esperando la hoja de pago de Apple en el simulador. Las pruebas compran
  con `SKTestSession.buyProduct(identifier:options:)` (con el `appAccountToken`) y pasan por `Tienda.procesar`, que es el mismo
  camino que usa la app después de `purchase()`, `Transaction.updates` y `Transaction.unfinished`. `purchase()` en sí solo se
  prueba a mano (TestFlight / sandbox).
- Contrato final del panel (rama `tubroadcast-apple` de tukan-central, e70e276): `apple_compra` → 200 con `expira` en segundos
  unix; errores 400 / 402 (firma mala, vencida, revocada, sandbox no permitido) / 403 (paquete lleno: usar «Liberar este
  celular») / 429, y la app siempre muestra el `mensaje` del servidor (la compra queda sin terminar y se reintenta).
  `liberar` → 200 `{ok, mensaje, cambios_restantes, codigo}`, 429 (se muestra el mensaje), 401 (el celular queda libre igual).
  Con paquete de 1 celular, restaurar en otro iPhone mueve la compra a ese iPhone.

**Falta antes de enviar a Apple:**
1. En App Store Connect: crear los 20 productos con esos IDs (grupo «TuBroadcast»), precios, nombres en español, captura
   para revisión de cada uno, y aceptar el **Acuerdo de apps de pago** (datos bancarios y fiscales).
2. Panel: `apple_compra`, `apple_notificacion` y `liberar` (lo está haciendo otro compañero en `tukan-central`). El panel debe
   comparar `app_cuenta` con el `appAccountToken` del JWS sin importar mayúsculas.
3. Actualizar en App Store Connect la **privacidad de la app** (ahora sí se manda al panel: id propio del celular, modelo y
   compras, para que funcione la app; sin rastreo) y las notas para el revisor (cómo probar las compras y el código).
4. Probar en un iPhone real con TestFlight (sandbox): cámara, marca de agua en YouTube/vMix, corte a los 5 minutos, compra.

## EN VIVO Tycoon 1.0.1: compras con Apple (25 nov 2026)

- La plantilla trae el puente `tukanAppStore` (`plantilla/Sources/TiendaApple.swift`, StoreKit 2) solo si `apps/<app>/app.json`
  tiene `"compras_apple": true` (hoy solo `envivo`). El juego lo usa desde `js/appstore.js` (repo `qfcorp/envivo-tycoon`):
  acciones `productos`, `comprar` (con `cuenta` = `apple_cuenta` → appAccountToken), `terminar`, `pendientes`, `restaurar`
  y el evento de ventana `tukanAppStore`. Revisado el 25 nov: los dos lados calzan (nombres, parámetros y respuestas).
- Lista de compras: `publicacion/compras/envivo.json` (sale de `php server/bin/apple_productos.php` en el juego; ids
  `envivo.<id>`, nombre <= 30, detalle <= 45, `precio_usd`, `tipo` CONSUMABLE / NON_CONSUMABLE). Si cambia el catálogo
  del juego, volver a generarla. `python3 herramientas/crear_compras.py probar` también revisa estas listas (sin Apple).
- Crear/completar en App Store Connect: workflow `crear-compras.yml` con `modo=envivo` (se puede repetir; no duplica).
- Captura de revisión de las compras: `publicacion/capturas/envivo/revision/tienda.png` (1290x2796, Tienda > Créditos,
  sacada con el arnés de `tests/test_appstore.js` del juego). No entra en las capturas de la ficha (solo `capturas/envivo/*.png`).
- Ficha: `"crear_version": true` y `"compras_con_version": true` (las compras se mandan a revisión junto con la versión 1.0.1).

## Reglas de Apple a cuidar

- ✅ 13 nov: **respaldo dentro de la app** (`plantilla/Sources/TukanApp.swift`, `enum Pagos`): esconde con CSS las partes de pago comunes
  de Tukán (`.tukan-pago`, `#pago-tarjeta`, `.tukan-sugerencia`, `#pago-play`, `.boton-play`, `.modulo-precio`, `.solo-web`…), pone la clase
  `tukan-ios` en `<html>` y **no abre** páginas de pago (pagos.tukanec.com, Plux, Payphone, PayPal, Stripe, Google Play, `r=play_compra`).
  El servidor de cada programa además los esconde de verdad cuando el navegador dice `TukanIOS` (en curso, 13 nov).

- **Pagos dentro de la app:** Apple obliga a usar su cobro (In‑App Purchase) para planes que se venden
  dentro de la app. Los programas se cobran por la web (Plux). En la app de iPhone **no** debe salir
  ningún botón de pagar ni precios: el servidor debe esconderlos cuando el navegador diga `TukanIOS`
  (igual que se hace con la app de Google Play). **Pendiente** en cada programa.
- **App que es solo una página web** (regla 4.2): la app trae funciones propias (sin internet,
  recargar, permisos de cámara/ubicación). Si Apple la rechaza, se agregan notificaciones push.
- **Cuenta de prueba para el revisor:** Apple pide usuario y clave de demo de cada programa.
- **Nombres:** no usar nombres de entidades públicas (como pasó con «SRI» en Google Play).

## Costos

- Compilar aquí: **$0** (repo público).
- Tope de gasto en GitHub (cuenta qfcorp): Actions en **$0 con uso bloqueado** y **sin tarjeta**:
  nunca hay cobros sorpresa. Para subirlo a $5 primero habría que poner una tarjeta en GitHub.
- Apple Developer: **$99 al año** (lo paga Dimitry).

## Historial

- 26 dic 2026: **TuBroadcast iPhone 1.0.5: imagen a la PC por un Wi-Fi sin internet** (equivale a «red-local-sin-internet» de Android).
  - **iOS no falla como Android.** Experimento en la Mac de Actions (run 51916481995, código en el commit 32e91e1; dos redes, internet por la otra):
    con la PC en la misma red del Wi-Fi, SRT Caller, RTMP y «.local» de HaishinKit 2.3.0 salieron por el Wi-Fi; lo que entra por TCP o UDP (como OMT y
    SRT Listener) se contestó por el Wi-Fi. Es una Mac, no un iPhone: comparten el núcleo de red, pero falta probarlo en uno real, y NDI no se probó.
  - Solo salió por la otra red si la PC está en **otra subred** del router (SRT Caller, RTMP y la respuesta por UDP de un Listener). Fijarlo al Wi-Fi
    en SRT Caller y RTMP obligaría a bifurcar HaishinKit (el socket y la `NWConnection` son privados): no se hizo; la app avisa.
  - `Sources/DestinoLocal.swift`: `DestinoLocal` (mismas reglas que Android), `EstadoRed`, `AvisoRed` (sin Wi-Fi, PC en otra red, Wi-Fi sin internet) y
    `VigilanteRed` (cada 3 s). Sin avisos si hay cable, punto de acceso (`bridge100`) o VPN.
  - La app esperaba en la portada a que la App Store contestara (planes): en un Wi-Fi sin internet podía tardar. Ahora la cámara abre sin esperar.
  - Licencia: vale 72 horas sin contacto con el panel y el latido no bloquea nada. Pruebas: `Tests/PruebasRedLocal.swift`.
- 26 dic 2026: **TuBroadcast iPhone 1.0.4: salida NDI®** (al lado de OMT, misma versión 1.0.4). NDI® is a registered trademark of Vizrt NDI AB (https://ndi.video).
  - Conexión `ndi://Camara1` (mismas reglas de nombre que OMT, ahora en `ReglasRed`). Siempre máximo 1280x720, como en Android. Botón «Agregar NDI®»
    en Ajustes. Módulo `ndi`; sin él: 720p, marca de agua y 5 minutos.
  - **El SDK NO va en este repo (es público)**: `nativas/tubroadcast/bajar_ndi.sh` lo baja en la Mac de Actions a `terceros/ndi/` (.gitignore), comprueba la
    firma del paquete y no lo instala. No subirlo como artifact ni a la caché, y no mostrar su contenido en los registros.
    `preparar.sh`: `TB_NDI=obligatorio` falla si no se puede bajar (así están `compilar-nativas.yml` y `subir-testflight.yml`); `TB_NDI=no` no lo baja.
  - Con SDK, `NDI.xcconfig` define `TB_CON_NDI` y enlaza `libndi_ios.a` **solo para iPhone de verdad**: la librería trae arm64 (iPhone) y x86_64, no arm64
    de simulador. En el simulador, o sin SDK, la app compila igual y dice «Esta versión no trae NDI®».
  - `NDI/tbndi.cpp` = puente C (sin cabeceras del SDK en `tbndi.h`). `Sources/SalidaRed.swift` = lo común de OMT y NDI (cola única, un cuadro en camino,
    NV12 BT.709, audio); `SalidaOmt.swift` y `SalidaNdi.swift` solo traen su emisor (`EmisorRed`) y sus reglas.
  - NDI se anuncia solo por mDNS: `_ndi._tcp` en `NSBonjourServices`. Sin receptores no se convierte ni se manda nada.
    Si la app estuvo en segundo plano, al volver se cierra y se abre la fuente de nuevo. También una vez al volver de «inactiva» si nadie la recibe
    (la ventana del permiso Red local).
  - Pruebas: `Tests/PruebasNdi.swift` (emisor falso), `prueba_ndi/prueba_ndi_mac.cpp` (el mismo puente con el NDI de verdad y un receptor en la Mac) y el
    paso «Compilar para iPhone de verdad con NDI» (Release, sin firmar; también cubre OMT). **Falta probar en un iPhone real con vMix.**
  - **1080p de verdad**: HaishinKit captura en 720p si no se le dice otra cosa, así que «1080p» era una ampliación. Ahora `Motor.prepararCaptura` pone la
    cámara en 1080p solo cuando lo que sale es 1080p y la cámara lo da a esos cuadros por segundo; si no, sigue en 720p.
    El tamaño se comprueba contra el formato real de la cámara (a 50-60 cuadros la sesión queda en «inputPriority») y los cuadros se ponen siempre.
- 26 dic 2026: **TuBroadcast iPhone 1.0.4: salida OMT** (Open Media Transport, red local, para vMix y OBS; en iPhone hace el papel del NDI de Android).
  - Conexión `omt://Camara1?calidad=baja|media|alta` (sin parámetro = baja; reglas en `ReglasOmt`). Peso aproximado: 720p30 22/34/68 Mbps,
    1080p30 43/100/130 Mbps. Botón «Agregar OMT (vMix en la misma red)» en Ajustes y selector de calidad en el editor.
  - `OMT/` = emisor en C++ **copiado tal cual de `qfcorp/tubroadcast/omt/`** (tbomt + libvmx, MIT): si se cambia, cambiarlo en los dos.
    `Sources/SalidaOmt.swift`: salida del `MediaMixer` (sin `StreamSession`), convierte a NV12 BT.709 con `VTPixelTransferSession`, un solo cuadro
    en camino, y todo lo del emisor en una sola cola. `AnuncioOmt` publica `EQUIPO (Fuente)` en `_omt._tcp` (Bonjour), sin renombrado
    automático: si otro equipo se llama igual queda `iPhone-2 (Camara1)`.
  - Al volver de segundo plano se comprueba el puerto (iOS lo puede quitar) y se anuncia otra vez.
  - Licencia: módulo `omt` **o** `ndi` (las licencias ya emitidas de Completo y Pase 24 h traen `ndi`). Sin eso: 720p, marca de agua y 5 minutos.
  - Pruebas en `Tests/PruebasOmt.swift` (receptor TCP de verdad). **Falta probar en un iPhone real con vMix.** Sin enviar a Apple ni a TestFlight:
    falta el sí de dimi; antes, actualizar la ficha y las notas del revisor (red local).

- 22 dic 2026: **TuBroadcast iPhone 1.0.3: ficha en inglés de la App Store** (nombre «TuBroadcast: SRT Live Camera»). `publicar_app_store.py`
  acepta `otros_idiomas` en la ficha (`{"en-US": {nombre, subtitulo, descripcion, palabras_clave, texto_promocional, novedades, url_marketing}}`):
  crea o cambia ese idioma; sin capturas propias Apple muestra las del idioma principal. La app no cambia (ya venía en español e inglés).

- 18 dic 2026: **TuBroadcast iPhone 1.0.2: retorno con imagen** (como vMix Call, igual que Android 1.0.4). `Sources/Retorno.swift`
  (`ReceptorRetorno`: sesión SRT de HaishinKit en modo `.playback`, audio con `AudioPlayer`, video en su propia `MTHKView`,
  `DetectorCuadros` esconde la imagen a los 3 s sin video, reconecta solo cada 3 s), Ajustes → Retorno (dirección `srt://`,
  «Ver la imagen al aire»; se guardan sin romper los ajustes de la 1.0.1), botón de audífonos en la cámara y ventana
  chica → grande → pantalla completa con la cámara propia chiquita (tocarla vuelve). Viene con el plan que trae SRT (Completo /
  Pase 24 h) o el módulo `retorno`. Enlace de configuración: `ret[url]=srt://...`. Pruebas: `Tests/PruebasRetorno.swift`
  (incluye una prueba de punta a punta: emisor SRT listener → retorno). Ficha: bloque «Retorno» en la descripción, `novedades`
  (whatsNew; `publicar_app_store.py` ahora lo manda si la ficha lo trae) y punto 9 en las notas del revisor.
  Se corrigió la ayuda `latency=200000` → `latency=200` (HaishinKit pasa el número directo a SRT, en milisegundos).
  Rama `claude/project-thread-fnnbhi`. Para Apple: subir-testflight (app=tubroadcast) y luego la tanda la envía sola (pide el sí de dimi).

- 7 dic 2026: **TuAcademia rechazada el 6 dic por 2.1**: Apple no pudo entrar con `revisor.google@tukanec.com` (la clave del servidor «Erp» no era la de App Store Connect). Arreglo: dimi corrió `clave_revisor.sh tuacademia,tuvocalia` en «Erp». Además «Eliminar mi cuenta» dentro de la app (tuacademia PR 8, regla 5.1.1(v); con la cuenta del revisor es simulada) y notas del revisor actualizadas (PR 49). Reenviada con `modo=enviar` (run 47883575945). Cola despausada, issue 48 cerrado.
  El motivo del rechazo solo se lee en la web de App Store Connect (Revisión de apps → envío → Mensajes); dimi tiene que iniciar sesión en Browser 1.

- 15 dic 2026: **TuAcademia rechazada por Apple (2.1(a))**: no pudieron entrar con las cuentas de Padres y Academia («demo access for all account types»).
  Arreglo: las notas del revisor (`publicacion/fichas/tuacademia.json`) ahora explican las 4 entradas (academia, profesor, portal de padres, Ver academias)
  con marcas `{profesor_usuario}`, `{padre_cedula}` y `{padre_pin}`; `publicar_app_store.py` las reemplaza (`pin_padres(clave)` = últimos 6 dígitos de
  REVISOR_CLAVE, o «2580» si tiene menos de 4; si falta el secreto no se envía). El servidor crea el profesor y el padre de demo con la misma regla.
  Cola reanudada (`pausada: false`). La tanda NO reenvía sola las «rechazada»: hay que lanzar el workflow con modo `enviar` y app `tuacademia`.
  Pruebas sin red: `python3 herramientas/pruebas/probar_publicar.py`.

- 29 nov 2026: **marketing de la App Store** (texto promocional, eventos dentro de la app y páginas personalizadas),
  fuente remota del panel de QF Deportes y borradores de QF Deportes, TuVocalía y Tukán Mensajes. Ver arriba.

- 28 nov 2026: **modo `clave`** en `publicar_app_store.py` / `publicar-app-store.yml`: para cada app con `"demo"` pone usuario + `REVISOR_CLAVE`
  en la información para la revisión de la versión de iOS más nueva que la tenga (en espera/en revisión se intenta y se reporta si Apple no deja;
  aprobada = «se usará en la próxima versión»). `clave_seco` solo lista. Input `apps` opcional (vacío = todas). Nunca imprime la clave; el usuario sale tapado.
  Además `REVISOR_CLAVE` ahora va **primero** (antes ganaba la clave de `DEMOS_REVISOR`): una sola clave del revisor en todas las apps.
  Fichas de Flota Tukán y Tukán Mensajes con el usuario `revisor.google@tukanec.com`. Prueba: `python3 herramientas/pruebas/probar_modo_clave.py` (26 bien).
  Correr: `gh workflow run publicar-app-store.yml -R qfcorp/tukan-iphone -f modo=clave -f apps=`

- 28 nov 2026: **`herramientas/clave_revisor.sh`** — una sola línea por servidor pone la MISMA clave del revisor en todos los programas instalados ahí
  (`curl -fsSL https://raw.githubusercontent.com/qfcorp/tukan-iphone/main/herramientas/clave_revisor.sh -o /tmp/clave_revisor.sh && sudo bash /tmp/clave_revisor.sh`).
  Pide la clave una vez (8+), salta lo no instalado, no corre programas viejos (sin REVISOR_CLAVE), nunca imprime la clave; resumen OK / NO INSTALADO / VIEJO / ERROR.
  Prueba simulada: `bash herramientas/pruebas/probar_clave_revisor.sh` (22 bien).

- 4 dic 2026: **idiomas de las partes nativas** (español por defecto, inglés). Los cascarones solo cambian el texto que sale
  fuera de la web: «Sin conexión a internet» y «Reintentar» (`plantilla/Recursos/{es,en}.lproj/Localizable.strings`) y los avisos
  de permisos (`InfoPlist.strings` que arma `herramientas/generar.py` con `PERMISOS_EN`; si un permiso nuevo no está en el
  diccionario sale en español). **TuBroadcast nativa**: ~130 textos con `tx("texto en español")` (`Sources/Textos.swift`) y las
  vistas de SwiftUI; traducciones en `nativas/tubroadcast/Recursos/{es,en}.lproj/` y 4 permisos en `InfoPlist.strings`.
  Revisión sin Mac: `python3 nativas/tubroadcast/comprobar_textos.py` (claves es/en iguales, marcadores %@ %ld, nada sin traducir).
  Las pruebas de Xcode corren con `-testLanguage es -testRegion EC` para que los textos de las pruebas sigan en español.
  **No se pudo compilar** (sin Mac aquí): la sintaxis se revisó a mano y se compila en GitHub al subir. Falta: fr/pt/it.

- 28 nov 2026: agregadas **TuConsultorio, TuGym y TuCondominio** (25 apps en total): `app.json`, ícono, ficha con `esperar`, textos y pasos para App Store Connect. Sin enviar.

- 27 nov 2026: **TuBroadcast 1.0.1** tras el rechazo de Apple (3.1.1 y 2.1(b)) de la 1.0.0 build 12: se quitó por completo la
  activación con código en iPhone (solo In-App Purchase), se ignoran/borran tokens viejos y la ficha (`notas_revisor`) ya no habla
  del código ni de la regla 3.1.3(b). Las compras se envían con la versión nueva (lo hace Dimitry).

- 25 nov 2026: **EN VIVO Tycoon 1.0.1**: lista de 28 compras de Apple (`publicacion/compras/envivo.json`), captura de revisión,
  ficha con versión nueva + compras y notas del revisor con cómo probar las compras.

- 23 nov 2026: **TuBroadcast iPhone Pro** (rama `tubroadcast-ios-pro`): versión gratis con límites, compras con Apple (StoreKit 2),
  activar con código, liberar celular y licencia del Panel Tukán Central. 38/38 pruebas y ABRE BIEN (run 45210059784).

- 13 nov 2026 (13:35): JD Entregas y TuSpa relanzadas: **ABRE BIEN**. Con la plantilla sin precios, **las 22 apps de iPhone ABRE BIEN** (21 cascarones + TuBroadcast nativa).

- 13 nov 2026 (12:48): con la plantilla que esconde precios (9decc7c): **19 de 21 cascarones ABRE BIEN** + TuBroadcast nativa ABRE BIEN. JD Entregas y TuSpa los canceló GitHub por falta de Mac (no por código): relanzados.

- 13 nov 2026 (11:20): **17 de 22 ABRE BIEN** en el simulador: TuBroadcast (nativa), EN VIVO Tycoon, QF ERP, QF Flota, Flota Tukán, JD Entregas, JD Logística, TuAcademia, TuEvento, TuFactura, TuGroomer, TuGuardería, TuLavadora, TuMecánica, TuPlanner, TuSalón y TuSpa. Las otras 5 (QF Deportes, TuDron, TuHospedaje, TuVocalía, Tukán Mensajes) las canceló GitHub porque no había Mac libre («not acquired by Runner»), no por error del código: se volvieron a lanzar.

- 13 nov 2026: TuBroadcast nativa para iPhone (primera versión) en `nativas/tubroadcast`, con su propio workflow.

- 13 nov 2026: agregadas QF ERP, QF Flota y QF Deportes (21 en total). El workflow deja correr a la vez «todas» y una app sola sin cancelarse.
- 13 nov 2026: agregadas 16 apps (15 Tukán/JD + juego EN VIVO Tycoon). Generador probado con las 18 (todas «Listo»). Compilación y prueba en simulador en GitHub Actions.

- 12 nov 2026 (tarde): textos de ficha para la App Store (`appstore/TEXTOS_APP_STORE.md`, Flota Tukán y TuDron, es/en), guía de primeros pasos y manual corto de iPhone (`docs/`, con PDF), sin precios ni pagos. Falta: capturas de la ficha, cuenta de demo del revisor y que el servidor esconda precios con `TukanIOS`.
- 12 nov 2026: primera compilación: TuFlota ABRE BIEN; TuDron fallaba por el «&» de su dirección en la prueba (arreglado). Segunda: las dos ABRE BIEN.
- 12 nov 2026: repo creado por Dimitry; estructura, generador, prueba en simulador y workflow
  (TuFlota y TuDron) hechos por Claude.
