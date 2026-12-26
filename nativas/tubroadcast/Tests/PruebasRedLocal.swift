// Imagen a la PC por un Wi-Fi sin internet: qué destinos son locales (mismas pruebas que Android) y qué aviso sale.
import XCTest
@testable import TuBroadcast

final class PruebasRedLocal: XCTestCase {
    private func srt(_ url: String) -> Conexion { Conexion(nombre: "a", url: url) }

    // MARK: - DestinoLocal (igual que DestinoLocalTest.kt)

    func testDirecciones() {
        for h in ["192.168.88.10", "10.0.0.5", "172.16.0.1", "172.31.255.1", "169.254.3.4", "PC-VMIX.local", "[fe80::1%wlan0]", "fd00::5"] {
            XCTAssertTrue(DestinoLocal.esLocal(host: h), h)
        }
        for h in ["", "203.0.113.10", "172.32.0.1", "172.15.0.1", "192.169.1.1", "a.rtmp.youtube.com", "2001:db8::1", "192.168.1", "192.168.1.300", "192.168.1.", "10.0.0.+5"] {
            XCTAssertFalse(DestinoLocal.esLocal(host: h), h)
        }
    }

    func testConexiones() {
        for u in ["ndi://Camara1", "omt://Camara1", "srt://192.168.88.10:9000", "SRT://PC-VMIX.local:9000?latency=200",
                  "srt://0.0.0.0:9000?mode=listener", "srt://[fe80::1]:9000", "rtmp://192.168.88.10/live/x",
                  "rtmp://192.168.88.10:1935/live/x", "rtmp://ana:clave@192.168.88.10/live"] {
            XCTAssertTrue(DestinoLocal.esLocal(srt(u)), u)
        }
        for u in ["srt://203.0.113.10:9015", "srt://203.0.113.10:9015?mode=caller", "rtmps://live-api-s.facebook.com:443/rtmp/x",
                  "rtmp://a.rtmp.youtube.com/192.168.1.5", "http://192.168.88.10"] {
            XCTAssertFalse(DestinoLocal.esLocal(srt(u)), u)
        }
    }

    func testConAlgoPorInternetNoEsTodoLocal() {
        let vmix = srt("srt://192.168.88.10:9000"), youtube = srt("rtmp://a.rtmp.youtube.com/live2/x")
        let cerca = "srt://192.168.88.10:9001", lejos = "srt://203.0.113.10:9001"
        XCTAssertTrue(DestinoLocal.todoLocal([vmix], retorno: nil))
        XCTAssertTrue(DestinoLocal.todoLocal([vmix], retorno: cerca))
        XCTAssertTrue(DestinoLocal.todoLocal([], retorno: cerca))
        XCTAssertFalse(DestinoLocal.todoLocal([vmix, youtube], retorno: nil))
        XCTAssertFalse(DestinoLocal.todoLocal([vmix], retorno: lejos))
        XCTAssertFalse(DestinoLocal.todoLocal([], retorno: nil))
    }

    // MARK: - Avisos

    private func red(_ redes: [(String, String)], porDatos: Bool = true, vpn: Bool = false) -> EstadoRed {
        EstadoRed(redes: redes.map { .init(nombre: $0.0, ip: DestinoLocal.ipv4($0.1)!, mascara: 0xFFFF_FF00) },
                  wifi: ["en0"], vpn: vpn, porDatos: porDatos)
    }
    private let vmix = Conexion(nombre: "a", url: "srt://192.168.88.10:9000")
    private let youtube = Conexion(nombre: "a", url: "rtmp://a.rtmp.youtube.com/live2")

    func testSinWifi() {
        for datos in [true, false] {
            XCTAssertEqual(AvisoRed.para(vmix, retorno: nil, red: red([], porDatos: datos)), .sinWifi)
            XCTAssertEqual(AvisoRed.para(srt("ndi://Camara1"), retorno: nil, red: red([], porDatos: datos)), .sinWifi)
        }
        XCTAssertEqual(AvisoRed.para(youtube, retorno: "srt://192.168.88.10:9001", red: red([])), .sinWifi, "El retorno también es local")
        XCTAssertNil(AvisoRed.para(youtube, retorno: nil, red: red([])), "Un destino de internet sale bien por los datos")
        XCTAssertNil(AvisoRed.para(nil, retorno: nil, red: red([])))
    }

    func testWifiSinInternet() {
        let e = red([("en0", "192.168.88.2")])
        XCTAssertEqual(AvisoRed.para(vmix, retorno: nil, red: e), .wifiSinInternet)
        XCTAssertEqual(AvisoRed.para(srt("omt://Camara1"), retorno: nil, red: e), .wifiSinInternet)
        XCTAssertNil(AvisoRed.para(youtube, retorno: nil, red: e))
        XCTAssertNil(AvisoRed.para(vmix, retorno: nil, red: red([("en0", "192.168.88.2")], porDatos: false)), "Wi-Fi normal: nada")
    }

