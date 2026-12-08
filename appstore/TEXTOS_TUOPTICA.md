# Ficha de la App Store: TuÓptica

**Estado (8 dic 2026): ficha lista, SIN enviar a revisión.** Está en `publicacion/fichas/tuoptica.json` con `"esperar"` (la cola la salta).
Capturas reales (1320 × 2868, modo iPhone sin precios) en `publicacion/capturas/tuoptica/01-05.png`: Inicio, examen visual, receta de lentes, órdenes de trabajo e inventario.
Ícono 1024 × 1024 en `apps/tuoptica/icono.png` (dibujado con `tienda/herramientas/icono_tuoptica.py` de qfcorp/tukan-apps).
Los textos que se publican son los del JSON (español México; el publicador `herramientas/publicar_app_store.py` solo maneja `es-MX`). Aquí están para copiarlos a mano, y en **inglés** por si se agrega la localización **English (U.S.)** a mano en App Store Connect.

> **REGLA SIEMPRE (iPhone, 3.1.1):** ni precios, ni planes de pago, ni «comprar», ni «Pedir demo» en la ficha ni en las notas. La app abre `https://tuoptica.tukanec.com/?r=inicio&app=ios`:
> el servidor esconde todo lo de cobro de Tukán cuando ve `app=ios` o `TukanIOS` (lo vigilan `tests/prueba_web_ios.sh` y `tests/prueba_app_iphone.sh` de qfcorp/tuoptica).

| | |
|---|---|
| Nombre | `TuÓptica` (8; si Apple dice que ya existe: `TuÓptica Tukán`, y avisar para ponerlo en la ficha) |
| Bundle ID (**PENDIENTE: crear**) | `com.tukansoftware.tuoptica` |
| SKU | `tuoptica` |
| Color | `#8E24AA` (theme_color de `public/manifest.json`) |
| Dirección | https://tuoptica.tukanec.com/?r=inicio&app=ios |
| Categorías | principal **Negocios** (Business) · secundaria **Productividad** |
| Edad | **4+** (todo «Ninguno»/«No» en el cuestionario; ver abajo) |
| Precio | Gratis, todos los países, **sin compras dentro de la app** |
| Revisor | `revisor.google@tukanec.com` con la clave del secreto **`REVISOR_CLAVE`** de GitHub (nunca escrita aquí) |
| Video del revisor | **FALTA: lo graba Dimitry** en un iPhone real y pone el enlace en `"video_revisor"` de la ficha (hoy vacío) |

---

## Lo que Dimitry debe hacer (copiar y pegar)

**1. Registrar el identificador** — https://developer.apple.com/account → Certificates, Identifiers & Profiles → Identifiers → **+** → **App IDs** → **App** → Continue:
- Description: `TuOptica`
- Bundle ID: **Explicit** → `com.tukansoftware.tuoptica`
- No marcar capacidades → Continue → **Register**

**2. Crear la app** — https://appstoreconnect.apple.com → Apps → **+** → Nueva app:
- Plataformas: **iOS**
- Nombre: `TuÓptica`
- Idioma principal: **Español (México)**
- ID de paquete: `com.tukansoftware.tuoptica`
- SKU: `tuoptica`
- Acceso de usuario: **Acceso total**

**3. Servidor** (VPS-1, usuario `ubuntu`): unir la rama `claude/project-thread-g1fbu1` de qfcorp/tuoptica y actualizar:
```bash
bash /var/www/tuoptica/deploy/instalar.sh
```
Después la cuenta del revisor con la clave de siempre (o `clave_revisor.sh`, que ya trae la línea de `tuoptica`):
```bash
curl -fsSL https://raw.githubusercontent.com/qfcorp/tukan-iphone/main/herramientas/clave_revisor.sh -o /tmp/clave_revisor.sh && sudo bash /tmp/clave_revisor.sh tuoptica
```

**4. Subir la compilación a TestFlight** — GitHub → qfcorp/tukan-iphone → Actions → **Subir a TestFlight** → App: `tuoptica` → subir: `si`. Después **Grupo TestFlight** para verla en el iPhone.

