import HaishinKit
import SwiftUI

struct PantallaCamara: View {
    @EnvironmentObject var ajustes: Ajustes
    @EnvironmentObject var motor: Motor
    @EnvironmentObject var gestor: GestorLicencia
    @EnvironmentObject var tienda: Tienda
    @EnvironmentObject var retorno: ReceptorRetorno
    @StateObject private var red = VigilanteRed()
    @State private var verAjustes = false
    @State private var verPlanes = false
    @State private var vistaRetorno: VistaRetorno = .chica

    /// Límites que se ven: los de la transmisión en curso o los que tendría la conexión activa.
    private var limitesVista: Limites {
        motor.enVivo || motor.conectando ? motor.limitesActuales
            : gestor.limites(tipoConexion: ajustes.conexionActiva?.tipo ?? "RTMP")
    }

    /// Aviso de red con destino local. El de «Wi-Fi sin internet» se quita en vivo: ahí ya no hace falta.
    private var avisoRed: AvisoRed? {
        guard let estado = red.estado,
              let a = AvisoRed.para(ajustes.conexionActiva, retorno: retorno.activo ? ajustes.retornoUrl : nil, red: estado),
              !(a == .wifiSinInternet && motor.enVivo) else { return nil }
        return a
    }

    /// El retorno se ve si está prendido, con imagen y el plan lo permite.
    private var verRetorno: Bool {
        retorno.activo && ajustes.retornoConImagen && ReglasRetorno.permitido(gestor.estado)
    }

