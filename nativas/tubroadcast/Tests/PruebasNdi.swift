// Salida NDI®: dirección, licencia, textos y el motor completo con un emisor falso.
// En el simulador no hay librería de NDI (el SDK no trae arm64 de simulador): el puente de verdad se prueba en la Mac con
// prueba_ndi/prueba_ndi_mac.cpp y se enlaza para iPhone en el paso «Compilar para iPhone de verdad» de compilar-nativas.yml.
import AVFoundation
import CoreMedia
import HaishinKit
import XCTest
@testable import TuBroadcast

/// Hace el papel de la librería NDI y anota lo que recibe.
final class EmisorNdiFalso: EmisorRed, @unchecked Sendable {
    private let candado = NSLock()
    private var _estado = EstadoSalida()
    private var _cuadros: [(ancho: Int, alto: Int, fps: Int, y: UInt8)] = []
    private var _audios: [(canales: [Float], muestras: Int, hz: Int)] = []
    private var _cerrado = false
    private var _usadoDespuesDeCerrar = false
    let nombre: String
    init(_ nombre: String) { self.nombre = nombre }

    private func con<T>(_ f: () -> T) -> T { candado.lock(); defer { candado.unlock() }; return f() }
    var estadoFalso: EstadoSalida { get { con { _estado } } set { con { _estado = newValue } } }
    var cuadros: [(ancho: Int, alto: Int, fps: Int, y: UInt8)] { con { _cuadros } }
    var audios: [(canales: [Float], muestras: Int, hz: Int)] { con { _audios } }
    var cerrado: Bool { con { _cerrado } }
    var usadoDespuesDeCerrar: Bool { con { _usadoDespuesDeCerrar } }

    let puerto = 0
    var pideVideo: Bool { con { _estado.receptores > 0 } }
    var pideAudio: Bool { pideVideo }
    func video(_ c: CuadroNV12, fps: Int) {
        let centro = c.y[c.alto / 2 * c.pasoY + c.ancho / 2]
        con { if _cerrado { _usadoDespuesDeCerrar = true }; _cuadros.append((c.ancho, c.alto, fps, centro)) }
    }
    func audio(_ canales: [UnsafePointer<Float>?], muestras: Int, hz: Int) {
        let ultimas = canales.map { $0![muestras - 1] }
        con { if _cerrado { _usadoDespuesDeCerrar = true }; _audios.append((ultimas, muestras, hz)) }
    }
    func estado() -> EstadoSalida { estadoFalso }
    func cerrar() { con { if _cerrado { _usadoDespuesDeCerrar = true }; _cerrado = true } }
}

/// Fábrica que guarda los emisores que crea.
final class FabricaFalsa: @unchecked Sendable {
    private let candado = NSLock()
    private var _hechos: [EmisorNdiFalso] = []
    var hechos: [EmisorNdiFalso] { candado.lock(); defer { candado.unlock() }; return _hechos }
    var abre = true
    var fabrica: FabricaNdi {
        FabricaNdi(disponible: { true }, crear: { nombre in
            guard self.abre else { return nil }
            let e = EmisorNdiFalso(nombre)
            self.candado.lock(); self._hechos.append(e); self.candado.unlock()
            return e
        })
    }
}

final class PruebasNdi: XCTestCase {
    private let llave = "tubroadcast_ajustes_v1"
    private var antes: Data?

    override func setUp() { antes = UserDefaults.standard.data(forKey: llave) }
    override func tearDown() { UserDefaults.standard.set(antes, forKey: llave) }

    func lic(_ modulos: [String]) -> EstadoLicencia {
        .valida(Licencia(dispositivo: "cel", cliente: "c", plan: "completo", modulos: modulos, emitida: 0, vence: 1))
    }

    // MARK: - Dirección y ajustes

