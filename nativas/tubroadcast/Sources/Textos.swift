// Textos de la app en el idioma del iPhone.
// La CLAVE es el texto en español (idioma por defecto): si no hay traducción, sale en español.
// Las traducciones están en Recursos/<idioma>.lproj/Localizable.strings (es, en).
// Los textos de pantallas de SwiftUI (Text("..."), Button("..."), Section("...")...) se traducen solos con la misma clave;
// esta función es para los textos que no son de una vista (avisos del motor, errores, etiquetas de accesibilidad).
import Foundation

/// Texto traducido. Si trae «%@» o «%ld», se rellenan con los valores (en el mismo orden).
func tx(_ clave: String, _ valores: CVarArg...) -> String {
    let formato = NSLocalizedString(clave, comment: "")
    return valores.isEmpty ? formato : String(format: formato, locale: Locale.current, arguments: valores)
}
