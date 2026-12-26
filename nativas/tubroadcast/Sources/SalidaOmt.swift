// Salida OMT (Open Media Transport): el iPhone aparece como cámara en vMix u OBS dentro de la misma red Wi-Fi.
// El emisor (red + compresión VMX) está en C++ en OMT/ y es el mismo de Android. Aquí va lo del iPhone:
// recibir los cuadros y el audio del mezclador de HaishinKit, pasarlos al tamaño pedido y anunciarse por Bonjour.
import AVFoundation
import CoreMedia
import HaishinKit
import UIKit
import VideoToolbox

// MARK: - Dirección omt://Nombre?calidad=baja|media|alta

enum CalidadOmt: String, CaseIterable, Identifiable {
    case baja, media, alta
    var id: String { rawValue }

    /// Valor que entiende el emisor (tbomt.h).
    var valorC: Int32 {
        switch self {
        case .baja: return Int32(TB_OMT_BAJA)
        case .media: return Int32(TB_OMT_MEDIA)
        case .alta: return Int32(TB_OMT_ALTA)
        }
    }

    var titulo: String {
        switch self {
        case .baja: return tx("Baja (recomendada)")
        case .media: return tx("Media")
        case .alta: return tx("Alta")
        }
    }

    /// Peso aproximado en Mbps a 30 cuadros por segundo.
    var mbps: (p720: Int, p1080: Int) {
        switch self {
        case .baja: return (22, 43)
        case .media: return (34, 100)
        case .alta: return (68, 130)
        }
    }
}

enum ReglasOmt {
    static let prefijo = "omt://"
    static let maxNombre = 40
    static let nombrePorDefecto = "TuBroadcast"
    static let tipoBonjour = "_omt._tcp."
    /// Límite de un nombre de servicio en DNS-SD (y del receptor oficial).
    static let maxBytesBonjour = 63

    static func esOmt(_ url: String) -> Bool {
        url.trimmingCharacters(in: .whitespacesAndNewlines).lowercased().hasPrefix(prefijo)
    }

    /// Separa lo que va después de omt:// en (nombre tal como se escribió, parámetros).
    private static func partes(_ url: String) -> (nombre: String, consulta: String) {
        let limpio = url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard esOmt(limpio) else { return ("", "") }
        let resto = limpio.dropFirst(prefijo.count)
        guard let i = resto.firstIndex(of: "?") else { return (String(resto), "") }
        return (String(resto[..<i]), String(resto[resto.index(after: i)...]))
    }

    private static func limpiar(_ texto: String) -> String {
        let sinControl = String(texto.unicodeScalars.filter { !CharacterSet.controlCharacters.contains($0) })
        let recortado = String(sinControl.trimmingCharacters(in: .whitespaces).prefix(maxNombre))
        return recortado.trimmingCharacters(in: .whitespaces)
    }

    /// Nombre de la fuente: lo que va después de omt://; si está vacío, el nombre de la conexión; si no, «TuBroadcast».
    static func fuente(url: String, nombreConexion: String) -> String {
        var nombre = partes(url).nombre
        nombre = nombre.removingPercentEncoding ?? nombre
        while nombre.hasSuffix("/") { nombre.removeLast() }
        for candidato in [nombre, nombreConexion] {
            let listo = limpiar(candidato)
            if !listo.isEmpty { return listo }
        }
        return nombrePorDefecto
    }