    func testLaDireccionNdiSeReconoce() {
        let c = Conexion(nombre: "vMix", url: "  NDI://Camara1 ")
        XCTAssertEqual(c.tipo, "NDI")
        XCTAssertEqual(c.tipoVisible, "NDI®")
        XCTAssertNil(c.problema)
        XCTAssertEqual(c.direccionFinal?.absoluteString, "ndi://Camara1")
        XCTAssertEqual(Conexion(nombre: "a", url: "ndi://Cancha%20Sur").direccionFinal?.absoluteString, "ndi://Cancha%20Sur")
        XCTAssertNotNil(Conexion(nombre: "a", url: "ndi://Cámara 2").direccionFinal)
        XCTAssertNotNil(Conexion(nombre: "", url: "ndi://Camara1").problema)
        XCTAssertNotNil(Conexion(nombre: "a", url: "ndix://Camara1").problema)
        // Los demás siguen igual.
        XCTAssertEqual(Conexion(nombre: "a", url: "omt://Camara1").tipo, "OMT")
        XCTAssertEqual(Conexion(nombre: "a", url: "omt://Camara1").tipoVisible, "OMT")
        XCTAssertEqual(Conexion(nombre: "a", url: "srt://1.2.3.4:9000").tipo, "SRT")
    }

    func testNombreDeLaFuenteIgualQueOmt() {
        for resto in ["Camara1", "Camara%201", "Camara 1/", "C%C3%A1mara", "100%", "", "%20", "Camara1?x=1", String(repeating: "a", count: 60)] {
            XCTAssertEqual(ReglasNdi.fuente(url: "ndi://" + resto, nombreConexion: "Mi conexión"),
                           ReglasOmt.fuente(url: "omt://" + resto, nombreConexion: "Mi conexión"), resto)
        }
        XCTAssertEqual(ReglasNdi.fuente(url: "ndi://Camara%201", nombreConexion: "x"), "Camara 1")
        XCTAssertEqual(ReglasNdi.fuente(url: "ndi://", nombreConexion: " "), "TuBroadcast")
    }

    @MainActor
    func testLosAjustesGuardadosSiguenSirviendo() throws {
        let id = UUID().uuidString
        let viejo = """
        {"conexiones":[{"id":"\(id)","nombre":"vMix","url":"omt://Camara1?calidad=media","clave":""}],"activa":"\(id)",\
        "bitrateKbps":4000,"resolucion":"1080p","fps":60}
        """
        UserDefaults.standard.set(Data(viejo.utf8), forKey: llave)
        let a = Ajustes()
        XCTAssertEqual(a.conexionActiva?.tipo, "OMT")
        XCTAssertEqual(a.fps, 60)
        a.conexiones.append(Conexion(nombre: "NDI", url: "ndi://Camara1"))
        XCTAssertEqual(Ajustes().conexiones.map(\.tipo), ["OMT", "NDI"])
    }

    @MainActor
    func testEnlaceDeConfiguracionConNdi() {
        UserDefaults.standard.removeObject(forKey: llave)
        let a = Ajustes()
        XCTAssertEqual(a.importarEnlace(URL(string: "tubroadcast://set/v1?conn%5B%5D%5Burl%5D=ndi%3A%2F%2FCamara1&conn%5B%5D%5Bname%5D=Uno")!), 1)
        XCTAssertEqual(a.conexiones.first?.tipo, "NDI")
    }

    // MARK: - Licencia y marca

    func testLicencia() {
        XCTAssertEqual(Modulo.ndi, "ndi")
        XCTAssertEqual(Limites.para(tipoConexion: "NDI", estado: .gratis("")), .gratis)
        XCTAssertEqual(Limites.para(tipoConexion: "NDI", estado: lic(["rtmp"])), .gratis, "Básico: con los límites gratis")
        XCTAssertEqual(Limites.para(tipoConexion: "NDI", estado: lic(["rtmp", "srt", "omt"])), .gratis)
        XCTAssertEqual(Limites.para(tipoConexion: "NDI", estado: lic(["rtmp", "srt", "ndi"])), .sinLimites)
    }

    func testMarcaYRedLocal() {
        XCTAssertEqual(ReglasNdi.marca, "NDI® is a registered trademark of Vizrt NDI AB.")
        XCTAssertEqual(ReglasNdi.web.absoluteString, "https://ndi.video")
        XCTAssertTrue((Bundle.main.object(forInfoDictionaryKey: "NSBonjourServices") as? [String] ?? []).contains("_ndi._tcp"))
    }

    // MARK: - Sin el SDK

