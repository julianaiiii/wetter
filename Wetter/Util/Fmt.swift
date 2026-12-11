import Foundation

/// Formatierer, die immer in der Zeitzone des jeweiligen Ortes arbeiten.
final class Fmt {
    let calendar: Calendar
    private let hourF: DateFormatter
    private let hourShortF: DateFormatter
    private let timeF: DateFormatter
    private let weekdayF: DateFormatter
    private let weekdayLongF: DateFormatter
    private let dayTitleF: DateFormatter

    init(timeZone: TimeZone) {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        cal.locale = Locale(identifier: "de_DE")
        calendar = cal
        func make(_ pattern: String) -> DateFormatter {
            let f = DateFormatter()
            f.locale = Locale(identifier: "de_DE")
            f.timeZone = timeZone
            f.dateFormat = pattern
            return f
        }
        hourF = make("H 'Uhr'")
        hourShortF = make("H")
        timeF = make("HH:mm")
        weekdayF = make("EE")
        weekdayLongF = make("EEEE")
        dayTitleF = make("EEEE, d. MMMM")
    }

    func hour(_ d: Date) -> String { hourF.string(from: d) }
    func hourShort(_ d: Date) -> String { hourShortF.string(from: d) }
    func time(_ d: Date) -> String { timeF.string(from: d) }
    func weekdayLong(_ d: Date) -> String { weekdayLongF.string(from: d) }
    func dayTitle(_ d: Date) -> String { dayTitleF.string(from: d) }

    func weekday(_ d: Date) -> String {
        if calendar.isDateInToday(d) { return "Heute" }
        return weekdayF.string(from: d).replacingOccurrences(of: ".", with: "")
    }

    func isToday(_ d: Date) -> Bool { calendar.isDateInToday(d) }
}

extension Double {
    /// "12°"
    var deg: String { "\(Int(self.rounded()))°" }
    var int: Int { Int(self.rounded()) }
    func dec(_ digits: Int = 1) -> String {
        formatted(.number.precision(.fractionLength(digits)).locale(Locale(identifier: "de_DE")))
    }
}

func durationText(_ seconds: Double) -> String {
    let total = Int(seconds.rounded())
    let h = total / 3600
    let m = (total % 3600) / 60
    return "\(h) Std. \(m) Min."
}

func compassText(_ degrees: Double) -> String {
    let dirs = ["N", "NO", "O", "SO", "S", "SW", "W", "NW"]
    let i = Int(((degrees.truncatingRemainder(dividingBy: 360) + 360 + 22.5) / 45).rounded(.down)) % 8
    return dirs[i]
}

func beaufort(_ kmh: Double) -> (Int, String) {
    let limits: [(Double, String)] = [
        (1, "Windstille"), (6, "Leiser Zug"), (12, "Leichte Brise"), (20, "Schwache Brise"),
        (29, "Mäßige Brise"), (39, "Frische Brise"), (50, "Starker Wind"), (62, "Steifer Wind"),
        (75, "Stürmischer Wind"), (89, "Sturm"), (103, "Schwerer Sturm"), (118, "Orkanartiger Sturm"),
    ]
    for (i, l) in limits.enumerated() where kmh < l.0 { return (i, l.1) }
    return (12, "Orkan")
}

func uvCategory(_ uv: Double) -> String {
    switch uv {
    case ..<3: return "Niedrig"
    case ..<6: return "Mittel"
    case ..<8: return "Hoch"
    case ..<11: return "Sehr hoch"
    default: return "Extrem"
    }
}
