# Fichas de la App Store: TuConsultorio, TuGym y TuCondominio

**Estado (28 nov 2026): fichas listas, SIN enviar a revisión.** Las tres están en `publicacion/fichas/<app>.json` con `"esperar"` (la cola las salta) y al final de `publicacion/cola.json`.
Los textos que se publican son los de esos JSON (español México; el publicador los pone solos). Aquí están para leerlos y copiarlos a mano si hiciera falta.

> **REGLA SIEMPRE (iPhone):** ni precios, ni planes de pago, ni «comprar», ni códigos de activación propios en la ficha ni en las notas del revisor (Apple rechazó TuBroadcast por 3.1.1).
> La app abre `https://<programa>.tukanec.com/?r=inicio&app=ios`: el servidor del programa esconde el cobro de Tukán cuando ve `app=ios` o `TukanIOS`.

Datos comunes: vendedor **Tukán Software** · soporte `https://tukansoftware.com` · correo `info@tukansoftware.com` · categoría principal **Negocios** · edad **4+** · todos los países ·
compras dentro de la app: **ninguna** · revisor: `revisor.google@tukanec.com` con la clave del secreto **`REVISOR_CLAVE`** de GitHub (nunca escrita aquí) · no listada: **no** (son programas públicos).

| App | Nombre | Bundle ID (**PENDIENTE: crear**) | Color | Dirección | Secundaria |
|---|---|---|---|---|---|
| TuConsultorio | `TuConsultorio` | `com.tukansoftware.tuconsultorio` | `#4F46E5` | https://tuconsultorio.tukanec.com/?r=inicio&app=ios | Productividad |
| TuGym | `TuGym` | `com.tukansoftware.tugym` | `#65A30D` | https://tugym.tukanec.com/?r=inicio&app=ios | Salud y bienestar |
| TuCondominio | `TuCondominio` | `com.tukansoftware.tucondominio` | `#0F766E` | https://tucondominio.tukanec.com/?r=inicio&app=ios | Estilo de vida |

Colores: los de `public/manifest.json` de cada programa. Íconos: dibujados con `tienda/herramientas/icono_consultorio_gym_condominio.py` de `qfcorp/tukan-apps` (copiados a `apps/<app>/icono.png`).

---

## Lo que Dimitry debe hacer (copiar y pegar, una app a la vez)

**1. Registrar el identificador** — https://developer.apple.com/account → Certificates, Identifiers & Profiles → Identifiers → **+** → **App IDs** → **App** → Continue:
- Description: el nombre de la tabla (por ejemplo `TuGym`)
- Bundle ID: **Explicit** → el id de la tabla (por ejemplo `com.tukansoftware.tugym`)
- No marcar capacidades → Continue → **Register**

**2. Crear la app** — https://appstoreconnect.apple.com → Apps → **+** → Nueva app:
- Plataformas: **iOS**
- Nombre: `TuConsultorio` / `TuGym` / `TuCondominio` (si Apple dice que el nombre ya existe: `TuGym Tukán`, y avisar para ponerlo en la ficha)
- Idioma principal: **Español (México)**
- ID de paquete: el de la tabla (aparece en la lista porque ya lo registraste)
- SKU: `tuconsultorio` / `tugym` / `tucondominio`
- Acceso de usuario: **Acceso total**

**3. Cuenta de demostración para el revisor** (en el servidor qfcorp, una línea por programa; la clave es la misma de `REVISOR_CLAVE`):
```bash
sudo -u www-data php /var/www/tuconsultorio/deploy/demo_google.php crear
sudo -u www-data php /var/www/tugym/deploy/demo_google.php crear
sudo -u www-data php /var/www/tucondominio/deploy/demo_google.php crear
```

**4. Subir la compilación a TestFlight** — GitHub → qfcorp/tukan-iphone → Actions → **Subir a TestFlight** → App: `tuconsultorio,tugym,tucondominio` → subir: `si`.
(**No** usar `todas`: fallaría en las apps que aún no existen en App Store Connect.) Después correr **Grupo TestFlight** para ver las apps en el iPhone.
La compilación de prueba en el simulador (**Compilar y probar apps de iPhone**) necesita que los tres sitios ya estén instalados en el servidor.

**5. Privacidad de la app** (no hay API; se llena a mano en App Store Connect → la app → Privacidad de la app → Tipos de datos). En todas: **sin seguimiento**, datos **vinculados a la identidad del usuario**, único uso **Funcionalidad de la app**:


