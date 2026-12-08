# Ficha de la App Store: TuInmobiliaria (`com.tukansoftware.tuinmobiliaria`)

**Estado (8 dic 2026): ficha lista, SIN enviar a revisión.** Está en `publicacion/fichas/tuinmobiliaria.json` con `"esperar"` (la cola la salta).
Los textos que se publican son los de ese JSON (español México; el publicador los pone solos: `herramientas/publicar_app_store.py` solo maneja el idioma principal).
Aquí están para leerlos y copiarlos a mano, más la versión en **inglés** por si se agrega la localización en-US a mano en App Store Connect.

> **REGLA SIEMPRE (iPhone, 3.1.1):** ni precios, ni planes de pago, ni «comprar», ni «demo», ni códigos de activación en la ficha ni en las notas del revisor.
> La app abre `https://tuinmobiliaria.tukanec.com/?r=inicio&app=ios`: el servidor esconde todo lo de cobro de Tukán cuando ve `app=ios` o `TukanIOS` (probado con `tests/prueba_web_ios.sh` y `tests/prueba_app_iphone.sh` del repositorio `tuinmobiliaria`).

| | |
|---|---|
| Nombre | `TuInmobiliaria` (14) — si Apple dice que ya existe: `TuInmobiliaria Tukán` |
| Bundle ID (**PENDIENTE: crear**) | `com.tukansoftware.tuinmobiliaria` |
| SKU | `tuinmobiliaria` |
| Color / ícono | `#1565C0` (el de `public/manifest.json`) · casa blanca con la raya amarilla Tukán (`apps/tuinmobiliaria/icono.png`, 1024 × 1024, sin transparencia; lo dibuja `tests/armar_tienda.js` del repositorio `tuinmobiliaria`) |
| Dirección | https://tuinmobiliaria.tukanec.com/?r=inicio&app=ios |
| Categorías | principal **Negocios** (BUSINESS) · secundaria **Productividad** (PRODUCTIVITY) |
| Edad | **4+** (todo en «Ninguno»/«No»: sin violencia, sin contenido sexual, sin apuestas, sin chat entre usuarios, sin acceso libre a la web, sin contenido generado por usuarios públicos) |
| Dispositivo médico | **No aplica** (no es categoría Medical/Health; no maneja datos de salud) |
| Compras dentro de la app | **ninguna** · todos los países · no listada: **no** |
| Revisor | `revisor.google@tukanec.com` · clave: **la de siempre** (secreto `REVISOR_CLAVE`; nunca escrita aquí; la pone Dimitry con `herramientas/clave_revisor.sh`) |
| Video del revisor | **FALTA** (`"video_revisor": ""`): lo graba Dimitry en un iPhone real, lo sube a Drive y pone el enlace en la ficha |
| Capturas | `publicacion/capturas/tuinmobiliaria/01.png … 05.png` (1320 × 2868, modo iPhone sin precios): Inicio, Propiedades (tarjetas con fotos), Fotos de una propiedad, Interesados (tablero), Visitas |

---

## Lo que Dimitry debe hacer (copiar y pegar)

**1. Registrar el identificador** — https://developer.apple.com/account → Certificates, Identifiers & Profiles → Identifiers → **+** → **App IDs** → **App** → Continue:
- Description: `TuInmobiliaria`
- Bundle ID: **Explicit** → `com.tukansoftware.tuinmobiliaria`
- No marcar capacidades → Continue → **Register**

**2. Crear la app** — https://appstoreconnect.apple.com → Apps → **+** → Nueva app:
- Plataformas: **iOS**
- Nombre: `TuInmobiliaria`
- Idioma principal: **Español (México)**
- ID de paquete: `com.tukansoftware.tuinmobiliaria` (aparece en la lista porque ya lo registraste)
- SKU: `tuinmobiliaria`
- Acceso de usuario: **Acceso total**

**3. Actualizar el servidor y crear la cuenta del revisor** (en el servidor donde está TuInmobiliaria, VPS-1):
```bash
bash /var/www/tuinmobiliaria/deploy/instalar.sh
curl -fsSL https://raw.githubusercontent.com/qfcorp/tukan-iphone/main/herramientas/clave_revisor.sh -o /tmp/clave_revisor.sh && sudo bash /tmp/clave_revisor.sh
```
(la línea `tuinmobiliaria|www|tuinmobiliaria/deploy/demo_google.php|tuinmobiliaria/deploy/demo_google.php|` tiene que estar en `herramientas/clave_revisor.sh`; si no, a mano: `sudo -u www-data env REVISOR_CLAVE='...' php /var/www/tuinmobiliaria/deploy/demo_google.php crear`).
Crea la **Inmobiliaria de Ejemplo Tukán** (datos inventados: propiedades con fotos, interesados, visitas, ofertas, contratos y arriendos; aparte de las inmobiliarias reales). Probar entrando en https://tuinmobiliaria.tukanec.com.