    @MainActor
    func testSinElSdkLaAppLoDice() async throws {
        try XCTSkipIf(tb_ndi_hay() != 0, "Esta compilación trae NDI")
        XCTAssertNil(FabricaNdi.real.crear("Camara1"))
        let motor = Motor()
        let a = Ajustes()
        a.conexiones = [Conexion(nombre: "NDI", url: "ndi://Camara1")]
        a.activa = nil
        motor.transmitir(a, limites: .sinLimites)
        XCTAssertEqual(motor.aviso, ReglasNdi.avisoSinNdi)
        XCTAssertFalse(motor.conectando)
        XCTAssertNil(motor.ndi)
    }

    // MARK: - Captura en 1080p

    func testCapturaDeLaCamara() {
        XCTAssertEqual(Motor.capturaPosible(pedida: .p1080, admite1080: true), .p1080)
        XCTAssertEqual(Motor.capturaPosible(pedida: .p1080, admite1080: false), .p720, "La cámara no puede: se queda en 720p")
        XCTAssertEqual(Motor.capturaPosible(pedida: .p720, admite1080: true), .p720)
    }

    // MARK: - De punta a punta con un emisor falso

    /// Mezclador de verdad → SalidaNdi: sin receptores no se manda nada; con uno, 1280x720 NV12 y el audio.
    func testSoloTrabajaSiAlguienRecibe() async throws {
        let f = FabricaFalsa()
        let salida = SalidaNdi(fuente: "Camara1", tamano: CGSize(width: 1280, height: 720), fps: 30, fabrica: f.fabrica)
        let puerto = await salida.abrir()
        XCTAssertEqual(puerto, 0)
        let emisor = try XCTUnwrap(f.hechos.first)
        XCTAssertEqual(emisor.nombre, "Camara1")
        let mezclador = MediaMixer(captureSessionMode: .manual)
        await mezclador.startRunning()
        await mezclador.addOutput(salida)
        let fuente = FuenteDePrueba(ancho: 1920, alto: 1080)
        let bombeo = Task {
            while !Task.isCancelled {
                if let v = fuente.video() { await mezclador.append(v) }
                if let (a, t) = fuente.audio() { await mezclador.append(a, when: t) }
                try? await Task.sleep(nanoseconds: 20_000_000)
            }
        }
        defer { bombeo.cancel() }
        try await Task.sleep(nanoseconds: 700_000_000)
        XCTAssertTrue(emisor.cuadros.isEmpty, "Nadie mira: no se convierte ni se manda")
        XCTAssertTrue(emisor.audios.isEmpty)

        emisor.estadoFalso = EstadoSalida(receptores: 1, alAire: true)
        try await hasta("video y audio") { !emisor.cuadros.isEmpty && !emisor.audios.isEmpty }
        let c = try XCTUnwrap(emisor.cuadros.first)
        XCTAssertEqual([c.ancho, c.alto, c.fps], [1280, 720, 30])
        XCTAssertEqual(emisor.audios.first?.hz, 48_000)
        let e = await salida.estado()
        XCTAssertEqual(e, EstadoSalida(receptores: 1, alAire: true))

        // Se cierra mientras siguen llegando cuadros: nada toca al emisor después.
        await salida.cerrar()
        XCTAssertTrue(emisor.cerrado)
        try await Task.sleep(nanoseconds: 300_000_000)
        XCTAssertFalse(emisor.usadoDespuesDeCerrar)
        await salida.cerrar()
        XCTAssertFalse(emisor.usadoDespuesDeCerrar, "Cerrar dos veces no hace daño")
        await mezclador.removeOutput(salida)
        await mezclador.stopRunning()
    }

