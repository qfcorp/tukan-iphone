// Salida OMT: dirección, licencia, nombre en la red y pruebas de punta a punta con un receptor de verdad (TCP).
// El receptor habla el protocolo de https://github.com/openmediatransport/libomtnet/blob/master/PROTOCOL.md
import AVFoundation
import CoreMedia
import HaishinKit
import XCTest
@testable import TuBroadcast

final class PruebasOmt: XCTestCase {
    func lic(_ modulos: [String]) -> EstadoLicencia {
        .valida(Licencia(dispositivo: "cel", cliente: "c", plan: "completo", modulos: modulos, emitida: 0, vence: 1))
    }

    // MARK: - Dirección

    func testLaDireccionOmtSeReconoce() {
        let c = Conexion(nombre: "vMix", url: "  OMT://Camara1 ")
        XCTAssertEqual(c.tipo, "OMT")
        XCTAssertNil(c.problema)
        XCTAssertEqual(c.direccionFinal?.absoluteString, "omt://Camara1?calidad=baja")
        XCTAssertEqual(Conexion(nombre: "vMix", url: "omt://Cancha%20Sur?calidad=alta").direccionFinal?.absoluteString,
                       "omt://Cancha%20Sur?calidad=alta")
        XCTAssertNotNil(Conexion(nombre: "Cámara", url: "omt://Cámara 2").direccionFinal, "Con tildes y espacios también")
        XCTAssertNotNil(Conexion(nombre: "", url: "omt://Camara1").problema, "El nombre de la conexión sigue siendo obligatorio")
        // Los demás protocolos siguen igual.
        XCTAssertEqual(Conexion(nombre: "a", url: "srt://1.2.3.4:9000").tipo, "SRT")
        XCTAssertNotNil(Conexion(nombre: "a", url: "omtx://Camara1").problema)
    }

    func testNombreDeLaFuente() {
        func fuente(_ url: String, _ nombre: String = "Mi conexión") -> String { ReglasOmt.fuente(url: url, nombreConexion: nombre) }
        XCTAssertEqual(fuente("omt://Camara1"), "Camara1")
        XCTAssertEqual(fuente("omt://Camara1?calidad=media"), "Camara1")
        XCTAssertEqual(fuente("omt://Camara%201"), "Camara 1")
        XCTAssertEqual(fuente("omt://Camara 1/"), "Camara 1")
        XCTAssertEqual(fuente("omt://C%C3%A1mara"), "Cámara")
        XCTAssertEqual(fuente("omt://100%"), "100%", "Un % suelto se deja tal cual")
        XCTAssertEqual(fuente("omt://"), "Mi conexión")
        XCTAssertEqual(fuente("omt://?calidad=alta"), "Mi conexión")
        XCTAssertEqual(fuente("omt://%20", "  "), "TuBroadcast")
        XCTAssertEqual(fuente("omt://" + String(repeating: "a", count: 60)).count, 40)
    }

    func testCalidadDeLaDireccion() {
        XCTAssertEqual(ReglasOmt.calidad(url: "omt://Camara1"), .baja)
        XCTAssertEqual(ReglasOmt.calidad(url: "omt://Camara1?calidad=media"), .media)
        XCTAssertEqual(ReglasOmt.calidad(url: "omt://Camara1?otra=1&Calidad=ALTA"), .alta)
        XCTAssertEqual(ReglasOmt.calidad(url: "omt://Camara1?calidad=rara"), .baja)
        XCTAssertEqual(ReglasOmt.conCalidad(url: "omt://Camara 1?calidad=media", .alta), "omt://Camara 1?calidad=alta")
        XCTAssertEqual(ReglasOmt.conCalidad(url: "omt://Camara1?calidad=media", .baja), "omt://Camara1")
        XCTAssertEqual(CalidadOmt.allCases.map(\.valorC), [1, 50, 100])
    }

    // MARK: - Licencia

