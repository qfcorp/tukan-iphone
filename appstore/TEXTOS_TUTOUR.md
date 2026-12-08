# Ficha de la App Store: TuTour

**Estado (8 dic 2026): ficha lista, SIN enviar a revisión.** Está en `publicacion/fichas/tutour.json` con `"esperar"` (la cola la salta).
Capturas reales (1320 × 2868, modo iPhone sin precios de Tukán) en `publicacion/capturas/tutour/01-05.png`: Inicio, salidas de la semana con cupos, ficha de la reserva, check-in del guía y reserva de Galápagos.
Ícono 1024 × 1024 en `apps/tutour/icono.png` (brújula 🧭; dibujado con `tienda/herramientas/icono_tutour.py` de qfcorp/tukan-apps).
Los textos que se publican son los del JSON (español México; el publicador `herramientas/publicar_app_store.py` solo maneja `es-MX`). Aquí están para copiarlos a mano, y en **inglés** por si se agrega la localización **English (U.S.)** a mano en App Store Connect.

> **REGLA SIEMPRE (iPhone, 3.1.1):** ni precios, ni planes de pago, ni «comprar», ni «Pedir demo» en la ficha ni en las notas. La app abre `https://tutour.tukanec.com/?r=inicio&app=ios`:
> el servidor esconde todo lo de cobro de Tukán cuando ve `app=ios` o `TukanIOS` (lo vigilan `tests/prueba_web_ios.sh` y `tests/prueba_app_iphone.sh` de qfcorp/tutour). Los precios de los tours que la agencia vende a sus clientes sí se ven (son del negocio, servicios que se dan en persona).

| | |
|---|---|
| Nombre | `TuTour` (6; si Apple dice que ya existe: `TuTour Tukán`, y avisar para ponerlo en la ficha) |
| Bundle ID (**PENDIENTE: crear**) | `com.tukansoftware.tutour` |
| SKU | `tutour` |
| Color | `#C2410C` (theme_color de `public/manifest.json`) |
| Dirección | https://tutour.tukanec.com/?r=inicio&app=ios |
| Categorías | principal **Negocios** (Business) · secundaria **Viajes** (Travel) |
| Edad | **4+** (todo «Ninguno»/«No» en el cuestionario; ver abajo) |
| Precio | Gratis, todos los países, **sin compras dentro de la app** |
| Revisor | `revisor.google@tukanec.com` con la clave del secreto **`REVISOR_CLAVE`** de GitHub (nunca escrita aquí) |
| Video del revisor | **FALTA: lo graba Dimitry** en un iPhone real y pone el enlace en `"video_revisor"` de la ficha (hoy vacío) |

---

## Lo que Dimitry debe hacer (copiar y pegar)

**1. Registrar el identificador** — https://developer.apple.com/account → Certificates, Identifiers & Profiles → Identifiers → **+** → **App IDs** → **App** → Continue:
- Description: `TuTour`
- Bundle ID: **Explicit** → `com.tukansoftware.tutour`
- No marcar capacidades → Continue → **Register**

**2. Crear la app** — https://appstoreconnect.apple.com → Apps → **+** → Nueva app:
- Plataformas: **iOS**
- Nombre: `TuTour`
- Idioma principal: **Español (México)**
- ID de paquete: `com.tukansoftware.tutour`
- SKU: `tutour`
- Acceso de usuario: **Acceso total**

**3. Servidor** (VPS-1, usuario `ubuntu`): unir la rama `claude/project-thread-g1fbu1` de qfcorp/tutour y actualizar (corre la migración 042, la de «Eliminar mi cuenta»):
```bash
bash /var/www/tutour/deploy/instalar.sh
```
Después la cuenta del revisor con la clave de siempre (o `clave_revisor.sh`, cuando tenga la línea de `tutour`: `tutour|www|tutour/deploy/demo_google.php|tutour/deploy/demo_google.php|`):
```bash
curl -fsSL https://raw.githubusercontent.com/qfcorp/tukan-iphone/main/herramientas/clave_revisor.sh -o /tmp/clave_revisor.sh && sudo bash /tmp/clave_revisor.sh tutour
```
Sin `clave_revisor.sh`, la misma cosa a mano (cambia `LA_CLAVE_DE_SIEMPRE`; no se imprime):
```bash
sudo -u www-data env REVISOR_CLAVE='LA_CLAVE_DE_SIEMPRE' php /var/www/tutour/deploy/demo_google.php crear
```
Arma la **Agencia de Ejemplo Tukán**, aparte (datos inventados, marcada de ejemplo): no toca ninguna agencia real.

