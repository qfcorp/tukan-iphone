import AVFoundation
import HaishinKit
import SwiftUI
import UIKit
import VideoToolbox

/// Camara + microfono -> codificador -> destino (RTMP/RTMPS/SRT), con HaishinKit.
/// OMT y NDI® (misma red) no usan sesión de HaishinKit: van por SalidaRed, pero comparten estado, límites y marca de agua.
@MainActor
final class Motor: ObservableObject {
    @Published private(set) var estado: StreamSessionReadyState = .closed
    @Published private(set) var camaraLista = false
    @Published private(set) var frontal = false
    @Published private(set) var silencio = false
    @Published private(set) var linterna = false
    @Published private(set) var kbps = 0
    @Published private(set) var segundos = 0
    @Published var aviso: String?
    /// Límites de la transmisión en curso (versión gratis: 720p, marca de agua y 5 minutos).
    @Published private(set) var limitesActuales: Limites = .sinLimites
    /// Segundos que le quedan a una transmisión gratis (nil = sin tope).
    @Published private(set) var restanteGratis: Int?
    /// Reloj de la app (en las pruebas se usa uno falso).
    var reloj: Reloj = RelojSistema()
    private var limiteTiempo: LimiteTiempo?
    static let idMarcaDeAgua = "marca-tubroadcast"

    private var mixer = MediaMixer()
    private var sesion: (any StreamSession)?
    /// Transmisión OMT en curso: receptores, tally y dirección (nil si no se transmite por OMT).
    @Published private(set) var omt: VistaOmt?
    /// Transmisión NDI en curso (nil si no se transmite por NDI).
    @Published private(set) var ndi: VistaNdi?
    var fabricaNdi: FabricaNdi = .real
    /// Salida de red local en curso (SalidaOmt o SalidaNdi).
    private var salidaRed: SalidaRed?
    private var anuncioOmt: AnuncioOmt?
    private var bytesOmt: (total: Int64, cuando: TimeInterval) = (0, 0)
    /// Cada «empezar» o «parar» toma un número nuevo: si al terminar una espera ya no es el último, no sigue.
    private var turno = 0
    /// Tamaño del video con marca de agua (nil = sin marca) y el último pedido en marcha.
    private var marcaPedida: CGSize?
    private var tareaMarca: Task<Void, Never>?
    /// NDI ya se volvió a anunciar una vez en esta transmisión (ver volverAPrimerPlano).
    private var ndiReanunciado = false
    /// El último «parar» en marcha: el siguiente «empezar» lo espera.
    private var cierre: Task<Void, Never>?
    private var vista: MTHKView?
    private var tareas: [Task<Void, Never>] = []
    private var temporizador: Timer?
    private var cerrando = false
    private var inicio: Date?

    var enVivo: Bool { estado == .open }
    var conectando: Bool { estado == .connecting }

    private var prendiendo = false
    /// Tamaño con el que se quiere capturar (el de lo que sale) y el que de verdad usa la cámara.
    private var capturaPedida: Resolucion = .p720
    private(set) var captura: Resolucion = .p720

