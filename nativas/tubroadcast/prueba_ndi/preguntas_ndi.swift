// Preguntas concretas a la licencia y a la documentación del SDK de NDI. Solo imprime cuántas frases y en qué páginas
// aparecen ciertas palabras: el texto del SDK no se copia a este registro, que es público.
import Foundation
import PDFKit

let carpeta = CommandLine.arguments[1]
func paginas(_ nombre: String) -> [String] {
    guard let d = PDFDocument(url: URL(fileURLWithPath: carpeta + "/" + nombre)) else { print("No se pudo abrir \(nombre)"); exit(1) }
    return (0..<d.pageCount).map { (d.page(at: $0)?.string ?? "").lowercased().replacingOccurrences(of: "\n", with: " ") }
}
func preguntar(_ archivo: String, _ grupos: [[String]]) {
    let p = paginas(archivo)
    print("=== \(archivo): \(p.count) paginas")
    for g in grupos {
        var donde: [Int] = [], n = 0
        for (i, t) in p.enumerated() {
            let k = t.components(separatedBy: ". ").filter { f in g.allSatisfy { f.contains($0) } }.count
            if k > 0 { n += k; donde.append(i + 1) }
        }
        print("\(g.joined(separator: " + ")): \(n) frases, paginas \(donde)")
    }
}
preguntar("NDI SDK License Agreement.pdf", [
    ["ios"], ["android"], ["apple"], ["app store"], ["google play"], ["embedded"], ["embedded", "ios"], ["mobile"], ["fixed"],
    ["commercial license"], ["not", "ios"], ["separate", "license"], ["object code"], ["static"], ["distribut"], ["royalty"],
    ["ndi.video"], ["registered trademark"], ["link", "website"], ["about"], ["end user license"], ["confidential"],
    ["open source"], ["advanced"], ["logo"], ["prior written"]])
preguntar("NDI SDK Documentation.pdf", [
    ["ios"], ["app store"], ["android", "store"], ["nsbonjourservices"], ["nslocalnetworkusagedescription"], ["_ndi._tcp"],
    ["multicast", "entitlement"], ["com.apple.developer.networking.multicast"], ["entitlement"], ["info.plist"], ["simulator"],
    ["libndi_licenses"], ["registered trademark"], ["ndi.video"], ["nv12"], ["ios", "background"], ["ios", "commercial"], ["ios", "license"]])