**5. Privacidad de la app** (a mano en App Store Connect → la app → Privacidad de la app). **Sin seguimiento** (No tracking). Todos los datos **vinculados a la identidad del usuario**; único uso **Funcionalidad de la app**:
- Información de contacto: **Nombre**, **Correo electrónico**, **Número de teléfono**, **Dirección física**
- Salud y bienestar: **Salud** (examen visual, graduación, recetas de lentes, presión intraocular, antecedentes)
- Información financiera: **Otra información financiera** (cobros, abonos y saldos de órdenes de trabajo, caja)
- Contenido del usuario: **Fotos o videos** y **Otro contenido del usuario** (adjuntos, firma del consentimiento, documentos)
- Identificadores: **ID de usuario**
- Diagnóstico, ubicación, contactos, historial de navegación, compras, uso de datos para publicidad: **No**

**6. Clasificación por edad** (el publicador lo pone solo: todo «Ninguno»/«No»): sin violencia, sexo, drogas, apuestas ni temas maduros; **Información médica o de tratamiento: Ninguna**
(la app registra exámenes que hace el profesional; no da información médica al público); sin chat entre usuarios, sin contenido generado por usuarios públicos, sin acceso libre a la web. Resultado: **4+**.

**7. Dispositivo médico / regulación** (si App Store Connect pregunta «¿Es un dispositivo médico regulado?» o pide la declaración de salud): **No**. Respuesta para copiar:
```
TuÓptica is practice-management software for optical shops: it stores eye exam results, lens prescriptions and lab orders that the optometrist enters. It does not measure anything with the device, does not diagnose, does not recommend treatment and is not a medical device under any regulation. No HealthKit.
```

**8. Enviar**: en `publicacion/fichas/tuoptica.json` borrar la línea `"esperar": ...`, poner el enlace del video en `"video_revisor"` y subir el cambio (o decirle a Claude «publica TuÓptica»).

---

## Español (México) — lo que va en la ficha

**Nombre** (8): `TuÓptica`

**Subtítulo** (22): `Examen visual y lentes`

**Texto promocional** (117):
```
Examen visual, receta de lentes con QR, órdenes al laboratorio con abonos e inventario de tu óptica, desde el iPhone.
```

**Palabras clave** (99):
```
optica,optometria,optometrista,lentes,receta,examen visual,armazones,laboratorio,lentes de contacto
```

**Política de privacidad**: `https://tuoptica.tukanec.com/?r=privacidad` · **Soporte**: `https://tukansoftware.com`

