import SwiftUI

struct Insight: Identifiable {
    let id = UUID()
    let icon: String
    let text: String
    let tint: Color
    let priority: Int
}

/// Erzeugt kurze Hinweise aus den Vorhersagedaten. Es werden nur die drei wichtigsten angezeigt.
enum InsightEngine {
    static func make(_ s: WeatherSnapshot) -> [Insight] {
        var out: [Insight] = []
        let now = Date()
        let fmt = s.fmt
        let hours = s.upcomingHours

        // Niederschlag in den nächsten 3 Stunden
        let nc = s.upcomingNowcast
        if !nc.isEmpty {
            let wetNow = (nc.first?.precipitation ?? 0) >= 0.1 || s.current.precipitation >= 0.1
            let snowNow = WeatherCode(s.current.code).isSnow
            if wetNow {
                if let dry = nc.dropFirst().first(where: { $0.precipitation < 0.05 }) {
                    out.append(Insight(icon: "umbrella.fill",
                                       text: "\(snowNow ? "Schnee" : "Regen") endet in \(minutes(until: dry.date, from: now)) Min.",
                                       tint: .cyan, priority: 100))
                }
            } else if let wet = nc.first(where: { $0.precipitation >= 0.1 }) {
                let isSnow = hours.first(where: { abs($0.date.timeIntervalSince(wet.date)) < 3600 }).map { $0.snowfall > 0 } ?? false
                out.append(Insight(icon: isSnow ? "snowflake" : "umbrella.fill",
                                   text: "\(isSnow ? "Schnee" : "Regen") in \(minutes(until: wet.date, from: now)) Min.",
                                   tint: .cyan, priority: 100))
            }
        }

        if let storm = hours.prefix(24).first(where: { $0.code >= 95 }) {
            out.append(Insight(icon: "cloud.bolt.fill", text: "Gewitter ab \(fmt.hour(storm.date))", tint: .yellow, priority: 95))
        }

        if let gust = hours.prefix(24).max(by: { $0.windGusts < $1.windGusts }), gust.windGusts >= 60 {
            out.append(Insight(icon: "wind", text: "Böen bis \(gust.windGusts.int) km/h", tint: .red, priority: 90))
        }

        if !out.contains(where: { $0.priority == 100 }),
           let rain = hours.dropFirst(2).prefix(22).first(where: { $0.precipProbability >= 60 && $0.precipitation >= 0.2 }) {
            let snow = rain.snowfall > 0
            out.append(Insight(icon: snow ? "snowflake" : "umbrella.fill",
                               text: "\(snow ? "Schnee" : "Regen") ab \(fmt.hour(rain.date))",
                               tint: .cyan, priority: 80))
        }

        let night = hours.prefix(18).filter { !$0.isDay }
        if s.current.temperature > 0, let coldest = night.min(by: { $0.temperature < $1.temperature }), coldest.temperature <= 0 {
            out.append(Insight(icon: "thermometer.snowflake", text: "Frost heute Nacht", tint: .blue, priority: 70))
        }

        if let today = s.today, let yesterday = s.yesterday {
            let diff = today.tMax - yesterday.tMax
            if abs(diff) >= 2 {
                out.append(Insight(icon: diff > 0 ? "arrow.up" : "arrow.down",
                                   text: "\(abs(diff).int)° \(diff > 0 ? "wärmer" : "kälter") als gestern",
                                   tint: diff > 0 ? .orange : .blue, priority: 60))
            }
        }

        let todayHours = hours.prefix(while: { fmt.calendar.isDate($0.date, inSameDayAs: now) })
        if let uv = todayHours.max(by: { $0.uv < $1.uv }), uv.uv >= 6 {
            out.append(Insight(icon: "sun.max.fill", text: "UV \(uv.uv.int) um \(fmt.hour(uv.date))", tint: .purple, priority: 50))
        }

        if let best = bestOutdoorWindow(s) {
            out.append(best)
        }

        if let today = s.today, let tomorrow = s.tomorrow {
            let diff = tomorrow.tMax - today.tMax
            if abs(diff) >= 4 {
                out.append(Insight(icon: "calendar",
                                   text: "Morgen \(abs(diff).int)° \(diff > 0 ? "wärmer" : "kühler")",
                                   tint: diff > 0 ? .orange : .blue, priority: 30))
            }
        }

        return Array(out.sorted { $0.priority > $1.priority }.prefix(3))
    }

    private static func minutes(until date: Date, from now: Date) -> Int {
        let m = max(0, date.timeIntervalSince(now) / 60)
        return max(5, Int((m / 5).rounded()) * 5)
    }

    private static func score(_ h: HourPoint) -> Double {
        var s = 100.0
        s -= abs(h.apparent - 21) * 2.2
        s -= h.precipProbability * 0.5
        s -= h.precipitation * 15
        s -= max(0, h.windSpeed - 15) * 0.8
        if h.uv >= 8 { s -= 8 }
        return s
    }

    private static func bestOutdoorWindow(_ s: WeatherSnapshot) -> Insight? {
        let daylight = s.upcomingHours.prefix(16).filter { $0.isDay }
        guard daylight.count >= 2 else { return nil }
        var bestIdx = 0
        var bestScore = -Double.infinity
        for i in 0..<(daylight.count - 1) {
            guard daylight[i + 1].date.timeIntervalSince(daylight[i].date) <= 3600 else { continue }
            let sc = score(daylight[i]) + score(daylight[i + 1])
            if sc > bestScore { bestScore = sc; bestIdx = i }
        }
        guard bestScore > 40 else { return nil }
        let a = daylight[bestIdx]
        let end = daylight[bestIdx + 1].date.addingTimeInterval(3600)
        return Insight(icon: "figure.walk",
                       text: "Draußen am besten \(s.fmt.hourShort(a.date))–\(s.fmt.hour(end))",
                       tint: .green, priority: 40)
    }
}
