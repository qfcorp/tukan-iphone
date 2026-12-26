// Imagen a la PC de vMix por el Wi-Fi del router, aunque ese Wi-Fi no tenga internet y los datos móviles estén prendidos.
// iOS ya lo hace solo si la PC está en la misma red del iPhone: la ruta a esa red es más precisa que la de los datos
// (comprobado con SRT, RTMP y «.local»; ver NOTAS.md, 1.0.5). Aquí solo se avisa cuando la imagen no puede llegar.
import Foundation
import Network
import SwiftUI

/// Dice si la señal va a un equipo de la misma red o sale a internet.
/// Mismas reglas que Android (core/red/DestinoLocal.kt): si se cambian, cambiarlas en los dos.
enum DestinoLocal {
    /// 192.168.x.x, 10.x.x.x, 172.16-31.x.x, 169.254.x.x, IPv6 local o «nombre.local».
    static func esLocal(host: String) -> Bool {
        let h = limpio(host)
        if h.isEmpty { return false }
        if h.hasSuffix(".local") { return true }
        if h.contains(":") {
            return h.hasPrefix("fc") || h.hasPrefix("fd") || ["fe8", "fe9", "fea", "feb"].contains { h.hasPrefix($0) }
        }
        guard let ip = ipv4(h) else { return false }
        let a = ip >> 24, b = (ip >> 16) & 255
        return a == 10 || (a == 172 && (16...31).contains(b)) || (a == 192 && b == 168) || (a == 169 && b == 254)
    }

    static func esLocal(_ c: Conexion) -> Bool {
        switch c.tipo {
        case "OMT", "NDI": return true
        case "SRT": return esListener(c.url) || esLocal(host: host(c.url))
        case "RTMP", "RTMPS": return esLocal(host: host(c.url))
        default: return false
        }
    }

    static func esLocal(retorno url: String) -> Bool { esListener(url) || esLocal(host: host(url)) }

    /// true si hay al menos un destino y ninguno sale a internet.
    static func todoLocal(_ conexiones: [Conexion], retorno: String?) -> Bool {
        (!conexiones.isEmpty || retorno != nil) && conexiones.allSatisfy { esLocal($0) } && (retorno.map { esLocal(retorno: $0) } ?? true)
    }

    /// En Listener el iPhone espera a que lo llamen: eso solo funciona dentro de la red.
    static func esListener(_ url: String) -> Bool {
        guard let consulta = url.split(separator: "?", maxSplits: 1).dropFirst().first else { return false }
        return consulta.lowercased().split(separator: "&").contains("mode=listener")
    }

    /// Servidor de una dirección: sin protocolo, usuario, puerto ni ruta.
    static func host(_ url: String) -> String {
        var t = url.trimmingCharacters(in: .whitespacesAndNewlines)
        if let r = t.range(of: "://") { t = String(t[r.upperBound...]) }
        t = String(t.prefix { $0 != "/" && $0 != "?" })
        if let i = t.lastIndex(of: "@") { t = String(t[t.index(after: i)...]) }
        if t.hasPrefix("[") { return String(t.dropFirst().prefix { $0 != "]" }) }
        return String(t.prefix { $0 != ":" })
    }

    /// IPv4 escrita con sus cuatro números, o nil.
    static func ipv4(_ texto: String) -> UInt32? {
        let partes = limpio(texto).split(separator: ".", omittingEmptySubsequences: false)
        guard partes.count == 4 else { return nil }
        var ip: UInt32 = 0
        for p in partes {
            guard p.allSatisfy({ ("0"..."9").contains($0) }), let n = UInt32(p), n <= 255 else { return nil }
            ip = ip << 8 | n
        }
        return ip
    }

    private static func limpio(_ host: String) -> String {
        let h = host.trimmingCharacters(in: .whitespacesAndNewlines).trimmingCharacters(in: CharacterSet(charactersIn: "[]"))
        return h.prefix { $0 != "%" }.lowercased()
    }
}

/// Redes del iPhone en este momento.
struct EstadoRed: Equatable {
    struct Red: Equatable {
        var nombre: String
        var ip: UInt32
        var mascara: UInt32
        func alcanza(_ otra: UInt32) -> Bool { ip & mascara == otra & mascara }
        /// 169.254.x.x: se la puso sola, sin router (por ejemplo, el iPhone cargando por USB en una computadora).
        var automatica: Bool { EstadoRed.automatica(ip) }
    }
    /// Redes donde puede estar la PC: Wi-Fi, adaptador de cable o punto de acceso del iPhone.
    var redes: [Red] = []
    /// Interfaces que son Wi-Fi.
    var wifi: Set<String> = []
    var vpn = false
    /// Hay Wi-Fi, aunque sea solo con IPv6 (`redes` guarda las IPv4).
    var wifiConectado = false
    /// true si el internet del iPhone sale por los datos móviles.
    var porDatos = false

    /// Wi-Fi conectado y nada más: con cable, punto de acceso o VPN no se supone nada.
    var soloWifi: Bool { !vpn && !redes.isEmpty && redes.allSatisfy { wifi.contains($0.nombre) } }

    static func automatica(_ ip: UInt32) -> Bool { ip >> 16 == 0xA9FE }

