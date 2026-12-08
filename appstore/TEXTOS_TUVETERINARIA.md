# App Store: TuVeterinaria (`com.tukansoftware.tuveterinaria`)

**Estado (8 dic 2026): ficha lista, SIN enviar a revisión.** Está en `publicacion/fichas/tuveterinaria.json` con `"esperar"` (la cola la salta). Falta agregarla a `publicacion/cola.json` (lo hace el coordinador o Dimitry) cuando exista la app en App Store Connect.
Los textos que se publican son los del JSON (español México; el publicador los pone solos). Aquí están para leerlos y copiarlos a mano, y la versión en inglés por si se agrega la localización en-US a mano (el publicador solo maneja es-MX).

> **REGLA SIEMPRE (iPhone):** ni precios, ni planes de pago, ni «comprar», ni «demo» en la ficha ni en las notas del revisor (Apple 3.1.1).
> La app abre `https://tuveterinaria.tukanec.com/?r=inicio&app=ios`: el servidor esconde el cobro de Tukán cuando ve `app=ios` o `TukanIOS` (probado con `bash tests/run_web.sh iphone` del programa: 134 pruebas en verde).

| Dato | Valor |
|---|---|
| Nombre | `TuVeterinaria` (13) — si Apple dice que ya existe: `TuVeterinaria Tukán` |
| Bundle ID (**PENDIENTE: crear**) | `com.tukansoftware.tuveterinaria` |
| SKU | `tuveterinaria` |
| Color | `#0E7490` (el de `public/manifest.json` del programa) |
| Ícono | `apps/tuveterinaria/icono.png` 1024 × 1024 sin transparencia (huella blanca con cruz y latido amarillo; `tienda/herramientas/icono_tuveterinaria.py` de tukan-apps) |
| Capturas | `publicacion/capturas/tuveterinaria/01-05.png` (1320 × 2868, modo iPhone sin precios): Inicio, carnet de vacunas, hospitalización, odontograma Triadan, agenda |
| Categorías | principal **Negocios** (BUSINESS) · secundaria **Productividad** (PRODUCTIVITY) |
| Edad | **4+** (todo en «Ninguno»; ver abajo) |
| Compras dentro de la app | **ninguna** |
| Revisor | `revisor.google@tukanec.com` con la clave del secreto **`REVISOR_CLAVE`** de GitHub (nunca escrita aquí) |
| Video del revisor | **FALTA** (lo graba Dimitry en un iPhone; enlace en `"video_revisor"`) |

---

## Lo que Dimitry debe hacer (copiar y pegar)

**1. Registrar el identificador** — https://developer.apple.com/account → Certificates, Identifiers & Profiles → Identifiers → **+** → **App IDs** → **App** → Continue:
- Description: `TuVeterinaria`
- Bundle ID: **Explicit** → `com.tukansoftware.tuveterinaria`
- No marcar capacidades → Continue → **Register**

**2. Crear la app** — https://appstoreconnect.apple.com → Apps → **+** → Nueva app:
- Plataformas: **iOS**
- Nombre: `TuVeterinaria`
- Idioma principal: **Español (México)**
- ID de paquete: `com.tukansoftware.tuveterinaria`
- SKU: `tuveterinaria`
- Acceso de usuario: **Acceso total**

**3. Actualizar el programa en el servidor y crear la cuenta del revisor** (servidor qfcorp):
```bash
bash /var/www/tuveterinaria/deploy/instalar.sh
sudo bash /tmp/clave_revisor.sh      # (o: sudo -u www-data env REVISOR_CLAVE=... php /var/www/tuveterinaria/deploy/demo_google.php crear)
```
`clave_revisor.sh` necesita la línea de TuVeterinaria (ver «Para clave_revisor.sh» abajo).

**4. Subir la compilación a TestFlight** — GitHub → qfcorp/tukan-iphone → Actions → **Subir a TestFlight** → App: `tuveterinaria` → subir: `si`.

**5. Privacidad de la app** (a mano: App Store Connect → la app → Privacidad de la app). **Sin seguimiento** (no hay rastreo ni publicidad), datos **vinculados a la identidad del usuario**, único uso **Funcionalidad de la app**:
- Información de contacto: Nombre, Correo electrónico, Número de teléfono, Dirección física (dueño, equipo y tutores)
- Información financiera: Otra información financiera (cobros a tutores, anticipos, depósitos de hospitalización, caja)
- Contenido del usuario: Fotos o videos (foto de la mascota, antes y después de la peluquería, adjuntos) y Otro contenido del usuario (historia clínica veterinaria, recetas, carnet de vacunas, firmas del consentimiento)
- Identificadores: ID de usuario
- Salud y bienestar: **No** (la historia clínica es de animales, no de personas; si el revisor pregunta, se explica en las notas)
- Ubicación, contactos, historial de búsqueda o navegación, diagnóstico, datos de uso: **No**