**Descripción** (3140)
```
TuÓptica es el programa de tu óptica en el iPhone: examen visual, receta de lentes sellada con código QR, órdenes de trabajo al laboratorio con abonos y saldos, inventario de armazones y lentes de contacto, agenda y caja, todo junto y al día para todo tu equipo.

TU DÍA EN UNA PANTALLA
• Citas de hoy, solicitudes de cita por aceptar, cobros del día, órdenes atrasadas y productos por acabarse.
• Cada persona ve lo suyo: dueño, administradores, optometristas y recepción.

EXAMEN VISUAL COMPLETO
• Agudeza visual, lensometría, autorrefractómetro y refracción subjetiva OD/OI con transposición automática.
• Distancia pupilar, altura de montaje, queratometría y presión intraocular con alerta.
• Diagnóstico refractivo, CIE-10 de ojos y próximo control; historial de graduaciones con gráfico.
• Los datos clínicos van cifrados y cada acceso queda en una bitácora.

RECETA DE LENTES SELLADA CON QR
• Receta de lentes oftálmicos y de contacto en PDF, con tu sello, tu logo y un código QR.
• Cualquiera puede verificar que la receta es auténtica escaneando el QR.
• El paciente la baja desde su portal (según tus módulos).

ÓRDENES DE TRABAJO AL LABORATORIO
• Graduación copiada del examen, armazón, lunas y tratamientos, lentes de contacto y accesorios.
• Abonos que entran a la caja, saldo pendiente y lista de saldos por cobrar.
• Estados: enviada, en laboratorio, control de calidad, lista y entregada; reproceso y garantía.
• Hoja para el laboratorio sin precios y nota para el paciente con QR para ver el estado de sus lentes.
• Aviso «Tus lentes están listos» por WhatsApp.

INVENTARIO ÓPTICO
• Armazones con código de barras, lunas en stock o bajo pedido y lista de precios de lunas.
• Lentes de contacto y soluciones con lote y vencimiento: sale primero lo que vence primero.
• Stock mínimo, avisos de vencimiento, kárdex y etiquetas de precio para imprimir.

CONTROL ANUAL
• Lista de pacientes con su control visual por vencer y lentes de contacto por renovar.
• Mensaje de WhatsApp listo para enviar con un toque.

AGENDA, PACIENTES Y CAJA
• Agenda por optometrista y por gabinete: nunca dos citas a la misma hora.
• Tus pacientes piden cita desde tu página web; recordatorios por WhatsApp o Telegram.
• Ficha del paciente, consentimiento con firma en pantalla e historia clínica.
• Cobros al momento o a la cuenta del paciente, caja del día, gastos y reportes.

TU EQUIPO Y TUS SEDES
• Permisos por rol: la recepción crea órdenes y cobra, pero no ve la historia clínica ni las ganancias.
• Varias sedes en una sola cuenta, con agenda, inventario y caja propios.
• Segundo paso al entrar y botón para eliminar tu cuenta desde la app.

ASISTENTE CON INTELIGENCIA ARTIFICIAL (módulo opcional)
• Borradores de la nota del examen y de mensajes para tus pacientes. Es solo un borrador: el optometrista decide y la app nunca diagnostica.

TODO POR MÓDULOS
Enciende solo lo que tu óptica necesita. Apagar un módulo no borra nada.

Para entrar necesitas la cuenta de TuÓptica de tu óptica, que te entrega Tukán Software.

TuÓptica no es un dispositivo médico ni reemplaza el criterio del optometrista.

Hecho en Ecuador por Tukán Software.
```

## English (U.S.) — por si se agrega la localización a mano

**Name**: `TuÓptica` · **Subtitle** (24): `Eye exams and lab orders`

**Promotional text** (113):
```
Eye exams, QR lens prescriptions, lab orders with deposits and inventory for your optical shop, from your iPhone.
```

**Keywords** (93):
```
optician,optometry,optometrist,glasses,prescription,eye exam,frames,lab orders,contact lenses
```

**Description** (3164)
```
TuÓptica runs your optical shop from your iPhone: eye exams, lens prescriptions sealed with a QR code, lab work orders with deposits and balances, frame and contact lens inventory, schedule and cash register, all together and up to date for your whole team.

YOUR DAY ON ONE SCREEN
• Today's appointments, appointment requests to accept, today's payments, late orders and products running low.
• Each person sees what they need: owner, administrators, optometrists and front desk.

COMPLETE EYE EXAM
• Visual acuity, lensometry, autorefractor and subjective refraction OD/OS with automatic transposition.
• Pupillary distance, fitting height, keratometry and intraocular pressure with an alert.
• Refractive diagnosis, eye ICD-10 codes and next check-up; prescription history with a chart.
• Clinical data is encrypted and every access is recorded in a log.

LENS PRESCRIPTION SEALED WITH A QR CODE
• Spectacle and contact lens prescriptions as a PDF, with your stamp, your logo and a QR code.
• Anyone can check that the prescription is genuine by scanning the QR code.
• Patients can download it from their portal (depending on your modules).

LAB WORK ORDERS
• Prescription copied from the exam, frame, lenses and coatings, contact lenses and accessories.
• Deposits that go into the cash register, pending balance and a list of balances to collect.
• Statuses: sent, at the lab, quality check, ready and delivered; remakes and warranty.
• A lab sheet without prices and a patient slip with a QR code to follow the order.
• "Your glasses are ready" message by WhatsApp.

OPTICAL INVENTORY
• Frames with barcodes, stock or made-to-order lenses and a lens price list.
• Contact lenses and solutions with lot and expiry date: what expires first goes out first.
• Minimum stock, expiry alerts, stock movements and price labels to print.

YEARLY CHECK-UP
• A list of patients whose eye check-up is due and contact lenses to renew.
• A ready-to-send WhatsApp message with one tap.

SCHEDULE, PATIENTS AND CASH
• Schedule by optometrist and by exam room: never two appointments at the same time.
• Patients request appointments from your website; reminders by WhatsApp or Telegram.
• Patient file, consent signed on screen and clinical record.
• Payments on the spot or to the patient's account, daily cash, expenses and reports.

YOUR TEAM AND YOUR LOCATIONS
• Role permissions: the front desk creates orders and takes payments but cannot see clinical records or profits.
• Several locations in one account, each with its own schedule, inventory and cash.
• Two-step sign-in and a button to delete your account from the app.

AI ASSISTANT (optional module)
• Drafts of the exam note and of messages for your patients. It is only a draft: the optometrist decides and the app never diagnoses.

EVERYTHING IN MODULES
Turn on only what your shop needs. Turning a module off never deletes anything.

To sign in you need your optical shop's TuÓptica account, provided by Tukán Software.

TuÓptica is not a medical device and does not replace the optometrist's judgment.

Made in Ecuador by Tukán Software. The app is in Spanish, with an English option for the main screens.
```