- **TuConsultorio**
  - Información de contacto: Nombre, correo electrónico, número de teléfono, dirección física
  - Salud y bienestar: Salud (historias clínicas, signos vitales, recetas)
  - Información financiera: Otra información financiera (cobros, anticipos, caja)
  - Contenido del usuario: Fotos o videos, otro contenido del usuario (adjuntos, firmas, documentos)
  - Identificadores: ID de usuario
- **TuGym**
  - Información de contacto: Nombre, correo electrónico, número de teléfono
  - Salud y bienestar: Salud (declaración de salud) y Fitness (mediciones, rutinas, asistencia)
  - Información financiera: Otra información financiera (membresías, cobros, caja)
  - Contenido del usuario: Fotos o videos, otro contenido del usuario (foto del socio, firma, documentos)
  - Identificadores: ID de usuario
- **TuCondominio**
  - Información de contacto: Nombre, correo electrónico, número de teléfono, dirección física
  - Información financiera: Otra información financiera (cuotas, pagos, mora, gastos del conjunto)
  - Ubicación: Ubicación precisa (solo en el módulo opcional de rondas de guardias)
  - Contenido del usuario: Fotos o videos, otro contenido del usuario (comprobantes, reportes, documentos)
  - Identificadores: ID de usuario

**6. Fotos y video** (lo hace Dimitry): 3 fotos de la app **por dentro** (con la cuenta del revisor, no la pantalla de entrar) en `publicacion/capturas/<app>/01.png`, `02.png`, `03.png`
y el video grabado en un iPhone (subirlo a Drive y poner el enlace en `"video_revisor"` de la ficha; las notas ya tienen el lugar `{video}`).

**7. Enviar**: en `publicacion/fichas/<app>.json` borrar la línea `"esperar": ...` y subir el cambio (o decirle a Claude «publica TuGym»). La cola envía 3 apps cada 3 horas y se pausa sola si Apple rechaza.

---

## TuConsultorio (`com.tukansoftware.tuconsultorio`)

**Nombre** (13): `TuConsultorio`

**Subtítulo** (23): `Agenda y fichas médicas`

**Texto promocional** (100):
```
Agenda sin choques, historia clínica, recetas y cobros de tu consultorio o clínica, desde el iPhone.
```

**Palabras clave** (93):
```
consultorio,clinica,citas,agenda,pacientes,historia clinica,recetas,medico,odontologia,cobros
```

**Política de privacidad**: `https://tuconsultorio.tukanec.com/?r=privacidad`

**Descripción**
```
TuConsultorio es el programa de tu consultorio o clínica en el iPhone: agenda sin choques, pacientes, historia clínica, recetas, cobros y caja, todo junto y al día para todo tu equipo.

TU DÍA EN UNA PANTALLA
• Citas de hoy, solicitudes de cita por aceptar, cobros del día y avisos pendientes.
• Cada persona ve lo suyo: dueño, administradores, recepción y profesionales de la salud.

AGENDA SIN CHOQUES
• Agenda por profesional y por sala: nunca dos citas a la misma hora.
• Tus pacientes piden cita desde tu página web y tú o la recepción la confirman.
• Recordatorios por WhatsApp o Telegram y lista de pacientes que no vuelven.

PACIENTES E HISTORIA CLÍNICA
• Ficha del paciente, antecedentes y consentimiento informado con firma en la pantalla.
• Consultas con signos vitales, evolución, línea de tiempo y adjuntos cifrados (según tus módulos).
• Recetas y certificados con sello y código QR de verificación; órdenes de laboratorio e imágenes.
• Bitácora de accesos que nadie puede editar, clave en dos pasos y cifrado de los datos clínicos.

ESPECIALIDADES (se encienden solo si las necesitas)
• Odontograma y presupuesto dental, psicología con notas privadas, fisioterapia, pediatría con crecimiento y vacunas, ginecología con control prenatal y nutrición.
• Telemedicina: enlace de videollamada en la cita (la app no graba video).
• Portal del paciente: sus citas, recetas y certificados.

COBROS Y CAJA
• Cobra consultas, paquetes y planes de tratamiento, al momento o a la cuenta del paciente.
• Anticipos, caja del día y cierre de caja.
• Inventario de insumos y farmacia, reportes y metas.

TU EQUIPO Y TUS SEDES
• Usuarios con permisos por rol: la recepción no ve las historias clínicas.
• Varias sedes en una sola cuenta, con agenda, inventario y caja propios.

ASISTENTE CON INTELIGENCIA ARTIFICIAL (módulo opcional)
• Prepara un borrador de la nota clínica a partir de lo dictado. Es solo un borrador: el profesional decide y la app nunca diagnostica.

TODO POR MÓDULOS
Enciende solo lo que tu consultorio necesita. Apagar un módulo no borra nada.

Para entrar necesitas la cuenta de TuConsultorio de tu consultorio, que te entrega Tukán Software.

TuConsultorio no es un dispositivo médico ni reemplaza el criterio de los profesionales de la salud.

Hecho en Ecuador por Tukán Software.
```

