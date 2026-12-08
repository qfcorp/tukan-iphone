# Ficha de la App Store: TuAbogado (`com.tukansoftware.tuabogado`)

**Estado (8 dic 2026): ficha lista, SIN enviar a revisión.** Está en `publicacion/fichas/tuabogado.json` con `"esperar"` (la cola la salta).
Los textos que se publican son los de ese JSON (español México; el publicador los pone solos: `herramientas/publicar_app_store.py` solo maneja el idioma principal).
Aquí están para leerlos y copiarlos a mano, más la versión en **inglés** por si se agrega la localización en-US a mano en App Store Connect.

> **REGLA SIEMPRE (iPhone, 3.1.1):** ni precios, ni planes de pago, ni «comprar», ni «demo», ni códigos de activación en la ficha ni en las notas del revisor.
> La app abre `https://tuabogado.tukanec.com/?r=inicio&app=ios`: el servidor esconde todo lo de cobro de Tukán cuando ve `app=ios` o `TukanIOS` (probado con `tests/prueba_web_ios.sh` y `tests/prueba_app_iphone.sh` del repositorio `tuabogado`).

| | |
|---|---|
| Nombre | `TuAbogado` (9) — si Apple dice que ya existe: `TuAbogado Tukán` |
| Bundle ID (**PENDIENTE: crear**) | `com.tukansoftware.tuabogado` |
| SKU | `tuabogado` |
| Color / ícono | `#8B1E3F` (el de `public/manifest.json`) · balanza blanca con la raya amarilla Tukán (`apps/tuabogado/icono.png`, 1024 × 1024, sin transparencia; lo dibuja `tests/armar_tienda.js` del repositorio `tuabogado`) |
| Dirección | https://tuabogado.tukanec.com/?r=inicio&app=ios |
| Categorías | principal **Negocios** (BUSINESS) · secundaria **Productividad** (PRODUCTIVITY) |
| Edad | **4+** (todo en «Ninguno»/«No»: sin violencia, sin contenido sexual, sin apuestas, sin chat entre usuarios, sin acceso libre a la web, sin contenido generado por usuarios públicos) |
| Dispositivo médico | **No aplica** (no es categoría Medical/Health; no maneja datos de salud) |
| Compras dentro de la app | **ninguna** · todos los países · no listada: **no** |
| Revisor | `revisor.google@tukanec.com` · clave: **la de siempre** (secreto `REVISOR_CLAVE`; nunca escrita aquí; la pone Dimitry con `herramientas/clave_revisor.sh`) |
| Video del revisor | **FALTA** (`"video_revisor": ""`): lo graba Dimitry en un iPhone real, lo sube a Drive y pone el enlace en la ficha |
| Capturas | `publicacion/capturas/tuabogado/01.png … 05.png` (1320 × 2868, modo iPhone sin precios): Inicio, Plazos y audiencias de una causa, Semáforo de plazos, Honorarios, Agenda |

---

## Lo que Dimitry debe hacer (copiar y pegar)

**1. Registrar el identificador** — https://developer.apple.com/account → Certificates, Identifiers & Profiles → Identifiers → **+** → **App IDs** → **App** → Continue:
- Description: `TuAbogado`
- Bundle ID: **Explicit** → `com.tukansoftware.tuabogado`
- No marcar capacidades → Continue → **Register**

**2. Crear la app** — https://appstoreconnect.apple.com → Apps → **+** → Nueva app:
- Plataformas: **iOS**
- Nombre: `TuAbogado`
- Idioma principal: **Español (México)**
- ID de paquete: `com.tukansoftware.tuabogado` (aparece en la lista porque ya lo registraste)
- SKU: `tuabogado`
- Acceso de usuario: **Acceso total**

**3. Actualizar el servidor y crear la cuenta del revisor** (en el servidor donde está TuAbogado):
```bash
bash /var/www/tuabogado/deploy/instalar.sh
curl -fsSL https://raw.githubusercontent.com/qfcorp/tukan-iphone/main/herramientas/clave_revisor.sh -o /tmp/clave_revisor.sh && sudo bash /tmp/clave_revisor.sh
```
(la línea `tuabogado` tiene que estar en `herramientas/clave_revisor.sh`; si no, a mano: `sudo -u www-data env REVISOR_CLAVE='...' php /var/www/tuabogado/deploy/demo_google.php crear`).
Crea el **Estudio de Ejemplo Tukán** (datos inventados, aparte de los estudios reales). Probar entrando en https://tuabogado.tukanec.com.

