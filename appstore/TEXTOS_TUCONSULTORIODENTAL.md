# Ficha de la App Store: TuConsultorio Dental

**Estado (8 dic 2026): ficha lista, SIN enviar a revisión.** Está en `publicacion/fichas/tuconsultoriodental.json` con `"esperar"` (la cola la salta).
Los textos que se publican son los de ese JSON (español México; el publicador los pone solos). Aquí están para leerlos y copiarlos a mano, y **en inglés** por si se agrega a mano la localización English (U.S.) en App Store Connect (el publicador solo maneja es-MX).

> **REGLA SIEMPRE (iPhone):** ni precios, ni planes de pago, ni «comprar», ni «demo», ni registro en la ficha ni en la app (Apple 3.1.1).
> La app abre `https://tuconsultoriodental.tukanec.com/?r=inicio&app=ios`: el servidor esconde todo lo de pagar Tukán cuando ve `app=ios` o `TukanIOS` (probado en `tests/prueba_web_ios.sh` y `tests/prueba_app_iphone.sh` del programa).

| Dato | Valor |
|---|---|
| Nombre | `TuConsultorio Dental` (20 de 30) — si Apple dice que ya existe: `TuConsultorio Dental Tukán` |
| Bundle ID (**PENDIENTE: crear**) | `com.tukansoftware.tuconsultoriodental` |
| SKU | `tuconsultoriodental` |
| Color | `#0F766E` (theme_color de `public/manifest.json`) |
| Dirección | https://tuconsultoriodental.tukanec.com/?r=inicio&app=ios |
| Ícono | `apps/tuconsultoriodental/icono.png` 1024 × 1024 (muela blanca, brillo y raya amarilla Tukán sobre verde; `tienda/herramientas/icono_tuconsultoriodental.py` de tukan-apps) |
| Capturas | `publicacion/capturas/tuconsultoriodental/01.png … 05.png` (1320 × 2868, reales, modo iPhone sin precios): inicio, odontograma, presupuesto por fases, periodontograma, ortodoncia |
| Categoría | principal **Negocios** (Business), secundaria **Productividad** — igual que TuConsultorio |
| Edad | **4+** (ver abajo) |
| Compras dentro de la app | **ninguna** |
| Revisor | `revisor.google@tukanec.com` · clave: la de siempre (`REVISOR_CLAVE`, la pone Dimitry; nunca escrita aquí) |
| Video del revisor | **FALTA** (lo graba Dimitry en un iPhone; enlace en `"video_revisor"` de la ficha) |
| Vendedor / soporte | Tukán Software · `https://tukansoftware.com` · `info@tukansoftware.com` |
| Privacidad | `https://tuconsultoriodental.tukanec.com/?r=privacidad` |

---

## Lo que Dimitry debe hacer (copiar y pegar)

**0. Servidor**: unir la rama `claude/project-thread-g1fbu1` de `qfcorp/tuconsultoriodental` y actualizar:
```bash
bash /var/www/tuconsultoriodental/deploy/instalar.sh
```

**1. Registrar el identificador** — https://developer.apple.com/account → Certificates, Identifiers & Profiles → Identifiers → **+** → **App IDs** → **App** → Continue:
- Description: `TuConsultorio Dental`
- Bundle ID: **Explicit** → `com.tukansoftware.tuconsultoriodental`
- No marcar capacidades → Continue → **Register**

**2. Crear la app** — https://appstoreconnect.apple.com → Apps → **+** → Nueva app:
- Plataformas: **iOS**
- Nombre: `TuConsultorio Dental`
- Idioma principal: **Español (México)**
- ID de paquete: `com.tukansoftware.tuconsultoriodental`
- SKU: `tuconsultoriodental`
- Acceso de usuario: **Acceso total**