**Notas para el revisor** (en inglés; `{video}` se reemplaza con el enlace)
```
1. Screen recording (physical iPhone, latest iOS): {video}

2. Purpose and audience: TuConsultorio is management software for medical practices and clinics in Ecuador. The owner and staff manage the appointment schedule per professional and room (no double booking), patient files, informed consent signed on screen, clinical records, prescriptions and certificates with a QR code, and the practice's own cash register. Patients can request appointments online and have a portal with their appointments and documents. Problem it solves: practices still use paper files and WhatsApp; TuConsultorio keeps schedule, records and payments in one place.

3. How to use it: sign in with the demo account in the App Review Information section (a sample practice, "Consultorio de Ejemplo Tukán", with invented data and no real people). After login: Inicio shows today's appointments and the getting-started checklist; the ☰ menu has Agenda (by professional or room), Solicitudes (online requests), Caja, patients and their records, prescriptions and reports. Items depend on the user's role and the active modules. Accounts are created by Tukán Software for each practice (B2B service); there is no self sign-up in the iOS app, and account deletion is handled on request (info@tukansoftware.com). The app does not sell or unlock anything inside it: practices contract the service with Tukán Software outside the app. The payments shown inside the app are real-world payments for medical services between the practice and its own patients, not digital content.

4. External services: our own server (tuconsultorio.tukanec.com); WhatsApp and Telegram links/notifications for appointment reminders (optional, configured by the practice); email (SMTP); Cloudflare (hosting/CDN). The camera/photo library is used only when the user attaches a photo or document. Optional AI help drafts a clinical note from dictated text and always leaves the decision to the professional; it uses Anthropic's Claude API. No ads, no third-party analytics, no HealthKit.

5. Regional differences: none. The app works the same in every region (Spanish).

6. Regulated industry / third-party material: the app is a record-keeping tool for health professionals; it does not diagnose, measure or give medical advice, and it is not a medical device. Patient data (health data is a special category under Ecuador's data protection law) is entered and kept only by the practice's authorized staff, encrypted, with an access log, under our privacy policy (https://tuconsultorio.tukanec.com/?r=privacidad).
```

## TuGym (`com.tukansoftware.tugym`)

**Nombre** (5): `TuGym`

**Subtítulo** (23): `Socios, clases y acceso`

**Texto promocional** (103):
```
Socios, membresías, acceso con QR, clases y cobros de tu gimnasio, crossfit o estudio, desde el iPhone.
```

**Palabras clave** (81):
```
gimnasio,socios,membresias,crossfit,yoga,clases,entrenadores,acceso,qr,asistencia
```

**Política de privacidad**: `https://tugym.tukanec.com/?r=privacidad`