    /// Pantalla completa con lo que está al aire y la cámara propia chiquita (como en una videollamada).
    private var intercambiado: Bool { verRetorno && vistaRetorno == .completa && retorno.imagen != nil }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            capaCamara.zIndex(intercambiado ? 2 : 0)
            if verRetorno {
                ventanaRetorno.zIndex(1)
            }
            if limitesVista.marcaDeAgua && !(motor.enVivo || motor.conectando) && !intercambiado {
                // Marca de agua de la versión gratis antes de salir en vivo. En vivo ya se ve
                // la que va quemada en el video (antes salían dos).
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Text(Limites.textoMarca)
                            .font(.system(size: 30, weight: .heavy))
                            .foregroundColor(.white.opacity(0.75))
                            .shadow(radius: 3)
                            .padding(.trailing, 18)
                            .padding(.bottom, 190)
                            .accessibilityLabel(Text("Marca de agua TuBroadcast de la versión gratis"))
                    }
                }
                .allowsHitTesting(false)
                .zIndex(1.5)
            }
            VStack {
                HStack {
                    etiquetaEstado
                    Spacer()
                    Button { verAjustes = true } label: {
                        Image(systemName: "gearshape.fill").font(.title2).padding(10)
                    }
                    .accessibilityLabel("Ajustes")
                }
                .padding(.horizontal)
                if let c = ajustes.conexionActiva {
                    Text("\(c.nombre) · \(c.tipoVisible)").font(.footnote).padding(6)
                        .background(.black.opacity(0.5)).cornerRadius(6)
                }
                if retorno.activo {
                    Label(retorno.textoEstado, systemImage: "headphones").font(.footnote.bold()).padding(6)
                        .background((retorno.estado == .conectado ? Color.green : Color.orange).opacity(0.75)).cornerRadius(6)
                }
                if let a = avisoRed {
                    Label(a.texto, systemImage: a == .wifiSinInternet ? "wifi" : "wifi.exclamationmark").font(.footnote.bold()).padding(8)
                        .background(a == .wifiSinInternet ? Color.black.opacity(0.5) : Color.orange.opacity(0.85)).cornerRadius(8)
                        .padding(.horizontal)
                }
                if let o = motor.omt { PanelOmt(omt: o) }
                if let n = motor.ndi { PanelNdi(ndi: n) }
                if limitesVista.esGratis && !motor.enVivo {
                    if tienda.hayPlanes {
                        Button { verPlanes = true } label: {
                            Text("Versión gratis: 5 min · 720p · marca de agua. Ver planes")
                                .font(.footnote.bold()).padding(8)
                                .background(Color.orange.opacity(0.85)).cornerRadius(8)
                        }
                        .accessibilityLabel("Versión gratis. Ver planes")
                    } else {
                        Text("Versión gratis: 5 min · 720p · marca de agua")
                            .font(.footnote.bold()).padding(8)
                            .background(Color.orange.opacity(0.85)).cornerRadius(8)
                    }
                }
                Spacer()
                HStack(spacing: 28) {
                    botonRedondo(motor.silencio ? "mic.slash.fill" : "mic.fill", "Micrófono") { motor.alternarSilencio() }
                    Button {
                        if motor.enVivo || motor.conectando {
                            motor.detener()
                        } else {
                            gestor.recalcular()
                            let tipo = ajustes.conexionActiva?.tipo ?? "RTMP"
                            motor.transmitir(ajustes, limites: gestor.limites(tipoConexion: tipo))
                        }
                    } label: {
                        Circle()
                            .fill(motor.enVivo ? Color.red : Color.white)
                            .frame(width: 78, height: 78)
                            .overlay(Text(motor.enVivo ? tx("PARAR") : (motor.conectando ? "..." : tx("EN VIVO")))
                                .font(.caption.bold()).foregroundColor(motor.enVivo ? .white : .black))
                    }
                    .accessibilityLabel(motor.enVivo ? tx("Parar transmisión") : tx("Empezar transmisión"))
                    botonRedondo("arrow.triangle.2.circlepath.camera.fill", "Cambiar cámara") { motor.cambiarCamara(ajustes) }
                }
                .padding(.bottom, 8)
                HStack(spacing: 28) {
                    botonRedondo(motor.linterna ? "flashlight.on.fill" : "flashlight.off.fill", "Linterna") { motor.alternarLinterna() }
                    Button(action: alternarRetorno) {
                        Image(systemName: "headphones").font(.title2).frame(width: 52, height: 52)
                            .background(retorno.activo ? Color.green.opacity(0.8) : Color.black.opacity(0.5)).clipShape(Circle())
                    }
                    .accessibilityLabel("Retorno")
                }
                .padding(.bottom, 20)
            }
            .foregroundColor(.white)
            .zIndex(3)
        }
        .onReceive(retorno.$aviso.compactMap { $0 }) { texto in
            retorno.aviso = nil
            motor.aviso = texto
        }
        .task { await red.vigilar() }
        .task {
            await motor.prenderCamara(ajustes)
            Prueba.anotar("CARGO TuBroadcast nativa - pantalla de camara abierta (camara: \(motor.camaraLista ? "si" : "no hay en el simulador"))")
        }
        .sheet(isPresented: $verAjustes) {
            PantallaAjustes().environmentObject(ajustes).environmentObject(gestor).environmentObject(tienda)
        }
        .sheet(isPresented: $verPlanes) {
            NavigationStack {
                PantallaPlanes()
                    .toolbar { Button("Cerrar") { verPlanes = false } }
            }
            .environmentObject(gestor).environmentObject(tienda)
        }
        .onAppear {
            // Solo para las capturas de la App Store (argumento de arranque -abrirAjustes YES)
            if UserDefaults.standard.bool(forKey: "abrirAjustes") { verAjustes = true }
        }
        .alert(motor.aviso ?? "", isPresented: Binding(get: { motor.aviso != nil }, set: { if !$0 { motor.aviso = nil } })) {
            if motor.aviso == Limites.avisoCorte && tienda.hayPlanes {
                Button("Ver planes") { verPlanes = true }
            }
            if Permisos.esAvisoDePermiso(motor.aviso) {
                Button("Abrir Ajustes") { Permisos.abrirAjustes() }
            }
            Button("Aceptar", role: .cancel) {}
        }
        .alert(gestor.mensaje ?? "", isPresented: Binding(get: { gestor.mensaje != nil && motor.aviso == nil },
                                                          set: { if !$0 { gestor.mensaje = nil } })) {
            Button("Aceptar", role: .cancel) {}
        }
    }

    /// Cámara propia: a pantalla completa, o chiquita abajo a la izquierda cuando se ve el retorno en grande.
    private var capaCamara: some View {
        GeometryReader { geo in
            let chicaAncho = min(geo.size.width * 0.3, 150)
            let chicaAlto = chicaAncho * (geo.size.width > geo.size.height ? 9.0 / 16.0 : 16.0 / 9.0)
            ZStack {
                MTHKViewRepresentable(previewSource: motor, videoGravity: .resizeAspectFill)
                #if targetEnvironment(simulator)
                // El simulador no tiene camara: se muestra un fondo de ejemplo encima de la vista vacia.
                FondoSimulador()
                #endif
            }
            .frame(width: intercambiado ? chicaAncho : geo.size.width, height: intercambiado ? chicaAlto : geo.size.height)
            .clipShape(RoundedRectangle(cornerRadius: intercambiado ? 10 : 0))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(intercambiado ? 0.8 : 0), lineWidth: 2))
            .position(x: intercambiado ? 14 + chicaAncho / 2 : geo.size.width / 2,
                      y: intercambiado ? geo.size.height - 230 - chicaAlto / 2 : geo.size.height / 2)
            .onTapGesture { vistaRetorno = .chica }
            .allowsHitTesting(intercambiado)
            .accessibilityLabel(Text("Tu cámara"))
        }
        .ignoresSafeArea()
    }

    /// Lo que está al aire (retorno de vMix): chica → grande → pantalla completa al tocarla.
    private var ventanaRetorno: some View {
        GeometryReader { geo in
            let horizontal = geo.size.width > geo.size.height
            let hay = retorno.imagen != nil
            let proporcion = retorno.imagen.map { $0.height / max($0.width, 1) } ?? 9.0 / 16.0
            let completa = intercambiado
            let ancho = completa ? geo.size.width : vistaRetorno.ancho(pantalla: geo.size.width, horizontal: horizontal)
            let alto = completa ? geo.size.height : min(ancho * proporcion, geo.size.height * 0.6)
            ZStack(alignment: .topLeading) {
                MTHKViewRepresentable(previewSource: retorno, videoGravity: .resizeAspect)
                if hay && !completa {
                    Text("AL AIRE").font(.caption2.bold()).padding(.horizontal, 6).padding(.vertical, 2)
                        .background(Color.red).cornerRadius(4).padding(6)
                }
            }
            // Sin imagen queda de 2 puntos (la vista sigue lista para recibir el video).
            .frame(width: hay ? ancho : 2, height: hay ? alto : 2)
            .background(Color.black)
            .clipShape(RoundedRectangle(cornerRadius: completa ? 0 : 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.red.opacity(hay && !completa ? 0.9 : 0), lineWidth: 2))
            .position(x: completa ? geo.size.width / 2 : geo.size.width - 14 - (hay ? ancho : 2) / 2,
                      y: completa ? geo.size.height / 2 : 130 + (hay ? alto : 2) / 2)
            .opacity(hay ? 1 : 0)
            .onTapGesture { vistaRetorno = vistaRetorno.siguiente }
            .allowsHitTesting(hay && !completa)
            .accessibilityLabel(Text("Ventana de lo que está al aire. Toque para agrandarla."))
        }
        .ignoresSafeArea()
    }

    /// Botón 🎧: prende o apaga el retorno (sin transmitir).
    private func alternarRetorno() {
        if retorno.activo { retorno.apagar(); return }
        gestor.recalcular()
        guard ReglasRetorno.permitido(gestor.estado) else {
            motor.aviso = tx("El retorno (escuchar al productor y ver lo que está al aire) viene con el plan Completo o el Pase de 24 horas.")
            return
        }
        if ReglasRetorno.problema(ajustes.retornoUrl) != nil {
            motor.aviso = tx("Primero escriba la dirección SRT del retorno en Ajustes → Retorno.")
            return
        }
        vistaRetorno = .chica
        retorno.prender(ajustes.retornoUrl, conImagen: ajustes.retornoConImagen)
    }

    private var textoRestante: String {
        guard let r = motor.restanteGratis else { return "" }
        return tx(" · gratis: quedan %ld:%02ld", r / 60, r % 60)
    }

    private var etiquetaEstado: some View {
        HStack(spacing: 6) {
            Circle().fill(motor.enVivo ? Color.red : (motor.conectando ? Color.orange : Color.gray)).frame(width: 10, height: 10)
            Text(motor.enVivo ? tx("EN VIVO %@%@", motor.tiempoTexto, textoRestante) : (motor.conectando ? tx("Conectando...") : tx("Listo")))
                .font(.subheadline.bold())
        }
        .padding(8).background(.black.opacity(0.5)).cornerRadius(8)
    }

    private func botonRedondo(_ icono: String, _ nombre: LocalizedStringKey, _ accion: @escaping () -> Void) -> some View {
        Button(action: accion) {
            Image(systemName: icono).font(.title2).frame(width: 52, height: 52)
                .background(.black.opacity(0.5)).clipShape(Circle())
        }
        .accessibilityLabel(nombre)
    }
}

