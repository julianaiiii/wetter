import SwiftUI

struct Insight: Identifiable {
    let id = UUID()
    let icon: String
    let text: String
    let tint: Color
}

/// Erzeugt verständliche Hinweise aus den Vorhersagedaten – das Herzstück gegenüber Apple Wetter.
enum InsightEngine {
    static func make(_ s: WeatherSnapshot) -> [Insight] {
        var out: [Insight] = []
        let now = Date()
        let fmt = s.fmt
        let hours = s.upcomingHours

        // 1. Niederschlag in den nächsten 3 Stunden (15-Minuten-Raster)
        let nc = s.upcomingNowcast
        if !nc.isEmpty {
            let wetNow = (nc.first?.precipitation ?? 0) >= 0.1 || s.current.precipitation >= 0.1
            let kind = WeatherCode(s.current.code).isSnow ? "Schneefall" : "Regen"
            if wetNow {
                if let dry = nc.dropFirst().first(where: { $0.precipitation < 0.05 }) {
                    out.append(Insight(icon: "umbrella.fill",
                                       text: "\(kind) lässt in ca. \(minutes(until: dry.date, from: now)) Min. nach (gegen \(fmt.time(dry.date)))",
                                       tint: .cyan))
                } else {
                    out.append(Insight(icon: "umbrella.fill", text: "\(kind) hält mindestens 3 Stunden an", tint: .cyan))
                }
            } else if let wet = nc.first(where: { $0.precipitation >= 0.1 }) {
                let isSnow = hours.first(where: { abs($0.date.timeIntervalSince(wet.date)) < 3600 }).map { $0.snowfall > 0 } ?? false
                out.append(Insight(icon: isSnow ? "snowflake" : "cloud.rain.fill",
                                   text: "\(isSnow ? "Schnee" : "Regen") beginnt in ca. \(minutes(until: wet.date, from: now)) Min. (gegen \(fmt.time(wet.date)))",
                                   tint: .cyan))
            } else {
                out.append(Insight(icon: "checkmark.circle.fill", text: "Kein Niederschlag in den nächsten 3 Stunden", tint: .green))
            }
        }

        // 2. Vergleich mit gestern
        if let today = s.today, let yesterday = s.yesterday {
            let diff = today.tMax - yesterday.tMax
            if abs(diff) >= 1 {
                out.append(Insight(icon: diff > 0 ? "arrow.up.circle.fill" : "arrow.down.circle.fill",
                                   text: "Heute \(abs(diff).int)° \(diff > 0 ? "wärmer" : "kälter") als gestern (\(today.tMax.deg) statt \(yesterday.tMax.deg))",
                                   tint: diff > 0 ? .orange : .blue))
            } else {
                out.append(Insight(icon: "equal.circle.fill", text: "Ähnlich warm wie gestern (\(today.tMax.deg))", tint: .gray))
            }
        }

        // 3. Gewitter in den nächsten 24 Stunden
        if let storm = hours.prefix(24).first(where: { $0.code >= 95 }) {
            out.append(Insight(icon: "cloud.bolt.fill", text: "Gewittergefahr ab etwa \(fmt.hour(storm.date))", tint: .yellow))
        }

        // 4. Regen später am Tag (jenseits der 3-Stunden-Vorschau)
        if let rain = hours.dropFirst(3).prefix(21).first(where: { $0.precipProbability >= 60 && $0.precipitation >= 0.2 }) {
            let word = rain.snowfall > 0 ? "Schneefall" : "Regen"
            out.append(Insight(icon: rain.snowfall > 0 ? "cloud.snow.fill" : "cloud.rain.fill",
                               text: "\(word) wahrscheinlich ab \(fmt.hour(rain.date)) (\(rain.precipProbability.int) %)",
                               tint: .cyan))
        }

        // 5. Sturm
        if let gust = hours.prefix(24).max(by: { $0.windGusts < $1.windGusts }), gust.windGusts >= 60 {
            out.append(Insight(icon: "wind", text: "Sturmböen bis \(gust.windGusts.int) km/h gegen \(fmt.hour(gust.date))", tint: .red))
        }

        // 6. UV-Index
        let todayHours = hours.prefix(while: { fmt.calendar.isDate($0.date, inSameDayAs: now) })
        if let uv = todayHours.max(by: { $0.uv < $1.uv }), uv.uv >= 6 {
            out.append(Insight(icon: "sun.max.trianglebadge.exclamationmark.fill",
                               text: "UV-Index bis \(uv.uv.int) um \(fmt.hour(uv.date)) – Sonnenschutz nicht vergessen",
                               tint: .purple))
        }

        // 7. Frost in der kommenden Nacht
        let night = hours.prefix(18).filter { !$0.isDay }
        if s.current.temperature > 0, let coldest = night.min(by: { $0.temperature < $1.temperature }), coldest.temperature <= 0 {
            out.append(Insight(icon: "snowflake", text: "Frost heute Nacht (bis \(coldest.temperature.deg)) – Autoscheiben kratzen", tint: .blue))
        }

        // 8. Beste Zeit für draußen
        if let best = bestOutdoorWindow(s) {
            out.append(best)
        }

        // 9. Morgen
        if let today = s.today, let tomorrow = s.tomorrow {
            let diff = tomorrow.tMax - today.tMax
            if abs(diff) >= 3 {
                out.append(Insight(icon: "calendar",
                                   text: "Morgen deutlich \(diff > 0 ? "wärmer" : "kühler"): \(tomorrow.tMax.deg) (\(diff > 0 ? "+" : "–")\(abs(diff).int)°)",
                                   tint: diff > 0 ? .orange : .blue))
            }
        }
        return out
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
        let a = daylight[bestIdx], b = daylight[bestIdx + 1]
        let end = b.date.addingTimeInterval(3600)
        let dry = max(a.precipProbability, b.precipProbability) < 30 ? "trocken" : "\(max(a.precipProbability, b.precipProbability).int) % Regen"
        return Insight(icon: "figure.walk",
                       text: "Beste Zeit für draußen: \(s.fmt.hourShort(a.date))–\(s.fmt.hour(end)) (\(((a.temperature + b.temperature) / 2).deg), \(dry))",
                       tint: .green)
    }
}