**Descripción**
```
TuGym es el programa de tu gimnasio, crossfit o estudio (yoga, pilates, artes marciales, natación) en el iPhone: socios, membresías, acceso, clases, entrenadores y cobros, todo junto y al día.

TU GIMNASIO DE HOY EN UNA PANTALLA
• Sesiones por atender, solicitudes por aceptar y lo que entró a la caja hoy.
• Cada persona ve lo suyo: dueño, administradores, recepción y entrenadores.

SOCIOS Y MEMBRESÍAS
• Ficha de cada socio con su declaración de salud firmada en la pantalla.
• Planes mensual, trimestral, semestral, anual, por visitas y pase diario.
• Vencimientos, deudas y bitácora de cada membresía; congelar, transferir y prorratear con reglas claras.

ENTRADA Y ACCESO CON QR
• Entrada en recepción por cédula, nombre, celular o código QR, con asistencia diaria.
• Quien está vencido o con deuda no entra; al pagar vuelve a entrar solo.
• Lectores y torniquetes de varias marcas: tú eliges el equipo y TuGym decide quién puede pasar.
• Control de dentro y fuera: un QR que ya está dentro no vuelve a entrar.

CLASES, SESIONES Y ENTRENADORES
• Horario semanal de clases con cupo, lista de espera que sube sola y asistencia.
• Agenda de sesiones personales por entrenador y por sala, sin choques.
• Entrenadores dueños, empleados con sueldo o comisión, por porcentaje o con alquiler de sala.

PROGRESO DE TUS SOCIOS (módulos)
• Rutinas con series, repeticiones y descanso; mediciones con la gráfica del peso.
• Retos por visitas y rachas; WOD de crossfit, cinturones de artes marciales y niveles de natación.
• Portal del socio: su membresía, su QR, sus clases y su rutina.

COBROS, TIENDA Y CAJA
• Cobra al momento o a la cuenta del socio; caja y cierre del día.
• Tienda e inventario de suplementos y bebidas; ventas y comisiones con archivo para Excel.
• Morosos y recordatorios por WhatsApp o Telegram.

VARIAS SEDES
• Cada sede con sus salas, clases, entrenadores, inventario y caja; el dueño las ve todas juntas.

TODO POR MÓDULOS
Enciende solo lo que tu gimnasio necesita. Apagar un módulo no borra nada.

Para entrar necesitas la cuenta de TuGym de tu gimnasio, que te entrega Tukán Software.

Hecho en Ecuador por Tukán Software.
```

**Notas para el revisor** (en inglés; `{video}` se reemplaza con el enlace)
```
1. Screen recording (physical iPhone, latest iOS): {video}

2. Purpose and audience: TuGym is management software for gyms, crossfit boxes and studios (yoga, pilates, martial arts, swimming) in Ecuador. The owner and staff manage members and memberships, front-desk entry (ID number, name or QR code), weekly classes with capacity and waiting list, personal sessions per trainer and room, the shop and the cash register. Members can have a portal with their membership, QR code, classes and routine. Problem it solves: gyms track memberships on paper and spreadsheets and cannot tell at the door who is up to date; TuGym puts members, access and payments in one place.

3. How to use it: sign in with the demo account in the App Review Information section (a sample gym, "Gimnasio de Ejemplo Tukán", with invented data and no real people). After login: Inicio shows today's sessions and the getting-started checklist; the ☰ menu has Agenda (by trainer or room), Solicitudes (online requests), Caja, members and memberships, entry and attendance, classes and reports. Items depend on the user's role and the active modules. Accounts are created by Tukán Software for each gym (B2B service); there is no self sign-up in the iOS app, and account deletion is handled on request (info@tukansoftware.com). The app does not sell or unlock anything inside it: gyms contract the service with Tukán Software outside the app. The payments shown inside the app are real-world payments for memberships, sessions and products between the gym and its own members, not digital content.

4. External services: our own server (tugym.tukanec.com); WhatsApp and Telegram links/notifications for reminders (optional, configured by the gym); email (SMTP); Cloudflare (hosting/CDN). The camera/photo library is used only when the user attaches a photo or scans a QR code. Optional AI help suggests routines and drafts reminders; it uses Anthropic's Claude API. No ads, no third-party analytics, no HealthKit.

5. Regional differences: none. The app works the same in every region (Spanish).

6. Regulated industry / third-party material: not a medical service. The health declaration and body measurements are information the gym asks its own members, entered and kept only by the gym's authorized staff under our privacy policy (https://tugym.tukanec.com/?r=privacidad). The app does not diagnose or give medical advice.
```

## TuCondominio (`com.tukansoftware.tucondominio`)

**Nombre** (12): `TuCondominio`

**Subtítulo** (23): `Cuotas, pagos y visitas`

**Texto promocional** (104):
```
Cuotas, estado de cuenta, reservas, visitantes y comunicados de tu conjunto o edificio, desde el iPhone.
```

**Palabras clave** (93):
```
condominio,conjunto,alicuotas,cuotas,administracion,visitantes,reservas,asambleas,comunicados
```

**Política de privacidad**: `https://tucondominio.tukanec.com/?r=privacidad`