**6. Clasificación por edad**: todo **Ninguno / No** (el publicador lo pone así). Información médica o de tratamiento: **Ninguno** (es para veterinarios sobre animales, no información médica para el usuario). Resultado: **4+**.

**7. Dispositivo médico (Regulatory → Medical device)**: **No aplica**. La categoría no es Medicina ni Salud y forma física; la app no diagnostica, no mide y no trata a personas. Si App Store Connect preguntara por el estado regulatorio de dispositivo médico: **«No es un dispositivo médico»**.

**8. Video y envío**: grabar el video en un iPhone (entrar con la cuenta del revisor, Inicio, Mascotas → una mascota → carnet de vacunas, Hospitalización y **menú → Eliminar mi cuenta**), subirlo a Drive y poner el enlace en `"video_revisor"`. Después borrar la línea `"esperar"` y agregar `tuveterinaria` a `publicacion/cola.json` (o decirle a Claude «publica TuVeterinaria»).

### Para clave_revisor.sh (la agrega el coordinador; formato `id|modo|script|script|contenedor`)
```
tuveterinaria|www|tuveterinaria/deploy/demo_google.php|tuveterinaria/deploy/demo_google.php|
```

---

## Textos en español (es-MX, los que publica el JSON)

**Nombre** (13): `TuVeterinaria`

**Subtítulo** (27): `Clínica, mascotas y vacunas`

**Texto promocional** (108):
```
Agenda, historia clínica de cada mascota, carnet de vacunas con QR, hospitalización y caja, desde tu iPhone.
```

**Palabras clave** (100):
```
veterinaria,mascotas,perros,gatos,vacunas,carnet,clinica,citas,historia clinica,peluqueria,hospedaje
```

**Política de privacidad**: `https://tuveterinaria.tukanec.com/?r=privacidad` · **Soporte**: `https://tukansoftware.com`

**Descripción**
```
TuVeterinaria es el programa de tu veterinaria o clínica veterinaria en el iPhone: agenda sin choques, tutores y mascotas, historia clínica, carnet de vacunas con QR, hospitalización, cirugía, peluquería, hospedaje, farmacia y caja, todo junto y al día para todo tu equipo.

TU DÍA EN UNA PANTALLA
• Citas de hoy, solicitudes por aceptar, mascotas internadas, cirugías del día, vacunas por vencer y la caja del día.
• Cada persona ve lo suyo: dueño, administradores, recepción y veterinarios.

TUTORES Y MASCOTAS
• Un tutor con varias mascotas: especie, raza, sexo, edad, peso, color, microchip, esterilización, alergias y foto.
• Buscador por nombre de la mascota, tutor, cédula, celular o microchip.
• Cada cita, consulta, receta y vacuna es de la mascota.

AGENDA SIN CHOQUES
• Agenda por veterinario y por sala (consultorio, quirófano, baño): nunca dos citas a la misma hora.
• Los tutores piden cita para su mascota desde tu página web y tú la confirmas.
• Recordatorios por WhatsApp o Telegram y lista de tutores cuyas mascotas no vuelven.

HISTORIA CLÍNICA VETERINARIA
• Consulta SOAP con signos vitales veterinarios y rangos por especie (temperatura, frecuencia cardiaca y respiratoria, condición corporal 1-9, mucosas, llenado capilar, deshidratación).
• Diagnósticos veterinarios frecuentes, antecedentes y consentimiento del tutor firmado en la pantalla.
• Receta veterinaria con dosis en mg/kg calculada con el peso, sellada y con código QR de verificación.
• Certificados de salud y viaje, vacunación y esterilización; órdenes de laboratorio e imagen.

CARNET DE VACUNAS Y DESPARASITACIÓN
• Esquema de referencia por especie, próxima dosis calculada y aviso de lo que falta.
• Carnet en PDF con código QR que cualquiera puede verificar.
• Vacunas por vencer con el mensaje de WhatsApp listo para el tutor.

ODONTOGRAMA Y PESO
• Odontograma con sistema Triadan para perro (42 piezas) y gato (30), con dientes de leche y presupuesto dental.
• Curva de peso y condición corporal, peso ideal y alerta si sube o baja más de 10 %.

HOSPITALIZACIÓN Y CIRUGÍA
• Tablero de internados por jaula, hoja de tratamientos con cada toma hecha u omitida, parámetros y alta con la cuenta y el depósito.
• Cirugía con chequeo prequirúrgico (ASA), consentimiento firmado, protocolo anestésico en mg/kg y monitoreo de anestesia que se guarda solo.

PELUQUERÍA Y HOSPEDAJE
• Ficha de grooming (corte, pelo, temperamento, si muerde), salón del día y fotos antes y después.
• Hospedaje y guardería por noche o por día, check-in con pertenencias y comida, y revisión del carnet de vacunas al entrar.

FARMACIA E INVENTARIO
• Medicamentos, alimentos y accesorios con lotes y vencimientos, salida FEFO (primero lo que vence primero) y kárdex.
• Hospitalización y cirugía descuentan los insumos por lote. Registro de medicamentos controlados.

COBROS Y CAJA
• Cobra consultas, servicios y paquetes de tus pacientes, al momento o a la cuenta del tutor.
• Anticipos, caja del día, cierre de caja, reportes y metas.

TU EQUIPO Y TUS SEDES
• Permisos por rol: la recepción no ve las historias clínicas.
• Varias sedes en una sola cuenta, con agenda, salas, inventario y caja propios.

SEGURIDAD
• Datos clínicos cifrados, bitácora de accesos que nadie puede editar y segundo paso al entrar.
• Eliminar tu cuenta desde la misma app, cuando quieras.

ASISTENTE CON INTELIGENCIA ARTIFICIAL (módulo opcional)
• Borrador de la nota clínica y resumen de la historia de la mascota. Es solo un borrador: el veterinario decide y la app nunca diagnostica.

TODO POR MÓDULOS
Enciende solo lo que tu veterinaria necesita. Apagar un módulo nunca borra nada.

Para entrar necesitas la cuenta de TuVeterinaria de tu veterinaria, que te entrega Tukán Software.

TuVeterinaria no es un dispositivo médico ni reemplaza el criterio del médico veterinario.

Hecho en Ecuador por Tukán Software.
```

