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
    let air: AirQuality?
    @Binding var scrubIndex: Int?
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
            VStack(spacing: 3) {
                HStack(spacing: 6) {
                    if place.isCurrentLocation {
                        Image(systemName: "location.fill").font(.system(size: 12))
                    }
                    Text(place.name).font(.headline)
                }
                Text(h.map { "\(fmt.weekdayLong($0.date)), \(fmt.time($0.date))" } ?? fmt.dayTitle(Date()))
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.65))
                    .contentTransition(.numericText())
            }
            .padding(.top, 12)

            Text(temp.deg)
                .font(.system(size: 128, weight: .thin))
                .contentTransition(.numericText(value: temp))
                .padding(.leading, 30)
                .padding(.top, 16)
                .contentShape(Rectangle())
                .onTapGesture { onTemperatureTap() }
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("Zeigt die Temperatur aller Quellen")

            Text(WeatherCode(h?.code ?? c.code).description)
                .font(.title3.weight(.medium))
            Text(subline(h))
                .foregroundStyle(.white.opacity(0.7))
                .padding(.top, 3)

            Text(h != nil ? SummaryEngine.at(scrubIndex ?? 0, snapshot) : SummaryEngine.now(snapshot))
                .font(.system(size: 19, weight: .medium))
                .multilineTextAlignment(.center)
                .lineLimit(3)
                .padding(.horizontal, 24)
                .padding(.top, 26)
                .contentTransition(.opacity)

            Spacer(minLength: 12)

            TimelineScrubber(hours: hours, fmt: fmt, selection: $scrubIndex)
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

    private func subline(_ h: HourPoint?) -> String {
        if let h {
            if h.precipitation >= 0.05 { return "\(h.precipitation.dec()) mm pro Stunde" }
            return "\(h.precipProbability.int) % Regenrisiko"
        }
        guard let today = snapshot.today else { return " " }
        return "↑ \(today.tMax.deg)   ↓ \(today.tMin.deg)"
    }

    private func stats(_ h: HourPoint?) -> [Stat] {
        let c = snapshot.current
        if let h {
            return [
                Stat(value: h.apparent.deg, label: "Gefühlt"),
                Stat(value: "\(h.precipProbability.int) %", label: "Regen"),
                Stat(value: "\(h.windSpeed.int) km/h", label: "Wind"),
                Stat(value: "\(h.windGusts.int)", label: "Böen km/h"),
            ]
        }
        var out = [Stat(value: c.apparent.deg, label: "Gefühlt"), rainStat()]
        out.append(Stat(value: "\(c.windSpeed.int) km/h", label: "Wind"))
        if let aqi = air?.europeanAQI {
            out.append(Stat(value: "\(aqi.int)", label: "Luft"))
        } else {
            out.append(Stat(value: "\(c.humidity.int) %", label: "Feuchte"))
        }
        return out
    }

    private func rainStat() -> Stat {
        let fmt = snapshot.fmt
        let nc = snapshot.upcomingNowcast
        if (nc.first?.precipitation ?? 0) >= 0.1 || snapshot.current.precipitation >= 0.1 {
            if let dry = nc.dropFirst().first(where: { $0.precipitation < 0.05 }) {
                return Stat(value: fmt.time(dry.date), label: "Regen bis")
            }
            return Stat(value: "Jetzt", label: "Regen")
        }
        if let wet = nc.first(where: { $0.precipitation >= 0.1 }) {
            return Stat(value: fmt.time(wet.date), label: "Regen ab")
        }
        if let wet = hours.first(where: SummaryEngine.isWet) {
            return Stat(value: fmt.hourShort(wet.date) + " Uhr", label: "Regen ab")
        }
        return Stat(value: "Trocken", label: "24 Std.")
    }
}