**Descripción**
```
TuCondominio es el programa de tu conjunto residencial, condominio, urbanización o edificio en el iPhone: unidades con su alícuota, cuotas, pagos, estado de cuenta, áreas comunes, visitantes, asambleas y comunicados, todo claro para la administración, la directiva, la guardianía y cada condómino.

TU CONJUNTO EN UNA PANTALLA
• Unidades activas, alícuotas que suman 100 % y lo que hay por cobrar.
• Cada persona ve lo suyo: administración, directiva, guardia y condómino.

CUOTAS, PAGOS Y MORA
• Unidades con su alícuota, propietarios e inquilinos, y cuotas ordinarias y extraordinarias.
• Estado de cuenta de cada unidad y registro de pagos en efectivo o por transferencia.
• Mora e intereses con las reglas de propiedad horizontal de Ecuador, cada una con su fuente (módulo opcional). Confirma siempre con tu abogado antes de aplicarlas.
• Comunicados y avisos de cobranza por WhatsApp o Telegram.

VIDA DEL CONJUNTO
• Reserva de salón comunal, canchas y áreas, con horario, garantía y sin choques.
• Visitantes con código y QR de un solo uso, que el guardia valida en la puerta.
• Paquetería con aviso al condómino y reportes de mantenimiento con seguimiento.
• Asambleas con quórum, votación por alícuota y actas; multas aprobadas por la directiva.
• Documentos: reglamento, actas y otros archivos para todos.

PORTERÍA Y RONDAS
• El guardia registra visitantes y paquetes desde el iPhone.
• Rondas con puntos de control y la ubicación del iPhone al marcar cada paso.

CUENTAS CLARAS
• Balance mensual con ingresos, gastos y resultado para la rendición de cuentas.
• Facturas de proveedores y gastos del conjunto.

MI PORTAL DEL CONDÓMINO
• Estado de cuenta, aviso de transferencias, reservas, visitas con QR, paquetes, reportes y documentos de su unidad.

TODO POR MÓDULOS
Enciende solo lo que tu conjunto necesita. Apagar un módulo no borra nada.

Para entrar necesitas la cuenta de TuCondominio de tu conjunto, que te entrega Tukán Software.

TuCondominio es un programa privado de Tukán Software y no representa a ninguna entidad del gobierno.

Hecho en Ecuador por Tukán Software.
```

**Notas para el revisor** (en inglés; `{video}` se reemplaza con el enlace)
```
1. Screen recording (physical iPhone, latest iOS): {video}

2. Purpose and audience: TuCondominio is management software for residential communities, condominiums and buildings in Ecuador. The administration manages units with their ownership share, owners and tenants, fees, payments and account statements, common-area bookings, visitors with one-time QR codes, parcels, maintenance reports, assemblies and notices. Guards register visitors and parcels at the gate; residents have a portal for their own unit. Problem it solves: administrators track fees and visitors on paper and WhatsApp; TuCondominio keeps the community's accounts and daily life in one place.

3. How to use it: sign in with the demo account in the App Review Information section (a sample community, "Conjunto de Ejemplo Tukán", with 20 invented units and no real people). After login: Inicio shows the active units and the getting-started checklist; the ☰ menu has Unidades, Cuotas, Pagos, Estado de cuenta, Comunicados, Visitantes, Paquetería, Reservas, Asambleas and Documentos. Items depend on the user's role (administration, board, guard, resident) and the active modules. Accounts are created by Tukán Software for each community (B2B service); there is no self sign-up in the iOS app, and account deletion is handled on request (info@tukansoftware.com). The app does not sell or unlock anything inside it: communities contract the service with Tukán Software outside the app. The fees and payments shown inside the app are real-world amounts between the community and its residents, not digital content.

4. External services: our own server (tucondominio.tukanec.com); WhatsApp and Telegram links/notifications for notices (optional, configured by the community); email (SMTP); Cloudflare (hosting/CDN). The camera is used only to scan visitor QR codes or attach a photo; the location is used only in the optional guard-rounds module, when a guard taps to mark a checkpoint. Optional AI help drafts notices and minutes; it uses Anthropic's Claude API. No ads, no third-party analytics.

5. Regional differences: none. The app works the same in every region (Spanish).

6. Regulated industry / third-party material: not regulated. The optional late-payment module applies the horizontal property rules of Ecuador, each shown with its source and with the notice to confirm with a lawyer; the app is private and does not represent any government entity. Personal data is entered and kept only by the community's authorized staff under our privacy policy (https://tucondominio.tukanec.com/?r=privacidad).
```