**4. Subir la compilación a TestFlight** — GitHub → qfcorp/tukan-iphone → Actions → **Subir a TestFlight** → App: `tutour` → subir: `si`. Después **Grupo TestFlight** para verla en el iPhone.

**5. Privacidad de la app** (a mano en App Store Connect → la app → Privacidad de la app). **Sin seguimiento** (No tracking). Todos los datos **vinculados a la identidad del usuario**; único uso **Funcionalidad de la app**:
- Información de contacto: **Nombre**, **Correo electrónico**, **Número de teléfono**, **Dirección física**
- Salud y bienestar: **Salud** (alergias, dieta y condiciones de salud del pasajero que importan para el viaje; opcional, cifrado)
- Información financiera: **Otra información financiera** (precios, cuotas, abonos y saldos de reservas, caja, cuentas por pagar)
- Información confidencial: **No** (no se guardan datos de raza, religión, orientación ni similares)
- Contenido del usuario: **Fotos o videos** y **Otro contenido del usuario** (foto del tour, comprobantes, firma del consentimiento y de la autorización de viaje, documentos)
- Identificadores: **ID de usuario**
- Otros datos: **Otros tipos de datos** (documento o pasaporte, nacionalidad y fecha de nacimiento del pasajero, para el manifiesto y la tasa de Galápagos)
- Diagnóstico, ubicación, contactos, historial de navegación, compras, uso de datos para publicidad: **No**

**6. Clasificación por edad** (el publicador lo pone solo: todo «Ninguno»/«No»): sin violencia, sexo, drogas, apuestas ni temas maduros; **Información médica o de tratamiento: Ninguna**;
sin chat entre usuarios, sin contenido generado por usuarios públicos, sin acceso libre a la web. Resultado: **4+**.

**7. Dispositivo médico / regulación**: **no aplica** (categoría Negocios/Viajes, no Medicina ni Salud). Si App Store Connect pregunta «¿Es un dispositivo médico regulado?»: **No**. Respuesta para copiar si la pide:
```
TuTour is management software for travel agencies and tour operators. It may store travelers' allergies, diet or health conditions relevant to a trip, entered by the agency, only so the guide can take care of them. It does not measure anything, does not diagnose and is not a medical device. No HealthKit.
```

**8. Enviar**: en `publicacion/fichas/tutour.json` borrar la línea `"esperar": ...`, poner el enlace del video en `"video_revisor"` y subir el cambio (o decirle a Claude «publica TuTour»).

---

## Español (México) — lo que va en la ficha

**Nombre** (6): `TuTour`

**Subtítulo** (25): `Tours, reservas y salidas`

**Texto promocional** (127):
```
Tours, salidas con cupo, reservas con voucher QR, cuotas, check-in del guía y la caja de tu agencia de viajes, desde el iPhone.
```

**Palabras clave** (97):
```
agencia de viajes,tours,operadora,turismo,reservas,voucher,pasajeros,guias,itinerario,excursiones
```

**Política de privacidad**: `https://tutour.tukanec.com/?r=privacidad` · **Soporte**: `https://tukansoftware.com`

