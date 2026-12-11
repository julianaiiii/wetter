import ActivityKit
import Foundation

/// Live-Aktivität „Regen in X Min.“ – wird von App und Widget-Erweiterung gemeinsam genutzt.
struct RainActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        /// Beginn des Niederschlags (bzw. jetzt, wenn es bereits regnet)
        var start: Date
        /// Voraussichtliches Ende
        var end: Date
        var isRaining: Bool
        /// Intensität in mm/h, 15-Minuten-Raster ab `firstSlot`
        var intensities: [Double]
        var firstSlot: Date
    }

    var placeName: String
}
