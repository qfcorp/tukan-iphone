// Retorno (como vMix Call): dirección SRT, plan, vista tipo videollamada, ajustes guardados y recepción real por SRT.
import CoreMedia
import HaishinKit
import SRTHaishinKit
import XCTest
@testable import TuBroadcast

final class PruebasRetorno: XCTestCase {
    func lic(_ modulos: [String]) -> EstadoLicencia {
        .valida(Licencia(dispositivo: "cel", cliente: "c", plan: "completo", modulos: modulos, emitida: 0, vence: 1))
    }

    func testDireccionDelRetorno() {
        XCTAssertNil(ReglasRetorno.problema("srt://149.56.111.193:7020"))
        XCTAssertNil(ReglasRetorno.problema("  srt://192.168.1.10:9000?latency=200  "))
        XCTAssertNotNil(ReglasRetorno.problema(""))
        XCTAssertNotNil(ReglasRetorno.problema("rtmp://servidor/live"), "El retorno solo va por SRT")
        XCTAssertNotNil(ReglasRetorno.problema("srt://servidor"), "Sin puerto no sirve")
        XCTAssertNotNil(ReglasRetorno.problema("srt://:9000"))
    }

    func testRetornoVieneConElPlanQueTraeSRT() {
        XCTAssertFalse(ReglasRetorno.permitido(.gratis("")))
        XCTAssertFalse(ReglasRetorno.permitido(lic(["rtmp"])), "Básico (solo RTMP) no trae retorno")
        XCTAssertTrue(ReglasRetorno.permitido(lic(["rtmp", "srt"])), "Completo / Pase 24 h")
        XCTAssertTrue(ReglasRetorno.permitido(lic(["retorno"])))
    }

    func testVistaComoVideollamada() {
        XCTAssertEqual(VistaRetorno.chica.siguiente, .grande)
        XCTAssertEqual(VistaRetorno.grande.siguiente, .completa)
        XCTAssertEqual(VistaRetorno.completa.siguiente, .chica)
        XCTAssertEqual(VistaRetorno.completa.ancho(pantalla: 390, horizontal: false), 390)
        XCTAssertLessThan(VistaRetorno.chica.ancho(pantalla: 390, horizontal: false), VistaRetorno.grande.ancho(pantalla: 390, horizontal: false))
        XCTAssertLessThanOrEqual(VistaRetorno.chica.ancho(pantalla: 390, horizontal: false), 200)
    }

    func testLaImagenSeEscondeSiDejaDeLlegarVideo() {
        var v = VigiaImagen()
        let t0 = Date(timeIntervalSince1970: 1000)
        XCTAssertFalse(v.hayImagen(t0))
        v.llegoCuadro(t0)
        XCTAssertTrue(v.hayImagen(t0.addingTimeInterval(2.9)))
        XCTAssertFalse(v.hayImagen(t0.addingTimeInterval(3)), "A los 3 s sin cuadros no se deja congelado el último")
        v.llegoCuadro(t0.addingTimeInterval(10))
        XCTAssertTrue(v.hayImagen(t0.addingTimeInterval(11)))
        v.reiniciar()
        XCTAssertFalse(v.hayImagen(t0.addingTimeInterval(11)))
    }

    @MainActor
    func testAjustesDelRetornoSeGuardanYLosViejosSiguenSirviendo() throws {
        let llave = "tubroadcast_ajustes_v1"
        let antes = UserDefaults.standard.data(forKey: llave)
        defer { UserDefaults.standard.set(antes, forKey: llave) }
        // Ajustes guardados por la 1.0.1 (sin retorno): se leen igual.
        let viejo = #"{"conexiones":[{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","nombre":"vMix","url":"srt://1.2.3.4:9000","clave":""}],"bitrateKbps":3000,"resolucion":"720p","fps":30}"#
        UserDefaults.standard.set(Data(viejo.utf8), forKey: llave)
        let a = Ajustes()
        XCTAssertEqual(a.conexiones.count, 1)
        XCTAssertEqual(a.bitrateKbps, 3000)
        XCTAssertEqual(a.retornoUrl, "")
        XCTAssertTrue(a.retornoConImagen)
        a.retornoUrl = "srt://149.56.111.193:7020"
        a.retornoConImagen = false
        let b = Ajustes()
        XCTAssertEqual(b.retornoUrl, "srt://149.56.111.193:7020")
        XCTAssertFalse(b.retornoConImagen)
        XCTAssertEqual(b.conexiones.count, 1)
    }

    @MainActor
    func testEnlaceDeConfiguracionTraeElRetorno() {
        let llave = "tubroadcast_ajustes_v1"
        let antes = UserDefaults.standard.data(forKey: llave)
        defer { UserDefaults.standard.set(antes, forKey: llave) }
        UserDefaults.standard.removeObject(forKey: llave)
        let a = Ajustes()
        let enlace = URL(string: "tubroadcast://set/v1?conn[][url]=srt%3A%2F%2F1.2.3.4%3A9019&ret[url]=srt%3A%2F%2F1.2.3.4%3A7020")!
        print("ENLACE_PRUEBA", enlace.absoluteString, URLComponents(url: enlace, resolvingAgainstBaseURL: false)?.queryItems ?? [])
        let n = a.importarEnlace(URL(string: "tubroadcast://set/v1?conn[][url]=srt%3A%2F%2F1.2.3.4%3A9019&ret[url]=srt%3A%2F%2F1.2.3.4%3A7020")!)
        XCTAssertEqual(n, 1)
        XCTAssertEqual(a.retornoUrl, "srt://1.2.3.4:7020")
        // Una dirección que no es SRT no se acepta como retorno.
        _ = a.importarEnlace(URL(string: "tubroadcast://set/v1?ret[url]=rtmp%3A%2F%2Fx%2Flive")!)
        XCTAssertEqual(a.retornoUrl, "srt://1.2.3.4:7020")
    }

