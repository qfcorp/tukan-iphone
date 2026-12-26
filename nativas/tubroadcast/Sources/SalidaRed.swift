// Lo común de las salidas de red local (OMT y NDI®): el iPhone aparece como cámara en vMix u OBS dentro de la misma red.
// Recibe los cuadros y el audio del mezclador de HaishinKit, los pasa al tamaño pedido en NV12 y los entrega a un emisor.
import AVFoundation
import CoreMedia
import HaishinKit
import UIKit
import VideoToolbox

// MARK: - Dirección omt://Nombre o ndi://Nombre

enum ReglasRed {
    static let maxNombre = 40
    static let nombrePorDefecto = "TuBroadcast"

    static func empieza(_ url: String, _ prefijo: String) -> Bool {
        url.trimmingCharacters(in: .whitespacesAndNewlines).lowercased().hasPrefix(prefijo)
    }

    /// Separa lo que va después del prefijo en (nombre tal como se escribió, parámetros).
    static func partes(_ url: String, prefijo: String) -> (nombre: String, consulta: String) {
        let limpio = url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard empieza(limpio, prefijo) else { return ("", "") }
        let resto = limpio.dropFirst(prefijo.count)
        guard let i = resto.firstIndex(of: "?") else { return (String(resto), "") }
        return (String(resto[..<i]), String(resto[resto.index(after: i)...]))
    }

    static func limpiar(_ texto: String) -> String {
        let sinControl = String(texto.unicodeScalars.filter { !CharacterSet.controlCharacters.contains($0) })
        let recortado = String(sinControl.trimmingCharacters(in: .whitespaces).prefix(maxNombre))
        return recortado.trimmingCharacters(in: .whitespaces)
    }

    /// Nombre de la fuente: lo que va después del prefijo; si está vacío, el nombre de la conexión; si no, «TuBroadcast».
    static func fuente(url: String, nombreConexion: String, prefijo: String) -> String {
        var nombre = partes(url, prefijo: prefijo).nombre
        nombre = nombre.removingPercentEncoding ?? nombre
        while nombre.hasSuffix("/") { nombre.removeLast() }
        for candidato in [nombre, nombreConexion] {
            let listo = limpiar(candidato)
            if !listo.isEmpty { return listo }
        }
        return nombrePorDefecto
    }

    /// Codifica espacios y tildes para que quepan en una dirección.
    static func codificar(_ nombre: String) -> String {
        var permitidos = CharacterSet.alphanumerics.intersection(CharacterSet(charactersIn: "\u{21}"..."\u{7E}"))
        permitidos.insert(charactersIn: "-._~")
        return nombre.addingPercentEncoding(withAllowedCharacters: permitidos) ?? ""
    }
}

/// Deja pasar solo los cuadros por segundo pedidos (la cámara o el mezclador pueden entregar más).
struct RitmoCuadros {
    private let periodo: Double
    private var siguiente: Double?

    init(fps: Int) { periodo = 1 / Double(max(fps, 1)) }

    mutating func toca(_ t: Double) -> Bool {
        guard let s = siguiente, abs(t - s) < 1 else {   // primer cuadro, o el reloj saltó
            siguiente = t + periodo
            return true
        }
        if t < s - periodo / 4 { return false }
        siguiente = t > s + periodo ? t + periodo : s + periodo
        return true
    }
}

// MARK: - Emisor

struct EstadoSalida: Equatable {
    var receptores = 0
    var alAire = false
    var enPrevio = false
    var bytes: Int64 = 0
}

/// Cuadro listo para mandar. La memoria solo vale mientras dura la llamada.
struct CuadroNV12 {
    var y: UnsafePointer<UInt8>
    var pasoY: Int
    var uv: UnsafePointer<UInt8>
    var pasoUV: Int
    var ancho: Int
    var alto: Int
}

/// Lo que cada protocolo hace con el video y el audio. SalidaRed lo llama siempre desde su cola.
protocol EmisorRed: AnyObject {
    /// Puerto TCP (0 si lo maneja el protocolo por su cuenta).
    var puerto: Int { get }
    /// false = nadie mira: no se convierte ni se comprime nada.
    var pideVideo: Bool { get }
    var pideAudio: Bool { get }
    func video(_ cuadro: CuadroNV12, fps: Int)
    /// Un puntero por canal, de ±1,0.
    func audio(_ canales: [UnsafePointer<Float>?], muestras: Int, hz: Int)
    /// Audio de 16 bits intercalado. false = no lo entiende: se convierte y va por `audio`.
    func audio16(_ intercalado: UnsafePointer<Int16>, muestras: Int, canales: Int, hz: Int) -> Bool
    func estado() -> EstadoSalida
    /// Después de esto no se vuelve a usar.
    func cerrar()
}

