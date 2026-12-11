import Foundation

/// Aktuelle Temperatur laut einer Quelle (Messstation, Wetterdienst oder Wettermodell).
struct SourceReading: Identifiable {
    enum Kind: Int { case station = 0, service = 1, model = 2 }

    var id: String { name }
    let name: String
    let detail: String
    let temperature: Double
    let kind: Kind
}