**Descripción** (3495)
```
TuTour es el programa de tu agencia de viajes u operadora de turismo en el iPhone: tours con itinerario y tarifas, salidas con cupo, reservas con sus pasajeros, voucher con QR, cuotas y abonos, proveedores, guías, check-in y caja, todo junto y al día para todo tu equipo.

TU DÍA EN UNA PANTALLA
• Salidas de hoy con sus pasajeros, reservas nuevas, cuotas por cobrar de la semana, lo que entró a la caja y solicitudes por aceptar.
• Cada persona ve lo suyo: dueño, administradores, guías, asesores y recepción.

TOURS Y PAQUETES
• Itinerario día por día, qué incluye y qué no, qué llevar, punto de encuentro, duración y dificultad.
• Tarifas por tipo de pasajero (adulto, niño, adulto mayor, estudiante), nacional o extranjero y por temporada; extras como canopy o teleférico.
• Plantillas de tours de Ecuador listas para usar y políticas de cancelación con su penalidad.

SALIDAS CON CUPO
• Calendario de salidas con cupo y cupo mínimo: sabes al instante cuántos van y cuántos cupos quedan, sin vender de más.
• Salidas repetidas (fines de semana o todos los días) y lista de espera.

RESERVAS, VOUCHER Y CONTRATO
• El precio se calcula solo: por pasajero, con IVA, IVA 0 % para turismo receptivo y cupones de descuento.
• Voucher con código QR que cualquiera puede verificar, y contrato u orden de servicio en PDF.
• Cuotas, abonos que entran a la caja, cobranza y recordatorio de pago por WhatsApp.

PASAJEROS
• Documento o pasaporte, nacionalidad, fecha de nacimiento, contacto de emergencia y datos de salud para el viaje, cifrados.
• El viajero llena su ficha en línea y ve su viaje, su voucher y lo que debe en su portal (según tus módulos).

OPERACIÓN EN EL CAMPO
• Guía, conductor y vehículo por salida, sin choques de horario.
• Manifiesto de pasajeros en PDF, check-in con el código del voucher desde el celular del guía, incidentes y pago a guías.

PROVEEDORES Y GANANCIA REAL
• Hoteles, transporte y embarcaciones con su tarifa neta, y vencimientos de permisos y seguros que te avisan a tiempo.
• Órdenes de servicio, cuentas por pagar y liquidación con la ganancia real de cada salida.

VENDE MÁS
• Cotizador con costo, margen e IVA; propuesta en PDF o en una página web que el cliente acepta con un toque.
• Tu vitrina web de tours: el cliente elige la fecha y reserva desde el celular, con anticipo en línea.
• Agencias aliadas con comisión o tarifa neta y su propio acceso; encuestas al volver del viaje y reseñas.

GALÁPAGOS Y GRUPOS
• Galápagos: tasa del Parque calculada por nacionalidad, edad y residencia, Tarjeta de Control de Tránsito, vuelos, hotel o barco e islas, y la lista para el barco y el guía.
• Giras de colegios y empresas: liberados, cobro familia por familia y autorización del representante firmada en su celular.

CAJA Y REPORTES
• Caja del día con cierre, gastos, ventas, ocupación de las salidas y margen.

TU EQUIPO Y TUS DATOS
• Permisos por rol: recepción vende y cobra, pero no ve costos, márgenes ni datos de salud; el guía solo ve sus salidas.
• Varias sucursales, segundo paso al entrar, bitácora de accesos y botón para eliminar tu cuenta desde la app.

ASISTENTE CON INTELIGENCIA ARTIFICIAL (módulo opcional)
• Borradores de itinerarios, descripciones de tours y mensajes para tus clientes. Es solo un borrador: tú lo revisas.

TODO POR MÓDULOS
Enciende solo lo que tu agencia necesita. Apagar un módulo no borra nada.

Para entrar necesitas la cuenta de TuTour de tu agencia, que te entrega Tukán Software.

Hecho en Ecuador por Tukán Software.
```

## English (U.S.) — por si se agrega la localización a mano

**Name**: `TuTour` · **Subtitle** (30): `Tours, bookings and departures`

**Promotional text** (124):
```
Tours, departures with seat limits, bookings with QR vouchers, installments, guide check-in and cash for your travel agency.
```

**Keywords** (94):
```
travel agency,tour operator,tours,bookings,voucher,travelers,guides,itinerary,excursions,trips
```

**Description** (3586)
```
TuTour runs your travel agency or tour operator from your iPhone: tours with itinerary and rates, departures with seat limits, bookings with their travelers, QR vouchers, installments and deposits, suppliers, guides, check-in and cash register, all together and up to date for your whole team.

YOUR DAY ON ONE SCREEN
• Today's departures with their travelers, new bookings, installments due this week, today's cash and requests to accept.
• Each person sees what they need: owner, administrators, guides, sales agents and front desk.

TOURS AND PACKAGES
• Day-by-day itinerary, what is included and what is not, what to bring, meeting point, duration and difficulty.
• Rates by traveler type (adult, child, senior, student), resident or foreigner and by season; extras like zip-lining or a cable car.
• Ready-to-use Ecuador tour templates and cancellation policies with their penalty.

DEPARTURES WITH SEAT LIMITS
• A calendar of departures with seat limit and minimum group size: see at once how many are going and how many seats are left, never overbooked.
• Repeating departures (weekends or every day) and a waiting list.

BOOKINGS, VOUCHER AND CONTRACT
• The price is calculated for you: per traveler, with VAT, 0% VAT for inbound tourism and discount coupons.
• Voucher with a QR code anyone can verify, and a contract or service order as a PDF.
• Installments, deposits that go into the cash register, collections and payment reminders by WhatsApp.

TRAVELERS
• ID or passport, nationality, date of birth, emergency contact and health details for the trip, encrypted.
• Travelers fill in their own form online and see their trip, voucher and balance in their portal (depending on your modules).

OPERATIONS IN THE FIELD
• Guide, driver and vehicle per departure, with no schedule clashes.
• Passenger manifest as a PDF, check-in with the voucher code from the guide's phone, incidents and guide payments.

SUPPLIERS AND REAL PROFIT
• Hotels, transport and boats with their net rates, and permit and insurance expiry dates that warn you in time.
• Service orders, accounts payable and a settlement with the real profit of each departure.

SELL MORE
• Quote builder with cost, margin and VAT; a proposal as a PDF or a web page the client accepts with one tap.
• Your tour storefront: clients pick a date and book from their phone, with an online deposit.
• Partner agencies with commission or net rates and their own access; post-trip surveys and reviews.

GALAPAGOS AND GROUPS
• Galapagos: park entrance fee calculated by nationality, age and residence, transit control card, flights, hotel or boat and islands, plus the list for the boat and the guide.
• School and company trips: free spots, payments family by family and travel authorizations signed by parents on their phones.

CASH AND REPORTS
• Daily cash register with closing, expenses, sales, departure occupancy and margin.

YOUR TEAM AND YOUR DATA
• Role permissions: the front desk sells and takes payments but cannot see costs, margins or health data; guides only see their own departures.
• Several branches, two-step sign-in, an access log and a button to delete your account from the app.

AI ASSISTANT (optional module)
• Drafts of itineraries, tour descriptions and messages for your clients. It is only a draft: you review it.

EVERYTHING IN MODULES
Turn on only what your agency needs. Turning a module off never deletes anything.

To sign in you need your agency's TuTour account, provided by Tukán Software.

Made in Ecuador by Tukán Software. The app is in Spanish, with an English option for some screens.
```

