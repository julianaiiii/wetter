import SwiftUI

private struct Stat: Identifiable {
    var id: String { label }
    let value: String
    let label: String
}

/// Der erste Bildschirm: Temperatur, ein Satz zum Tag, Tagesverlauf zum Ziehen und vier Kennzahlen.
struct HeroView: View {
    let place: Place
    let snapshot: WeatherSnapshot
    @Binding var scrubIndex: Int?
    @Binding var isDragging: Bool
    var onTemperatureTap: () -> Void = {}

    private var hours: [HourPoint] { Array(snapshot.upcomingHours.prefix(25)) }

    private var scrubbed: HourPoint? {
        guard let i = scrubIndex, i > 0 else { return nil }
        return hours[safe: i]
    }

    var body: some View {
        let fmt = snapshot.fmt
        let c = snapshot.current
        let h = scrubbed
        let temp = h?.temperature ?? c.temperature

        VStack(spacing: 0) {
            HStack(spacing: 6) {
                    if place.isCurrentLocation {
                        Image(systemName: "location.fill").font(.system(size: 12))
                    }
                    Text(place.name).font(.headline)
            }
            .padding(.top, 14)

            Text(temp.deg)
                .font(.system(size: 128, weight: .thin))
                .contentTransition(.numericText(value: temp))
                .padding(.leading, 30)
                .padding(.top, 16)
                .contentShape(Rectangle())
                .onTapGesture { onTemperatureTap() }
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("Zeigt die Temperatur aller Quellen")

            Text(subline(h))
                .font(.title3.weight(.medium))

            Text(h != nil ? SummaryEngine.at(scrubIndex ?? 0, snapshot) : SummaryEngine.now(snapshot))
                .font(.system(size: 18))
                .foregroundStyle(.white.opacity(0.9))
                .multilineTextAlignment(.center)
                .lineLimit(3)
                .padding(.horizontal, 24)
                .padding(.top, 26)
                .contentTransition(.opacity)

            Spacer(minLength: 12)

            if h != nil {
                Button {
                    withAnimation(.smooth(duration: 0.4)) { scrubIndex = nil }
                } label: {
                    Label("Jetzt", systemImage: "arrow.uturn.backward")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color.white.opacity(0.15), in: Capsule())
                }
                .buttonStyle(.plain)
                .transition(.opacity.combined(with: .scale(scale: 0.9)))
                .padding(.bottom, 12)
            }

            TimelineScrubber(hours: hours, fmt: fmt, selection: $scrubIndex, isDragging: $isDragging)
                .frame(height: 150)
                .padding(.horizontal, 16)

            HStack(spacing: 0) {
                ForEach(stats(h)) { s in
                    VStack(spacing: 2) {
                        Text(s.value)
                            .font(.system(size: 17, weight: .semibold))
                            .contentTransition(.numericText())
                        Text(s.label)
                            .font(.footnote)
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 8)
            .padding(.top, 16)
            .padding(.bottom, 30)
        }
        .animation(.snappy(duration: 0.25), value: scrubIndex)
    }

    /// "Bedeckt  ↑ 7°  ↓ 1°" bzw. für eine gewählte Stunde "18:00 · Regen"
    private func subline(_ h: HourPoint?) -> String {
        if let h {
            return "\(snapshot.fmt.time(h.date)) · \(WeatherCode(h.code).description)"
        }
        let condition = WeatherCode(snapshot.current.code).description
        guard let today = snapshot.today else { return condition }
        return "\(condition)   ↑ \(today.tMax.deg)  ↓ \(today.tMin.deg)"
    }

    private func stats(_ h: HourPoint?) -> [Stat] {
        if let h {
            return [
                Stat(value: h.apparent.deg, label: "Gefühlt"),
                h.snowfall > 0
                    ? Stat(value: "\(h.snowfall.dec()) cm", label: "Schnee")
                    : Stat(value: "\(h.precipProbability.int) %", label: "Regen"),
                Stat(value: "\(h.windSpeed.int) km/h", label: "Wind"),
            ]
        }
        let c = snapshot.current
        return [
            Stat(value: c.apparent.deg, label: "Gefühlt"),
            rainStat(),
            Stat(value: "\(c.windSpeed.int) km/h", label: "Wind"),
        ]
    }

    /// Art des Niederschlags um eine bestimmte Zeit
    private func kind(at date: Date) -> String {
        let near = hours.min { abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date)) }
        return (near?.isSnow ?? false) ? "Schnee" : "Regen"
    }

    private func rainStat() -> Stat {
        let fmt = snapshot.fmt
        let nc = snapshot.upcomingNowcast
        if (nc.first?.precipitation ?? 0) >= 0.1 || snapshot.current.precipitation >= 0.1 {
            let k = WeatherCode(snapshot.current.code).isSnow ? "Schnee" : kind(at: Date())
            if let dry = nc.dropFirst().first(where: { $0.precipitation < 0.05 }) {
                return Stat(value: fmt.time(dry.date), label: "\(k) bis")
            }
            return Stat(value: "Jetzt", label: k)
        }
        if let wet = nc.first(where: { $0.precipitation >= 0.1 }) {
            return Stat(value: fmt.time(wet.date), label: "\(kind(at: wet.date)) ab")
        }
        if let wet = hours.first(where: SummaryEngine.isWet) {
            return Stat(value: fmt.hourShort(wet.date) + " Uhr", label: wet.isSnow ? "Schnee ab" : "Regen ab")
        }
        return Stat(value: "Trocken", label: "24 Std.")
    }
}
