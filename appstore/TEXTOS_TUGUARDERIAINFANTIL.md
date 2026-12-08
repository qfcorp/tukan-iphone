# App Store: TuGuardería Infantil (iPhone)

**Estado (8 dic 2026): ficha lista, SIN enviar a revisión.** Está en `publicacion/fichas/tuguarderiainfantil.json` con `"esperar"` (la cola la salta) y **no** está en `publicacion/cola.json`
(el coordinador la agrega). Los textos que se publican son los de ese JSON (español México; el publicador los pone solos). Aquí están para leerlos, copiarlos a mano y, si se quiere,
agregar a mano la localización **English (U.S.)** (el publicador solo pone el idioma principal).

> **REGLA SIEMPRE (iPhone, 3.1.1):** ni precios, ni planes de pago, ni «comprar», ni «demo», ni registro nuevo en la ficha, en las notas del revisor ni dentro de la app.
> La app abre `https://tuguarderiainfantil.tukanec.com/?r=inicio&app=ios` (y manda «TukanIOS»): el programa esconde todo lo del cobro de Tukán (`en_app_ios()`, prueba `pruebas/prueba_app_iphone.sh`).
> Lo que la guardería cobra a sus familias (planes de días, recibos) sí se ve: es un servicio físico.

| | |
|---|---|
| Nombre | `TuGuardería Infantil` (20 letras; si Apple dice que ya existe: `TuGuardería Infantil Tukán`, y avisar para ponerlo en la ficha) |
| Nombre en el ícono | `Guardería` |
| Bundle ID (**PENDIENTE: crear**) | `com.tukansoftware.tuguarderiainfantil` (no confundir con `com.tukansoftware.tuguarderia`, la Canina) |
| SKU | `tuguarderiainfantil` |
| Color | `#2E9E5B` (el de `manifest.json` del programa) · ícono: osito blanco con raya amarilla Tukán (`apps/tuguarderiainfantil/icono.png`, 1024 × 1024) |
| Categorías | Principal **Negocios** (BUSINESS) · secundaria **Educación** (EDUCATION) |
| Edad | **4+** (todo «Ninguno»; sin contenido generado por usuarios públicos, sin chat, sin web libre) |
| Compras dentro de la app | **Ninguna** |
| Privacidad | https://tuguarderiainfantil.tukanec.com/privacidad.php |
| Soporte / marketing | https://tukansoftware.com · info@tukansoftware.com |
| Revisor | `revisor.google@tukanec.com` · clave: **la de siempre (secreto `REVISOR_CLAVE`), la pone Dimitry**; nunca escrita aquí |
| Capturas | `publicacion/capturas/tuguarderiainfantil/01.png … 05.png` (1320 × 2868, de una copia local con la guardería de ejemplo, en modo iPhone, sin precios del software): Panel, Hoy, ficha de salud del niño, «Pueden retirarlo» (retiro seguro) y el portal de padres |
| Video del revisor | **PENDIENTE: lo graba Dimitry** en un iPhone físico y pone el enlace en `"video_revisor"` (las notas tienen `{video}`; sin video el publicador no la envía) |

---

## Textos en español (México) — los que pone el publicador

**Subtítulo** (máx. 30): `Asistencia, salud y padres`

**Palabras clave** (máx. 100): `guarderia,infantil,cdi,niños,asistencia,padres,maternal,salud,alergias,menu,retiro seguro,tarjeta`

**Texto promocional** (máx. 170):
```
Asistencia, ficha de salud, retiro seguro, menú con alergias y portal de padres de tu guardería o centro infantil, desde el iPhone.
```