**3. Cuenta de demostración para el revisor** (la clave es la misma `REVISOR_CLAVE` de todas las apps; no se imprime):
```bash
sudo -u www-data env REVISOR_CLAVE='LA_DE_SIEMPRE' php /var/www/tuconsultoriodental/deploy/demo_google.php crear
```
O todas juntas con `herramientas/clave_revisor.sh` (hay que agregar esta línea a `PROGRAMAS`):
```
tuconsultoriodental|www|tuconsultoriodental/deploy/demo_google.php|tuconsultoriodental/deploy/demo_google.php|
```

**4. Subir la compilación a TestFlight** — GitHub → qfcorp/tukan-iphone → Actions → **Subir a TestFlight** → App: `tuconsultoriodental` → subir: `si`.

**5. Privacidad de la app** (a mano: App Store Connect → la app → Privacidad de la app). Ver la sección «Privacidad» abajo.

**6. Video**: grabar en un iPhone (entrar con la cuenta del revisor, Inicio, menú, un paciente → Odontograma, Presupuestos, Periodontograma, Ortodoncia, Radiografías, y **Eliminar mi cuenta** hasta la confirmación), subirlo a Drive y poner el enlace en `"video_revisor"`.

**7. Enviar**: en `publicacion/fichas/tuconsultoriodental.json` borrar la línea `"esperar": ...` y subir el cambio (o decirle a Claude «publica TuConsultorio Dental»). Agregar `tuconsultoriodental` a `publicacion/cola.json` si no está.

---

## Textos en español (es-MX) — los que publica la cola

**Nombre** (20): `TuConsultorio Dental`

**Subtítulo** (27 de 30): `Odontograma y agenda dental`

**Texto promocional** (123 de 170):
```
Odontograma por caras, presupuestos con firma, ortodoncia con cuotas y la agenda de tu consultorio dental, desde el iPhone.
```

**Palabras clave** (97 de 100):
```
odontologo,odontograma,dentista,clinica dental,ortodoncia,periodontograma,citas,pacientes,rayos x
```

**Descripción** (3260 de 4000)
```
TuConsultorio Dental es el programa de tu consultorio o clínica dental en el iPhone: agenda por odontólogo y por sillón, odontograma por caras, presupuestos con firma, periodontograma, ortodoncia con cuotas, radiografías, laboratorio, recetas, cobros y caja. Todo junto y al día para todo tu equipo.

TU DÍA EN UNA PANTALLA
• Citas de hoy, solicitudes de cita por aceptar, lo que entró a la caja y trabajos de laboratorio atrasados.
• Cada persona ve lo suyo: dueño, administradores, recepción y odontólogos.

AGENDA POR ODONTÓLOGO Y POR SILLÓN
• Nunca dos citas en el mismo sillón ni con el mismo odontólogo. Cirugías con odontólogo y asistente a la vez.
• Tus pacientes piden su cita desde tu página web y tú o la recepción la confirman.
• Recordatorios por WhatsApp o Telegram, control cada 6 meses y pacientes por recuperar.

ODONTOGRAMA POR CARAS, CON VERSIONES
• 52 piezas (permanentes y de leche) con sus 5 caras: caries, resinas, coronas, endodoncias, implantes, puentes y más.
• Rojo = por hacer, azul = hecho. Guarda versiones (inicial y evolución) y compáralas.
• Odontograma en PDF y, con un toque, el plan de tratamiento con los hallazgos rojos.

PRESUPUESTOS POR FASES CON FIRMA
• Fases (urgencia, básica, rehabilitación, estética) y opciones A/B para que el paciente elija.
• PDF con código QR, firma del paciente en la pantalla, abonos, saldo y seguimiento de lo aprobado y lo hecho.

PERIODONTOGRAMA
• Sondaje de 6 sitios con teclado rápido, margen, sangrado, placa, supuración, movilidad y furcas.
• Gráfico, índices automáticos y comparación antes y después.

ORTODONCIA Y CUOTAS
• Plan con cuota inicial y mensual, cartera de cuotas atrasadas con aviso por WhatsApp, controles, fotos, retención y contrato en PDF.

RADIOGRAFÍAS CON VISOR
• Periapicales, bite-wing, panorámicas y más, por pieza. Visor con zoom, brillo, contraste, negativo y regla en milímetros.

LABORATORIO DENTAL
• Órdenes con color, fechas prometidas, estados, repeticiones, atrasos y la ganancia real de cada trabajo.

HISTORIA CLÍNICA, RECETAS Y CONSENTIMIENTOS
• Antecedentes con alertas antes de anestesiar, consulta con evolución y diagnósticos, indicaciones post-operatorias.
• Recetas dentales selladas con QR de verificación, certificados y órdenes. Consentimientos de tratamiento firmados en la pantalla.
• Bitácora de accesos que nadie puede editar, segundo paso al entrar y datos clínicos cifrados. La recepción no ve las historias.

COBROS Y CAJA
• Cobra tratamientos, abonos y cuotas; caja del día con cierre, cuentas del equipo, gastos, inventario de materiales y reportes.

TU EQUIPO Y TUS SEDES
• Portal del odontólogo, recepción, administradores y varias sedes en una sola cuenta. Portal del paciente y telemedicina.

ASISTENTE CON INTELIGENCIA ARTIFICIAL (opcional)
• Borradores para el odontólogo. Es solo un borrador: el profesional decide y la app nunca diagnostica.

TODO POR MÓDULOS
Enciende solo lo que tu consultorio necesita. Apagar un módulo no borra nada. En español, inglés, francés, portugués e italiano.

Para entrar necesitas la cuenta de TuConsultorio Dental de tu consultorio, que te entrega Tukán Software.

TuConsultorio Dental no es un dispositivo médico ni reemplaza el criterio del odontólogo.

Hecho en Ecuador por Tukán Software.
```

