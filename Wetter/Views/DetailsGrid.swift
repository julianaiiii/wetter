import SwiftUI

private struct Tile<Content: View>: View {
    let title: String
    let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.footnote.weight(.medium))
                .foregroundStyle(.white.opacity(0.55))
            Spacer(minLength: 0)
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 128, alignment: .topLeading)
        .background(.ultraThinMaterial.opacity(0.85), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(.white.opacity(0.08), lineWidth: 0.5))
    }
}

private struct BigValue: View {
    let value: String
    var unit: String = ""

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 3) {
            Text(value).font(.system(size: 32, weight: .medium))
            if !unit.isEmpty {
                Text(unit).font(.subheadline.weight(.medium)).foregroundStyle(.white.opacity(0.6))
            }
        }
    }
}

private struct Caption: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text).font(.footnote).foregroundStyle(.white.opacity(0.65))
    }
}

struct DetailsGrid: View {
    let snapshot: WeatherSnapshot

    var body: some View {
        let c = snapshot.current
        let h = snapshot.currentHour
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            Tile("Gefühlt") {
                BigValue(value: c.apparent.deg)
                Caption("Gemessen \(c.temperature.deg)")
            }
            Tile("UV-Index") {
                BigValue(value: "\((h?.uv ?? 0).int)")
                GradientMeter(fraction: (h?.uv ?? 0) / 11, colors: [.green, .yellow, .orange, .red, .purple])
                    .padding(.vertical, 4)
                Caption(uvCategory(h?.uv ?? 0))
            }
            Tile("Wind") {
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        BigValue(value: "\(c.windSpeed.int)", unit: "km/h")
                        Caption("Böen \(c.windGusts.int)")
                    }
                    Spacer(minLength: 0)
                    Compass(direction: c.windDirection)
                        .frame(width: 52, height: 52)
                }
            }
            Tile("Niederschlag") {
                BigValue(value: (snapshot.today?.precipSum ?? 0).dec(), unit: "mm")
                Caption("Heute")
            }
            Tile("Luftfeuchte") {
                BigValue(value: "\(c.humidity.int)", unit: "%")
                Caption("Taupunkt \((h?.dewPoint ?? 0).deg)")
            }
            pressureTile(c)
        }
    }

    private func pressureTile(_ c: CurrentWeather) -> some View {
        let future = snapshot.upcomingHours[safe: 3]?.pressure ?? c.pressure
        let trend = future - c.pressure
        let text = trend > 0.8 ? "Steigend" : (trend < -0.8 ? "Fallend" : "Stabil")
        return Tile("Luftdruck") {
            BigValue(value: "\(c.pressure.int)", unit: "hPa")
            Caption(text)
        }
    }
}

struct Compass: View {
    let direction: Double // meteorologisch: Richtung, aus der der Wind kommt

    var body: some View {
        ZStack {
            Circle().stroke(Color.white.opacity(0.2), lineWidth: 1)
            Text("N")
                .font(.system(size: 8, weight: .bold))
                .foregroundStyle(.white.opacity(0.6))
                .offset(y: -19)
            Image(systemName: "arrow.up")
                .font(.system(size: 16, weight: .semibold))
                .rotationEffect(.degrees(direction + 180))
        }
    }
}