    func testLicencia() {
        XCTAssertEqual(Limites.para(tipoConexion: "OMT", estado: .gratis("")), .gratis)
        XCTAssertEqual(Limites.para(tipoConexion: "OMT", estado: lic(["rtmp", "abr", "grove"])), .gratis, "Básico: con los límites gratis")
        XCTAssertEqual(Limites.para(tipoConexion: "OMT", estado: lic(["rtmp", "srt"])), .gratis)
        XCTAssertEqual(Limites.para(tipoConexion: "OMT", estado: lic(["omt"])), .sinLimites)
        XCTAssertEqual(Limites.para(tipoConexion: "OMT", estado: lic(["rtmp", "srt", "ndi"])), .sinLimites,
                       "Las licencias ya emitidas (Completo y Pase 24 h) traen ndi y no omt")
        XCTAssertEqual(Limites.para(tipoConexion: "RTMP", estado: lic(["omt"])), .gratis)
    }

    // MARK: - Nombre en la red

    func testNombreBonjour() {
        XCTAssertEqual(ReglasOmt.nombreBonjour(equipo: "iPhone", fuente: "Camara1"), "iPhone (Camara1)")
        XCTAssertEqual(ReglasOmt.nombreBonjour(equipo: "iPhone", fuente: "Camara1", numero: 2), "iPhone-2 (Camara1)")
        XCTAssertEqual(ReglasOmt.nombreBonjour(equipo: "iPhone de Ana (2)", fuente: "Camara (A)"), "iPhone de Ana 2 (Camara (A))",
                       "El receptor corta en el primer paréntesis: el equipo no lleva")
        XCTAssertEqual(ReglasOmt.nombreBonjour(equipo: "()", fuente: "Camara1"), "iPhone (Camara1)")
        for (equipo, fuente) in [(String(repeating: "ñ", count: 50), "Camara1"),
                                 ("iPhone", String(repeating: "á", count: 40)),
                                 (String(repeating: "📷", count: 30), String(repeating: "🎥", count: 40))] {
            for numero in [1, 2] {
                let n = ReglasOmt.nombreBonjour(equipo: equipo, fuente: fuente, numero: numero)
                XCTAssertLessThanOrEqual(n.utf8.count, 63, n)
                XCTAssertTrue(n.hasSuffix(")"), n)
                XCTAssertFalse(n.hasPrefix(" "), n)
                XCTAssertFalse(n.contains("()"), n)
            }
        }
        XCTAssertTrue(ReglasOmt.nombreBonjour(equipo: String(repeating: "ñ", count: 50), fuente: "Camara1").hasSuffix(" (Camara1)"),
                      "Primero se acorta el equipo, no la fuente")
    }

    func testLaAppDeclaraElServicioOmt() {
        XCTAssertEqual(Bundle.main.object(forInfoDictionaryKey: "NSBonjourServices") as? [String], ["_omt._tcp"])
        XCTAssertNotNil(Bundle.main.object(forInfoDictionaryKey: "NSLocalNetworkUsageDescription"))
    }

    // MARK: - Cuadros por segundo

    func testRitmoRespetaLosCuadrosPedidos() {
        func cuenta(entrada: Double, fps: Int, segundos: Double = 10) -> Int {
            var r = RitmoCuadros(fps: fps)
            return (0..<Int(entrada * segundos)).filter { r.toca(Double($0) / entrada) }.count
        }
        XCTAssertEqual(cuenta(entrada: 30, fps: 30), 300)
        XCTAssertEqual(Double(cuenta(entrada: 60, fps: 30)), 300, accuracy: 2)
        XCTAssertEqual(Double(cuenta(entrada: 30, fps: 24)), 240, accuracy: 3)
        XCTAssertEqual(cuenta(entrada: 24, fps: 60), 240, "Si llegan menos, pasan todos")
        // Si el reloj salta (cambio de cámara), sigue.
        var r = RitmoCuadros(fps: 30)
        XCTAssertTrue(r.toca(1000))
        XCTAssertTrue(r.toca(5))
        XCTAssertFalse(r.toca(5.01))
    }