---

## Textos en inglés (en-US, para agregar la localización a mano si se quiere)

**Name**: `TuVeterinaria`

**Subtitle** (27): `Vet clinic, pets & vaccines`

**Promotional text**:
```
Schedule, each pet's medical record, vaccination cards with QR, hospitalization and cash, from your iPhone.
```

**Keywords** (93):
```
veterinary,vet,pets,dogs,cats,vaccines,vaccination card,clinic,appointments,grooming,boarding
```

**Description**
```
TuVeterinaria runs your veterinary practice or animal clinic from your iPhone: a schedule without clashes, owners and pets, medical records, vaccination cards with QR, hospitalization, surgery, grooming, boarding, pharmacy and cash, all together and up to date for your whole team.

YOUR DAY ON ONE SCREEN
• Today's appointments, requests to accept, admitted pets, today's surgeries, vaccines coming due and today's cash.
• Each person sees what they need: owner, administrators, front desk and veterinarians.

OWNERS AND PETS
• One owner with several pets: species, breed, sex, age, weight, color, microchip, neutering, allergies and photo.
• Search by pet name, owner, ID number, mobile or microchip.
• Every appointment, visit, prescription and vaccine belongs to the pet.

A SCHEDULE WITHOUT CLASHES
• Schedule by veterinarian and by room (exam room, operating room, grooming): never two appointments at the same time.
• Owners request appointments for their pet from your website and you confirm them.
• Reminders by WhatsApp or Telegram and a list of owners whose pets have not come back.

VETERINARY MEDICAL RECORDS
• SOAP visits with veterinary vital signs and ranges by species (temperature, heart and respiratory rate, body condition 1-9, mucous membranes, capillary refill, dehydration).
• Common veterinary diagnoses, history and owner consent signed on screen.
• Veterinary prescriptions with mg/kg doses calculated from the weight, sealed and with a QR code to verify them.
• Health and travel, vaccination and neutering certificates; lab and imaging orders.

VACCINATION AND DEWORMING CARD
• Reference schedule by species, next dose calculated and a notice of what is missing.
• PDF card with a QR code anyone can verify.
• Vaccines coming due with the WhatsApp message ready for the owner.

DENTAL CHART AND WEIGHT
• Dental chart with the Triadan system for dogs (42 teeth) and cats (30), with deciduous teeth and a dental quote.
• Weight curve and body condition, ideal weight and an alert if it goes up or down more than 10%.

HOSPITALIZATION AND SURGERY
• Board of admitted pets by cage, treatment sheet with each dose done or skipped, parameters and discharge with the bill and the deposit.
• Surgery with pre-op check (ASA), signed consent, anesthesia protocol in mg/kg and anesthesia monitoring that saves itself.

GROOMING AND BOARDING
• Grooming card (cut, coat, temperament, bites), today's salon and before and after photos.
• Boarding and daycare by night or by day, check-in with belongings and food, and a vaccination card check on arrival.

PHARMACY AND INVENTORY
• Medicines, food and accessories with batches and expiry dates, FEFO dispensing (first to expire, first out) and stock card.
• Hospitalization and surgery use supplies by batch. Controlled drug register.

PAYMENTS AND CASH
• Charge visits, services and packages of your patients, on the spot or to the owner's account.
• Deposits, daily cash, cash close, reports and goals.

YOUR TEAM AND YOUR LOCATIONS
• Role permissions: the front desk cannot see medical records.
• Several locations in one account, each with its own schedule, rooms, inventory and cash.

SECURITY
• Encrypted clinical data, an access log nobody can edit and two-step sign-in.
• Delete your account from the app itself, whenever you want.

AI ASSISTANT (optional module)
• Draft of the clinical note and a summary of the pet's history. It is only a draft: the veterinarian decides and the app never diagnoses.

EVERYTHING IN MODULES
Turn on only what your practice needs. Turning a module off never deletes anything.

To sign in you need your practice's TuVeterinaria account, provided by Tukán Software.

TuVeterinaria is not a medical device and does not replace the judgment of the veterinarian.

Made in Ecuador by Tukán Software. The app is in Spanish and English.
```

