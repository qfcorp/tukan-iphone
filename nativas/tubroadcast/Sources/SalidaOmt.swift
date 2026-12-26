// Salida OMT (Open Media Transport): el iPhone aparece como cámara en vMix u OBS dentro de la misma red Wi-Fi.
// El emisor (red + compresión VMX) está en C++ en OMT/ y es el mismo de Android. Aquí va lo del iPhone:
// la dirección omt://, el enganche con ese emisor y el anuncio por Bonjour. El video y el audio llegan de SalidaRed.
import CoreGraphics
import Foundation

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
    static let tipoBonjour = "_omt._tcp."
    /// Límite de un nombre de servicio en DNS-SD (y del receptor oficial).
    static let maxBytesBonjour = 63

    static func esOmt(_ url: String) -> Bool {
        ReglasRed.empieza(url, prefijo)
    }

    private static func partes(_ url: String) -> (nombre: String, consulta: String) { ReglasRed.partes(url, prefijo: prefijo) }

    /// Nombre de la fuente: lo que va después de omt://; si está vacío, el nombre de la conexión; si no, «TuBroadcast».
    static func fuente(url: String, nombreConexion: String) -> String {
        ReglasRed.fuente(url: url, nombreConexion: nombreConexion, prefijo: prefijo)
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
        let nombre = ReglasRed.codificar(fuente(url: url, nombreConexion: nombreConexion))
        return URL(string: "\(prefijo)\(nombre)?calidad=\(calidad(url: url).rawValue)")
    }

    /// Nombre obligatorio del anuncio: «EQUIPO (Fuente)», máximo 63 bytes. Si no entra, primero se acorta el equipo.
    /// El receptor corta en el primer «(»: por eso el equipo va sin paréntesis («iPhone de Ana (2)» → «iPhone de Ana 2»).
    /// - Parameter numero: 2, 3… cuando ya hay otro equipo con el mismo nombre en la red.
    static func nombreBonjour(equipo: String, fuente: String, numero: Int = 1) -> String {
        let sinParentesis = ReglasRed.limpiar(equipo.filter { $0 != "(" && $0 != ")" })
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

// MARK: - Emisor

/// El emisor OMT en C++ visto desde SalidaRed.
private final class EmisorOmt: EmisorRed {
    let o: OpaquePointer
    init?(calidad: CalidadOmt) {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        guard let o = tb_omt_crear("TuBroadcast iPhone", version, calidad.valorC) else { return nil }
        self.o = o
    }

    var puerto: Int { Int(tb_omt_puerto(o)) }
    var pideVideo: Bool { tb_omt_pide_video(o) != 0 }
    var pideAudio: Bool { true }   // el emisor decide a quién le manda

    func video(_ c: CuadroNV12, fps: Int) {
        _ = tb_omt_video(o, Int32(TB_OMT_NV12), c.y, Int32(c.pasoY), c.uv, Int32(c.pasoUV), Int32(c.ancho), Int32(c.alto), Int32(fps))
    }

    func audio(_ canales: [UnsafePointer<Float>?], muestras: Int, hz: Int) {
        _ = tb_omt_audio_f32(o, canales, Int32(muestras), Int32(canales.count), Int32(hz))
    }

    func audio16(_ intercalado: UnsafePointer<Int16>, muestras: Int, canales: Int, hz: Int) -> Bool {
        _ = tb_omt_audio16(o, intercalado, Int32(muestras), Int32(canales), Int32(hz))
        return true
    }

    func estado() -> EstadoSalida {
        var e = tb_omt_estado()
        tb_omt_leer_estado(o, &e)
        return EstadoSalida(receptores: Int(e.receptores), alAire: e.al_aire != 0, enPrevio: e.en_previo != 0, bytes: e.bytes)
    }

    func cerrar() { tb_omt_cerrar(o) }
}

/// Salida OMT: abre un puerto (6400 a 6600) y atiende a los receptores.
final class SalidaOmt: SalidaRed, @unchecked Sendable {
    let calidad: CalidadOmt

    init(fuente: String, calidad: CalidadOmt, tamano: CGSize, fps: Int) {
        self.calidad = calidad
        super.init(fuente: fuente, tamano: tamano, fps: fps)
    }

    override func crearEmisor() -> EmisorRed? { EmisorOmt(calidad: calidad) }

    /// iOS puede quitarle el puerto a una app suspendida. Al volver se comprueba y, si hace falta, se abre otra vez.
    override func sigueViva(_ emisor: EmisorRed) -> Bool { RedLocal.contesta(puerto: emisor.puerto) }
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