**4. Subir la compilación a TestFlight** — GitHub → qfcorp/tukan-iphone → Actions → **Subir a TestFlight** → App: `tuabogado` → subir: `si`. Después **Grupo TestFlight** para verla en el iPhone.

**5. Privacidad de la app** (App Store Connect → la app → Privacidad de la app; no hay API). **Sin seguimiento** (No tracking). Todos los datos **vinculados a la identidad del usuario**, único uso **Funcionalidad de la app**:
- Información de contacto: **Nombre**, **Correo electrónico**, **Número de teléfono**, **Dirección física**
- Información confidencial (Sensitive Info): **No** (no guarda raza, religión, salud, orientación, datos biométricos…). Los datos judiciales se declaran como «Otro contenido del usuario».
- Información financiera: **Otra información financiera** (honorarios, abonos, saldos de clientes, gastos del caso, caja del estudio). **No** datos de pago con tarjeta.
- Contenido del usuario: **Fotos o videos** y **Otro contenido del usuario** (datos de las causas: número de juicio, judicatura, contraparte, actuaciones, plazos, audiencias, notas privadas, documentos y escritos, firma del consentimiento)
- Identificadores: **ID de usuario**
- Diagnóstico, ubicación, contactos, historial de navegación, compras, uso, datos de salud: **No se recopilan**.

**6. Eliminar la cuenta (5.1.1(v))**: ya está dentro de la app (menú ☰ → Seguridad → **Eliminar mi cuenta**, también al pie del menú). Para el revisor es simulada (la cuenta sigue sirviendo).

**7. Enviar**: en `publicacion/fichas/tuabogado.json` poner el enlace del video en `"video_revisor"`, borrar la línea `"esperar": ...` y subir el cambio (o decirle a Claude «publica TuAbogado»).

---

## Español (México) — es lo que va en la ficha

**Nombre** (9): `TuAbogado`

**Subtítulo** (27): `Causas, plazos y honorarios`

**Texto promocional** (120):
```
Causas, plazos procesales con alertas, audiencias, honorarios, horas y escritos de tu estudio jurídico, desde el iPhone.
```

**Palabras clave** (95):
```
abogado,estudio juridico,causas,expedientes,plazos,audiencias,honorarios,escritos,juicios,horas
```

**URL de soporte**: `https://tukansoftware.com` · **URL de marketing**: `https://tukansoftware.com` · **Política de privacidad**: `https://tuabogado.tukanec.com/?r=privacidad`

**Descripción** (3758 de 4000)
```
TuAbogado es el programa de tu estudio jurídico en el iPhone: causas y expedientes, plazos procesales con alertas, audiencias, honorarios, control de horas, escritos con plantillas, agenda, clientes y caja, todo junto y al día para todo tu equipo.

TU DÍA EN UNA PANTALLA
• Lo que vence hoy y esta semana, las audiencias que vienen, las citas del día, los cobros y los avisos pendientes.
• Cada persona ve lo suyo: dueño, administradores, abogados y recepción.

CAUSAS Y EXPEDIENTES
• Ficha de cada causa: número de juicio, judicatura, juez, materia, procedimiento, cliente y su rol, contraparte, cuantía, etapa y estado.
• Varios clientes por causa y un equipo de abogados; línea de tiempo de actuaciones (providencias, escritos presentados, notificaciones).
• Revisión de conflicto de intereses: te avisa si la contraparte ya es tu cliente.
• Notas privadas y documentos del caso guardados cifrados, en carpetas y con versiones.
• Enlace a la consulta oficial de causas con el número de juicio ya copiado.

PLAZOS, TÉRMINOS Y AUDIENCIAS (COGEP)
• Calcula el vencimiento: términos en días hábiles (sin fines de semana ni feriados) y plazos en días o meses calendario.
• Feriados nacionales de Ecuador ya cargados y los locales de tu ciudad.
• Semáforo: vencido, vence hoy, en 3 días, en 7 días.
• Aviso cada mañana al abogado responsable (Telegram o correo) y WhatsApp al cliente antes de su audiencia.
• Las audiencias bloquean la agenda del abogado: nadie le pone una cita encima.

HONORARIOS Y COBROS
• Acuerdos por monto fijo, por etapas, cuota litis, por hora o iguala mensual, con cuotas y fechas de pago.
• Abonos que entran a la caja con su recibo, gastos del caso reembolsables (tasas, copias, peritos, notaría).
• Estado de cuenta en PDF, saldo por cobrar, lo vencido y recordatorio de pago por WhatsApp.

CONTROL DE HORAS
• Cronómetro y registro a mano por causa y por abogado, facturable o no, con la tarifa de cada abogado.
• Reportes por causa, por abogado y por mes; las horas facturables pasan a cobro con un toque.

ESCRITOS CON PLANTILLAS
• Plantillas que se llenan solas con los datos del cliente, la causa y el abogado: casillero, copias, impulso, desistimiento, poder, contrato de honorarios, demanda, contestación, apelación y más.
• Tus propias plantillas, PDF con membrete y código QR de verificación, y Word para editar.
• Toda plantilla de Tukán dice «Plantilla básica: revísala antes de usarla».

PORTAL DEL CLIENTE
• Tu cliente ve el estado de sus causas, sus próximas audiencias, las actuaciones que decides mostrarle, sus documentos y su estado de cuenta, y te sube lo que le pides.

AGENDA, CLIENTES Y CAJA
• Agenda por abogado y por sala de reuniones, sin choques; tus clientes piden cita desde tu página web.
• Caja del día, cierre de caja, igualas mensuales, paquetes de consultas, reportes y varias sedes.

ASISTENTE CON INTELIGENCIA ARTIFICIAL (módulo opcional)
• Resume la causa y prepara borradores de escritos. Es solo un borrador: el abogado revisa y decide. A la IA no se le mandan nombres ni cédulas.

SEGURIDAD Y SECRETO PROFESIONAL
• Datos confidenciales cifrados, segundo paso al entrar, bitácora de accesos que nadie puede editar, permisos por rol (la recepción no ve lo confidencial) y respaldo descargable.

TODO POR MÓDULOS
Enciende solo lo que tu estudio necesita. Apagar un módulo no borra nada.

Para entrar necesitas la cuenta de TuAbogado de tu estudio, que te entrega Tukán Software. Puedes eliminar tu cuenta desde la app: menú → Seguridad → Eliminar mi cuenta.

TuAbogado es una herramienta de gestión: no da asesoría legal. Los cálculos de plazos, las plantillas y los borradores son ayudas que el abogado siempre revisa. No pertenece a ninguna entidad pública.

Hecho en Ecuador por Tukán Software.
```