extension EmisorRed {
    func audio16(_ intercalado: UnsafePointer<Int16>, muestras: Int, canales: Int, hz: Int) -> Bool { false }
}

// MARK: - Salida del mezclador

/// Recibe el video y el audio del mezclador y los entrega al emisor (SalidaOmt o SalidaNdi).
/// Todo lo que toca al emisor pasa por una sola cola: así nunca se cierra mientras se está mandando algo.
class SalidaRed: MediaMixerOutput, @unchecked Sendable {
    let fuente: String
    let tamano: CGSize
    let fps: Int

    /// UInt8.max = lo que sale del mezclador (con la marca de agua y el silencio ya aplicados).
    let videoTrackId: UInt8? = UInt8.max
    let audioTrackId: UInt8? = UInt8.max

    private let cola = DispatchQueue(label: "com.tukansoftware.tubroadcast.red", qos: .userInitiated)
    // Solo se tocan dentro de la cola:
    private var emisor: EmisorRed?
    private var transferencia: VTPixelTransferSession?
    private var pool: CVPixelBufferPool?
    private var planos: [Float] = []
    // Con candado: un solo cuadro en camino a la vez.
    private let candado = NSLock()
    private var ocupado = false
    private var ritmo: RitmoCuadros

    init(fuente: String, tamano: CGSize, fps: Int) {
        self.fuente = fuente; self.tamano = tamano; self.fps = fps
        ritmo = RitmoCuadros(fps: fps)
    }

    deinit {
        emisor?.cerrar()
        if let transferencia { VTPixelTransferSessionInvalidate(transferencia) }
    }

    /// Cada protocolo crea aquí su emisor (nil = no se pudo).
    func crearEmisor() -> EmisorRed? { nil }

    /// Al volver a la app: false = iOS lo dejó sin red y hay que abrirlo de nuevo.
    func sigueViva(_ emisor: EmisorRed) -> Bool { true }

    /// Abre la salida. Devuelve el puerto (0 en NDI) o nil si no se pudo.
    func abrir() async -> Int? {
        await enCola { self.emisor == nil ? self.crear() : self.emisor?.puerto }
    }

    /// Corta a los receptores y suelta el puerto. Al volver, ya está libre. Se puede llamar más de una vez.
    func cerrar() async {
        await enCola { self.destruir() }
    }

    func estado() async -> EstadoSalida {
        await enCola { self.emisor?.estado() ?? EstadoSalida() }
    }

    /// Comprueba que siga viva y, si no, la abre otra vez.
    /// Devuelve el puerto que quedó (nil si no se pudo abrir o si ya estaba cerrada).
    func revisarPuerto() async -> Int? {
        await enCola {
            guard let e = self.emisor else { return nil }
            if self.sigueViva(e) { return e.puerto }
            self.destruir()
            return self.crear()
        }
    }

    private func enCola<T>(_ trabajo: @escaping () -> T) async -> T {
        await withCheckedContinuation { c in cola.async { c.resume(returning: trabajo()) } }
    }

    private func crear() -> Int? {
        emisor = crearEmisor()
        return emisor?.puerto
    }

    private func destruir() {
        emisor?.cerrar()
        emisor = nil
    }

    // MARK: MediaMixerOutput

    func selectTrack(_ id: UInt8?, mediaType: CMFormatDescription.MediaType) async {}

    func mixer(_ mixer: MediaMixer, didOutput sampleBuffer: CMSampleBuffer) {
        let pts = sampleBuffer.presentationTimeStamp
        let t = pts.isNumeric ? pts.seconds : ProcessInfo.processInfo.systemUptime
        candado.lock()
        let sirve = !ocupado && ritmo.toca(t)
        if sirve { ocupado = true }
        candado.unlock()
        guard sirve else { return }   // todavía se está comprimiendo el anterior, o sobra para los cuadros pedidos
        cola.async {
            self.mandarVideo(sampleBuffer)
            self.candado.lock(); self.ocupado = false; self.candado.unlock()
        }
    }

    func mixer(_ mixer: MediaMixer, didOutput buffer: AVAudioPCMBuffer, when: AVAudioTime) {
        cola.async { self.mandarAudio(buffer) }
    }

    // MARK: Video