enum ClothingAdvisor {
    static func advice(_ s: WeatherSnapshot) -> [String] {
        let next = Array(s.upcomingHours.prefix(12))
        guard !next.isEmpty else { return [] }
        let feelsMin = next.map(\.apparent).min() ?? 0
        let feelsMax = next.map(\.apparent).max() ?? 0
        let maxProb = next.map(\.precipProbability).max() ?? 0
        let maxUV = next.map(\.uv).max() ?? 0
        let maxWind = next.map(\.windSpeed).max() ?? 0
        let snow = next.contains { $0.snowfall > 0 }
        let avg = (feelsMin + feelsMax) / 2

        var out: [String] = []
        switch avg {
        case ..<(-5): out += ["🧥 Dicke Winterjacke", "🧣 Mütze, Schal und Handschuhe"]
        case ..<5: out += ["🧥 Winterjacke", "🧤 Mütze und Handschuhe"]
        case ..<12: out.append("🧥 Jacke oder dicker Pullover")
        case ..<18: out.append("🧶 Pullover oder leichte Jacke")
        case ..<24: out.append("👕 T-Shirt" + (feelsMin < 15 ? ", für später eine leichte Jacke" : ""))
        default: out += ["🩳 Luftige Kleidung", "💧 Viel trinken"]
        }
        if maxProb >= 50 && !snow { out.append("☂️ Regenschirm mitnehmen") }
        else if maxProb >= 30 && !snow { out.append("☂️ Schirm sicherheitshalber einpacken") }
        if snow { out.append("🥾 Rutschfeste, warme Schuhe") }
        if maxUV >= 6 { out.append("🕶️ Sonnenbrille und Sonnencreme") }
        else if maxUV >= 3 && avg > 15 { out.append("🧴 Leichter Sonnenschutz") }
        if maxWind >= 40 { out.append("🌬️ Windfeste Kleidung") }
        if feelsMax - feelsMin >= 10 { out.append("🔄 Zwiebellook – große Temperaturunterschiede") }
        return out
    }
}
