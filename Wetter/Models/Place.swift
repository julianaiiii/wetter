import Foundation

struct Place: Codable, Identifiable, Hashable {
    var id: String
    var name: String
    var subtitle: String
    var latitude: Double
    var longitude: Double
    var isCurrentLocation: Bool = false

    /// Schlüssel für den Daten-Cache – kleine Standortänderungen lösen keinen Neuladen aus.
    var cacheKey: String {
        "\(id)|\(Int((latitude * 50).rounded()))|\(Int((longitude * 50).rounded()))"
    }
}