**Notas de la versión**: `Primera versión de TuAbogado.`

---

## English (U.S.) — solo si se agrega la localización en-US a mano

**Name**: `TuAbogado` · **Subtitle** (29): `Cases, deadlines & legal fees`

**Promotional text**:
```
Cases, procedural deadlines with alerts, hearings, legal fees, time tracking and filings for your law firm, from your iPhone.
```

**Keywords** (96):
```
lawyer,law firm,legal,cases,case files,deadlines,hearings,legal fees,filings,court,time tracking
```

**Description** (3612 de 4000)
```
TuAbogado runs your law firm from your iPhone: cases and files, procedural deadlines with alerts, hearings, legal fees, time tracking, filings from templates, schedule, clients and cash, all together and up to date for your whole team.

YOUR DAY ON ONE SCREEN
• What is due today and this week, upcoming hearings, today's appointments, payments and pending notices.
• Each person sees what they need: owner, administrators, lawyers and front desk.

CASES AND FILES
• A file for each case: case number, court, judge, area of law, procedure, client and role, opposing party, amount, stage and status.
• Several clients per case and a team of lawyers; a timeline of proceedings (court orders, filings, notifications).
• Conflict of interest check: it warns you if the opposing party is already your client.
• Private notes and case documents stored encrypted, in folders and with versions.
• A link to the official case lookup with the case number already copied.

DEADLINES AND HEARINGS (Ecuador's procedural code)
• Calculates due dates: business-day terms (no weekends or holidays) and calendar-day or month periods.
• Ecuador's national holidays preloaded, plus your city's local holidays.
• Traffic light: overdue, due today, within 3 days, within 7 days.
• A morning alert to the lawyer in charge (Telegram or email) and a WhatsApp message to the client before the hearing.
• Hearings block the lawyer's schedule: nobody can book over them.

LEGAL FEES AND PAYMENTS
• Fee agreements: fixed amount, by stages, contingency fee, hourly or monthly retainer, with instalments and due dates.
• Payments go into the cash register with a receipt; reimbursable case expenses (court fees, copies, experts, notary).
• Statement of account in PDF, balance due, overdue amounts and payment reminders by WhatsApp.

TIME TRACKING
• Timer and manual entries by case and lawyer, billable or not, with each lawyer's rate.
• Reports by case, lawyer and month; billable hours become a charge with one tap.

FILINGS FROM TEMPLATES
• Templates filled in with the client, case and lawyer data: power of attorney, fee agreement, claim, answer, appeal and more.
• Your own templates, PDF with letterhead and a QR verification code, and Word to edit.
• Every Tukán template says "Basic template: review it before using it".

CLIENT PORTAL
• Your client sees the status of their cases, upcoming hearings, the proceedings you choose to share, their documents and statement of account, and uploads what you ask for.

SCHEDULE, CLIENTS AND CASH
• Schedule by lawyer and meeting room, without clashes; clients request appointments from your website.
• Daily cash and cash close, monthly retainers, consultation packages, reports and several offices.

AI ASSISTANT (optional module)
• Summarizes the case and drafts filings. It is only a draft: the lawyer reviews and decides. Names and ID numbers are never sent to the AI.

SECURITY AND PROFESSIONAL SECRECY
• Confidential data encrypted, two-step sign-in, an access log nobody can edit, role permissions (the front desk cannot see confidential data) and downloadable backups.

EVERYTHING IN MODULES
Turn on only what your firm needs. Turning a module off never deletes anything.

To sign in you need your firm's TuAbogado account, provided by Tukán Software. You can delete your account inside the app: menu → Seguridad → Eliminar mi cuenta.

TuAbogado is a management tool: it does not give legal advice. Deadline calculations, templates and drafts are aids the lawyer always reviews. It is not affiliated with any public entity.

Made in Ecuador by Tukán Software. The app is in Spanish.
```