    /// Una interfaz punto a punto es una VPN, menos las «ipsec» que iOS crea solo para las llamadas
    /// por Wi-Fi o VoLTE: esas cuentan solo si el internet del iPhone sale por un túnel.
    static func esVpn(_ nombre: String, porTunel: Bool) -> Bool { porTunel || !nombre.hasPrefix("ipsec") }

    static func leer(wifi: Set<String>, wifiConectado: Bool = false, porDatos: Bool, porTunel: Bool = false) -> EstadoRed {
        var e = EstadoRed(wifi: wifi, wifiConectado: wifiConectado, porDatos: porDatos)
        var lista: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&lista) == 0 else { return e }
        defer { freeifaddrs(lista) }
        var p = lista
        while let actual = p {
            let i = actual.pointee
            p = i.ifa_next
            let banderas = Int32(bitPattern: i.ifa_flags)
            guard let dir = i.ifa_addr, dir.pointee.sa_family == UInt8(AF_INET),
                  banderas & IFF_UP != 0, banderas & IFF_LOOPBACK == 0 else { continue }
            let nombre = String(cString: i.ifa_name)
            if nombre.hasPrefix("pdp_ip") { continue }   // datos móviles
            if banderas & IFF_POINTOPOINT != 0 {
                if esVpn(nombre, porTunel: porTunel) { e.vpn = true }
                continue
            }
            guard let mascara = i.ifa_netmask else { continue }
            e.redes.append(Red(nombre: nombre, ip: numero(dir), mascara: numero(mascara)))
        }
        return e
    }

    private static func numero(_ d: UnsafeMutablePointer<sockaddr>) -> UInt32 {
        d.withMemoryRebound(to: sockaddr_in.self, capacity: 1) { UInt32(bigEndian: $0.pointee.sin_addr.s_addr) }
    }
}

/// Qué decirle al camarógrafo cuando transmite a la PC por la red local.
enum AvisoRed: Equatable {
    case sinWifi, otraRed, wifiSinInternet

    /// - Parameter retorno: dirección del retorno si está prendido.
    static func para(_ conexion: Conexion?, retorno: String?, red: EstadoRed) -> AvisoRed? {
        let conexiones = conexion.map { [$0] } ?? []
        let hayLocal = conexiones.contains { DestinoLocal.esLocal($0) } || (retorno.map { DestinoLocal.esLocal(retorno: $0) } ?? false)
        guard hayLocal, !red.vpn else { return nil }
        let ips = (conexiones.map(\.url) + [retorno].compactMap { $0 })
            .filter { !DestinoLocal.esListener($0) }.map { DestinoLocal.host($0) }
            .filter { DestinoLocal.esLocal(host: $0) }.compactMap { DestinoLocal.ipv4($0) }
        // Un cable con dirección automática no lleva a una PC que tiene la IP del router.
        var red = red
        if !ips.isEmpty, !ips.contains(where: EstadoRed.automatica) {
            red.redes = red.redes.filter { !$0.automatica || red.wifi.contains($0.nombre) }
        }
        if red.redes.isEmpty { return red.wifiConectado ? nil : .sinWifi }
        guard red.porDatos, red.soloWifi else { return nil }
        // Con los datos prendidos, iOS manda por ellos lo que no es de la red del Wi-Fi.
        if ips.contains(where: { ip in !red.redes.contains { $0.alcanza(ip) } }) { return .otraRed }
        return DestinoLocal.todoLocal(conexiones, retorno: retorno) ? .wifiSinInternet : nil
    }

    var texto: String {
        switch self {
        case .sinWifi: return tx("Conecte el iPhone al Wi-Fi de la PC (o la PC al punto de acceso del iPhone).")
        case .otraRed: return tx("La PC está en otra red y la señal saldría por los datos móviles. Ponga la PC en la misma red del Wi-Fi o apague los datos móviles.")
        case .wifiSinInternet: return tx("El Wi-Fi no tiene internet, pero la imagen va por ahí. Si el iPhone pregunta si quiere usar los datos móviles, elija seguir con el Wi-Fi.")
        }
    }
}

/// Mira las redes del iPhone mientras se ve la cámara.
@MainActor
final class VigilanteRed: ObservableObject {
    /// nil hasta la primera lectura.
    @Published private(set) var estado: EstadoRed?
    private let internet = NWPathMonitor()
    private let wifi = NWPathMonitor(requiredInterfaceType: .wifi)

    /// Cada 3 segundos: el punto de acceso personal no avisa cuando aparece.
    func vigilar() async {
        let cola = DispatchQueue(label: "ec.tukan.red")
        if internet.queue == nil { internet.start(queue: cola); wifi.start(queue: cola) }
        while !Task.isCancelled {
            try? await Task.sleep(nanoseconds: estado == nil ? 1_000_000_000 : 3_000_000_000)
            let camino = internet.currentPath
            let porWifi = wifi.currentPath
            let nuevo = EstadoRed.leer(
                wifi: Set(porWifi.availableInterfaces.filter { $0.type == .wifi }.map(\.name)),
                wifiConectado: porWifi.status == .satisfied,
                porDatos: camino.status == .satisfied && camino.usesInterfaceType(.cellular) && !camino.usesInterfaceType(.wifi),
                porTunel: camino.usesInterfaceType(.other))
            if nuevo != estado { estado = nuevo }
        }
    }
}