    /// Prende la camara y el microfono (sin transmitir todavia).
    /// Primero pide los permisos; la camara y el microfono se conectan por separado
    /// para que si uno falla el otro siga, y el aviso dice cual fallo y por que.
    func prenderCamara(_ ajustes: Ajustes) async {
        guard !prendiendo else { return }
        prendiendo = true
        defer { prendiendo = false }
        let posicion: AVCaptureDevice.Position = frontal ? .front : .back
        let camara = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: posicion)
        var problemas: [String] = []
        var camaraFallo = false
        #if !targetEnvironment(simulator)
        let conCamara = await Permisos.conceder(.video)
        let conMicro = await Permisos.conceder(.audio)
        if !conCamara { aviso = Permisos.avisoSinCamara }
        else if !conMicro { aviso = Permisos.avisoSinMicrofono }
        #else
        let conCamara = true, conMicro = true
        #endif
        Permisos.prepararAudio()
        if conCamara {
            if captura == .p1080, let camara, !camara.supportsSessionPreset(.hd1920x1080) {
                await mixer.setSessionPreset(.hd1280x720)   // si no, la sesión no aceptaría esta cámara
                captura = .p720
            }
            do {
                try await mixer.attachVideo(camara) { unidad in
                    unidad.isVideoMirrored = posicion == .front
                }
                if let camara { await ajustarCaptura(camara, fps: ajustes.fps) }
            } catch {
                camaraFallo = true
                problemas.append(tx("cámara: %@", Permisos.detalle(error)))
            }
        }
        if conMicro {
            do {
                try await mixer.attachAudio(AVCaptureDevice.default(for: .audio))
            } catch {
                problemas.append(tx("micrófono: %@", Permisos.detalle(error)))
            }
        }
        if !problemas.isEmpty, aviso == nil {
            aviso = tx("No se pudo abrir %@", problemas.joined(separator: " · "))
        }
        await mixer.startRunning()
        if let vista { await mixer.addOutput(vista) }
        camaraLista = conCamara && camara != nil && !camaraFallo
        // Si mientras arrancaba se empezó a transmitir en otro tamaño, se ajusta ahora (antes la cámara no estaba lista).
        if camaraLista, let camara, capturaPedida != captura { await ajustarCaptura(camara, fps: ajustes.fps) }
        #if !targetEnvironment(simulator)
        if camara == nil, aviso == nil { aviso = tx("Este equipo no tiene cámara disponible.") }
        #endif
    }

    /// La cámara captura en 1080p solo si la transmisión sale en 1080p (HaishinKit captura en 720p si no se le dice nada,
    /// y entonces «1080p» era una ampliación). Si la cámara no da 1080p a esos cuadros por segundo, se queda en 720p.
    /// Se llama siempre después de conectar la cámara: se mira el formato que de verdad tiene, porque al pedir 50 o 60 cuadros
    /// HaishinKit pone el formato a mano, la sesión queda en «inputPriority» y la cámara siguiente entraría con su tamaño de fábrica.
    private func ajustarCaptura(_ camara: AVCaptureDevice, fps: Int) async {
        let nueva = Motor.capturaPosible(pedida: capturaPedida, admite1080: Motor.admite1080(camara, fps: fps))
        captura = nueva
        let preset: AVCaptureSession.Preset = nueva == .p1080 ? .hd1920x1080 : .hd1280x720
        await mixer.setSessionPreset(preset)   // no hace nada si HaishinKit cree que ya está
        let d = CMVideoFormatDescriptionGetDimensions(camara.activeFormat.formatDescription)
        if d.width != Int32(nueva.tamano.width) || d.height != Int32(nueva.tamano.height) {
            await mixer.configuration { sesion in
                if sesion.canSetSessionPreset(preset) { sesion.sessionPreset = preset }
            }
        }
        // Siempre: pudo cambiar en Ajustes, o iOS volver a los cuadros de fábrica al cambiar el tamaño.
        try? await mixer.setFrameRate(Float64(fps))
        // Con marca de agua, lo anterior solo cambia el ritmo del mezclador: la cámara va aparte.
        try? await mixer.configuration(video: 0) { try $0.setFrameRate(Float64(fps)) }
    }

    nonisolated static func capturaPosible(pedida: Resolucion, admite1080: Bool) -> Resolucion {
        pedida == .p1080 && admite1080 ? .p1080 : .p720
    }

    private static func admite1080(_ camara: AVCaptureDevice, fps: Int) -> Bool {
        camara.supportsSessionPreset(.hd1920x1080) && camara.formats.contains { f in
            let d = CMVideoFormatDescriptionGetDimensions(f.formatDescription)
            return d.width == 1920 && d.height == 1080 && f.videoSupportedFrameRateRanges.contains { $0.maxFrameRate >= Double(fps) }
        }
    }

    /// Antes de salir en vivo: la cámara pasa al tamaño de lo que va a salir.
    private func prepararCaptura(_ resolucion: Resolucion, fps: Int) async {
        capturaPedida = resolucion
        guard camaraLista, let camara = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: frontal ? .front : .back)
        else { return }
        await ajustarCaptura(camara, fps: fps)
    }

    func cambiarCamara(_ ajustes: Ajustes) {
        frontal.toggle()
        Task { await prenderCamara(ajustes) }
    }

    func alternarSilencio() {
        silencio.toggle()
        let callado = silencio
        Task {
            var s = await mixer.audioMixerSettings
            var pista = s.tracks[0] ?? .init()
            pista.isMuted = callado
            s.tracks[0] = pista
            await mixer.setAudioMixerSettings(s)
        }
    }

    func alternarLinterna() {
        linterna.toggle()
        let prender = linterna
        Task { await mixer.setTorchEnabled(prender) }
    }

    /// Empieza a transmitir a la conexion activa, con los limites de la licencia (gratis o plan).
    func transmitir(_ ajustes: Ajustes, limites: Limites) {
        guard let conexion = ajustes.conexionActiva else {
            aviso = tx("Primero agregue una conexión en Ajustes.")
            return
        }
        if let problema = conexion.problema { aviso = problema; return }
        guard let url = conexion.direccionFinal else { aviso = tx("La dirección no es válida."); return }
        let orientacion = Motor.orientacionActual()
        let vertical = orientacion == .portrait || orientacion == .portraitUpsideDown
        let esNdi = conexion.tipo == "NDI"
        if esNdi && !fabricaNdi.disponible() { aviso = ReglasNdi.avisoSinNdi; return }
        let pedida = esNdi ? ReglasNdi.maxResolucion : ajustes.resolucion
        let resolucion = limites.resolucion(pedida: pedida)
        let tamano = limites.tamanoVideo(pedida: pedida, vertical: vertical)
        turno += 1
        let mio = turno
        if esNdi || conexion.tipo == "OMT" {
            transmitirRed(conexion, turno: mio, resolucion: resolucion, tamano: tamano, orientacion: orientacion, fps: ajustes.fps, limites: limites)
            return
        }
        Task {
            do {
                await cierre?.value
                guard turno == mio else { return }
                limitesActuales = limites
                await prepararCaptura(resolucion, fps: ajustes.fps)
                await mixer.setVideoOrientation(orientacion)
                guard turno == mio else { return }   // se paró mientras tanto: no volver a poner la marca
                await ponerMarcaDeAgua(limites.marcaDeAgua ? tamano : nil)
                guard let s = try await StreamSessionBuilderFactory.shared.make(url).setMode(.publish).build() else {
                    aviso = tx("No se pudo preparar la conexión %@.", conexion.tipo)
                    return
                }
                guard turno == mio else { return }
                sesion = s
                var video = await s.stream.videoSettings
                video.videoSize = tamano
                video.bitRate = Int(ajustes.bitrateKbps * 1000)
                video.profileLevel = kVTProfileLevel_H264_High_AutoLevel as String
                video.expectedFrameRate = Double(ajustes.fps)
                try await s.stream.setVideoSettings(video)
                await mixer.addOutput(s.stream)
                tareas.append(Task { [weak self] in
                    for await e in await s.readyState {
                        self?.cambioDeEstado(e)
                    }
                })
                try await s.connect { [weak self] in
                    Task { @MainActor in
                        guard let self, !self.cerrando, self.sesion != nil, self.aviso == nil else { return }
                        self.aviso = tx("Se cortó la conexión con el destino.")
                    }
                }
            } catch {
                guard turno == mio else { return }   // ya se paró a mano: «detener» hace la limpieza
                aviso = tx("No se pudo conectar: %@", error.localizedDescription)
                await detenerSesion()
            }
        }
    }

    /// OMT y NDI: abre la salida, se anuncia en la red y entrega los cuadros del mezclador al emisor.
    /// Queda «en vivo» apenas abre: los receptores (vMix, OBS) entran y salen cuando quieren.
    private func transmitirRed(_ conexion: Conexion, turno mio: Int, resolucion: Resolucion, tamano: CGSize,
                               orientacion: AVCaptureVideoOrientation, fps: Int, limites: Limites) {
        let esNdi = conexion.tipo == "NDI"
        Task {
            await cierre?.value
            guard turno == mio else { return }   // antes de cerrar nada: un pedido viejo no puede cortar al nuevo
            await cerrarRed()   // por si se tocó «empezar» dos veces
            guard turno == mio else { return }
            limitesActuales = limites
            cambioDeEstado(.connecting)
            let salida: SalidaRed = esNdi
                ? SalidaNdi(fuente: ReglasNdi.fuente(url: conexion.url, nombreConexion: conexion.nombre), tamano: tamano, fps: fps, fabrica: fabricaNdi)
                : SalidaOmt(fuente: ReglasOmt.fuente(url: conexion.url, nombreConexion: conexion.nombre),
                            calidad: ReglasOmt.calidad(url: conexion.url), tamano: tamano, fps: fps)
            salidaRed = salida
            let puerto = await salida.abrir()
            guard turno == mio, salidaRed === salida else { await salida.cerrar(); return }
            guard let puerto else {
                aviso = Motor.avisoNoAbre(salida)
                await detenerSesion()
                return
            }
            await prepararCaptura(resolucion, fps: fps)
            await mixer.setVideoOrientation(orientacion)
            // Se paró mientras tanto: no volver a poner la marca.
            guard turno == mio, salidaRed === salida else { await salida.cerrar(); return }
            await ponerMarcaDeAgua(limites.marcaDeAgua ? tamano : nil)
            await mixer.addOutput(salida)
            guard turno == mio, salidaRed === salida else {
                await mixer.removeOutput(salida)
                await salida.cerrar()
                return
            }
            if esNdi {
                ndiReanunciado = false
                ndi = VistaNdi(fuente: salida.fuente)   // NDI se anuncia solo
            } else {
                let anuncio = AnuncioOmt(equipo: UIDevice.current.name, fuente: salida.fuente)
                anuncio.publicar(puerto: puerto)
                anuncioOmt = anuncio
                bytesOmt = (0, ProcessInfo.processInfo.systemUptime)
                omt = VistaOmt(fuente: salida.fuente, puerto: puerto, ip: RedLocal.ip())
            }
            cambioDeEstado(.open)
        }
    }

    private static func avisoNoAbre(_ salida: SalidaRed) -> String {
        salida is SalidaNdi ? tx("No se pudo abrir la salida NDI® «%@». Pruebe con otro nombre.", salida.fuente)
            : tx("No se pudo abrir la salida OMT: no hay un puerto libre (6400 a 6600).")
    }

    /// Quita el anuncio, corta a los receptores y suelta el puerto.
    private func cerrarRed() async {
        anuncioOmt?.quitar()
        anuncioOmt = nil
        omt = nil
        ndi = nil
        guard let salida = salidaRed else { return }
        salidaRed = nil
        await mixer.removeOutput(salida)
        await salida.cerrar()
    }

    /// Cada segundo: receptores, tally (al aire / previo), velocidad y anuncio.
    private func revisarRed() async {
        guard let salida = salidaRed, omt != nil || ndi != nil else { return }
        let e = await salida.estado()
        guard salidaRed === salida else { return }
        if ndi != nil {
            let vista = VistaNdi(fuente: salida.fuente, receptores: e.receptores, alAire: e.alAire, enPrevio: e.enPrevio)
            if vista != ndi { ndi = vista }
            return
        }
        guard var vista = omt else { return }
        anuncioOmt?.revisar()
        vista.receptores = e.receptores
        vista.alAire = e.alAire
        vista.enPrevio = e.enPrevio
        vista.ip = RedLocal.ip()
        vista.problema = anuncioOmt?.problema
        if vista != omt { omt = vista }
        let ahora = ProcessInfo.processInfo.systemUptime
        if ahora - bytesOmt.cuando >= 0.5 {
            kbps = Int(Double(max(0, e.bytes - bytesOmt.total)) * 8 / 1000 / (ahora - bytesOmt.cuando))
            bytesOmt = (e.bytes, ahora)
        }
    }

    /// Al volver a la app: si iOS le quitó el puerto mientras estaba guardada, se abre otra vez y se anuncia de nuevo.
    func volverAPrimerPlano(trasSegundoPlano: Bool) {
        guard let salida = salidaRed, enVivo else { return }
        let anuncio = anuncioOmt
        let soloInactiva = anuncio == nil && !trasSegundoPlano
        Task {
            if soloInactiva {
                // La ventana del permiso «Red local» solo deja la app inactiva, y lo que NDI anunció antes de aceptarlo se perdió:
                // si nadie lo recibe se abre otra vez, una sola vez por transmisión (el Centro de control también pasa por aquí).
                guard !ndiReanunciado, await salida.estado().receptores == 0,
                      salidaRed === salida, !ndiReanunciado else { return }
                ndiReanunciado = true
            }
            let antes = omt?.puerto
            let puerto = await salida.revisarPuerto()
            guard salidaRed === salida, anuncioOmt === anuncio else { return }
            guard let puerto else {
                aviso = Motor.avisoNoAbre(salida)
                detener()
                return
            }
            guard let anuncio else { return }
            omt?.puerto = puerto
            if trasSegundoPlano || !anuncio.publicado || puerto != antes { anuncio.publicar(puerto: puerto) }
        }
    }

    func detener() {
        turno += 1
        let anterior = cierre
        cierre = Task {
            await anterior?.value
            await detenerSesion()
        }
    }

    private func detenerSesion() async {
        cerrando = true
        defer { cerrando = false }
        await cerrarRed()
        if let s = sesion {
            await mixer.removeOutput(s.stream)
            try? await s.close()
        }
        sesion = nil
        tareas.forEach { $0.cancel() }
        tareas.removeAll()
        cambioDeEstado(.closed)
        if marcaPedida != nil { await ponerMarcaDeAgua(nil) }
        limitesActuales = .sinLimites
    }

    /// Marca de agua «TuBroadcast» quemada en el video que sale (versión gratis).
    /// Para dibujarla, el mezclador pasa a modo «offscreen» (compone cámara + texto); con plan queda en «passthrough».
    /// Los pedidos van en fila y cada uno aplica lo último que se pidió: poner y quitar casi a la vez no se cruzan.
    /// - Parameter tamano: tamaño del video que sale; nil = quitarla.
    private func ponerMarcaDeAgua(_ tamano: CGSize?) async {
        marcaPedida = tamano
        let anterior = tareaMarca
        let tarea = Task {
            await anterior?.value
            await aplicarMarcaDeAgua()
        }
        tareaMarca = tarea
        await tarea.value
    }

    /// true si el mezclador está dibujando la marca (para las pruebas).
    func marcaPuesta() async -> Bool { await mixer.videoMixerSettings.mode == .offscreen }

    private func aplicarMarcaDeAgua() async {
        let activa = marcaPedida != nil
        let tamano = marcaPedida ?? .zero
        var mezcla = await mixer.videoMixerSettings
        mezcla.mode = activa ? .offscreen : .passthrough
        await mixer.setVideoMixerSettings(mezcla)
        let mixer = self.mixer
        let id = Motor.idMarcaDeAgua
        await Task { @ScreenActor in
            if activa { await mixer.screen.size = tamano }
            if let marca = await mixer.screen.findById(id) {
                marca.isVisible = activa
                return
            }
            guard activa else { return }
            let texto = TextScreenObject(id: id)
            texto.string = Limites.textoMarca
            let m = Limites.medidasMarca(tamano)
            texto.attributes = [.font: UIFont.boldSystemFont(ofSize: m.alto),
                                .foregroundColor: UIColor.white.withAlphaComponent(0.8)]
            texto.horizontalAlignment = .right
            texto.verticalAlignment = .bottom
            texto.layoutMargin = .init(top: 0, left: 0, bottom: m.abajo, right: m.derecha)
            try? await mixer.screen.addChild(texto)
        }.value
    }

    /// Orientación de la pantalla para girar el video (vertical u horizontal).
    static func orientacionActual() -> AVCaptureVideoOrientation {
        let escena = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        switch escena?.effectiveGeometry.interfaceOrientation {
        case .landscapeLeft: return .landscapeLeft
        case .landscapeRight: return .landscapeRight
        case .portraitUpsideDown: return .portraitUpsideDown
        default: return .portrait
        }
    }

    private func cambioDeEstado(_ nuevo: StreamSessionReadyState) {
        estado = nuevo
        switch nuevo {
        case .open:
            UIApplication.shared.isIdleTimerDisabled = true
            empezarConteo(limites: limitesActuales)
            temporizador?.invalidate()
            temporizador = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
                Task { @MainActor in self?.tic() }
            }
        case .closed:
            UIApplication.shared.isIdleTimerDisabled = false
            temporizador?.invalidate(); temporizador = nil
            segundos = 0; kbps = 0
            limiteTiempo = nil; restanteGratis = nil
        default:
            break
        }
    }

    /// Empieza a contar el tiempo en vivo (y el tope de 5 minutos si es la versión gratis).
    func empezarConteo(limites: Limites) {
        limitesActuales = limites
        inicio = reloj.ahora()
        limiteTiempo = LimiteTiempo(inicio: reloj.ahora(), maxSegundos: limites.maxSegundos)
        restanteGratis = limites.maxSegundos
    }

    /// Cada segundo: actualiza el reloj en pantalla y corta la versión gratis a los 5 minutos.
    func tic() {
        let ahora = reloj.ahora()
        if let inicio { segundos = Int(ahora.timeIntervalSince(inicio)) }
        if let limiteTiempo {
            restanteGratis = limiteTiempo.restante(ahora)
            if limiteTiempo.debeCortar(ahora) { cortarPorLimiteGratis() }
        }
        if omt != nil || ndi != nil { Task { await revisarRed() } }
    }

    /// La versión gratis transmite hasta 5 minutos: se corta sola con un aviso claro.
    private func cortarPorLimiteGratis() {
        limiteTiempo = nil
        aviso = Limites.avisoCorte
        detener()
    }

    /// Estado para el latido con el panel.
    var estadisticas: Estadisticas {
        Estadisticas(transmitiendo: enVivo, bitrateKbps: kbps, segundosEnVivo: segundos,
                     camara: frontal ? "frontal" : "trasera", silenciado: silencio)
    }

    var tiempoTexto: String {
        String(format: "%02d:%02d:%02d", segundos / 3600, (segundos / 60) % 60, segundos % 60)
    }
}

extension Motor: MTHKViewRepresentable.PreviewSource {
    nonisolated func connect(to view: MTHKView) {
        Task { @MainActor in
            self.vista = view
            await self.mixer.addOutput(view)
        }
    }
}