    func testDetectorDeCuadrosDaElTamanoDelVideo() throws {
        let d = DetectorCuadros()
        let llego = expectation(description: "cuadro")
        let caja = Caja()
        d.alCuadro = { t in caja.tamano = t; llego.fulfill() }
        var formato: CMVideoFormatDescription?
        XCTAssertEqual(CMVideoFormatDescriptionCreate(allocator: nil, codecType: kCMVideoCodecType_H264, width: 1280, height: 720, extensions: nil, formatDescriptionOut: &formato), noErr)
        var muestra: CMSampleBuffer?
        var tiempo = CMSampleTimingInfo(duration: .invalid, presentationTimeStamp: .zero, decodeTimeStamp: .invalid)
        XCTAssertEqual(CMSampleBufferCreate(allocator: nil, dataBuffer: nil, dataReady: true, makeDataReadyCallback: nil, refcon: nil,
                                            formatDescription: formato, sampleCount: 0, sampleTimingEntryCount: 1, sampleTimingArray: &tiempo,
                                            sampleSizeEntryCount: 0, sampleSizeArray: nil, sampleBufferOut: &muestra), noErr)
        let s = try XCTUnwrap(muestra)
        let stream = SRTStream(connection: SRTConnection())
        d.stream(stream, didOutput: s)
        d.stream(stream, didOutput: s) // el segundo, tan seguido, no vuelve a avisar
        wait(for: [llego], timeout: 1)
        XCTAssertEqual(caja.tamano, CGSize(width: 1280, height: 720))
    }

    /// Prueba de punta a punta en el Mac: un emisor SRT (como vMix) en modo Listener manda video y audio,
    /// y el receptor del retorno (Caller) los recibe: debe llegar imagen de 1280x720.
    @MainActor
    func testRecibeVideoPorSRTDeVerdad() async throws {
        await StreamSessionBuilderFactory.shared.register(SRTSessionFactory())
        let puerto = 17000 + Int.random(in: 0..<1000)
        // Emisor: «vMix» en modo listener que publica video de prueba.
        let constructor = try await StreamSessionBuilderFactory.shared.make(URL(string: "srt://:\(puerto)?mode=listener"))
        let hecho = try await constructor.setMode(.publish).build()
        let emisor = try XCTUnwrap(hecho)
        var video = await emisor.stream.videoSettings
        video.videoSize = CGSize(width: 1280, height: 720)
        try await emisor.stream.setVideoSettings(video)
        let conectarEmisor = Task { try await emisor.connect {} }
        try await Task.sleep(nanoseconds: 500_000_000)

        let retorno = ReceptorRetorno()
        retorno.prender("srt://127.0.0.1:\(puerto)", conImagen: true)
        // Manda cuadros de prueba durante unos segundos.
        let generador = GeneradorCuadros(tamano: CGSize(width: 1280, height: 720))
        var hubo = false
        for _ in 0..<120 {
            if let c = generador.siguiente() { await emisor.stream.append(c) }
            try await Task.sleep(nanoseconds: 33_000_000)
            if retorno.imagen != nil { hubo = true; break }
        }
        XCTAssertTrue(hubo, "Debe llegar la imagen al aire (estado: \(retorno.estado))")
        XCTAssertEqual(retorno.imagen, CGSize(width: 1280, height: 720))
        XCTAssertEqual(retorno.estado, .conectado)
        retorno.apagar()
        try await Task.sleep(nanoseconds: 300_000_000)
        XCTAssertEqual(retorno.estado, .apagado)
        XCTAssertNil(retorno.imagen)
        conectarEmisor.cancel()
        try? await emisor.close()
    }
}

private final class Caja: @unchecked Sendable { var tamano: CGSize? }

/// Hace cuadros de color (BGRA) con reloj para mandarlos por el emisor de prueba.
private final class GeneradorCuadros {
    let tamano: CGSize
    var n: Int64 = 0
    init(tamano: CGSize) { self.tamano = tamano }

    func siguiente() -> CMSampleBuffer? {
        var pixel: CVPixelBuffer?
        let attrs = [kCVPixelBufferIOSurfacePropertiesKey: [:]] as CFDictionary
        guard CVPixelBufferCreate(nil, Int(tamano.width), Int(tamano.height), kCVPixelFormatType_32BGRA, attrs, &pixel) == kCVReturnSuccess,
              let pixel else { return nil }
        CVPixelBufferLockBaseAddress(pixel, [])
        if let base = CVPixelBufferGetBaseAddress(pixel) {
            memset(base, Int32(n % 255), CVPixelBufferGetDataSize(pixel))
        }
        CVPixelBufferUnlockBaseAddress(pixel, [])
        var formato: CMVideoFormatDescription?
        CMVideoFormatDescriptionCreateForImageBuffer(allocator: nil, imageBuffer: pixel, formatDescriptionOut: &formato)
        guard let formato else { return nil }
        var tiempo = CMSampleTimingInfo(duration: CMTime(value: 1, timescale: 30),
                                        presentationTimeStamp: CMTime(value: n, timescale: 30), decodeTimeStamp: .invalid)
        n += 1
        var muestra: CMSampleBuffer?
        CMSampleBufferCreateReadyWithImageBuffer(allocator: nil, imageBuffer: pixel, formatDescription: formato,
                                                 sampleTiming: &tiempo, sampleBufferOut: &muestra)
        return muestra
    }
}
