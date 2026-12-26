// Salida NDI®: el iPhone aparece como fuente NDI en vMix, OBS o TriCaster dentro de la misma red.
// NDI® is a registered trademark of Vizrt NDI AB. https://ndi.video
// El SDK no está en este repositorio público: lo baja bajar_ndi.sh al compilar. Sin él (y en el simulador, para el que
// no hay librería arm64) la app funciona igual y dice que esta versión no trae NDI.
// NDI se anuncia solo por mDNS (_ndi._tcp) y comprime él mismo: aquí se le entregan los cuadros y el audio de SalidaRed.
import CoreGraphics
import Foundation

enum ReglasNdi {
    static let prefijo = "ndi://"
    static let web = URL(string: "https://ndi.video")!
    /// Texto que NDI pide mostrar tal cual (no se traduce).
    static let marca = "NDI® is a registered trademark of Vizrt NDI AB."
    /// Como en Android: NDI completo pesa mucho para un Wi-Fi, así que nunca pasa de 720p.
    static let maxResolucion = Resolucion.p720

    static func esNdi(_ url: String) -> Bool { ReglasRed.empieza(url, prefijo) }

    /// Nombre de la fuente: las mismas reglas que OMT.
    static func fuente(url: String, nombreConexion: String) -> String {
        ReglasRed.fuente(url: url, nombreConexion: nombreConexion, prefijo: prefijo)
    }

    static func direccion(url: String, nombreConexion: String) -> URL? {
        URL(string: prefijo + ReglasRed.codificar(fuente(url: url, nombreConexion: nombreConexion)))
    }

    static var avisoSinNdi: String { tx("Esta versión no trae NDI®.") }
}

/// De dónde sale el emisor NDI (en las pruebas se usa uno falso).
struct FabricaNdi {
    var disponible: () -> Bool
    var crear: (String) -> EmisorRed?

    static let real = FabricaNdi(disponible: { tb_ndi_hay() != 0 }, crear: { EmisorNdi(nombre: $0) })
}

private final class EmisorNdi: EmisorRed {
    private let o: OpaquePointer
    init?(nombre: String) {
        guard let o = tb_ndi_crear(nombre) else { return nil }
        self.o = o
    }

    let puerto = 0
    private var hayReceptores: Bool { tb_ndi_receptores(o) > 0 }
    var pideVideo: Bool { hayReceptores }
    var pideAudio: Bool { hayReceptores }

    func video(_ c: CuadroNV12, fps: Int) {
        _ = tb_ndi_video_nv12(o, c.y, Int32(c.pasoY), c.uv, Int32(c.pasoUV), Int32(c.ancho), Int32(c.alto), Int32(fps))
    }

    func audio(_ canales: [UnsafePointer<Float>?], muestras: Int, hz: Int) {
        _ = tb_ndi_audio_f32(o, canales, Int32(muestras), Int32(canales.count), Int32(hz))
    }

    func estado() -> EstadoSalida {
        var aire: Int32 = 0, previo: Int32 = 0
        tb_ndi_tally(o, &aire, &previo)
        return EstadoSalida(receptores: Int(tb_ndi_receptores(o)), alAire: aire != 0, enPrevio: previo != 0)
    }

    func cerrar() { tb_ndi_cerrar(o) }
}

final class SalidaNdi: SalidaRed, @unchecked Sendable {
    private let fabrica: FabricaNdi

    init(fuente: String, tamano: CGSize, fps: Int, fabrica: FabricaNdi = .real) {
        self.fabrica = fabrica
        super.init(fuente: fuente, tamano: tamano, fps: fps)
    }

    override func crearEmisor() -> EmisorRed? { fabrica.crear(fuente) }

    /// NDI no dice si iOS le cerró la red mientras la app estaba guardada: al volver se abre siempre de nuevo.
    /// Los receptores se reconectan solos por el nombre. (Motor solo lo pregunta si la app estuvo en segundo plano.)
    override func sigueViva(_ emisor: EmisorRed) -> Bool { false }
}

/// Lo que se ve en la cámara mientras transmite por NDI.
struct VistaNdi: Equatable {
    var fuente: String
    var receptores = 0
    var alAire = false
    var enPrevio = false
}