    // MARK: - De punta a punta

    /// Mezclador de verdad → SalidaOmt → receptor TCP: video VMX1 de 1280x720, audio FPA1, tally y silencio.
    func testElReceptorRecibeVideoYAudio() async throws {
        let salida = SalidaOmt(fuente: "Camara1", calidad: .baja, tamano: CGSize(width: 1280, height: 720), fps: 30)
        let abierto = await salida.abrir()
        let puerto = try XCTUnwrap(abierto)
        XCTAssertTrue((6400...6600).contains(puerto))
        let mezclador = MediaMixer(captureSessionMode: .manual)
        await mezclador.startRunning()
        await mezclador.addOutput(salida)
        // La fuente entrega 1920x1080 en BGRA (como el mezclador con marca de agua): debe salir en 1280x720.
        let fuente = FuenteDePrueba(ancho: 1920, alto: 1080)
        let bombeo = Task {
            while !Task.isCancelled {
                if let v = fuente.video() { await mezclador.append(v) }
                if let (a, t) = fuente.audio() { await mezclador.append(a, when: t) }
                try? await Task.sleep(nanoseconds: 20_000_000)
            }
        }
        defer { bombeo.cancel() }

        let r = try ReceptorOmt(puerto: puerto)
        let info = await r.esperar(ReceptorOmt.meta) { String(decoding: $0, as: UTF8.self).contains("<OMTInfo ProductName=\"TuBroadcast") }
        XCTAssertNotNil(info, "Al conectarse, el emisor se presenta")
        r.mandar("<OMTSubscribe Metadata=\"true\" />")
        r.mandar("<OMTSubscribe Video=\"true\" />")
        r.mandar("<OMTSubscribe Audio=\"true\" />")
        r.mandar("<OMTTally Preview=\"false\" Program==\"true\" />")

        let v = await r.esperar(ReceptorOmt.video)
        let video = try XCTUnwrap(v, "Debe llegar video")
        XCTAssertEqual(video.entero(0), 0x31584D56, "Códec VMX1")
        XCTAssertEqual(video.entero(4), 1280)
        XCTAssertEqual(video.entero(8), 720)
        XCTAssertEqual(video.entero(12), 30_000)
        XCTAssertEqual(video.entero(16), 1000)
        XCTAssertEqual(video.entero(28), 709)
        XCTAssertGreaterThan(video.count, 32 + 1000, "Trae la imagen comprimida")

        let a = await r.esperar(ReceptorOmt.audio)
        let audio = try XCTUnwrap(a, "Debe llegar audio")
        XCTAssertEqual(audio.entero(0), 0x31415046, "Códec FPA1")
        XCTAssertEqual(audio.entero(4), 48_000)
        let muestras = Int(audio.entero(8)), canales = Int(audio.entero(12)), activos = UInt32(bitPattern: audio.entero(16))
        XCTAssertGreaterThan(muestras, 0)
        XCTAssertGreaterThan(canales, 0)
        XCTAssertEqual(audio.count, 24 + muestras * 4 * activos.nonzeroBitCount)
        XCTAssertGreaterThan(activos, 0, "Hay sonido")

        try await hasta("el tally al aire y un receptor") {
            let e = await salida.estado()
            return e.alAire && !e.enPrevio && e.receptores == 1 && e.bytes > 0
        }
        // Micrófono en silencio (igual que Motor.alternarSilencio): los canales dejan de viajar.
        var ajustes = await mezclador.audioMixerSettings
        var pista = ajustes.tracks[0] ?? .init()
        pista.isMuted = true
        ajustes.tracks[0] = pista
        await mezclador.setAudioMixerSettings(ajustes)
        let mudo = await r.esperar(ReceptorOmt.audio) { $0.entero(16) == 0 }
        XCTAssertEqual(mudo?.count, 24, "En silencio va la cabecera sin sonido")

        r.mandar("<OMTTally Preview=\"true\" Program==\"false\" />")
        try await hasta("el tally en previo") { let e = await salida.estado(); return e.enPrevio && !e.alAire }
        r.cerrar()
        try await hasta("que se vaya el receptor") { await salida.estado().receptores == 0 }
        await mezclador.removeOutput(salida)
        await salida.cerrar()
        await salida.cerrar()   // dos veces no hace daño
        XCTAssertFalse(RedLocal.contesta(puerto: puerto), "El puerto queda libre")
        await mezclador.stopRunning()
    }