struct PantallaAjustes: View {
    @EnvironmentObject var ajustes: Ajustes
    @EnvironmentObject var gestor: GestorLicencia
    @Environment(\.dismiss) private var cerrar
    @State private var editando: Conexion?

    var body: some View {
        NavigationStack {
            Form {
                SeccionLicencia()
                Section("Conexiones") {
                    ForEach(ajustes.conexiones) { c in
                        HStack {
                            Image(systemName: ajustes.conexionActiva?.id == c.id ? "largecircle.fill.circle" : "circle")
                                .onTapGesture { ajustes.activa = c.id }
                            VStack(alignment: .leading) {
                                Text(c.nombre).bold()
                                Text("\(c.tipoVisible) · \(c.url)").font(.caption).foregroundColor(.secondary).lineLimit(1)
                            }
                            Spacer()
                            Button("Editar") { editando = c }.buttonStyle(.borderless)
                        }
                    }
                    .onDelete { ajustes.conexiones.remove(atOffsets: $0) }
                    Button("Agregar conexión") {
                        editando = Conexion(nombre: tx("Conexión %ld", ajustes.conexiones.count + 1), url: "srt://")
                    }
                    // Con botón propio: si hay que escribir omt:// a mano, nadie lo encuentra.
                    Button("Agregar OMT (vMix en la misma red)") {
                        editando = Conexion(nombre: "OMT", url: "omt://Camara1")
                    }
                    Button("Agregar NDI® (vMix, OBS o TriCaster en la misma red)") {
                        editando = Conexion(nombre: "NDI", url: "ndi://Camara1")
                    }
                    AvisoNdi()
                }
                Section("Video") {
                    Picker("Resolución", selection: $ajustes.resolucion) {
                        ForEach(Resolucion.allCases) { Text($0.rawValue).tag($0) }
                    }
                    if ajustes.resolucion == .p1080,
                       gestor.limites(tipoConexion: ajustes.conexionActiva?.tipo ?? "RTMP").maxResolucion == .p720 {
                        Text("La versión gratis transmite en 720p. Con un plan sale en 1080p.")
                            .font(.footnote).foregroundColor(.orange)
                    }
                    Picker("Cuadros por segundo", selection: $ajustes.fps) {
                        ForEach([24, 25, 30, 50, 60], id: \.self) { Text("\($0)").tag($0) }
                    }
                    VStack(alignment: .leading) {
                        Text("Calidad (bitrate): \(Int(ajustes.bitrateKbps)) kbps")
                        Slider(value: $ajustes.bitrateKbps, in: 500...12000, step: 250)
                    }
                    if ajustes.conexionActiva?.tipo == "OMT" {
                        Text("Este control no cambia el OMT: su calidad se elige al editar la conexión.")
                            .font(.footnote).foregroundColor(.secondary)
                    }
                    if ajustes.conexionActiva?.tipo == "NDI" {
                        Text("NDI® sale siempre en 720p y este control no lo cambia.")
                            .font(.footnote).foregroundColor(.secondary)
                    }
                }
                SeccionRetorno()
                Section("Ayuda") {
                    Text("El video va directo de este celular a su destino (YouTube, Facebook, vMix, OBS...). No pasa por servidores de Tukán.")
                        .font(.footnote)
                    Text("También puede cargar la configuración con un enlace tubroadcast://set/v1?... o larix://set/v1?...")
                        .font(.footnote)
                }
            }
            .navigationTitle("Ajustes")
            .toolbar { Button("Listo") { cerrar() } }
            .sheet(item: $editando) { c in
                EditorConexion(conexion: c) { nueva in
                    if let i = ajustes.conexiones.firstIndex(where: { $0.id == nueva.id }) {
                        ajustes.conexiones[i] = nueva
                    } else {
                        ajustes.conexiones.append(nueva)
                        if ajustes.activa == nil { ajustes.activa = nueva.id }
                    }
                }
            }
        }
    }
}