## Textos en inglés (English U.S.) — solo si se agrega la localización a mano

**Name** (20): `TuConsultorio Dental`

**Subtitle** (27 de 30): `Dental chart and scheduling`

**Promotional text** (124 de 170):
```
Dental chart by surface, signed treatment quotes, orthodontics with installments and your practice schedule, on your iPhone.
```

**Keywords** (97 de 100):
```
dentist,dental chart,odontogram,orthodontics,periodontal,dental clinic,appointments,patients,xray
```

**Description** (3218 de 4000)
```
TuConsultorio Dental runs your dental practice or clinic from your iPhone: a schedule by dentist and by chair, a dental chart by tooth surface, signed treatment quotes, periodontal charting, orthodontics with installments, X-rays, dental lab orders, prescriptions, payments and cash. All together and up to date for your whole team.

YOUR DAY ON ONE SCREEN
• Today's appointments, appointment requests to accept, today's cash and overdue lab work.
• Each person sees what they need: owner, administrators, front desk and dentists.

SCHEDULE BY DENTIST AND BY CHAIR
• Never two appointments in the same chair or with the same dentist. Surgeries with a dentist and an assistant at the same time.
• Your patients request appointments from your website and you or the front desk confirm them.
• Reminders by WhatsApp or Telegram, 6-month check-ups and patients to win back.

DENTAL CHART BY SURFACE, WITH VERSIONS
• 52 teeth (permanent and primary) with 5 surfaces: caries, fillings, crowns, root canals, implants, bridges and more.
• Red = to do, blue = done. Save versions (initial and progress) and compare them.
• Dental chart as a PDF and, with one tap, the treatment plan from the red findings.

TREATMENT QUOTES BY PHASE, SIGNED
• Phases (urgent, basic, rehabilitation, aesthetic) and A/B options for the patient to choose.
• PDF with a QR code, patient signature on screen, partial payments, balance and follow-up.

PERIODONTAL CHART
• 6-site probing with a fast keypad, gingival margin, bleeding, plaque, suppuration, mobility and furcations.
• Chart, automatic indices and before-and-after comparison.

ORTHODONTICS AND INSTALLMENTS
• Plan with down payment and monthly installments, overdue list with WhatsApp reminders, check-ups, photos, retention and a PDF contract.

X-RAYS WITH A VIEWER
• Periapical, bitewing, panoramic and more, by tooth. Viewer with zoom, brightness, contrast, negative and a millimeter ruler.

DENTAL LAB
• Orders with shade, promised dates, statuses, remakes, delays and the real profit of each job.

RECORDS, PRESCRIPTIONS AND CONSENT
• Medical history with alerts before anesthesia, visits with progress notes and diagnoses, post-operative instructions.
• Dental prescriptions sealed with a QR code, certificates and orders. Treatment consent signed on screen.
• An access log nobody can edit, two-step sign-in and encrypted clinical data. The front desk cannot see records.

PAYMENTS AND CASH
• Charge treatments, partial payments and installments; daily cash with close, team accounts, expenses, supplies inventory and reports.

YOUR TEAM AND YOUR LOCATIONS
• Dentist portal, front desk, administrators and several locations in one account. Patient portal and telemedicine.

AI ASSISTANT (optional)
• Drafts for the dentist. It is only a draft: the professional decides and the app never diagnoses.

EVERYTHING IN MODULES
Turn on only what your practice needs. Turning a module off never deletes anything. In Spanish, English, French, Portuguese and Italian.

To sign in you need your practice's TuConsultorio Dental account, provided by Tukán Software.

TuConsultorio Dental is not a medical device and does not replace the dentist's judgment.

Made in Ecuador by Tukán Software.
```