**4. Subir la compilación a TestFlight** — GitHub → qfcorp/tukan-iphone → Actions → **Subir a TestFlight** → App: `tuinmobiliaria` → subir: `si`. Después **Grupo TestFlight** para verla en el iPhone.

**5. Privacidad de la app** (App Store Connect → la app → Privacidad de la app; no hay API). **Sin seguimiento** (No tracking). Todos los datos **vinculados a la identidad del usuario**, único uso **Funcionalidad de la app**:
- Información de contacto: **Nombre**, **Correo electrónico**, **Número de teléfono**, **Dirección física** (de propietarios, inquilinos y de las propiedades)
- Información confidencial (Sensitive Info): **No** (no guarda raza, religión, salud, orientación, datos biométricos…).
- Información financiera: **Otra información financiera** (precios, ofertas, reservas, comisiones, cuotas y pagos del arriendo, saldos, liquidaciones al propietario, caja). **No** datos de pago con tarjeta.
- Contenido del usuario: **Fotos o videos** (de las propiedades, actas y mantenimientos) y **Otro contenido del usuario** (fichas de propiedades, lo que busca cada interesado, hojas de visita y documentos firmados, contratos y escrituras cifradas, firma del consentimiento)
- Identificadores: **ID de usuario**
- Ubicación: **No** (el mapa muestra la dirección de la propiedad que escribe la inmobiliaria, nunca la ubicación del teléfono)
- Diagnóstico, contactos, historial de navegación, compras, uso, datos de salud: **No se recopilan**.

**6. Eliminar la cuenta (5.1.1(v))**: ya está dentro de la app (menú ☰ → Seguridad → **Eliminar mi cuenta**, también al pie del menú). Para el revisor es simulada (la cuenta sigue sirviendo).

**7. Enviar**: en `publicacion/fichas/tuinmobiliaria.json` poner el enlace del video en `"video_revisor"`, borrar la línea `"esperar": ...` y subir el cambio (o decirle a Claude «publica TuInmobiliaria»).

---

## Español (México) — es lo que va en la ficha

**Nombre** (14): `TuInmobiliaria`

**Subtítulo** (28): `Propiedades, CRM y arriendos`

**Texto promocional** (132):
```
Propiedades con fotos, interesados, visitas con hoja firmada, contratos, comisiones y arriendos de tu inmobiliaria, desde el iPhone.
```

**Palabras clave** (94):
```
inmobiliaria,bienes raices,propiedades,agente,arriendos,visitas,CRM,captaciones,corredor,venta
```

**URL de soporte**: `https://tukansoftware.com` · **URL de marketing**: `https://tukansoftware.com` · **Política de privacidad**: `https://tuinmobiliaria.tukanec.com/?r=privacidad`