**Descripción**:
```
TuGuardería Infantil es la app de las guarderías y centros infantiles que trabajan con TuGuardería: el personal lleva el día de cada niño y los padres lo ven todo desde el celular, con la tranquilidad de saber quién lo retira.

TU DÍA EN UNA PANTALLA
• Hoy: quién llegó, quién falta y quién se va, con un toque o escaneando la credencial QR de cada niño.
• Avisos del día: cumpleaños, alergias del menú de hoy, vacunas por vencer, días de prueba e incidentes sin leer.
• Cada persona ve lo suyo: administrador, educadores, chofer y padres.

SALIDA SEGURA
• Personas autorizadas a retirar a cada niño, con foto, cédula y parentesco.
• Al marcar la salida se elige quién lo retira: queda guardado y los padres lo ven.

LA FICHA DE CADA NIÑO
• Ficha de salud: alergias resaltadas en rojo, condiciones, tipo de sangre, pediatra, seguro y contacto de emergencia.
• Carnet de vacunas del esquema infantil con la próxima dosis.
• Medicinas: los padres las autorizan desde su portal y el personal registra cada dosis.
• Incidentes con aviso a los padres y confirmación de que los leyeron.

SALAS, MENÚ Y TARJETA DEL DÍA
• Salas por edad con sus educadores y aviso si se pasa la proporción de niños por educador.
• Menú semanal con alérgenos: avisa qué niño es alérgico a algo del menú de hoy.
• Tarjeta del día: comió, jugó, siesta, pañales y ánimo, con fotos y videos.

PARA LOS PADRES
• Portal con cédula y PIN: la tarjeta del día, fotos y videos, el menú, las medicinas y los anuncios.
• Ven la camioneta en vivo cuando viene a recoger o a dejar a su niño (módulo de rutas con GPS).
• Piden días extra, ven sus recibos y confirman eventos.

LA GUARDERÍA EN ORDEN
• Planes por días, días de prueba, cobros y recibos de la guardería con sus familias.
• Rutas de la camioneta con GPS, anuncios y eventos, productos especiales, gastos, reportes con gráficos y varias sedes.
• Asistente con inteligencia artificial (opcional): ayuda a escribir el reporte del día y a leer documentos; el personal siempre revisa.
• Botones de WhatsApp con el mensaje listo para avisar a los padres.
• Todo por módulos: cada guardería enciende solo lo que necesita.

SEGURIDAD Y PRIVACIDAD
• Cada persona solo ve lo que le corresponde; las claves y los PIN van cifrados.
• Las fotos y los datos de salud de los niños no son públicos.
• La app es para el personal y los padres (personas adultas). Los niños no usan la app.
• Puedes eliminar tu cuenta desde la misma app (menú → Mi cuenta → Eliminar mi cuenta).

Para entrar necesitas que tu guardería use TuGuardería Infantil y te dé tu usuario (personal) o tu PIN (padres).

Hecho en Ecuador por Tukán Software.
```

## Textos en inglés (English U.S.) — para agregar la localización a mano

**Name**: `TuGuardería Infantil` · **Subtitle** (máx. 30): `Attendance, health & parents`

**Keywords** (máx. 100): `daycare,nursery,childcare,preschool,attendance,parents,allergies,menu,safe pickup,kids,report`

**Promotional text** (máx. 170):
```
Attendance, health records, safe pickup, allergy-aware menu and a parent portal for your daycare or nursery, on your iPhone.
```

**Description**:
```
TuGuardería Infantil is the app for daycares and nurseries that use TuGuardería: the staff runs each child's day and parents follow everything from their phone, with peace of mind about who picks their child up.

YOUR DAY ON ONE SCREEN
• Today: who arrived, who is missing and who is leaving, in one tap or by scanning each child's QR card.
• Daily alerts: birthdays, allergies in today's menu, vaccines due, trial days and unread incidents.
• Each person sees what they need: administrator, teachers, driver and parents.

SAFE PICKUP
• Authorized pickup people for each child, with photo, ID number and relationship.
• At check-out the staff chooses who picks the child up: it is recorded and parents can see it.

EVERY CHILD'S PROFILE
• Health record: allergies highlighted in red, conditions, blood type, pediatrician, insurance and emergency contact.
• Childhood vaccination card with the next dose.
• Medicines: parents authorize them from their portal and the staff records each dose.
• Incidents with a notice to parents and confirmation that they read it.

ROOMS, MENU AND DAILY REPORT
• Rooms by age with their teachers and an alert when the child-to-teacher ratio is exceeded.
• Weekly menu with allergens: it warns which child is allergic to something on today's menu.
• Daily report: meals, play, nap, diapers and mood, with photos and videos.

FOR PARENTS
• Portal with ID number and PIN: daily report, photos and videos, menu, medicines and announcements.
• Live van tracking when it comes to pick up or drop off their child (GPS routes module).
• They request extra days, see their receipts and confirm events.

YOUR DAYCARE IN ORDER
• Day plans, trial days, payments and receipts between the daycare and its families.
• Van routes with GPS, announcements and events, special products, expenses, reports with charts and multiple locations.
• Artificial intelligence assistant (optional): helps write the daily report and read documents; the staff always reviews.
• WhatsApp buttons with the message ready to notify parents.
• Everything in modules: each daycare turns on only what it needs.

SECURITY AND PRIVACY
• Each person only sees what they should; passwords and PINs are encrypted.
• Children's photos and health data are never public.
• The app is for staff and parents (adults). Children do not use the app.
• You can delete your account from inside the app (menu → Mi cuenta → Eliminar mi cuenta).

To sign in, your daycare must use TuGuardería Infantil and give you your username (staff) or your PIN (parents). The app is in Spanish.

Made in Ecuador by Tukán Software.
```