---

## Notas para el revisor (en inglés; `{video}` se reemplaza con el enlace)
```
1. Screen recording (physical iPhone, latest iOS): {video}

2. Purpose and audience: TuVeterinaria is management software for veterinary practices and animal clinics in Ecuador. The owner and staff manage the appointment schedule per veterinarian and room (no double booking), pet owners and their pets (species, breed, microchip), informed consent signed on screen, veterinary medical records (SOAP visits with vital signs by species), prescriptions with mg/kg doses and a QR code, vaccination and deworming cards (PDF with QR), a Triadan dental chart, weight control, hospitalization (cages and treatment sheet), surgery and anesthesia monitoring, grooming, boarding, a pharmacy inventory by batch and expiry (FEFO), and the clinic's own cash register. Problem it solves: vet clinics still use paper files and WhatsApp; TuVeterinaria keeps schedule, records and payments in one place.

3. How to use it: sign in with the demo account in the App Review Information section (a sample clinic, "Veterinaria de Ejemplo Tukán", with invented data and no real people). After login: Inicio shows today's appointments, admitted pets and vaccines coming due; the ☰ menu has Agenda, Mascotas (pets), Tutores (owners), Hospitalización, Cirugías, Peluquería, Hospedaje, Inventario and Caja. Open a pet to see its record, vaccination card, dental chart and weight. Items depend on the user's role and active modules. Accounts are created by Tukán Software for each clinic (B2B service); there is no self sign-up in the iOS app.

Account deletion (guideline 5.1.1(v)): ☰ menu > "Eliminar mi cuenta" at the bottom (also in Seguridad). The user enters the password and types ELIMINAR. A staff account is deactivated and anonymized at once; the owner's request deletes the whole clinic and is completed by Tukán within 15 days (the request is recorded immediately and the owner gets an email). For the review account the deletion is simulated so the account keeps working for later reviews: you will see the same flow and confirmation and can sign in again.

4. External services: our own server (tuveterinaria.tukanec.com); WhatsApp and Telegram links/notifications for appointment and vaccine reminders (optional, configured by the clinic); email (SMTP); Cloudflare (hosting/CDN). The camera/photo library is used only when the user attaches a photo of a pet or a document. Optional AI help drafts a clinical note and always leaves the decision to the veterinarian; it uses Anthropic's Claude API. No ads, no third-party analytics, no HealthKit, no location.

5. Regional differences: none. The app works the same in every region (Spanish, with English available in the language button).

6. Regulated industry / third-party material: the app is a record-keeping tool for veterinarians about animals; it does not diagnose, measure or give medical advice, and it is not a medical device. Pet owners' personal data is entered and kept only by the clinic's authorized staff, with clinical texts encrypted and an access log, under our privacy policy (https://tuveterinaria.tukanec.com/?r=privacidad).

Business model (guideline 2.1(b) / 3.1.3(c)): users are veterinary clinics in Ecuador (businesses). Each business contracts the service directly with Tukan Software outside the app (business agreement, contact and invoice). The iOS app sells nothing: no prices, plans, purchase buttons, links or calls to action, and no sign-up (accounts are created by Tukan Software). Inside the app the business only accesses its own management account: appointments, pets and owners, clinical records, staff, cash register and reports; active modules are set by its contract. Amounts shown in the app are fees for in-person veterinary services (visits, grooming, boarding, hospitalization) between the clinic and its own clients, not digital content. It is sold only to businesses, never to consumers or families.
```
