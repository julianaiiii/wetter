import SwiftUI

private struct BentoTile: View {
    let title: String
    let value: String
    var unit: String = ""
    let caption: String
    var captionColor: Color = .white.opacity(0.6)
    var valueSize: CGFloat = 26

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.white.opacity(0.5))
            Spacer(minLength: 4)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.system(size: valueSize, weight: .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                if !unit.isEmpty {
                    Text(unit).font(.footnote.weight(.medium)).foregroundStyle(.white.opacity(0.55))
                }
            }
            Spacer(minLength: 4)
            Text(caption)
                .font(.caption)
                .foregroundStyle(captionColor)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 104, maxHeight: 104, alignment: .leading)
        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

/// Details als Kacheln unterschiedlicher Breite.
struct BentoGrid: View {
    let snapshot: WeatherSnapshot
    let air: AirQuality?
    let comparison: ModelComparison?
    var sources: [SourceReading] = []
    var onSourcesTap: () -> Void = {}

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("Details")
            Grid(horizontalSpacing: 10, verticalSpacing: 10) {
                if !sources.isEmpty {
                    GridRow {
                        sourcesTile.gridCellColumns(3)
                    }
                }
                GridRow {
                    firstTile.gridCellColumns(2)
                    uvTile
                }
                GridRow {
                    humidityTile
                    pressureTile
                    airTile
                }
                GridRow {
                    sunTile.gridCellColumns(2)
                    moonTile
                }
            }
        }
    }

    // MARK: Kacheln

    private var sourcesTile: some View {
        let temps = sources.map(\.temperature)
        let lo = temps.min() ?? 0
        let hi = temps.max() ?? 0
        let station = sources.first { $0.kind == .station }
        let value = lo.int == hi.int ? lo.deg : "\(lo.deg) bis \(hi.deg)"
        let caption = station.map { "Gemessen \($0.temperature.dec(1))° · \($0.detail)" }
            ?? "\(sources.count) Quellen im Vergleich"
        return Button(action: onSourcesTap) {
            BentoTile(title: "\(sources.count) Quellen", value: value, caption: caption, valueSize: 22)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var firstTile: some View {
        if let comparison, let info = modelAgreement(comparison) {
            BentoTile(title: "Modelle", value: info.value, caption: info.caption, valueSize: 20)
        } else {
            let c = snapshot.current
            BentoTile(title: "Wind", value: "\(c.windSpeed.int)", unit: "km/h",
                      caption: "Böen \(c.windGusts.int) · aus \(compassText(c.windDirection))")
        }
    }

    private var uvTile: some View {
        let uv = snapshot.currentHour?.uv ?? 0
        return BentoTile(title: "UV", value: "\(uv.int)", caption: uvCategory(uv))
    }

    private var humidityTile: some View {
        let c = snapshot.current
        return BentoTile(title: "Feuchte", value: "\(c.humidity.int)", unit: "%",
                         caption: "Taupunkt \((snapshot.currentHour?.dewPoint ?? 0).deg)")
    }

    private var pressureTile: some View {
        let c = snapshot.current
        let future = snapshot.upcomingHours[safe: 3]?.pressure ?? c.pressure
        let trend = future - c.pressure
        return BentoTile(title: "Druck", value: "\(c.pressure.int)",
                         caption: trend > 0.8 ? "Steigend" : (trend < -0.8 ? "Fallend" : "Stabil"))
    }

    @ViewBuilder
    private var airTile: some View {
        if let top = air?.pollen.filter({ $0.value >= 10 }).max(by: { $0.value < $1.value }) {
            BentoTile(title: "Pollen", value: top.name, caption: top.level.text,
                      captionColor: top.level.color, valueSize: 20)
        } else if let aqi = air?.europeanAQI, let cat = air?.category {
            BentoTile(title: "Luft", value: "\(aqi.int)", caption: cat.text, captionColor: cat.color)
        } else {
            let km = (snapshot.currentHour?.visibility ?? 0) / 1000
            BentoTile(title: "Sicht", value: "\(km.int)", unit: "km", caption: km < 5 ? "Dunstig" : "Gut")
        }
    }

    @ViewBuilder
    private var sunTile: some View {
        if let today = snapshot.today {
            BentoTile(title: "Sonne",
                      value: "\(snapshot.fmt.time(today.sunrise)) – \(snapshot.fmt.time(today.sunset))",
                      caption: "\(durationText(today.daylight)) · \(daylightChange)",
                      valueSize: 20)
        }
    }

    private var moonTile: some View {
        let moon = MoonInfo.at(Date())
        let short: String
        switch moon.phase {
        case ..<0.0339, 0.966...: short = "Neumond"
        case 0.466..<0.534: short = "Vollmond"
        case ..<0.5: short = "Zunehmend"
        default: short = "Abnehmend"
        }
        return BentoTile(title: "Mond", value: "\(Int((moon.illumination * 100).rounded()))", unit: "%",
                         caption: short)
    }

    // MARK: Hilfen

    private var daylightChange: String {
        guard let t = snapshot.today, let y = snapshot.yesterday else { return "" }
        let minutes = Int(((t.daylight - y.daylight) / 60).rounded())
        if minutes == 0 { return "wie gestern" }
        return "\(abs(minutes)) min \(minutes > 0 ? "länger" : "kürzer") als gestern"
    }

    /// Wie viele Modelle liegen in den nächsten 5 Tagen nah am Mittel, und bis wann ist die Vorhersage sicher?
    private func modelAgreement(_ c: ModelComparison) -> (value: String, caption: String)? {
        let days = Array(c.days.indices.prefix(5))
        guard !days.isEmpty, c.models.count >= 2 else { return nil }
        var agreeing = 0
        for m in c.models {
            var devs: [Double] = []
            for i in days {
                let all = c.models.compactMap { $0.tMax[safe: i] ?? nil }
                guard let v = m.tMax[safe: i] ?? nil, !all.isEmpty else { continue }
                let mean = all.reduce(0, +) / Double(all.count)
                devs.append(abs(v - mean))
            }
            if !devs.isEmpty, devs.reduce(0, +) / Double(devs.count) <= 1.5 { agreeing += 1 }
        }
        let caption: String
        if let firstUnsure = c.days.indices.first(where: { (c.spread($0) ?? 0) >= 4 }) {
            caption = firstUnsure <= 1
                ? "Vorhersage heute unsicher"
                : "Vorhersage bis \(snapshot.fmt.weekdayLong(c.days[firstUnsure - 1])) sicher"
        } else {
            caption = "Vorhersage die ganze Woche sicher"
        }
        return ("\(agreeing) von \(c.models.count) einig", caption)
    }
}
