import SwiftUI

struct Pollen: Identifiable {
    var id: String { name }
    let name: String
    let value: Double

    var level: (text: String, color: Color, fraction: Double) {
        switch value {
        case ..<1: return ("Keine", .green, 0.02)
        case ..<10: return ("Gering", .green, 0.25)
        case ..<50: return ("Mäßig", .yellow, 0.5)
        case ..<150: return ("Hoch", .orange, 0.75)
        default: return ("Sehr hoch", .red, 1)
        }
    }
}

struct AirQuality {
    let europeanAQI: Double?
    let usAQI: Double?
    let pm25: Double?
    let pm10: Double?
    let no2: Double?
    let ozone: Double?
    let pollen: [Pollen]

    var category: (text: String, color: Color, advice: String)? {
        guard let aqi = europeanAQI else { return nil }
        switch aqi {
        case ..<20: return ("Gut", .green, "Ideale Luft für Aktivitäten im Freien.")
        case ..<40: return ("Akzeptabel", Color(red: 0.6, green: 0.85, blue: 0.3), "Luftqualität ist in Ordnung.")
        case ..<60: return ("Mäßig", .yellow, "Empfindliche Personen sollten lange Anstrengung draußen reduzieren.")
        case ..<80: return ("Schlecht", .orange, "Anstrengende Aktivitäten im Freien besser einschränken.")
        case ..<100: return ("Sehr schlecht", .red, "Aufenthalt im Freien möglichst kurz halten.")
        default: return ("Extrem schlecht", .purple, "Aktivitäten im Freien vermeiden.")
        }
    }
}