**What's new**: `First version of TuAbogado.`

---

## Notas para el revisor (en inglés; `{video}` se reemplaza con el enlace; 3675 letras, el publicador corta en 4000)
```
1. Screen recording (physical iPhone, latest iOS): {video}

2. Purpose and audience: TuAbogado is management software for law firms and independent lawyers in Ecuador. Staff keep case files (number, court, opposing party, stage, proceedings), procedural deadlines in business days with alerts, hearings that block the lawyer's schedule, fee agreements and payments, time tracking, filings from templates (PDF with QR), schedule, clients and the firm's cash register. Clients can see their cases in a web portal. Problem solved: firms track deadlines on paper and miss terms; TuAbogado keeps cases, deadlines and fees in one place with daily alerts.

3. How to use it: sign in with the demo account in the App Review Information section (a sample firm, "Estudio de Ejemplo Tukan", with invented data and no real people or real court cases). After login: Inicio (home) shows what is due today and upcoming hearings; the ☰ menu has Causas (cases), Plazos y audiencias (deadlines and hearings), Honorarios (fees), Control de horas (time), Escritos (filings), Agenda, Clientes and Caja. Items depend on the user's role and the active modules. Accounts are created by Tukan Software for each firm (B2B service); there is no sign-up in the iOS app.
Account deletion (guideline 5.1.1(v)): menu ☰ > Seguridad > "Eliminar mi cuenta" (also at the bottom of the menu). The user confirms with the password and by typing ELIMINAR. A staff user (lawyer, front desk, administrator) is deleted immediately (deactivated and access data erased). The owner's deletion removes the whole firm, so it is registered as a deletion request completed by Tukan Software within 15 days (the owner is notified by email and can cancel it meanwhile). For the demo account the deletion is simulated so the account keeps working for future reviews: the same screens and confirmation are shown.

4. External services: our own server (tuabogado.tukanec.com); WhatsApp/Telegram reminders (optional); email; Cloudflare. The camera/photo library is used only when the user attaches a photo or document. Optional AI help (Anthropic's Claude API) summarizes a case and drafts a filing; names and ID numbers are removed before sending, and the lawyer always reviews the draft. The "consult case" button only opens the public court website; no scraping. No ads, no third-party analytics, no tracking.

5. Regional differences: none. The app works the same in every region (Spanish).

6. Regulated industry / third-party material: TuAbogado is a record-keeping tool for lawyers; it does not give legal advice, does not represent clients and is not affiliated with any court, government or public entity. Deadline calculations and templates are aids that the lawyer always reviews. Confidential case data is kept only by the firm's authorized staff, encrypted, with an access log (privacy policy: https://tuabogado.tukanec.com/?r=privacidad).

Business model (guideline 2.1(b) / 3.1.3(c)): users are law firms and lawyers in Ecuador (businesses). Each business contracts the service directly with Tukan Software outside the app (business agreement, contact and invoice). The iOS app sells nothing: no prices, plans, purchase buttons, links or calls to action, and no sign-up (accounts are created by Tukan Software). Inside the app the business only accesses its own management account: cases, deadlines, hearings, fees, time, filings, staff, cash register and reports; active modules are set by its contract. Amounts shown in the app are legal fees and payments between the firm and its own clients for in-person professional services, not digital content. It is sold only to businesses, never to consumers or families.
```