    func testFormatosDeAudio() async throws {
        let salida = SalidaOmt(fuente: "Audio", calidad: .baja, tamano: CGSize(width: 1280, height: 720), fps: 30)
        let abierto = await salida.abrir()
        let r = try ReceptorOmt(puerto: try XCTUnwrap(abierto))
        r.mandar("<OMTSubscribe Audio=\"true\" />")
        let mezclador = MediaMixer(captureSessionMode: .manual)
        let casos: [(AVAudioCommonFormat, Bool)] = [(.pcmFormatFloat32, false), (.pcmFormatFloat32, true),
                                                    (.pcmFormatInt16, false), (.pcmFormatInt16, true),
                                                    (.pcmFormatInt32, false), (.pcmFormatInt32, true)]
        for (formato, intercalado) in casos {
            let f = try XCTUnwrap(AVAudioFormat(commonFormat: formato, sampleRate: 48_000, channels: 2, interleaved: intercalado))
            let b = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: f, frameCapacity: 480))
            b.frameLength = 480
            // Izquierdo 0,5 y derecho -0,25.
            for i in 0..<480 { for c in 0..<2 {
                let v: Float = c == 0 ? 0.5 : -0.25
                b.floatChannelData?[c][i * b.stride] = v
                b.int16ChannelData?[c][i * b.stride] = Int16(v * 32768)
                b.int32ChannelData?[c][i * b.stride] = Int32(v * 2_147_483_648)
            } }
            var llego: Data?
            for _ in 0..<20 where llego == nil {   // el primero puede salir antes de que el emisor lea el pedido
                salida.mixer(mezclador, didOutput: b, when: AVAudioTime(hostTime: mach_absolute_time()))
                llego = await r.esperar(ReceptorOmt.audio, segundos: 0.3)
            }
            let d = try XCTUnwrap(llego, "\(formato.rawValue) \(intercalado)")
            XCTAssertEqual(d.entero(8), 480)
            XCTAssertEqual(d.entero(12), 2)
            XCTAssertEqual(d.entero(16), 3)
            XCTAssertEqual(d.count, 24 + 480 * 2 * 4)
            XCTAssertEqual(Float(bitPattern: UInt32(bitPattern: d.entero(24 + 479 * 4))), 0.5, accuracy: 0.001, "\(formato.rawValue) \(intercalado)")
            XCTAssertEqual(Float(bitPattern: UInt32(bitPattern: d.entero(24 + 480 * 4))), -0.25, accuracy: 0.001, "\(formato.rawValue) \(intercalado)")
            while await r.esperar(ReceptorOmt.audio, segundos: 0.05) != nil {}   // nada pendiente para el caso siguiente
        }
        r.cerrar()
        await salida.cerrar()
    }

    @MainActor
    func ajustesOmt(_ url: String) -> Ajustes {
        let a = Ajustes()
        a.conexiones = [Conexion(nombre: "vMix", url: url)]
        a.activa = a.conexiones.first?.id
        a.resolucion = .p1080
        a.fps = 30
        return a
    }

    /// El motor completo en versión gratis: 1080p pedido sale en 720p con la marca de agua, y a los 5 minutos se corta solo.
    @MainActor
    func testMotorGratisPorOmt() async throws {
        let llave = "tubroadcast_ajustes_v1"
        let antes = UserDefaults.standard.data(forKey: llave)
        defer { UserDefaults.standard.set(antes, forKey: llave) }
        let motor = Motor()
        let reloj = RelojFalso()
        motor.reloj = reloj
        let ajustes = ajustesOmt("omt://Cancha%20Sur")
        await motor.prenderCamara(ajustes)
        motor.aviso = nil   // en el simulador no hay cámara
        motor.transmitir(ajustes, limites: .gratis)
        try await hasta("que esté en vivo") { motor.enVivo }
        XCTAssertEqual(motor.limitesActuales, .gratis)
        XCTAssertEqual(motor.restanteGratis, 300)
        XCTAssertEqual(motor.omt?.fuente, "Cancha Sur")
        let puerto = try XCTUnwrap(motor.omt?.puerto)

        let r = try ReceptorOmt(puerto: puerto)
        r.mandar("<OMTSubscribe Video=\"true\" />")
        r.mandar("<OMTTally Preview=\"false\" Program==\"true\" />")
        // Aunque no haya cámara, el mezclador sigue dibujando la marca de agua: ese es el video que sale.
        let v = await r.esperar(ReceptorOmt.video, segundos: 15)
        let video = try XCTUnwrap(v, "Con marca de agua también sale video")
        XCTAssertEqual([video.entero(4), video.entero(8)].sorted(), [720, 1280])
        motor.tic()
        try await hasta("receptor y tally en pantalla") { motor.omt?.receptores == 1 && motor.omt?.alAire == true }

        reloj.avanzar(300)
        motor.tic()
        XCTAssertEqual(motor.aviso, Limites.avisoCorte)
        try await hasta("que se corte") { !motor.enVivo }
        XCTAssertNil(motor.omt)
        XCTAssertFalse(RedLocal.contesta(puerto: puerto))
        r.cerrar()
    }

    /// Parar y empezar enseguida (o tocar dos veces) no deja dos salidas ni el puerto ocupado.
    @MainActor
    func testPararYEmpezarNoDejaDosSalidas() async throws {
        let llave = "tubroadcast_ajustes_v1"
        let antes = UserDefaults.standard.data(forKey: llave)
        defer { UserDefaults.standard.set(antes, forKey: llave) }
        func abiertos() -> [Int] { (6400...6420).filter { RedLocal.contesta(puerto: $0) } }
        let previos = abiertos()
        let motor = Motor()
        let ajustes = ajustesOmt("omt://Camara1?calidad=media")
        motor.transmitir(ajustes, limites: .sinLimites)
        motor.transmitir(ajustes, limites: .sinLimites)
        try await hasta("en vivo") { motor.enVivo }
        XCTAssertEqual(abiertos().count, previos.count + 1)
        let puerto = try XCTUnwrap(motor.omt?.puerto)
        for _ in 0..<3 { motor.detener(); motor.transmitir(ajustes, limites: .sinLimites) }
        try await hasta("en vivo otra vez") { motor.enVivo && motor.omt != nil }
        try await Task.sleep(nanoseconds: 500_000_000)
        XCTAssertTrue(motor.enVivo)
        XCTAssertEqual(motor.omt?.puerto, puerto, "Vuelve al mismo puerto")
        XCTAssertEqual(abiertos().count, previos.count + 1)
        // Al volver a la app el puerto sigue vivo: no se cambia.
        motor.volverAPrimerPlano(trasSegundoPlano: true)
        try await Task.sleep(nanoseconds: 300_000_000)
        XCTAssertEqual(motor.omt?.puerto, puerto)
        // Empezar y parar enseguida: queda parado.
        motor.detener()
        motor.transmitir(ajustes, limites: .sinLimites)
        motor.detener()
        try await Task.sleep(nanoseconds: 700_000_000)
        XCTAssertFalse(motor.enVivo)
        XCTAssertFalse(motor.conectando)
        XCTAssertNil(motor.omt)
        XCTAssertEqual(abiertos(), previos)
    }

    /// Se anuncia de verdad por Bonjour y otro buscador de la red lo encuentra con el nombre que pide el protocolo.
    @MainActor
    func testSeAnunciaPorBonjour() async throws {
        let fuente = "Prueba\(Int.random(in: 1000...9999))"
        let anuncio = AnuncioOmt(equipo: "iPhone", fuente: fuente)
        anuncio.publicar(puerto: 6599)
        defer { anuncio.quitar() }
        try await hasta("el anuncio (error \(anuncio.codigoError ?? 0))", segundos: 15) { anuncio.publicado }
        XCTAssertNil(anuncio.problema)
        let buscador = Buscador()
        buscador.empezar()
        try await hasta("que aparezca en la lista", segundos: 15) { buscador.nombres.contains("iPhone (\(fuente))") }
        // Otro equipo con el mismo nombre: queda como iPhone-2, sin romper el formato.
        let repetido = AnuncioOmt(equipo: "iPhone", fuente: fuente)
        repetido.publicar(puerto: 6598)
        defer { repetido.quitar() }
        try await hasta("el segundo anuncio", segundos: 15) { buscador.nombres.contains("iPhone-2 (\(fuente))") }
        buscador.parar()
    }

    // MARK: - Ayudas

    /// Espera (sin trabar el hilo principal) hasta que se cumpla.
    @MainActor
    func hasta(_ que: String, segundos: Double = 10, _ listo: @escaping () async -> Bool) async throws {
        let fin = Date().addingTimeInterval(segundos)
        while Date() < fin {
            if await listo() { return }
            try await Task.sleep(nanoseconds: 50_000_000)
        }
        XCTFail("No pasó a tiempo: \(que)")
    }
}

