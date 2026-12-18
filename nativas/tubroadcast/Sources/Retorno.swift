// Retorno (como vMix Call): el camarógrafo escucha al productor y ve lo que está al aire.
// vMix (u OBS) manda su salida por SRT (Program + audio del Bus) y este iPhone la recibe como Caller.
// Igual que Android (app/.../motor/Retorno.kt): el retorno se prende aparte de la transmisión con el botón 🎧,
// la imagen se esconde sola si deja de llegar video y la ventanita cambia de tamaño al tocarla.
import AVFoundation
import CoreMedia
import HaishinKit
import SwiftUI

/// Cómo se ve la imagen al aire, como en una videollamada.
enum VistaRetorno: Int, CaseIterable, Equatable {
    /// Ventanita chica arriba a la derecha.
    case chica = 0
    /// Ventana grande.
    case grande = 1
    /// Lo que está al aire a pantalla completa y la cámara propia chiquita en una esquina.
    case completa = 2

    /// Al tocar la ventana: chica → grande → pantalla completa → chica.
    var siguiente: VistaRetorno { VistaRetorno(rawValue: (rawValue + 1) % 3) ?? .chica }

    /// Ancho de la ventana del retorno según el ancho de la pantalla (en completa ocupa todo).
    func ancho(pantalla: CGFloat, horizontal: Bool) -> CGFloat {
        switch self {
        case .chica: return min(pantalla * 0.45, horizontal ? 260 : 200)
        case .grande: return pantalla * (horizontal ? 0.55 : 0.72)
        case .completa: return pantalla
        }
    }
}

/// Decide si la imagen del retorno sigue viva (se esconde si no llega video en 3 segundos).
struct VigiaImagen: Equatable {
    static let maxSinCuadros: TimeInterval = 3
    var ultimoCuadro: Date?

    mutating func llegoCuadro(_ ahora: Date) { ultimoCuadro = ahora }
    mutating func reiniciar() { ultimoCuadro = nil }

    func hayImagen(_ ahora: Date) -> Bool {
        guard let ultimoCuadro else { return false }
        return ahora.timeIntervalSince(ultimoCuadro) < Self.maxSinCuadros
    }
}

/// Reglas del retorno que no dependen de la red (se prueban sin Mac ni vMix).
enum ReglasRetorno {
    /// El retorno solo va por SRT (es lo que tiene vMix sin vMix Call).
    static func problema(_ url: String) -> String? {
        let texto = url.trimmingCharacters(in: .whitespacesAndNewlines)
        if texto.isEmpty { return tx("Escriba la dirección SRT del retorno (ejemplo: srt://149.56.111.193:7020).") }
        guard texto.lowercased().hasPrefix("srt://") else { return tx("El retorno debe empezar con srt://") }
        guard let u = URL(string: texto), let host = u.host, !host.isEmpty else {
            return tx("La dirección no tiene servidor (ejemplo: srt://192.168.1.10:9000).")
        }
        if u.port == nil { return tx("En SRT falta el puerto (ejemplo: srt://servidor:9000).") }
        return nil
    }

    /// El retorno viene con el plan que trae SRT (Completo o Pase 24 h) o con el módulo «retorno».
    static func permitido(_ estado: EstadoLicencia) -> Bool {
        guard let l = estado.licencia else { return false }
        return l.tiene(Modulo.retorno) || l.tiene(Modulo.srt)
    }
}

/// Recibe el retorno SRT: audio por el parlante o audífonos y video en su propia ventana.
@MainActor
final class ReceptorRetorno: ObservableObject {
    enum Estado: Equatable { case apagado, conectando, conectado, reintentando }

    @Published private(set) var estado: Estado = .apagado
    /// Tamaño del video que llega (nil = todavía no hay imagen o se cortó).
    @Published private(set) var imagen: CGSize?
    @Published var aviso: String?

    var activo: Bool { estado != .apagado }

    private var sesion: (any StreamSession)?
    private var vista: MTHKView?
    private let detector = DetectorCuadros()
    private var reproductor: AudioPlayer?
    private var tareas: [Task<Void, Never>] = []
    private var vigia = VigiaImagen()
    private var revisor: Timer?
    private var apagando = false

    /// Prende el retorno con la dirección SRT (sin transmitir).
    /// Si no conecta o se corta (vMix apagado, el servidor SRT todavía no abre el puerto, cambio de red),
    /// vuelve a intentar cada 3 segundos hasta que se apague con el botón 🎧.
    func prender(_ direccion: String, conImagen: Bool) {
        if let p = ReglasRetorno.problema(direccion) { aviso = p; return }
        guard let u = URL(string: direccion.trimmingCharacters(in: .whitespacesAndNewlines)) else { return }
        Task {
            await apagarSesion()
            estado = .conectando
            Permisos.prepararAudio()
            do {
                guard let s = try await StreamSessionBuilderFactory.shared.make(u).setMode(.playback).build() else {
                    aviso = tx("No se pudo preparar el retorno.")
                    estado = .apagado
                    return
                }
                sesion = s
                await s.setMaxRetryCount(0)
                if conImagen, let vista { await s.stream.addOutput(vista) }
                detector.alCuadro = { [weak self] tamano in
                    Task { @MainActor in self?.llegoCuadro(tamano) }
                }
                await s.stream.addOutput(detector)
                let r = AudioPlayer(audioEngine: AVAudioEngine())
                reproductor = r
                await s.stream.attachAudioPlayer(r)
                tareas.append(Task { [weak self] in
                    for await e in await s.readyState {
                        self?.cambio(e)
                    }
                })
                empezarRevisor()
                conectar(s)
            } catch {
                aviso = tx("No se pudo conectar el retorno: %@", error.localizedDescription)
                await apagarSesion()
            }
        }
    }