/// Ajustes → Retorno: la salida SRT de vMix para escuchar al productor y ver lo que está al aire.
struct SeccionRetorno: View {
    @EnvironmentObject var ajustes: Ajustes
    @EnvironmentObject var gestor: GestorLicencia

    var body: some View {
        Section("Retorno (escuchar al productor y ver lo que está al aire)") {
            TextField("Dirección SRT del retorno (srt://)", text: $ajustes.retornoUrl)
                .textInputAutocapitalization(.never).autocorrectionDisabled().keyboardType(.URL)
            Toggle("Ver la imagen al aire", isOn: $ajustes.retornoConImagen)
            if !ajustes.retornoUrl.isEmpty, let p = ReglasRetorno.problema(ajustes.retornoUrl) {
                Text(p).foregroundColor(.orange).font(.footnote)
            }
            Text("En vMix: Ajustes → Outputs → SRT (Caller) a su servidor. Aquí ponga la dirección de salida, por ejemplo srt://203.0.113.10:7020?latency=800. Luego toque el botón de audífonos en la cámara. Use audífonos para que su micrófono no capte el retorno.")
                .font(.footnote).foregroundColor(.secondary)
            if !ReglasRetorno.permitido(gestor.estado) {
                Text("El retorno viene con el plan Completo o el Pase de 24 horas.")
                    .font(.footnote).foregroundColor(.orange)
            }
        }
    }
}