**Descripción** (3624 de 4000)
```
TuInmobiliaria es el programa de tu inmobiliaria en el iPhone: propiedades con fotos y mapa, interesados, visitas con hoja firmada, ofertas y reservas, contratos, comisiones, administración de arriendos, mantenimiento, proyectos nuevos, agenda, clientes y caja, todo junto y al día para todo tu equipo.

TU DÍA EN UNA PANTALLA
• Visitas y citas de hoy, interesados nuevos, tareas pendientes, lo que entró a la caja, arriendos por cobrar y en mora.
• Cada persona ve lo suyo: dueño, administradores, agentes y recepción.

PROPIEDADES Y CAPTACIONES
• Ficha con código, fotos con marca de agua, mapa, características, propietario, captador y autorización con aviso antes de que venza.
• Historial de precios y estados, días en el mercado y puntaje del anuncio.
• Ficha PDF con QR para imprimir o mandar por WhatsApp, y descripción atractiva escrita con IA (opcional).

TU PÁGINA WEB DE PROPIEDADES
• Catálogo con buscador y mapa, galería, video y recorrido 360, calculadora de crédito hipotecario, botón «Me interesa» y «¿Cuánto vale tu propiedad?».

INTERESADOS Y OPORTUNIDADES
• Tablero por etapas, línea de tiempo, tareas, caliente/tibio/frío, reparto entre agentes y aviso si nadie lo atiende.
• Lo que busca cada interesado y las propiedades que le encajan; importar desde Excel.

VISITAS
• Agenda de visitas sin choques, confirmación por WhatsApp y ruta en el mapa.
• Hoja de visita firmada con el dedo (PDF con QR), opinión del visitante e informe al propietario.

OFERTAS, RESERVAS Y CONTRATOS
• Ofertas y contraofertas con historial, reserva que entra a la caja con su recibo.
• Plantillas de contratos, documentos en PDF o Word con QR, firma con el dedo por enlace y escrituras guardadas cifradas.

COMISIONES Y CIERRES
• Comisión con IVA y reparto entre oficina, captador, colocador, colega y referidor; cobros, pagos a agentes, reportes y metas.

ADMINISTRACIÓN DE ARRIENDOS
• Contratos con las reglas de la Ley de Inquilinato, cuotas automáticas, mora, reajuste, pagos parciales con recibo QR.
• Estado de cuenta, cartera, liquidación al propietario, actas de entrega con fotos y portal del inquilino «Mi arriendo».
• Mantenimiento: solicitudes con fotos, técnico por WhatsApp, costo y a quién se carga.

MÁS PARA VENDER
• Publicación en portales y redes: feeds, textos e imagen lista para redes.
• Proyectos nuevos y preventa: unidades por piso, lista de precios, proforma con plan de pagos y cuotas.
• Valoración comparativa de propiedades en PDF y calculadoras de gastos y rentabilidad.
• Portal del propietario con sus visitas, ofertas, arriendos y liquidaciones.

AGENDA, CLIENTES Y CAJA
• Agenda por agente y sala de reuniones, clientes con consentimiento firmado, cobros, caja con cierre, gastos, reportes y varias sedes.

ASISTENTE CON INTELIGENCIA ARTIFICIAL (módulo opcional)
• Descripción del anuncio, respuestas a interesados y citas desde un mensaje. Siempre es un borrador: el agente decide.

SEGURIDAD
• Segundo paso al entrar, bitácora de accesos que nadie puede editar, permisos por rol, documentos cifrados, respaldo descargable y botón para eliminar tu cuenta desde la app.

TODO POR MÓDULOS
Enciende solo lo que tu inmobiliaria necesita. Apagar un módulo no borra nada.

Para entrar necesitas la cuenta de TuInmobiliaria de tu inmobiliaria, que te entrega Tukán Software. Puedes eliminar tu cuenta desde la app: menú → Seguridad → Eliminar mi cuenta.

TuInmobiliaria es una herramienta de gestión: no da asesoría legal ni tasaciones oficiales. Las plantillas, los cálculos y los borradores son ayudas que tú revisas. No pertenece a ninguna entidad pública.

Hecho en Ecuador por Tukán Software.
```

**Novedades**: `Primera versión de TuInmobiliaria.`

---

## English (U.S.) — solo si se agrega la localización en-US a mano

**Name**: `TuInmobiliaria` · **Subtitle** (27): `Listings, leads and rentals`

**Promotional text**:
Listings with photos, leads, signed viewing sheets, contracts, commissions and rental management for your real estate agency, on your iPhone.

**Keywords** (86):
real estate,realtor,listings,property,rentals,leases,viewings,CRM,agent,broker,tenants

**Description** (3531 de 4000)
TuInmobiliaria runs your real estate agency from your iPhone: listings with photos and map, leads, viewings with a signed visit sheet, offers and deposits, contracts, commissions, rental management, maintenance, new developments, schedule, clients and cash register, all together and up to date for your whole team.

YOUR DAY ON ONE SCREEN
• Today's viewings and appointments, new leads, pending tasks, today's cash, rents due and overdue.
• Each person sees what they need: owner, administrators, agents and front desk.

LISTINGS
• A file for each property with code, watermarked photos, map, features, owner, listing agent and a listing agreement that warns you before it expires.
• Price and status history, days on market and listing score.
• PDF flyer with a QR code to print or send by WhatsApp, and an AI-written description (optional).

YOUR PROPERTY WEBSITE
• Catalog with search and map, gallery, video and 360 tour, mortgage calculator, "I'm interested" and "What is your property worth?" forms.

LEADS AND DEALS
• Pipeline board by stage, timeline, tasks, hot/warm/cold, lead distribution among agents and alerts when nobody follows up.
• What each lead is looking for and the matching properties; import from Excel.

VIEWINGS
• Viewing schedule without clashes, WhatsApp confirmation and map directions.
• Visit sheet signed with a finger (PDF with QR), visitor feedback and owner report.

OFFERS, DEPOSITS AND CONTRACTS
• Offers and counteroffers with history, deposits that go into the cash register with a receipt.
• Contract templates, PDF or Word documents with QR, finger signature by link and encrypted deeds.

COMMISSIONS AND CLOSINGS
• Commission with VAT and splits between office, listing agent, selling agent, co-broker and referrer; collections, agent payouts, reports and goals.

RENTAL MANAGEMENT
• Leases following Ecuador's tenancy law, automatic rent charges, late fees, rent adjustments, partial payments with QR receipts.
• Statement of account, receivables, owner settlements, move-in/move-out reports with photos and a tenant portal.
• Maintenance: requests with photos, technician by WhatsApp, cost and who pays it.