---

## Notas para el revisor (en inglés; `{video}` se reemplaza con el enlace)
```
1. Screen recording (physical iPhone, latest iOS): {video}

2. Purpose and audience: TuÓptica is management software for optical shops and optometrists in Ecuador. Staff record eye exams (visual acuity, refraction, pupillary distance, keratometry, eye pressure), issue lens prescriptions as a PDF sealed with a QR code anyone can verify, send work orders to the optical lab with deposits and balances and track them until delivery, manage frame and contact lens inventory with lots and expiry dates, follow yearly check-ups and keep the schedule and the shop's own cash register. It replaces paper notebooks for orders, balances and check-ups.

3. How to use it: sign in with the demo account in App Review Information (a sample shop, "Óptica de Ejemplo Tukán", with invented data and no real people). Inicio shows today's appointments, late orders and low stock; the ☰ menu has Agenda, patients, Examen visual, Receta de lentes, Órdenes de trabajo (lab orders), Inventario, Controles, Caja and reports. Items depend on the role and active modules. Accounts are created by Tukán Software for each shop (B2B); there is no sign-up in the iOS app.
Account deletion (5.1.1(v)): ☰ menu > "Eliminar mi cuenta" (also Seguridad). The user enters the password and types ELIMINAR. A staff account is deleted at once (deactivated, sign-in data erased). The owner's account deletes the whole shop: the request is recorded, Tukán is notified, after 15 days the shop goes to the trash and is erased 30 days later. For the review account the deletion is simulated (same screens, session closed) so the demo stays available: you can try it.
The app sells or unlocks nothing: shops contract the service with Tukán Software outside the app. Payments shown are real-world payments for eye exams, glasses and contact lenses between the shop and its own patients, not digital content.

4. External services: our own server (tuoptica.tukanec.com); optional WhatsApp and Telegram links/notifications (reminders, "your glasses are ready"); email (SMTP); Cloudflare (hosting/CDN). Camera/photo library only when the user attaches a photo or document. Optional AI help drafts an exam note or patient message and leaves the decision to the optometrist; it uses Anthropic's Claude API. No ads, no third-party analytics, no HealthKit.

5. Regional differences: none (Spanish, with English for the main screens).

6. Regulated industry: a record-keeping tool for optometrists; it does not diagnose, measure with the phone's sensors or give medical advice, and it is not a medical device. Patient health data is entered only by the shop's authorized staff, encrypted, with an access log, under our privacy policy (https://tuoptica.tukanec.com/?r=privacidad). The front desk role cannot see clinical records.

Business model (guideline 2.1(b) / 3.1.3(c)): users are optical shops and optometrists in Ecuador (businesses). Each business contracts the service directly with Tukan Software outside the app (business agreement, contact and invoice). The iOS app sells nothing: no prices, plans, purchase buttons, links or calls to action, and no sign-up (accounts are created by Tukan Software). Inside the app the business only accesses its own management account: appointments, patients, eye exams, lens prescriptions, lab orders, inventory, staff, cash register and reports; active modules are set by its contract. Amounts shown in the app are prices of eye exams, glasses and contact lenses that the shop sells in person to its own patients, not digital content. It is sold only to businesses, never to consumers or families.
```