/// Luz AL AIRE (rojo) o PREVIO (verde): lo que vMix tiene puesto con esta cámara.
struct LuzTally: View {
    let alAire: Bool
    let enPrevio: Bool

    var body: some View {
        if alAire || enPrevio {
            Text(alAire ? tx("AL AIRE") : tx("PREVIO"))
                .font(.title2.bold()).padding(.horizontal, 18).padding(.vertical, 6)
                .background(alAire ? Color.red : Color.green).cornerRadius(8)
        }
    }
}

/// En la cámara, al transmitir por NDI: luz de tally, cuántos lo reciben y cómo encontrarlo.
struct PanelNdi: View {
    let ndi: VistaNdi

    var body: some View {
        VStack(spacing: 6) {
            LuzTally(alAire: ndi.alAire, enPrevio: ndi.enPrevio)
            Group {
                if ndi.receptores == 0 {
                    Text(tx("NDI® «%@»: búscalo en vMix: Add Input → NDI / OMT / Desktop Capture (misma red Wi-Fi)", ndi.fuente))
                    Text("Si no aparece, permita «Red local» en Ajustes del iPhone → TuBroadcast.").font(.caption)
                } else {
                    Text(ndi.receptores == 1 ? tx("NDI® «%@»: 1 receptor", ndi.fuente) : tx("NDI® «%@»: %ld receptores", ndi.fuente, ndi.receptores))
                }
            }
            .multilineTextAlignment(.center)
        }
        .font(.footnote.bold()).padding(8)
        .background(.black.opacity(0.5)).cornerRadius(8)
        .padding(.horizontal)
    }
}

/// Nota de marca y enlace que NDI pide junto a cada lugar donde se elige o se menciona.
struct AvisoNdi: View {
    /// En la pantalla de planes va sin enlace: Apple no quiere salidas a páginas web donde se compra.
    var conEnlace = true

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: ReglasNdi.marca)
            if conEnlace { Link(destination: ReglasNdi.web) { Text(verbatim: "ndi.video") } }
        }
        .font(.caption2).foregroundColor(.secondary)
    }
}

/// Editor de conexión, tipo NDI: qué es y cómo encontrarlo.
struct SeccionNdi: View {
    /// Licencias de terceros que trae el SDK (solo si esta compilación lo incluye).
    private var licencias: String? {
        Bundle.main.url(forResource: "libndi_licenses", withExtension: "txt")
            .flatMap { try? Data(contentsOf: $0) }.map { String(decoding: $0, as: UTF8.self) }
    }

    var body: some View {
        if !FabricaNdi.real.disponible() {
            Text(ReglasNdi.avisoSinNdi).foregroundColor(.orange).font(.footnote)
        }
        Text("NDI® manda el video a vMix, OBS o TriCaster por la misma red Wi-Fi, casi sin retraso y hasta 720p. Después de ndi:// va el nombre con el que aparece, por ejemplo ndi://Camara1; si usa varios iPhone, ponga uno distinto a cada uno. En vMix: Add Input → NDI / OMT / Desktop Capture. Pesa mucho: use Wi-Fi de 5 GHz, cerca del router.")
            .font(.caption).foregroundColor(.secondary)
        AvisoNdi()
        if let licencias {
            NavigationLink("Licencias de terceros de NDI®") {
                ScrollView { Text(verbatim: licencias).font(.caption2).padding() }
            }
            .font(.footnote)
        }
    }
}

/// En la cámara, al transmitir por OMT: luz de tally, cuántos lo reciben y cómo encontrarlo en vMix.
struct PanelOmt: View {
    let omt: VistaOmt