---

## Notas para el revisor (inglés, ya están en la ficha)
```
1. Screen recording (physical iPhone, latest iOS): {video}

2. Purpose and audience: TuGuardería Infantil is the app for daycares and nurseries (early childhood centers) in Ecuador that use the TuGuardería Infantil program. Staff record each child's day: arrivals and departures, safe pickup (only authorized adults, with photo and ID), health record (allergies, vaccines), medicines authorized by parents, rooms with the child-to-teacher ratio, the weekly menu with allergy alerts and a daily report with photos. Parents and legal guardians (adults) see their child's daily report, photos, menu, medicines, announcements and the pickup van. Problem it solves: paper lists, scattered WhatsApp messages and unsafe pickups. The app is used only by adults (staff and parents); children do not use it and have no accounts.

3. How to use it: sign in with the demo account in the App Review Information section. It is a separate sample daycare ("Guarderia de Ejemplo Pequenos Pasos") with invented children (illustrated photos), parents and staff; no real people. After login: Inicio, Hoy (check-ins) and the ☰ menu: Niños (profile, health, "Pueden retirarlo" = authorized pickup), Salas, Menú, Medicinas, Tarjetas del día, Galería, Rutas, Ayuda. Parents sign in from the same screen with "¿Eres representante de un niño?" (ID number and PIN). Accounts are created by each daycare and Tukán Software (B2B service); there is no self sign-up in the app.
Account deletion (guideline 5.1.1(v)): menu ☰ > Mi cuenta > "Eliminar mi cuenta" > enter the password and type ELIMINAR. Staff accounts are deactivated and anonymized at once; a parent's portal access is closed at once and the data deletion is registered (max. 15 days); the only administrator's request closes the daycare account (registered and emailed to Tukán Software, max. 15 days). For the reviewer account it is simulated (same screens, the session closes, the account keeps working).

4. External services: our server (tuguarderiainfantil.tukanec.com), email, optional WhatsApp links, Cloudflare, OpenStreetMap (van map). Camera: QR cards and photos. Location: only the van driver's, while a route is active; no background tracking. Optional AI assistant (Anthropic Claude API) drafts the daily report; staff review it. No ads, analytics or tracking.

5. Regional differences: none. The app works the same in every region (Spanish).

6. Regulated industry / third-party material: children's data (health, photos) is entered only by authorized daycare staff with the parents' consent (they accept the privacy policy on first portal login); only the staff and each child's own parents see it, never public, under Ecuador's data protection law and our privacy policy (https://tuguarderiainfantil.tukanec.com/privacidad.php). The app does not give medical advice and is not a medical device.

Business model (guideline 2.1(b) / 3.1.3(c)): users are daycares and nurseries in Ecuador (businesses) and the parents of the children they care for. Each daycare contracts the service directly with Tukan Software outside the app (business agreement, contact and invoice). The iOS app sells nothing: no prices, plans, purchase buttons, links or calls to action for our software, and no sign-up (accounts are created by Tukan Software and the daycare). Inside the app the daycare only accesses its own management account (children, attendance, health records, staff, payments from families and reports); active modules are set by its contract. Amounts shown in the app are fees for in-person childcare between the daycare and its own families, not digital content. Parents never pay anything in the app.
```

---

## Privacidad de la app (App Store Connect → la app → Privacidad de la app; se llena a mano, no hay API)