---

## Notas para el revisor (en inglés; `{video}` se reemplaza con el enlace; 3782 letras, máximo 4000 con el enlace)
```
1. Screen recording (physical iPhone, latest iOS): {video}

2. Purpose and audience: TuConsultorio Dental is management software for dental practices and dental clinics in Ecuador. The dentist and staff manage the schedule by dentist and by dental chair (no double booking), patient files and medical history, a dental chart by tooth surface with saved versions, treatment quotes by phase with options A/B signed by the patient on screen, periodontal charting (6-site probing, indices, before/after), orthodontic treatments with installment plans, X-rays with a viewer (zoom, contrast, millimeter ruler), dental lab work orders, prescriptions sealed with a QR code, treatment consent forms and the practice's own cash register.

3. How to use it: sign in with the demo account in App Review Information (a sample practice, "Consultorio Dental de Ejemplo Tukán", with invented data and no real people). Inicio shows today's appointments, requests to accept and overdue lab work; the ☰ menu has Agenda, Pacientes (open a patient > Odontograma), Presupuestos (treatment quotes), Periodontograma, Ortodoncia y cuotas, Radiografías, Trabajos de laboratorio, Caja and reports. Accounts are created by Tukán Software for each practice (B2B); there is no sign-up in the iOS app.
Account deletion (5.1.1(v)): ☰ menu > "Eliminar mi cuenta" (also in Seguridad). The user enters the password and types ELIMINAR. A staff account is deleted at once (deactivated, sign-in data erased). The owner's account deletes the whole practice: the request is recorded, Tukán is notified, the owner can cancel it for 15 days, then the practice goes to the trash and is erased 30 days later. For the review account the deletion is simulated (same screens and confirmation, session closed, nothing erased) so the demo stays available: you can try it and sign in again.
The app sells or unlocks nothing: practices contract the service with Tukán Software outside the app. Amounts shown are real-world payments for in-person dental treatment between the practice and its own patients, not digital content.

4. External services: our own server (tuconsultoriodental.tukanec.com); optional WhatsApp and Telegram links/notifications for appointment reminders and installment reminders; email (SMTP); Cloudflare (hosting/CDN). The camera/photo library is used only when the user attaches a clinical photo, an X-ray or a document. Optional AI help drafts a clinical note and always leaves the decision to the dentist; it uses Anthropic's Claude API. No ads, no third-party analytics, no HealthKit.

5. Regional differences: none. Same app in every region (Spanish; screens also in English).

6. Regulated industry / third-party material: a record-keeping tool for dentists; it does not diagnose, measure with the phone's sensors or give medical advice, and it is not a medical device. Patient health data is entered and kept only by the practice's authorized staff, encrypted, with an access log, under our privacy policy (https://tuconsultoriodental.tukanec.com/?r=privacidad). The front desk role cannot see clinical records.

Business model (guideline 2.1(b) / 3.1.3(c)): users are dental practices and dental clinics in Ecuador (businesses). Each business contracts the service directly with Tukan Software outside the app (business agreement, contact and invoice). The iOS app sells nothing: no prices, plans, purchase buttons, links or calls to action, and no sign-up (accounts are created by Tukan Software). Inside the app the business only accesses its own management account; active modules are set by its contract. Amounts shown in the app are fees of in-person dental treatments between the practice and its own patients, not digital content. It is sold only to businesses, never to consumers or families.
```

