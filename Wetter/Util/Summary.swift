import Foundation

/// Formuliert den Tag (oder eine gewählte Stunde) in ein bis zwei kurzen Sätzen.
enum SummaryEngine {
    static func isWet(_ h: HourPoint) -> Bool {
        h.precipitation >= 0.1 || h.precipProbability >= 60
    }

    private static func noun(_ h: HourPoint) -> String { h.isSnow ? "Schnee" : "Regen" }
    private static func verb(_ h: HourPoint) -> String { h.isSnow ? "schneit es" : "regnet es" }

    /// "Etwa 3 cm Neuschnee ab 15 Uhr." – nil, wenn in den nächsten 24 Stunden kein Schnee fällt.
    static func snowSentence(_ s: WeatherSnapshot) -> String? {
        let hours = Array(s.upcomingHours.prefix(25))
        let snowy = hours.filter { $0.snowfall > 0 }
        let total = snowy.map(\.snowfall).reduce(0, +)
        guard let first = snowy.first, total >= 0.2 else { return nil }
        let amount = total < 1 ? "Etwas Neuschnee" : "Etwa \(total.int) cm Neuschnee"
        if first.date <= (hours.first?.date ?? Date()) {
            return "\(amount) in den nächsten 24 Stunden."
        }
        return "\(amount) ab \(s.fmt.hour(first.date))."
    }

    // MARK: Jetzt

    static func now(_ s: WeatherSnapshot) -> String {
        let fmt = s.fmt
        let hours = Array(s.upcomingHours.prefix(25))
        guard !hours.isEmpty else { return "" }
        let nc = s.upcomingNowcast
        var first: String

        let wetNow = (nc.first?.precipitation ?? 0) >= 0.1 || s.current.precipitation >= 0.1
        if wetNow {
            let kind = WeatherCode(s.current.code).isSnow ? "Schnee" : "Regen"
            if let dry = nc.dropFirst().first(where: { $0.precipitation < 0.05 }) {
                first = "\(kind) bis etwa \(fmt.time(dry.date))."
            } else if let idx = hours.indices.dropFirst().first(where: { !isWet(hours[$0]) }) {
                first = "\(kind) bis etwa \(fmt.hour(hours[idx].date))."
            } else {
                first = "\(kind) hält den ganzen Tag an."
            }
        } else if let startIdx = hours.indices.first(where: { isWet(hours[$0]) }) {
            let h = hours[startIdx]
            let precise = nc.first(where: { $0.precipitation >= 0.1 })
            let startText = precise.map { fmt.time($0.date) } ?? fmt.hour(h.date)
            if let endIdx = hours.indices.dropFirst(startIdx + 1).first(where: { !isWet(hours[$0]) }) {
                first = "Trocken bis \(startText), danach \(noun(h)) bis etwa \(fmt.hour(hours[endIdx].date))."
            } else {
                first = "Trocken bis \(startText), danach \(noun(h))."
            }
        } else {
            first = "Trocken in den nächsten 24 Stunden."
        }

        var second: String?
        if let snow = snowSentence(s) {
            second = snow
        } else if let storm = hours.first(where: { $0.code >= 95 }) {
            second = "Gewitter ab \(fmt.hour(storm.date))."
        } else if let gust = hours.max(by: { $0.windGusts < $1.windGusts }), gust.windGusts >= 60 {
            second = "Sturmböen bis \(gust.windGusts.int) km/h."
        } else if s.current.temperature > 0,
                  let coldest = hours.prefix(18).filter({ !$0.isDay }).min(by: { $0.temperature < $1.temperature }),
                  coldest.temperature <= 0 {
            second = "Heute Nacht Frost."
        } else if let today = s.today, let tomorrow = s.tomorrow, abs(tomorrow.tMax - today.tMax) >= 3 {
            let d = tomorrow.tMax - today.tMax
            second = "Morgen \(abs(d).int)° \(d > 0 ? "wärmer" : "kühler")."
        }
        return [first, second].compactMap { $0 }.joined(separator: " ")
    }

    // MARK: Gewählte Stunde

    static func at(_ index: Int, _ s: WeatherSnapshot) -> String {
        let fmt = s.fmt
        let hours = Array(s.upcomingHours.prefix(25))
        guard let h = hours[safe: index] else { return "" }
        let t = fmt.hour(h.date)

        if isWet(h) {
            var start = index
            while start > 0 && isWet(hours[start - 1]) { start -= 1 }
            var end = index
            while end + 1 < hours.count && isWet(hours[end + 1]) { end += 1 }
            let peak = (start...end).max { hours[$0].precipitation < hours[$1].precipitation } ?? index
            let first = (peak == index && end > start)
                ? "Um \(t) \(verb(h)) am stärksten."
                : "Um \(t) \(verb(h))."
            let second = end + 1 < hours.count
                ? "Ab \(fmt.hour(hours[end + 1].date)) wird es trocken."
                : "Es bleibt nass."
            return "\(first) \(second)"
        }

        let first = "Um \(t) bleibt es trocken."
        if let next = hours.indices.dropFirst(index + 1).first(where: { isWet(hours[$0]) }) {
            return "\(first) Ab \(fmt.hour(hours[next].date)) \(noun(hours[next]))."
        }
        return first
    }
}
