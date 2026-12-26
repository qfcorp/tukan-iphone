// Experimento: ¿por qué interfaz sale cada camino de la app? Se corre como root (sin privacidad de red local).
import Foundation
import HaishinKit
import Network
import RTMPHaishinKit
import SRTHaishinKit

func nota(_ t: String) { print(t); fflush(stdout) }
func dir(_ ip: String, _ p: UInt16) -> sockaddr_in {
    var a = sockaddr_in(); a.sin_len = 16; a.sin_family = UInt8(AF_INET); a.sin_port = p.bigEndian; a.sin_addr.s_addr = inet_addr(ip); return a
}
func con<R>(_ a: inout sockaddr_in, _ f: (UnsafePointer<sockaddr>) -> R) -> R {
    withUnsafePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { f($0) } }
}
func local(_ s: Int32) -> String {
    var a = sockaddr_in(); var n = socklen_t(16)
    _ = withUnsafeMutablePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { getsockname(s, $0, &n) } }
    return String(cString: inet_ntoa(a.sin_addr))
}
/// UDP suelto como libsrt: socket en 0.0.0.0 y sendto.
func udp(_ ip: String, _ puerto: UInt16, origen: String? = nil, atado: UInt32? = nil) {
    let s = socket(AF_INET, SOCK_DGRAM, 0)
    var o = dir(origen ?? "0.0.0.0", 0); _ = con(&o) { bind(s, $0, 16) }
    if var i = atado { setsockopt(s, IPPROTO_IP, IP_BOUND_IF, &i, 4) }
    var d = dir(ip, puerto)
    let r = con(&d) { sendto(s, "hola", 4, 0, $0, 16) }
    nota("  sendto \(ip):\(puerto) -> \(r) errno \(r < 0 ? errno : 0)")
    close(s)
}
func tcp(_ ip: String, _ puerto: UInt16) {
    let s = socket(AF_INET, SOCK_STREAM, 0); _ = fcntl(s, F_SETFL, O_NONBLOCK)
    var d = dir(ip, puerto); _ = con(&d) { connect(s, $0, 16) }
    nota("  connect TCP \(ip):\(puerto) origen elegido \(local(s))"); usleep(300_000); close(s)
}
func nw(_ ip: String, _ puerto: UInt16, _ tipo: NWInterface.InterfaceType? = nil) async {
    let p = NWParameters.tcp; if let tipo { p.requiredInterfaceType = tipo }
    let c = NWConnection(host: .init(ip), port: .init(rawValue: puerto)!, using: p)
    c.stateUpdateHandler = { e in nota("  NWConnection \(ip):\(puerto) \(e) por \(c.currentPath?.availableInterfaces.map(\.name) ?? [])") }
    c.start(queue: .global()); try? await Task.sleep(nanoseconds: 1_500_000_000); c.forceCancel()
}
let feth = if_nametoindex("feth0")
let cerca = "192.168.88.10", lejos = "192.168.99.10"
switch CommandLine.arguments[1] {
case "sockets":
    udp(cerca, 9101); tcp(cerca, 9102)
    udp(lejos, 9201); tcp(lejos, 9202)
    udp(lejos, 9203, origen: "192.168.88.2")
    udp(lejos, 9204, atado: feth)
    await nw(cerca, 9103); await nw(lejos, 9205)
case "haishin":
    for (ip, b) in [(cerca, 93), (lejos, 94)] {
        let srt = SRTConnection()
        do { try await srt.connect(URL(string: "srt://\(ip):\(b)01")!) } catch { nota("  SRT \(ip): \(error)") }
        let rtmp = RTMPConnection()
        let t = Task { do { _ = try await rtmp.connect("rtmp://\(ip):\(b)02/live") } catch { nota("  RTMP \(ip): \(error)") } }
        try? await Task.sleep(nanoseconds: 3_000_000_000); t.cancel()
    }
case "nombre":
    let srt = SRTConnection()
    do { try await srt.connect(URL(string: "srt://pc-vmix-prueba.local:9501")!) } catch { nota("  SRT .local: \(error)") }
    let rtmp = RTMPConnection()
    do { _ = try await rtmp.connect("rtmp://pc-vmix-prueba.local:9502/live") } catch { nota("  RTMP .local: \(error)") }
case "escucha":
    // Como OMT/NDI: escucha TCP y UDP en todas las interfaces y contesta.
    let l = socket(AF_INET, SOCK_STREAM, 0); var a = dir("0.0.0.0", 6400); _ = con(&a) { bind(l, $0, 16) }; listen(l, 5)
    let u = socket(AF_INET, SOCK_DGRAM, 0); var b = dir("0.0.0.0", 9601); _ = con(&b) { bind(u, $0, 16) }
    let uo = socket(AF_INET, SOCK_DGRAM, 0); var c = dir("192.168.88.2", 9602); _ = con(&c) { bind(uo, $0, 16) }
    nota("  escuchando")
    for s in [u, uo] { Thread.detachNewThread {
        while true {
            var o = sockaddr_in(); var n = socklen_t(16); var x = [UInt8](repeating: 0, count: 100)
            let r = withUnsafeMutablePointer(to: &o) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { recvfrom(s, &x, 100, 0, $0, &n) } }
            if r > 0 { let e = con(&o) { sendto(s, "eco", 3, 0, $0, 16) }; nota("  UDP de \(String(cString: inet_ntoa(o.sin_addr))) contestado \(e)") }
        }
    } }
    try? await Task.sleep(nanoseconds: 12_000_000_000)
default: break
}