    private func mandarVideo(_ muestra: CMSampleBuffer) {
        guard let emisor, emisor.pideVideo,
              let imagen = CMSampleBufferGetImageBuffer(muestra), let nv12 = convertir(imagen) else { return }
        CVPixelBufferLockBaseAddress(nv12, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(nv12, .readOnly) }
        guard let y = CVPixelBufferGetBaseAddressOfPlane(nv12, 0), let uv = CVPixelBufferGetBaseAddressOfPlane(nv12, 1) else { return }
        emisor.video(CuadroNV12(y: UnsafePointer(y.assumingMemoryBound(to: UInt8.self)), pasoY: CVPixelBufferGetBytesPerRowOfPlane(nv12, 0),
                                uv: UnsafePointer(uv.assumingMemoryBound(to: UInt8.self)), pasoUV: CVPixelBufferGetBytesPerRowOfPlane(nv12, 1),
                                ancho: Int(tamano.width), alto: Int(tamano.height)), fps: fps)
    }

    /// Pasa el cuadro (cámara NV12 o mezclador BGRA) al tamaño pedido en NV12, rango de video, BT.709.
    /// Si la proporción no calza, van franjas negras: no se recorta ni se estira la imagen.
    private func convertir(_ origen: CVPixelBuffer) -> CVPixelBuffer? {
        if pool == nil {
            let atributos: [CFString: Any] = [
                kCVPixelBufferPixelFormatTypeKey: kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange,
                kCVPixelBufferWidthKey: Int(tamano.width), kCVPixelBufferHeightKey: Int(tamano.height),
                kCVPixelBufferIOSurfacePropertiesKey: [CFString: Any]()]
            CVPixelBufferPoolCreate(nil, nil, atributos as CFDictionary, &pool)
        }
        if transferencia == nil {
            VTPixelTransferSessionCreate(allocator: nil, pixelTransferSessionOut: &transferencia)
            if let transferencia {
                VTSessionSetProperty(transferencia, key: kVTPixelTransferPropertyKey_ScalingMode, value: kVTScalingMode_Letterbox)
                VTSessionSetProperty(transferencia, key: kVTPixelTransferPropertyKey_DestinationColorPrimaries, value: kCVImageBufferColorPrimaries_ITU_R_709_2)
                VTSessionSetProperty(transferencia, key: kVTPixelTransferPropertyKey_DestinationYCbCrMatrix, value: kCVImageBufferYCbCrMatrix_ITU_R_709_2)
                VTSessionSetProperty(transferencia, key: kVTPixelTransferPropertyKey_RealTime, value: kCFBooleanTrue)
            }
        }
        guard let pool, let transferencia else { return nil }
        var destino: CVPixelBuffer?
        guard CVPixelBufferPoolCreatePixelBuffer(nil, pool, &destino) == kCVReturnSuccess, let destino else { return nil }
        return VTPixelTransferSessionTransferImage(transferencia, from: origen, to: destino) == noErr ? destino : nil
    }

    // MARK: Audio

    private func mandarAudio(_ b: AVAudioPCMBuffer) {
        guard let emisor, emisor.pideAudio else { return }
        let n = Int(b.frameLength), canales = Int(b.format.channelCount), paso = b.stride
        let hz = Int(b.format.sampleRate.rounded())
        guard n > 0, canales > 0 else { return }
        if let f = b.floatChannelData {
            if paso == 1 {
                emisor.audio((0..<canales).map { UnsafePointer(f[$0]) }, muestras: n, hz: hz)
            } else {
                mandarPlanos(emisor, n, canales, hz) { c, i in f[c][i * paso] }
            }
        } else if let s = b.int16ChannelData {
            if paso != canales || !emisor.audio16(s[0], muestras: n, canales: canales, hz: hz) {
                mandarPlanos(emisor, n, canales, hz) { c, i in Float(s[c][i * paso]) / 32768 }
            }
        } else if let s = b.int32ChannelData {
            mandarPlanos(emisor, n, canales, hz) { c, i in Float(s[c][i * paso]) / 2_147_483_648 }
        }
    }

    /// Ordena el audio con cada canal completo, uno tras otro.
    private func mandarPlanos(_ emisor: EmisorRed, _ n: Int, _ canales: Int, _ hz: Int, _ muestra: (Int, Int) -> Float) {
        planos.removeAll(keepingCapacity: true)
        for c in 0..<canales { for i in 0..<n { planos.append(muestra(c, i)) } }
        planos.withUnsafeBufferPointer { p in
            guard let base = p.baseAddress else { return }
            emisor.audio((0..<canales).map { base + $0 * n }, muestras: n, hz: hz)
        }
    }
}