    /// Calidad de la dirección (sin parámetro, o si no se entiende = baja).
    static func calidad(url: String) -> CalidadOmt {
        for par in partes(url).consulta.split(separator: "&") {
            let kv = par.split(separator: "=", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
            if kv.count == 2, kv[0] == "calidad", let c = CalidadOmt(rawValue: kv[1]) { return c }
        }
        return .baja
    }

    /// La misma dirección con otra calidad (la baja no se escribe: es la de siempre).
    static func conCalidad(url: String, _ calidad: CalidadOmt) -> String {
        prefijo + partes(url).nombre + (calidad == .baja ? "" : "?calidad=\(calidad.rawValue)")
    }

    /// Dirección normalizada (con los espacios y tildes codificados).
    static func direccion(url: String, nombreConexion: String) -> URL? {
        var permitidos = CharacterSet.alphanumerics.intersection(CharacterSet(charactersIn: "\u{21}"..."\u{7E}"))
        permitidos.insert(charactersIn: "-._~")
        let nombre = fuente(url: url, nombreConexion: nombreConexion).addingPercentEncoding(withAllowedCharacters: permitidos) ?? ""
        return URL(string: "\(prefijo)\(nombre)?calidad=\(calidad(url: url).rawValue)")
    }

    /// Nombre obligatorio del anuncio: «EQUIPO (Fuente)», máximo 63 bytes. Si no entra, primero se acorta el equipo.
    /// El receptor corta en el primer «(»: por eso el equipo va sin paréntesis («iPhone de Ana (2)» → «iPhone de Ana 2»).
    /// - Parameter numero: 2, 3… cuando ya hay otro equipo con el mismo nombre en la red.
    static func nombreBonjour(equipo: String, fuente: String, numero: Int = 1) -> String {
        let sinParentesis = limpiar(equipo.filter { $0 != "(" && $0 != ")" })
        let equipoLimpio = sinParentesis.isEmpty ? "iPhone" : sinParentesis
        let sufijo = numero > 1 ? "-\(numero)" : ""
        let libre = maxBytesBonjour - 3 - sufijo.utf8.count   // « (» y «)»
        let minimoEquipo = min(12, equipoLimpio.utf8.count)
        let f = acortar(fuente, bytes: libre - minimoEquipo)
        let e = acortar(equipoLimpio, bytes: libre - f.utf8.count)
        return "\(e)\(sufijo) (\(f))"
    }

    /// Corta sin partir letras (una tilde o un emoji ocupan varios bytes).
    private static func acortar(_ texto: String, bytes: Int) -> String {
        var t = texto
        while t.utf8.count > max(bytes, 0) { t.removeLast() }
        return t.trimmingCharacters(in: .whitespaces)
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

// MARK: - Salida del mezclador

/// Recibe el video y el audio del mezclador y los entrega al emisor OMT.
/// Todo lo que toca al emisor pasa por una sola cola: así nunca se cierra mientras se está mandando algo.
final class SalidaOmt: MediaMixerOutput, @unchecked Sendable {
    struct Estado: Equatable {
        var receptores = 0
        var alAire = false
        var enPrevio = false
        var bytes: Int64 = 0
    }

    let fuente: String
    let calidad: CalidadOmt
    let tamano: CGSize
    let fps: Int

    /// UInt8.max = lo que sale del mezclador (con la marca de agua y el silencio ya aplicados).
    let videoTrackId: UInt8? = UInt8.max
    let audioTrackId: UInt8? = UInt8.max

    private let cola = DispatchQueue(label: "com.tukansoftware.tubroadcast.omt", qos: .userInitiated)
    // Solo se tocan dentro de la cola:
    private var emisor: OpaquePointer?
    private var transferencia: VTPixelTransferSession?
    private var pool: CVPixelBufferPool?
    private var planos: [Float] = []
    // Con candado: un solo cuadro en camino a la vez.
    private let candado = NSLock()
    private var ocupado = false
    private var ritmo: RitmoCuadros

    init(fuente: String, calidad: CalidadOmt, tamano: CGSize, fps: Int) {
        self.fuente = fuente; self.calidad = calidad; self.tamano = tamano; self.fps = fps
        ritmo = RitmoCuadros(fps: fps)
    }

    deinit {
        if let emisor { tb_omt_cerrar(emisor) }
        if let transferencia { VTPixelTransferSessionInvalidate(transferencia) }
    }

    /// Abre el puerto. Devuelve nil si no hay ninguno libre.
    func abrir() async -> Int? {
        await enCola { self.emisor == nil ? self.crear() : Int(tb_omt_puerto(self.emisor)) }
    }

    /// Corta a los receptores y suelta el puerto. Al volver, ya está libre. Se puede llamar más de una vez.
    func cerrar() async {
        await enCola { self.destruir() }
    }

    func estado() async -> Estado {
        await enCola {
            guard let o = self.emisor else { return Estado() }
            var e = tb_omt_estado()
            tb_omt_leer_estado(o, &e)
            return Estado(receptores: Int(e.receptores), alAire: e.al_aire != 0, enPrevio: e.en_previo != 0, bytes: e.bytes)
        }
    }

    /// iOS puede quitarle el puerto a una app suspendida. Al volver se comprueba y, si hace falta, se abre otra vez.
    /// Devuelve el puerto que quedó (nil si no se pudo abrir o si ya estaba cerrada).
    func revisarPuerto() async -> Int? {
        await enCola {
            guard let o = self.emisor else { return nil }
            let puerto = Int(tb_omt_puerto(o))
            if RedLocal.contesta(puerto: puerto) { return puerto }
            self.destruir()
            return self.crear()
        }
    }

    private func enCola<T>(_ trabajo: @escaping () -> T) async -> T {
        await withCheckedContinuation { c in cola.async { c.resume(returning: trabajo()) } }
    }

    private func crear() -> Int? {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        emisor = tb_omt_crear("TuBroadcast iPhone", version, calidad.valorC)
        return emisor.map { Int(tb_omt_puerto($0)) }
    }

    private func destruir() {
        if let emisor { tb_omt_cerrar(emisor) }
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
        guard let o = emisor, tb_omt_pide_video(o) != 0,
              let imagen = CMSampleBufferGetImageBuffer(muestra), let nv12 = convertir(imagen) else { return }
        CVPixelBufferLockBaseAddress(nv12, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(nv12, .readOnly) }
        guard let y = CVPixelBufferGetBaseAddressOfPlane(nv12, 0), let uv = CVPixelBufferGetBaseAddressOfPlane(nv12, 1) else { return }
        _ = tb_omt_video(o, Int32(TB_OMT_NV12),
                         y.assumingMemoryBound(to: UInt8.self), Int32(CVPixelBufferGetBytesPerRowOfPlane(nv12, 0)),
                         uv.assumingMemoryBound(to: UInt8.self), Int32(CVPixelBufferGetBytesPerRowOfPlane(nv12, 1)),
                         Int32(tamano.width), Int32(tamano.height), Int32(fps))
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
        guard let o = emisor else { return }
        let n = Int(b.frameLength), canales = Int(b.format.channelCount), paso = b.stride
        let hz = Int32(b.format.sampleRate.rounded())
        guard n > 0, canales > 0 else { return }
        if let f = b.floatChannelData {
            if paso == 1 {
                let punteros: [UnsafePointer<Float>?] = (0..<canales).map { UnsafePointer(f[$0]) }
                _ = tb_omt_audio_f32(o, punteros, Int32(n), Int32(canales), hz)
            } else {
                mandarPlanos(o, n, canales, hz) { c, i in f[c][i * paso] }
            }
        } else if let s = b.int16ChannelData {
            if paso == canales {
                _ = tb_omt_audio16(o, s[0], Int32(n), Int32(canales), hz)
            } else {
                mandarPlanos(o, n, canales, hz) { c, i in Float(s[c][i * paso]) / 32768 }
            }
        } else if let s = b.int32ChannelData {
            mandarPlanos(o, n, canales, hz) { c, i in Float(s[c][i * paso]) / 2_147_483_648 }
        }
    }

    /// Ordena el audio con cada canal completo, uno tras otro.
    private func mandarPlanos(_ o: OpaquePointer, _ n: Int, _ canales: Int, _ hz: Int32, _ muestra: (Int, Int) -> Float) {
        planos.removeAll(keepingCapacity: true)
        for c in 0..<canales { for i in 0..<n { planos.append(muestra(c, i)) } }
        planos.withUnsafeBufferPointer { p in
            guard let base = p.baseAddress else { return }
            let punteros: [UnsafePointer<Float>?] = (0..<canales).map { base + $0 * n }
            _ = tb_omt_audio_f32(o, punteros, Int32(n), Int32(canales), hz)
        }
    }
}

// MARK: - Anuncio en la red (Bonjour)

/// Anuncia «EQUIPO (Fuente)» como _omt._tcp para que vMix lo muestre solo en su lista. Se usa siempre desde el hilo principal.
final class AnuncioOmt: NSObject, NetServiceDelegate {
    let equipo: String
    let fuente: String
    private(set) var publicado = false
    /// Código de error de Bonjour (nil = sin problema).
    private(set) var codigoError: Int?
    private var servicio: NetService?
    private var puerto = 0
    private var numero = 1
    private var reintentar: Date?

    init(equipo: String, fuente: String) { self.equipo = equipo; self.fuente = fuente }

    func publicar(puerto: Int) {
        quitar()
        self.puerto = puerto
        let s = NetService(domain: "local.", type: ReglasOmt.tipoBonjour,
                           name: ReglasOmt.nombreBonjour(equipo: equipo, fuente: fuente, numero: numero), port: Int32(puerto))
        s.delegate = self
        servicio = s
        // Sin renombrar solo: iOS pondría «iPhone (Camara1) (2)», que el receptor no sabe leer.
        s.publish(options: [.noAutoRename])
    }

    func quitar() {
        servicio?.delegate = nil
        servicio?.stop()
        servicio = nil
        publicado = false
        reintentar = nil
    }

    /// Si falló (por ejemplo, porque todavía no se daba el permiso de Red local), lo intenta otra vez cada 5 segundos.
    func revisar(ahora: Date = Date()) {
        if let r = reintentar, ahora >= r { publicar(puerto: puerto) }
    }

    /// Aviso para la pantalla (nil si va bien).
    var problema: String? {
        guard let codigoError else { return nil }
        return tx("No se pudo anunciar en la red (%ld). Permita «Red local» en Ajustes del iPhone → TuBroadcast, o use la dirección directa.", codigoError)
    }

    func netServiceDidPublish(_ sender: NetService) {
        publicado = true
        codigoError = nil
    }

    func netService(_ sender: NetService, didNotPublish errorDict: [String: NSNumber]) {
        publicado = false
        let codigo = errorDict[NetService.errorCode]?.intValue ?? -1
        if codigo == NetService.ErrorCode.collisionError.rawValue, numero < 9 {
            // Otro equipo de la red ya se llama igual (desde iOS 16 todos dicen «iPhone»): iPhone-2, iPhone-3…
            numero += 1
            publicar(puerto: puerto)
            return
        }
        codigoError = codigo
        reintentar = Date().addingTimeInterval(5)
    }
}

// MARK: - Red del iPhone

enum RedLocal {
    /// Dirección IPv4 en el Wi-Fi (o la del punto de acceso personal, si el iPhone comparte su internet).
    static func ip() -> String? {
        var lista: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&lista) == 0 else { return nil }
        defer { freeifaddrs(lista) }
        var halladas: [String: String] = [:]
        var p = lista
        while let actual = p {
            p = actual.pointee.ifa_next
            guard let dir = actual.pointee.ifa_addr, dir.pointee.sa_family == UInt8(AF_INET) else { continue }
            var texto = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            if getnameinfo(dir, socklen_t(dir.pointee.sa_len), &texto, socklen_t(texto.count), nil, 0, NI_NUMERICHOST) == 0 {
                halladas[String(cString: actual.pointee.ifa_name)] = String(cString: texto)
            }
        }
        return halladas["en0"] ?? halladas["bridge100"]
    }

    /// true si el puerto de este mismo iPhone acepta conexiones.
    static func contesta(puerto: Int) -> Bool {
        let s = socket(AF_INET, SOCK_STREAM, 0)
        guard s >= 0 else { return false }
        defer { close(s) }
        var dir = sockaddr_in()
        dir.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        dir.sin_family = sa_family_t(AF_INET)
        dir.sin_port = in_port_t(truncatingIfNeeded: puerto).bigEndian
        dir.sin_addr.s_addr = inet_addr("127.0.0.1")
        return withUnsafePointer(to: &dir) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { connect(s, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) == 0 }
        }
    }
}

/// Lo que se ve en la cámara mientras transmite por OMT.
struct VistaOmt: Equatable {
    var fuente: String
    var puerto: Int
    var receptores = 0
    var alAire = false
    var enPrevio = false
    var ip: String?
    var problema: String?

    /// Respaldo por si vMix no lo muestra en la lista.
    var direccionDirecta: String? { ip.map { "omt://\($0):\(puerto)" } }
}