    /// Conecta (o reconecta) la sesión; si falla, espera 3 s y vuelve a intentar.
    private func conectar(_ s: any StreamSession) {
        tareas.append(Task { [weak self] in
            var primera = true
            while !Task.isCancelled {
                guard let self, esLaMisma(self.sesion, s) else { return }
                if !primera {
                    try? await Task.sleep(nanoseconds: 3_000_000_000)
                    guard !Task.isCancelled, esLaMisma(self.sesion, s) else { return }
                    self.estado = .reintentando
                }
                primera = false
                do {
                    try await s.connect { [weak self] in
                        Task { @MainActor in self?.seCorto(s) }
                    }
                    // Si lo apagaron mientras conectaba, se cierra para que no quede sonando.
                    if !esLaMisma(self.sesion, s) { try? await s.close() }
                    return
                } catch {
                    self.vigia.reiniciar(); self.imagen = nil
                    if self.estado != .apagado { self.estado = .reintentando }
                }
            }
        })
    }

    /// Se cortó la señal: esconde la imagen y vuelve a conectar.
    private func seCorto(_ s: any StreamSession) {
        guard !apagando, esLaMisma(sesion, s) else { return }
        estado = .reintentando
        vigia.reiniciar(); imagen = nil
        conectar(s)
    }

    func apagar() {
        Task { await apagarSesion() }
    }

    private func apagarSesion() async {
        apagando = true
        defer { apagando = false }
        revisor?.invalidate(); revisor = nil
        detector.alCuadro = nil
        tareas.forEach { $0.cancel() }
        tareas.removeAll()
        if let s = sesion {
            if let vista { await s.stream.removeOutput(vista) }
            await s.stream.removeOutput(detector)
            await s.stream.attachAudioPlayer(nil)
            try? await s.close()
        }
        sesion = nil
        reproductor = nil
        vigia.reiniciar()
        imagen = nil
        estado = .apagado
    }

    private func cambio(_ e: StreamSessionReadyState) {
        guard !apagando, sesion != nil else { return }
        switch e {
        case .open: estado = .conectado
        case .connecting: estado = estado == .conectado ? .reintentando : .conectando
        default: break
        }
    }

    private func llegoCuadro(_ tamano: CGSize) {
        guard sesion != nil else { return }
        vigia.llegoCuadro(Date())
        if imagen != tamano { imagen = tamano }
    }

    private func empezarRevisor() {
        revisor?.invalidate()
        revisor = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.revisarImagen() }
        }
    }

    /// Si dejó de llegar video, esconde la ventana (para no dejar congelado el último cuadro).
    private func revisarImagen() {
        if imagen != nil && !vigia.hayImagen(Date()) { imagen = nil }
    }

    /// Texto corto del estado para la pantalla.
    var textoEstado: String {
        switch estado {
        case .apagado: return tx("Retorno apagado")
        case .conectando: return tx("Conectando el retorno...")
        case .conectado: return imagen == nil ? tx("Retorno: solo audio") : tx("AL AIRE")
        case .reintentando: return tx("Retorno cortado, reintentando...")
        }
    }
}

extension ReceptorRetorno: MTHKViewRepresentable.PreviewSource {
    nonisolated func connect(to view: MTHKView) {
        Task { @MainActor in
            if let vieja = self.vista, vieja !== view, let s = self.sesion { await s.stream.removeOutput(vieja) }
            self.vista = view
            if let s = self.sesion { await s.stream.addOutput(view) }
        }
    }
}

/// true si las dos son la misma sesión (para no hacer caso a una sesión vieja).
func esLaMisma(_ a: (any StreamSession)?, _ b: any StreamSession) -> Bool {
    guard let a else { return false }
    return ObjectIdentifier(a as AnyObject) == ObjectIdentifier(b as AnyObject)
}

/// Cuenta los cuadros de video que llegan (para saber si hay imagen y de qué tamaño).
final class DetectorCuadros: StreamOutput, @unchecked Sendable {
    private let candado = NSLock()
    private var _alCuadro: (@Sendable (CGSize) -> Void)?
    private var ultimoAviso = Date.distantPast

    var alCuadro: (@Sendable (CGSize) -> Void)? {
        get { candado.lock(); defer { candado.unlock() }; return _alCuadro }
        set { candado.lock(); _alCuadro = newValue; candado.unlock() }
    }

    func stream(_ stream: some StreamConvertible, didOutput audio: AVAudioBuffer, when: AVAudioTime) {}

    func stream(_ stream: some StreamConvertible, didOutput video: CMSampleBuffer) {
        // Basta avisar 4 veces por segundo.
        candado.lock()
        let ahora = Date()
        let toca = ahora.timeIntervalSince(ultimoAviso) >= 0.25
        if toca { ultimoAviso = ahora }
        let aviso = _alCuadro
        candado.unlock()
        guard toca, let aviso else { return }
        var tamano = CGSize(width: 16, height: 9)
        if let f = CMSampleBufferGetFormatDescription(video) {
            let d = CMVideoFormatDescriptionGetDimensions(f)
            if d.width > 0 && d.height > 0 { tamano = CGSize(width: Int(d.width), height: Int(d.height)) }
        }
        aviso(tamano)
    }
}