**¿Recopila datos?** Sí. En todos: **vinculados a la identidad del usuario**, **sin seguimiento** (no se usa para rastrear ni publicidad), único uso **Funcionalidad de la app**:
- **Información de contacto:** Nombre, Correo electrónico, Número de teléfono, Dirección física (recogida y entrega de la camioneta).
- **Salud y bienestar:** Salud (alergias, condiciones, vacunas, medicinas autorizadas y dosis de los niños).
- **Información financiera:** Otra información financiera (planes de días, cobros y recibos de la guardería con sus familias).
- **Ubicación:** Ubicación precisa (solo la del chofer mientras hace la ruta, para que los padres vean la camioneta).
- **Contenido del usuario:** Fotos o videos (foto del niño y de las personas autorizadas, fotos del día); Otro contenido del usuario (tarjetas del día, incidentes, documentos).
- **Identificadores:** ID de usuario.
- **Otros datos:** Otro tipo de datos (cédula de los padres y de las personas autorizadas, fecha de nacimiento y sala del niño).
- **No** se recopilan: contactos, historial de navegación, búsquedas, identificadores de dispositivo, datos de uso para analítica, diagnósticos, compras.

**Seguimiento (App Tracking Transparency):** No. **Anuncios:** No.

## Clasificación por edad
Todo **Ninguno / No** → **4+**. Contenido médico: **Ninguno** (guarda datos de salud como registro administrativo; no da información ni consejos médicos).
Control parental, chat, redes sociales, contenido generado por usuarios públicos, web sin restricción, apuestas, concursos: **No**.
**Kids Category: NO** (la app la usan adultos: el personal y los padres).

## Dispositivo médico
**No aplica**: no es de la categoría Medical/Health ni es un dispositivo médico (en App Store Connect, si pregunta por «Regulated medical device»: **No**).

---

## Lo que Dimitry debe hacer (copiar y pegar)

**1. Registrar el identificador** — https://developer.apple.com/account → Certificates, Identifiers & Profiles → Identifiers → **+** → **App IDs** → **App** → Continue:
- Description: `TuGuarderia Infantil`
- Bundle ID: **Explicit** → `com.tukansoftware.tuguarderiainfantil`
- No marcar capacidades → Continue → **Register**

**2. Crear la app** — https://appstoreconnect.apple.com → Apps → **+** → Nueva app:
- Plataformas: **iOS**
- Nombre: `TuGuardería Infantil`
- Idioma principal: **Español (México)**
- ID de paquete: `com.tukansoftware.tuguarderiainfantil` (aparece en la lista porque ya lo registraste)
- SKU: `tuguarderiainfantil`
- Acceso de usuario: **Acceso total**

**3. Actualizar el programa en el servidor** (trae «Eliminar mi cuenta», la guardería de ejemplo del revisor y el paquete nuevo):
```bash
cd /home/qf/github/tuguarderiainfantil && git pull && sudo bash instalar.sh tuguarderiainfantil.tukanec.com tuguarderiainfantil
```

**4. Cuenta del revisor** (misma clave de todas las apps; crea aparte la «Guardería de Ejemplo Pequeños Pasos», no toca clientes):
```bash
curl -fsSL https://raw.githubusercontent.com/qfcorp/tukan-iphone/main/herramientas/clave_revisor.sh -o /tmp/clave_revisor.sh && sudo bash /tmp/clave_revisor.sh tuguarderiainfantil
```
(cuando el coordinador haya agregado la línea de `tuguarderiainfantil` a `herramientas/clave_revisor.sh`; si no: `sudo env REVISOR_CLAVE=... php /var/www/tuguarderiainfantil/db/revisor_google.php crear`).

**5. Privacidad de la app**: llenar a mano con la sección de arriba.

**6. Video del revisor**: grabar en un iPhone (entrar con la cuenta del revisor, Hoy, ficha de un niño, «Pueden retirarlo», Menú, el portal de padres y «Eliminar mi cuenta») y poner el enlace en `"video_revisor"` de la ficha.

**7. Subir la compilación a TestFlight** — GitHub → qfcorp/tukan-iphone → Actions → **Subir a TestFlight** → App: `tuguarderiainfantil` → subir: `si`. Después **Grupo TestFlight**.

**8. Quitar `"esperar"`** de `publicacion/fichas/tuguarderiainfantil.json` y agregar la app a `publicacion/cola.json`: el publicador la envía a revisión.