    func testPcEnOtraRed() {
        let e = red([("en0", "192.168.1.2")])
        XCTAssertEqual(AvisoRed.para(vmix, retorno: nil, red: e), .otraRed)
        XCTAssertEqual(AvisoRed.para(srt("omt://Camara1"), retorno: "srt://192.168.88.10:9001", red: e), .otraRed)
        XCTAssertEqual(AvisoRed.para(srt("srt://0.0.0.0:9000?mode=listener"), retorno: nil, red: e), .wifiSinInternet)
        XCTAssertEqual(AvisoRed.para(srt("srt://PC-VMIX.local:9000"), retorno: nil, red: e), .wifiSinInternet)
        XCTAssertNil(AvisoRed.para(vmix, retorno: nil, red: red([("en0", "192.168.1.2")], porDatos: false)),
                     "Sin datos, el router lleva la señal a su otra red")
    }

    func testSinAvisosFalsosEnPuntoDeAccesoCableNiVpn() {
        for u in ["srt://172.20.10.2:9000", "srt://192.168.88.10:9000", "omt://Camara1"] {
            XCTAssertNil(AvisoRed.para(srt(u), retorno: nil, red: red([("bridge100", "172.20.10.1")])), "Punto de acceso: \(u)")
            XCTAssertNil(AvisoRed.para(srt(u), retorno: nil, red: red([("en5", "192.168.88.3")])), "Cable: \(u)")
            XCTAssertNil(AvisoRed.para(srt(u), retorno: nil, red: red([("en0", "192.168.1.2"), ("en5", "192.168.88.3")])), "Wi-Fi y cable: \(u)")
            XCTAssertNil(AvisoRed.para(srt(u), retorno: nil, red: red([("en0", "192.168.1.2")], vpn: true)), "VPN: \(u)")
            XCTAssertNil(AvisoRed.para(srt(u), retorno: nil, red: red([], vpn: true)), "VPN por datos: \(u)")
        }
    }

    /// Las llamadas por Wi-Fi crean una interfaz «ipsec» que no es una VPN del usuario.
    func testLlamadasPorWifiNoSonVpn() {
        XCTAssertFalse(EstadoRed.esVpn("ipsec0", porTunel: false))
        XCTAssertTrue(EstadoRed.esVpn("ipsec0", porTunel: true), "VPN IKEv2")
        XCTAssertTrue(EstadoRed.esVpn("utun3", porTunel: false))
    }

    /// Cargando por USB en una computadora aparece un «cable» 169.254.x.x que no lleva a la PC de vMix.
    func testCargandoPorUsbNoTapaLosAvisos() {
        let usb = ("en2", "169.254.10.5")
        XCTAssertEqual(AvisoRed.para(vmix, retorno: nil, red: red([usb])), .sinWifi)
        XCTAssertEqual(AvisoRed.para(vmix, retorno: nil, red: red([("en0", "192.168.1.2"), usb])), .otraRed)
        XCTAssertEqual(AvisoRed.para(vmix, retorno: nil, red: red([("en0", "192.168.88.2"), usb])), .wifiSinInternet)
        XCTAssertNil(AvisoRed.para(srt("srt://169.254.10.9:9000"), retorno: nil, red: red([usb])), "PC por cable directo")
        XCTAssertNil(AvisoRed.para(srt("omt://Camara1"), retorno: nil, red: red([usb])), "OMT por cable directo")
    }

    func testWifiSoloIPv6NoPideWifi() {
        var e = red([])
        e.wifiConectado = true
        for u in ["srt://[fd00::5]:9000", "omt://Camara1", "srt://PC-VMIX.local:9000"] {
            XCTAssertNil(AvisoRed.para(srt(u), retorno: nil, red: e), u)
        }
    }

    /// Lectura de verdad: el simulador ve las redes de la Mac.
    func testLeeLasRedesDelEquipo() throws {
        let e = EstadoRed.leer(wifi: [], porDatos: false)
        XCTAssertFalse(e.redes.isEmpty, "La Mac tiene red")
        XCTAssertFalse(e.redes.contains { $0.nombre.hasPrefix("lo") || $0.ip >> 24 == 127 })
        let r = try XCTUnwrap(e.redes.first)
        XCTAssertNotEqual(r.mascara, 0)
        XCTAssertTrue(r.alcanza(r.ip))
        if let ip = RedLocal.ip() { XCTAssertTrue(e.redes.contains { $0.ip == DestinoLocal.ipv4(ip) }) }
    }

    /// Sin internet la App Store puede tardar en contestar: la app abre igual, sin esperarla.
    @MainActor
    func testAbrirLaAppNoEsperaALaAppStore() async {
        var soltar: CheckedContinuation<Void, Never>?
        var cargo = false, reviso = false
        let tarea = TuBroadcastApp.enSegundoPlano(cargar: {
            await withCheckedContinuation { soltar = $0 }
            cargo = true
        }, revisar: { reviso = true })
        for _ in 0..<200 where soltar == nil || !reviso { try? await Task.sleep(nanoseconds: 10_000_000) }
        XCTAssertFalse(cargo, "La carga de planes sigue esperando y ya se volvió de la llamada")
        XCTAssertTrue(reviso, "Las compras pendientes no esperan a los planes")
        soltar?.resume()
        await tarea.value
        XCTAssertTrue(cargo)
    }
}