    /// El audio de 16 bits intercalado llega a NDI como flotante, un canal tras otro.
    func testAudioDe16Bits() async throws {
        let f = FabricaFalsa()
        let salida = SalidaNdi(fuente: "Audio", tamano: CGSize(width: 1280, height: 720), fps: 30, fabrica: f.fabrica)
        _ = await salida.abrir()
        let emisor = try XCTUnwrap(f.hechos.first)
        emisor.estadoFalso.receptores = 1
        let formato = try XCTUnwrap(AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 48_000, channels: 2, interleaved: true))
        let b = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: formato, frameCapacity: 480))
        b.frameLength = 480
        for i in 0..<480 { b.int16ChannelData![0][i * 2] = 16384; b.int16ChannelData![0][i * 2 + 1] = -8192 }
        salida.mixer(MediaMixer(captureSessionMode: .manual), didOutput: b, when: AVAudioTime(hostTime: mach_absolute_time()))
        _ = await salida.estado()   // pasa por la misma cola: el audio ya se entregó
        let a = try XCTUnwrap(emisor.audios.first)
        XCTAssertEqual(a.canales, [0.5, -0.25])
        XCTAssertEqual(a.muestras, 480)
        await salida.cerrar()
    }

    @MainActor
    private func motorNdi(_ f: FabricaFalsa) -> (Motor, Ajustes) {
        let motor = Motor()
        motor.fabricaNdi = f.fabrica
        let a = Ajustes()
        a.conexiones = [Conexion(nombre: "NDI", url: "ndi://Cancha%20Sur")]
        a.activa = a.conexiones.first?.id
        a.resolucion = .p1080
        a.fps = 30
        return (motor, a)
    }

    /// Con plan y 1080p pedido, NDI sale en 720p; el tally y los receptores llegan a la pantalla.
    @MainActor
    func testMotorConPlan() async throws {
        let f = FabricaFalsa()
        let (motor, ajustes) = motorNdi(f)
        await motor.prenderCamara(ajustes)
        motor.aviso = nil
        motor.transmitir(ajustes, limites: .sinLimites)
        try await hasta("en vivo") { motor.enVivo }
        XCTAssertEqual(motor.ndi, VistaNdi(fuente: "Cancha Sur"))
        XCTAssertNil(motor.omt)
        XCTAssertNil(motor.restanteGratis)
        f.hechos[0].estadoFalso = EstadoSalida(receptores: 2, enPrevio: true)
        motor.tic()
        try await hasta("receptores y previo") { motor.ndi == VistaNdi(fuente: "Cancha Sur", receptores: 2, enPrevio: true) }
        // Con receptores, pasar por inactiva (Centro de control) no la toca; si la app estuvo guardada, se abre de nuevo.
        motor.volverAPrimerPlano(trasSegundoPlano: false)
        try await Task.sleep(nanoseconds: 300_000_000)
        XCTAssertEqual(f.hechos.count, 1)
        motor.volverAPrimerPlano(trasSegundoPlano: true)
        try await hasta("que se abra de nuevo") { f.hechos.count == 2 }
        XCTAssertTrue(f.hechos[0].cerrado)
        XCTAssertTrue(motor.enVivo)
        motor.detener()
        try await hasta("que pare") { !motor.enVivo && motor.ndi == nil }
        XCTAssertTrue(f.hechos.allSatisfy { $0.cerrado && !$0.usadoDespuesDeCerrar })
    }

    /// Aceptar el permiso «Red local» solo deja la app inactiva: NDI se anuncia otra vez, una sola vez y solo si nadie lo recibe.
    @MainActor
    func testSeReanunciaTrasElPermisoDeRedLocal() async throws {
        let f = FabricaFalsa()
        let (motor, ajustes) = motorNdi(f)
        motor.transmitir(ajustes, limites: .sinLimites)
        try await hasta("en vivo") { motor.enVivo }
        motor.volverAPrimerPlano(trasSegundoPlano: false)
        motor.volverAPrimerPlano(trasSegundoPlano: false)
        try await hasta("que se abra de nuevo") { f.hechos.count == 2 }
        motor.volverAPrimerPlano(trasSegundoPlano: false)
        try await Task.sleep(nanoseconds: 300_000_000)
        XCTAssertEqual(f.hechos.count, 2, "Una sola vez por transmisión")
        XCTAssertTrue(f.hechos[0].cerrado)
        XCTAssertTrue(motor.enVivo)
        motor.detener()
        try await hasta("que pare") { !motor.enVivo }
        // En la transmisión siguiente se puede otra vez.
        motor.transmitir(ajustes, limites: .sinLimites)
        try await hasta("en vivo otra vez") { motor.enVivo }
        motor.volverAPrimerPlano(trasSegundoPlano: false)
        try await hasta("que se abra de nuevo") { f.hechos.count == 4 }
        motor.detener()
        try await hasta("que pare") { !motor.enVivo && f.hechos.allSatisfy(\.cerrado) }
    }

    /// Parar en cualquier momento mientras conecta no deja la marca de agua puesta; y si se empieza de nuevo gratis, sí queda.
    @MainActor
    func testPararMientrasConectaQuitaLaMarca() async throws {
        let f = FabricaFalsa()
        let (motor, ajustes) = motorNdi(f)
        for paso in 0..<40 {
            motor.transmitir(ajustes, limites: .gratis)
            if paso < 20 { for _ in 0..<paso { await Task.yield() } }
            else { try await Task.sleep(nanoseconds: UInt64(paso - 19) * 500_000) }
            motor.detener()
            try await hasta("que pare") { !motor.enVivo && !motor.conectando && f.hechos.allSatisfy(\.cerrado) }
            try await Task.sleep(nanoseconds: 30_000_000)
            let puesta = await motor.marcaPuesta()
            XCTAssertFalse(puesta, "paso \(paso)")
        }
        motor.transmitir(ajustes, limites: .gratis)
        motor.detener()
        motor.transmitir(ajustes, limites: .gratis)
        try await hasta("en vivo") { motor.enVivo }
        let puesta = await motor.marcaPuesta()
        XCTAssertTrue(puesta)
        motor.detener()
        try await hasta("que pare") { !motor.enVivo }
    }

    /// Versión gratis: 720p, marca de agua (sale video aunque no haya cámara) y corte a los 5 minutos.
    @MainActor
    func testMotorGratis() async throws {
        let f = FabricaFalsa()
        let (motor, ajustes) = motorNdi(f)
        let reloj = RelojFalso()
        motor.reloj = reloj
        await motor.prenderCamara(ajustes)
        motor.aviso = nil
        motor.transmitir(ajustes, limites: .gratis)
        try await hasta("en vivo") { motor.enVivo }
        XCTAssertEqual(motor.restanteGratis, 300)
        f.hechos[0].estadoFalso.receptores = 1
        try await hasta("video con la marca de agua", segundos: 15) { !f.hechos[0].cuadros.isEmpty }
        let c = f.hechos[0].cuadros[0]
        XCTAssertEqual([c.ancho, c.alto].sorted(), [720, 1280])
        reloj.avanzar(300)
        motor.tic()
        XCTAssertEqual(motor.aviso, Limites.avisoCorte)
        try await hasta("que se corte") { !motor.enVivo }
        XCTAssertTrue(f.hechos[0].cerrado)
        XCTAssertFalse(f.hechos[0].usadoDespuesDeCerrar)
    }

    /// Tocar dos veces, o parar y empezar enseguida, deja una sola fuente abierta.
    @MainActor
    func testPararYEmpezarDejaUnaSolaFuente() async throws {
        let f = FabricaFalsa()
        let (motor, ajustes) = motorNdi(f)
        motor.transmitir(ajustes, limites: .sinLimites)
        motor.transmitir(ajustes, limites: .sinLimites)
        for _ in 0..<3 { motor.detener(); motor.transmitir(ajustes, limites: .sinLimites) }
        try await hasta("en vivo") { motor.enVivo && motor.ndi != nil }
        try await Task.sleep(nanoseconds: 500_000_000)
        XCTAssertEqual(f.hechos.filter { !$0.cerrado }.count, 1)
        motor.detener()
        try await hasta("que pare") { !motor.enVivo && f.hechos.allSatisfy(\.cerrado) }
        XCTAssertFalse(f.hechos.contains(where: \.usadoDespuesDeCerrar))
    }

    @MainActor
    func testSiNdiNoAbreLoDice() async throws {
        let f = FabricaFalsa()
        f.abre = false
        let (motor, ajustes) = motorNdi(f)
        motor.transmitir(ajustes, limites: .sinLimites)
        try await hasta("el aviso") { motor.aviso != nil && !motor.conectando }
        XCTAssertTrue(motor.aviso?.contains("Cancha Sur") == true)
        XCTAssertFalse(motor.enVivo)
        XCTAssertNil(motor.ndi)
    }
}