MORE TO SELL
• Portal and social media publishing: feeds, texts and ready-made images.
• New developments and pre-sales: units by floor, price list, quote with payment plan and installments.
• Comparative market valuation in PDF and closing cost and rental yield calculators.
• Owner portal with their viewings, offers, rentals and settlements.

SCHEDULE, CLIENTS AND CASH
• Schedule by agent and meeting room, clients with signed consent, payments, cash close, expenses, reports and several offices.

AI ASSISTANT (optional module)
• Listing descriptions, replies to leads and appointments from a message. Always a draft: the agent decides.

SECURITY
• Two-step sign-in, an access log nobody can edit, role permissions, encrypted documents, downloadable backups and a button to delete your account from the app.

EVERYTHING IN MODULES
Turn on only what your agency needs. Turning a module off never deletes anything.

To sign in you need your agency's TuInmobiliaria account, provided by Tukán Software. You can delete your account inside the app: menu → Seguridad → Eliminar mi cuenta.

TuInmobiliaria is a management tool: it does not give legal advice or official appraisals. Templates, calculations and drafts are aids you review. It is not affiliated with any public entity.

Made in Ecuador by Tukán Software. The app is in Spanish, with English in the language selector.

**What's new**: `First version of TuInmobiliaria.`

---

## Notas para el revisor (en inglés; `{video}` se reemplaza con el enlace; 3840 letras, el publicador corta en 4000)
1. Screen recording (physical iPhone, latest iOS): {video}

2. Purpose and audience: TuInmobiliaria is management software for real estate agencies and independent real estate agents in Ecuador. Staff keep property listings (photos, map, owner), leads, viewings with a finger-signed visit sheet, offers, contracts from templates, commissions and rental management (rent charges, receipts, owner settlements, maintenance), plus schedule, clients and cash register. Problem solved: listings in spreadsheets, leads in loose chats and rents on paper; TuInmobiliaria keeps it all in one place.

3. How to use it: sign in with the demo account in the App Review Information section (a sample agency, "Inmobiliaria de Ejemplo Tukan", with invented data and no real people or properties). After login: Inicio (home) shows today's viewings, leads, cash and rents due; the ☰ menu has Propiedades (listings), Interesados (leads), Visitas (viewings), Ofertas y reservas (offers), Contratos (contracts), Comisiones (commissions), Arriendos (rentals), Agenda, Clientes and Caja. Items depend on the user's role and the active modules. Accounts are created by Tukan Software for each agency (B2B service); there is no sign-up in the iOS app.
Account deletion (guideline 5.1.1(v)): menu ☰ > Seguridad > "Eliminar mi cuenta" (also at the bottom of the menu). The user confirms with the password and by typing ELIMINAR. A staff user (agent, front desk, administrator) is deleted immediately (deactivated and access data erased). The owner's deletion removes the whole agency, so it is registered as a deletion request completed by Tukan Software within 15 days (the owner is notified by email and can cancel it meanwhile). For the demo account the deletion is simulated so the account keeps working for future reviews: the same screens and confirmation are shown.

4. External services: our own server (tuinmobiliaria.tukanec.com); OpenStreetMap map tiles to show where a property is (never the phone's location); WhatsApp/Telegram reminders (optional, they open the user's own app); email; Cloudflare. The camera/photo library is used only when the user uploads a property photo, a document or a receipt. Optional AI help (Anthropic's Claude API) drafts listing descriptions and replies to leads; the agent always reviews the draft. No ads, no third-party analytics, no tracking.

5. Regional differences: none. The app works the same in every region (Spanish, with English available in the language selector).

6. Regulated industry / third-party material: TuInmobiliaria is a record-keeping tool for real estate agencies; it gives no legal advice or official appraisals, grants no loans and is not affiliated with any government or public entity. Templates and calculations are aids the agency reviews. Client, owner and tenant data is kept only by the agency's authorized staff, with role permissions, encrypted documents and an access log (privacy policy: https://tuinmobiliaria.tukanec.com/?r=privacidad).

Business model (guideline 2.1(b) / 3.1.3(c)): users are real estate agencies and agents in Ecuador (businesses). Each business contracts the service directly with Tukan Software outside the app (business agreement, contact and invoice). The iOS app sells nothing: no prices, plans, purchase buttons, links or calls to action, and no sign-up (accounts are created by Tukan Software). Inside the app the business only accesses its own management account: listings, leads, viewings, offers, contracts, commissions, rentals, staff, cash register and reports; active modules are set by its contract. Amounts shown in the app are property prices, rents, deposits and commissions between the agency and its own clients for real-world properties and in-person services, not digital content. It is sold only to businesses, never to consumers or families.