private final class Buscador: NSObject, NetServiceBrowserDelegate {
    private let b = NetServiceBrowser()
    private(set) var nombres: Set<String> = []
    func empezar() { b.delegate = self; b.searchForServices(ofType: "_omt._tcp.", inDomain: "local.") }
    func parar() { b.stop() }
    func netServiceBrowser(_ browser: NetServiceBrowser, didFind service: NetService, moreComing: Bool) { nombres.insert(service.name) }
}

/// Receptor OMT mínimo: lo que haría vMix al agregar la fuente.
private final class ReceptorOmt: @unchecked Sendable {
    static let meta = 1, video = 2, audio = 4
    private let s: Int32
    private var abierto = true

    init(puerto: Int) throws {
        s = socket(AF_INET, SOCK_STREAM, 0)
        var si: Int32 = 1
        setsockopt(s, SOL_SOCKET, SO_NOSIGPIPE, &si, socklen_t(MemoryLayout<Int32>.size))
        var dir = sockaddr_in()
        dir.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        dir.sin_family = sa_family_t(AF_INET)
        dir.sin_port = in_port_t(puerto).bigEndian
        dir.sin_addr.s_addr = inet_addr("127.0.0.1")
        let r = withUnsafePointer(to: &dir) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { connect(s, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) }
        }
        guard r == 0 else { throw POSIXError(.ECONNREFUSED) }
    }

    func cerrar() { if abierto { abierto = false; close(s) } }
    deinit { cerrar() }

    /// Cabecera de 16 bytes + texto terminado en NUL.
    func mandar(_ xml: String) {
        var d = Data([1, UInt8(Self.meta)])
        d.append(Data(count: 10))   // hora (8) y metadatos del cuadro (2)
        withUnsafeBytes(of: Int32(xml.utf8.count + 1).littleEndian) { d.append(contentsOf: $0) }
        d.append(contentsOf: xml.utf8)
        d.append(0)
        d.withUnsafeBytes { _ = send(s, $0.baseAddress, d.count, 0) }
    }

    /// Lee cuadros hasta encontrar uno de ese tipo que cumpla (devuelve lo que va después de la cabecera).
    func esperar(_ tipo: Int, segundos: Double = 10, _ cumple: @escaping (Data) -> Bool = { _ in true }) async -> Data? {
        await withCheckedContinuation { c in
            DispatchQueue.global().async {
                let fin = Date().addingTimeInterval(segundos)
                while Date() < fin, let (t, d) = self.cuadro(fin) {
                    if t == tipo && cumple(d) { c.resume(returning: d); return }
                }
                c.resume(returning: nil)
            }
        }
    }

    private func cuadro(_ fin: Date) -> (Int, Data)? {
        guard hayDatos(fin), let h = leer(16), h[0] == 1 else { return nil }
        let largo = Int(h.entero(12))
        guard largo >= 0, largo < 12_000_000, let d = leer(largo) else { return nil }
        return (Int(h[1]), d)
    }

    private func hayDatos(_ fin: Date) -> Bool {
        var p = pollfd(fd: s, events: Int16(POLLIN), revents: 0)
        return poll(&p, 1, Int32(max(0, fin.timeIntervalSinceNow * 1000))) > 0
    }

    private func leer(_ n: Int) -> Data? {
        var d = Data(count: n)
        var i = 0
        while i < n {
            let r = d.withUnsafeMutableBytes { recv(s, $0.baseAddress! + i, n - i, 0) }
            if r <= 0 { return nil }
            i += r
        }
        return d
    }
}

