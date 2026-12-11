import SwiftUI

struct ModelForecast: Identifiable {
    let id: String
    let name: String
    let color: Color
    let tMax: [Double?]
    let tMin: [Double?]
    let precip: [Double?]
}

struct ModelPoint: Identifiable {
    var id: String { model + "\(day.timeIntervalSince1970)" }
    let model: String
    let day: Date
    let value: Double
}

struct ModelComparison {
    let days: [Date]
    let models: [ModelForecast]

    /// Spannweite der Höchsttemperatur zwischen den Modellen pro Tag.
    func spread(_ i: Int) -> Double? {
        let vals = models.compactMap { $0.tMax[safe: i] ?? nil }
        guard vals.count >= 2, let lo = vals.min(), let hi = vals.max() else { return nil }
        return hi - lo
    }

    func precipSpread(_ i: Int) -> (min: Double, max: Double)? {
        let vals = models.compactMap { $0.precip[safe: i] ?? nil }
        guard let lo = vals.min(), let hi = vals.max() else { return nil }
        return (lo, hi)
    }

    var points: [ModelPoint] {
        models.flatMap { m in
            days.enumerated().compactMap { i, d in
                (m.tMax[safe: i] ?? nil).map { ModelPoint(model: m.name, day: d, value: $0) }
            }
        }
    }

    static func confidence(for spread: Double) -> (text: String, color: Color) {
        switch spread {
        case ..<2: return ("Hoch", .green)
        case ..<4: return ("Mittel", .yellow)
        default: return ("Niedrig", .orange)
        }
    }
}