---

## Privacidad de la app (App Store Connect → Privacidad de la app)

- ¿Recopila datos? **Sí**. **Seguimiento (tracking): No** — no se usan datos para publicidad ni se comparten con corredores de datos; sin SDK de terceros.
- Todos los tipos: **vinculados a la identidad del usuario**, único uso **Funcionalidad de la app**, **no** se usan para seguimiento.

| Tipo de dato de Apple | Qué es en TuConsultorio Dental |
|---|---|
| Información de contacto → Nombre | dueño, equipo y pacientes |
| Información de contacto → Correo electrónico | para entrar; correo del paciente si lo da |
| Información de contacto → Número de teléfono | WhatsApp del paciente, del equipo y del consultorio |
| Información de contacto → Dirección física | del consultorio y de los pacientes (opcional) |
| Salud y bienestar → Salud | historia clínica y odontológica, odontograma, periodontograma, radiografías, recetas, consentimientos, ortodoncia |
| Información financiera → Otra información financiera | cobros, abonos, cuotas de ortodoncia, saldos y caja del consultorio (no tarjetas) |
| Contenido del usuario → Fotos o videos | fotos clínicas y de ortodoncia, radiografías |
| Contenido del usuario → Otro contenido del usuario | firmas, documentos y notas clínicas |
| Identificadores → ID de usuario | la cuenta de cada persona |
| Datos de uso / Diagnóstico / Ubicación / Contactos / Historial de navegación / Compras | **No** se recopilan |

## Clasificación por edad (cuestionario de Apple)
Todo **Ninguno / No**: sin violencia, sexo, desnudez, lenguaje vulgar, drogas, alcohol o tabaco, apuestas, terror, concursos. **Información médica o de tratamientos: «No»** (es un registro que lleva el profesional; la app no da consejos médicos al usuario).
Navegador web sin restricciones: **No**. Contenido generado por usuarios que se comparta con otros: **No**. Resultado: **4+**. (Uso real: profesionales adultos.)

## Declaración de dispositivo médico (si Apple la pide)
App Store Connect → la app → Información de la app → **Estado regulatorio / Regulated medical device**: **No es un dispositivo médico regulado** (*Not a regulated medical device*).
Motivo: es un programa de gestión y registro para consultorios dentales; no diagnostica, no mide con sensores del teléfono, no calcula dosis ni da recomendaciones de tratamiento. La categoría es Negocios / Productividad, así que normalmente no la pide; si en algún momento se cambia a **Medicina**, contestar lo mismo.

## Eliminar la cuenta (5.1.1(v)) — dónde está
Menú ☰ → abajo **«Eliminar mi cuenta»** (también en **Seguridad**). Pide contraseña y escribir ELIMINAR. Equipo: se elimina al momento. Dueño: solicitud con 15 días para cancelar, aviso a Tukán (Panel y correo), luego papelera 30 días y borrado. Cuenta del revisor: simulada (no se borra nada).
Probado en `tests/prueba_web_eliminar_cuenta.sh` del programa (web, Android e iPhone).