---

## Notas para el revisor (en inglés; `{video}` se reemplaza con el enlace)
```
1. Screen recording (physical iPhone, latest iOS): {video}

2. Purpose and audience: TuTour is management software for travel agencies and tour operators in Ecuador. Staff build tours with day-by-day itineraries and rates, open departures with seat limits, take bookings with each traveler's details, issue vouchers with a QR code anyone can verify and contracts as PDF, record installments and deposits in the agency's own cash register, assign guides, drivers and vehicles, print the passenger manifest and check travelers in from the guide's phone. It also handles suppliers and real profit per departure, quotes, Galapagos park fees and flights, and school trips. It replaces spreadsheets, paper seat lists and payments lost in chats.

3. How to use it: sign in with the demo account in App Review Information (a sample agency, "Agencia de Ejemplo Tukán", with invented data and no real people). Inicio (home) shows today's departures, new bookings, installments due and today's cash; the ☰ menu has Tours, Salidas (departures), Reservas (bookings), Pasajeros (travelers), Proveedores, Guías, Manifiesto, Cotizaciones, Galápagos, Grupos, Caja and reports. Items depend on the role and active modules. Accounts are created by Tukán Software for each agency (B2B); there is no sign-up in the iOS app.
Account deletion (5.1.1(v)): ☰ menu > "Eliminar mi cuenta" (also Seguridad). The user enters the password and types ELIMINAR. A staff account is deleted at once (deactivated, sign-in data erased). The owner's account deletes the whole agency: the request is recorded, Tukán is notified, after 15 days the agency goes to the trash and is erased 30 days later. For the review account the deletion is simulated (same screens, session closed) so the demo stays available: you can try it.
The app sells or unlocks nothing: agencies contract the service with Tukán Software outside the app. Amounts shown are real-world tour and travel prices that the agency charges its own clients, not digital content.

4. External services: our own server (tutour.tukanec.com); optional WhatsApp and Telegram links/notifications (vouchers, payment reminders, departure notices); email (SMTP); Cloudflare (hosting/CDN). Camera/photo library only when the user attaches a photo or document. Optional AI help drafts itineraries, tour descriptions or messages and leaves the decision to the staff; it uses Anthropic's Claude API. No ads, no third-party analytics, no HealthKit, no location tracking.

5. Regional differences: none (Spanish, with English for some screens).

6. Regulated industry: travel services are run by the agency itself; the app is a record-keeping tool and does not sell flights, hotels or tours to consumers. Travelers' optional health details (allergies, diet, conditions relevant to the trip) and documents are entered only by the agency's authorized staff or by the traveler on a private link, stored encrypted, with an access log, under our privacy policy (https://tutour.tukanec.com/?r=privacidad). The front desk role cannot see health data.

Business model (guideline 2.1(b) / 3.1.3(c)): users are travel agencies and tour operators in Ecuador (businesses). Each business contracts the service directly with Tukan Software outside the app (business agreement, contact and invoice). The iOS app sells nothing: no prices, plans, purchase buttons, links or calls to action, and no sign-up (accounts are created by Tukan Software). Inside the app the business only accesses its own management account: tours, departures, bookings, travelers, suppliers, guides, staff, cash register and reports; active modules are set by its contract. Amounts shown in the app are prices of tours and travel services that the agency sells to its own clients and that are delivered in person, not digital content. It is sold only to businesses, never to consumers or families.
```