    var body: some View {
        VStack(spacing: 6) {
            LuzTally(alAire: omt.alAire, enPrevio: omt.enPrevio)
            Group {
                if omt.receptores == 0 {
                    Text(tx("OMT «%@»: búscalo en vMix: Add Input → NDI / OMT / Desktop Capture (misma red Wi-Fi)", omt.fuente))
                } else {
                    Text(omt.receptores == 1 ? tx("OMT «%@»: 1 receptor", omt.fuente) : tx("OMT «%@»: %ld receptores", omt.fuente, omt.receptores))
                }
                if omt.receptores == 0, let d = omt.direccionDirecta {
                    Text(tx("Si no aparece, use la dirección directa: %@", d)).font(.caption)
                }
                if let p = omt.problema { Text(p).foregroundColor(.orange).font(.caption) }
            }
            .multilineTextAlignment(.center)
        }
        .font(.footnote.bold()).padding(8)
        .background(.black.opacity(0.5)).cornerRadius(8)
        .padding(.horizontal)
    }
}

/// Editor de conexión, tipo OMT: qué es y con qué calidad sale.
struct SeccionOmt: View {
    @Binding var url: String

    private var calidad: Binding<CalidadOmt> {
        Binding(get: { ReglasOmt.calidad(url: url) }, set: { url = ReglasOmt.conCalidad(url: url, $0) })
    }

    var body: some View {
        Text("OMT manda el video a vMix u OBS por la misma red Wi-Fi, casi sin retraso. Después de omt:// va el nombre con el que aparece, por ejemplo omt://Camara1. En vMix: Add Input → NDI / OMT / Desktop Capture.")
            .font(.caption).foregroundColor(.secondary)
        Picker("Calidad OMT", selection: calidad) {
            ForEach(CalidadOmt.allCases) { Text($0.titulo).tag($0) }
        }
        Text(tx("Peso aproximado a 30 cuadros: %ld Mbps en 720p y %ld Mbps en 1080p. Use Wi-Fi de 5 GHz, cerca del router.",
                calidad.wrappedValue.mbps.p720, calidad.wrappedValue.mbps.p1080))
            .font(.caption).foregroundColor(.secondary)
    }
}

struct EditorConexion: View {
    @State var conexion: Conexion
    var guardar: (Conexion) -> Void
    @Environment(\.dismiss) private var cerrar

    var body: some View {
        NavigationStack {
            Form {
                TextField("Nombre", text: $conexion.nombre)
                TextField("Dirección (rtmp://, rtmps://, srt://, omt:// o ndi://)", text: $conexion.url)
                    .textInputAutocapitalization(.never).autocorrectionDisabled().keyboardType(.URL)
                if conexion.tipo.hasPrefix("RTMP") {
                    SecureField("Clave de transmisión (stream key)", text: $conexion.clave)
                }
                if conexion.tipo == "SRT" {
                    Text("Ejemplo SRT: srt://servidor:9000?streamid=camara1&latency=200&passphrase=clave123")
                        .font(.caption).foregroundColor(.secondary)
                }
                if conexion.tipo == "OMT" { SeccionOmt(url: $conexion.url) }
                if conexion.tipo == "NDI" { SeccionNdi() }
                if let p = conexion.problema {
                    Text(p).foregroundColor(.orange).font(.footnote)
                }
            }
            .navigationTitle("Conexión")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { cerrar() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") { guardar(conexion); cerrar() }.disabled(conexion.problema != nil)
                }
            }
        }
    }
}

/// Deja una nota para la prueba automatica del simulador (Documents/prueba_carga.txt).
enum Prueba {
    static func anotar(_ texto: String) {
        guard let carpeta = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let archivo = carpeta.appendingPathComponent("prueba_carga.txt")
        try? (texto + "\n").write(to: archivo, atomically: true, encoding: .utf8)
    }
}


#if targetEnvironment(simulator)
/// Fondo de ejemplo para el simulador (luces de escenario), porque no hay camara.
struct FondoSimulador: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.05, green: 0.06, blue: 0.16),
                                    Color(red: 0.22, green: 0.10, blue: 0.35),
                                    Color(red: 0.85, green: 0.38, blue: 0.12)],
                           startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [Color.white.opacity(0.35), .clear], center: .init(x: 0.3, y: 0.35),
                           startRadius: 5, endRadius: 260)
            RadialGradient(colors: [Color.yellow.opacity(0.25), .clear], center: .init(x: 0.75, y: 0.25),
                           startRadius: 5, endRadius: 220)
        }
    }
}
#endif
