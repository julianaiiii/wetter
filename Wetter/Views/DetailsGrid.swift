import SwiftUI

private struct Tile<Content: View>: View {
    let title: String
    let icon: String
    let content: Content

    init(_ title: String, icon: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.icon = icon
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title.uppercased(), systemImage: icon)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.6))
            content
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 165, alignment: .topLeading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

struct DetailsGrid: View {
    let snapshot: WeatherSnapshot

    var body: some View {
        let c = snapshot.current
        let h = snapshot.currentHour
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
            uvTile(h)
            Tile("Gefühlt", icon: "thermometer.medium") {
                Text(c.apparent.deg).font(.system(size: 34, weight: .medium))
                Text(feelsText(c)).font(.footnote)
            }
            windTile(c)
            precipitationTile
            Tile("Luftfeuchte", icon: "humidity.fill") {
                Text("\(c.humidity.int) %").font(.system(size: 34, weight: .medium))
                if let h {
                    Text("Taupunkt \(h.dewPoint.deg). \(dewText(h.dewPoint))").font(.footnote)
                }
            }
            Tile("Sichtweite", icon: "eye.fill") {
                let km = (h?.visibility ?? 0) / 1000
                Text(km >= 10 ? "\(km.int) km" : "\(km.dec()) km").font(.system(size: 34, weight: .medium))
                Text(visibilityText(km)).font(.footnote)
            }
            pressureTile(c)
            Tile("Bewölkung", icon: "cloud.fill") {
                Text("\(c.cloudCover.int) %").font(.system(size: 34, weight: .medium))
                GradientMeter(fraction: c.cloudCover / 100, colors: [.yellow, .gray])
                Text(c.cloudCover < 20 ? "Kaum Wolken" : (c.cloudCover < 70 ? "Wechselnd bewölkt" : "Dicht bewölkt"))
                    .font(.footnote)
            }
        }
    }

    // MARK: Kacheln

    private func uvTile(_ h: HourPoint?) -> some View {
        let uv = h?.uv ?? 0
        let todayMax = snapshot.today?.uvMax ?? uv
        return Tile("UV-Index", icon: "sun.max.fill") {
            Text("\(uv.int)").font(.system(size: 34, weight: .medium))
            Text(uvCategory(uv)).font(.headline)
            GradientMeter(fraction: uv / 11, colors: [.green, .yellow, .orange, .red, .purple])
            Text("Heute max. \(todayMax.dec()) (\(uvCategory(todayMax)))").font(.footnote)
        }
    }

    private func windTile(_ c: CurrentWeather) -> some View {
        Tile("Wind", icon: "wind") {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(c.windSpeed.int)").font(.system(size: 30, weight: .medium))
                    Text("km/h").font(.caption)
                    Text("Böen \(c.windGusts.int)").font(.caption).foregroundStyle(.white.opacity(0.7))
                }
                Spacer(minLength: 0)
                Compass(direction: c.windDirection)
                    .frame(width: 70, height: 70)
            }
            Text("Bft \(beaufort(c.windSpeed).0) · \(beaufort(c.windSpeed).1)").font(.footnote)
        }
    }

    private var precipitationTile: some View {
        let next24 = snapshot.upcomingHours.prefix(24).map(\.precipitation).reduce(0, +)
        let today = snapshot.today?.precipSum ?? 0
        let nextRainDay = snapshot.upcomingDays.dropFirst().first { $0.precipSum >= 1 }
        return Tile("Niederschlag", icon: "drop.fill") {
            Text("\(today.dec()) mm").font(.system(size: 30, weight: .medium))
            Text("heute").font(.caption)
            Text("Nächste 24 Std.: \(next24.dec()) mm").font(.footnote)
            if let d = nextRainDay {
                Text("Nächster Regentag: \(snapshot.fmt.weekdayLong(d.date))").font(.footnote).foregroundStyle(.white.opacity(0.7))
            }
        }
    }

    private func pressureTile(_ c: CurrentWeather) -> some View {
        let future = snapshot.upcomingHours[safe: 3]?.pressure ?? c.pressure
        let trend = future - c.pressure
        let (icon, text): (String, String) = trend > 0.8
            ? ("arrow.up.right", "Steigend – Wetter wird eher besser")
            : (trend < -0.8 ? ("arrow.down.right", "Fallend – Wetter wird eher schlechter") : ("arrow.right", "Gleichbleibend"))
        return Tile("Luftdruck", icon: "gauge.with.dots.needle.33percent") {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(c.pressure.int)").font(.system(size: 30, weight: .medium))
                Text("hPa").font(.caption)
                Image(systemName: icon).font(.headline)
            }
            Text(text).font(.footnote)
        }
    }

    // MARK: Texte

    private func feelsText(_ c: CurrentWeather) -> String {
        let d = c.apparent - c.temperature
        if d <= -2 { return c.windSpeed > 15 ? "Der Wind lässt es kälter wirken." : "Fühlt sich kälter an als gemessen." }
        if d >= 2 { return c.humidity > 60 ? "Die Luftfeuchtigkeit lässt es wärmer wirken." : "Die Sonne lässt es wärmer wirken." }
        return "Ähnlich wie die tatsächliche Temperatur."
    }

    private func dewText(_ dew: Double) -> String {
        switch dew {
        case ..<10: return "Angenehm trocken."
        case ..<16: return "Angenehm."
        case ..<20: return "Etwas schwül."
        default: return "Schwül und drückend."
        }
    }

    private func visibilityText(_ km: Double) -> String {
        switch km {
        case ..<1: return "Nebel – sehr schlechte Sicht."
        case ..<5: return "Dunstig."
        case ..<20: return "Gute Sicht."
        default: return "Ausgezeichnete Fernsicht."
        }
    }
}

struct Compass: View {
    let direction: Double // meteorologisch: Richtung, aus der der Wind kommt

    var body: some View {
        ZStack {
            Circle().stroke(Color.white.opacity(0.25), lineWidth: 1.5)
            ForEach(Array(["N", "O", "S", "W"].enumerated()), id: \.offset) { i, label in
                Text(label)
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.white.opacity(0.7))
                    .offset(y: -27)
                    .rotationEffect(.degrees(Double(i) * 90))
            }
            Image(systemName: "location.north.fill")
                .font(.system(size: 22))
                .foregroundStyle(.white)
                .rotationEffect(.degrees(direction + 180))
        }
    }
}