private extension Data {
    /// Entero de 32 bits (little-endian) en esa posición.
    func entero(_ i: Int) -> Int32 {
        guard count >= i + 4 else { return -1 }
        return (0..<4).reduce(Int32(0)) { $0 | Int32(bitPattern: UInt32(self[startIndex + i + $1]) << (8 * UInt32($1))) }
    }
}

/// Video de colores que cambian (BGRA) y un tono de audio, con hora real.
private final class FuenteDePrueba: @unchecked Sendable {
    let ancho: Int, alto: Int
    private var n = 0
    private var fase = 0.0

    init(ancho: Int, alto: Int) { self.ancho = ancho; self.alto = alto }

    func video() -> CMSampleBuffer? {
        var pixel: CVPixelBuffer?
        CVPixelBufferCreate(nil, ancho, alto, kCVPixelFormatType_32BGRA, [kCVPixelBufferIOSurfacePropertiesKey: [:]] as CFDictionary, &pixel)
        guard let pixel else { return nil }
        CVPixelBufferLockBaseAddress(pixel, [])
        if let base = CVPixelBufferGetBaseAddress(pixel) {
            let paso = CVPixelBufferGetBytesPerRow(pixel)
            for y in 0..<alto { memset(base + y * paso, Int32((y / 8 + n) % 256), paso) }
        }
        CVPixelBufferUnlockBaseAddress(pixel, [])
        n += 1
        var formato: CMVideoFormatDescription?
        CMVideoFormatDescriptionCreateForImageBuffer(allocator: nil, imageBuffer: pixel, formatDescriptionOut: &formato)
        guard let formato else { return nil }
        var tiempo = CMSampleTimingInfo(duration: CMTime(value: 1, timescale: 30),
                                        presentationTimeStamp: CMClockGetTime(CMClockGetHostTimeClock()), decodeTimeStamp: .invalid)
        var muestra: CMSampleBuffer?
        CMSampleBufferCreateReadyWithImageBuffer(allocator: nil, imageBuffer: pixel, formatDescription: formato,
                                                 sampleTiming: &tiempo, sampleBufferOut: &muestra)
        return muestra
    }

    func audio() -> (AVAudioPCMBuffer, AVAudioTime)? {
        guard let f = AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 1),
              let b = AVAudioPCMBuffer(pcmFormat: f, frameCapacity: 960) else { return nil }
        b.frameLength = 960
        for i in 0..<960 { b.floatChannelData?[0][i] = Float(sin(fase + Double(i) * 0.06)) * 0.5 }
        fase += 960 * 0.06
        return (b, AVAudioTime(hostTime: mach_absolute_time()))
    }
}
