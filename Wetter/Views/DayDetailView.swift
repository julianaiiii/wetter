import SwiftUI
import Charts

struct DayDetailView: View {
    let day: DayPoint
    let snapshot: WeatherSnapshot
    @Environment(\.dismiss) private var dismiss
    @State private var selectedDate: Date?

    private var hours: [HourPoint] { snapshot.hours(for: day) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    summary
                    chartCard
                    if !hours.isEmpty { hourlyTable }
                    statsGrid
                }
                .padding()
            }
            .navigationTitle(snapshot.fmt.dayTitle(day.date))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                }
            }
        }
        .foregroundStyle(.white)
    }

    private var summary: some View {
        HStack(spacing: 16) {
            WeatherIcon(code: day.code, size: 50)
            VStack(alignment: .leading, spacing: 4) {
                Text(WeatherCode(day.code).description).font(.title2.weight(.semibold))
                Text("H: \(day.tMax.deg)  T: \(day.tMin.deg)").font(.headline)
                Text("Gefühlt \(day.feelsMin.deg) bis \(day.feelsMax.deg)")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.7))
            }
            Spacer()
        }
        .padding(14)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var selected: HourPoint? {
        guard let d = selectedDate else { return nil }
        return hours.min { abs($0.date.timeIntervalSince(d)) < abs($1.date.timeIntervalSince(d)) }
    }

    private var chartCard: some View {
        let temps = hours.map(\.temperature)
        let lo = (temps.min() ?? 0) - 3
        let hi = (temps.max() ?? 10) + 3
        let sel = selected
        return Card("Temperatur & Regen", icon: "chart.xyaxis.line") {
            if let s = sel {
                Text("\(snapshot.fmt.hour(s.date)) · \(s.temperature.deg) · \(s.precipProbability.int) % Regen")
                    .font(.subheadline.weight(.medium))
            }
            Chart {
                ForEach(hours) { h in
                    BarMark(x: .value("Zeit", h.date, unit: .hour),
                            yStart: .value("Basis", lo),
                            yEnd: .value("Regen", lo + (hi - lo) * h.precipProbability / 100))
                        .foregroundStyle(Color.cyan.opacity(0.35))
                }
                ForEach(hours) { h in
                    LineMark(x: .value("Zeit", h.date), y: .value("Temperatur", h.temperature))
                        .interpolationMethod(.catmullRom)
                        .lineStyle(StrokeStyle(lineWidth: 2.5))
                        .foregroundStyle(Color.orange)
                }
                if let s = sel {
                    RuleMark(x: .value("Auswahl", s.date))
                        .foregroundStyle(Color.white.opacity(0.5))
                }
            }
            .chartYScale(domain: lo...hi)
            .chartXSelection(value: $selectedDate)
            .hourAxis(snapshot.fmt, every: 3)
            .frame(height: 200)
            Text("Linie: Temperatur · Balken: Regenwahrscheinlichkeit")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.5))
        }
    }

    private var hourlyTable: some View {
        Card("Stündlich", icon: "clock") {
            ScrollView(.horizontal) {
                HStack(spacing: 4) {
                    ForEach(hours) { h in
                        VStack(spacing: 6) {
                            Text(snapshot.fmt.hourShort(h.date)).font(.subheadline.weight(.semibold))
                            WeatherIcon(code: h.code, isDay: h.isDay, size: 20)
                            Text(h.temperature.deg).font(.headline)
                            Text("\(h.precipProbability.int) %").font(.caption2).foregroundStyle(.cyan)
                            Text("\(h.windSpeed.int)").font(.caption2).foregroundStyle(.teal)
                        }
                        .frame(width: 44)
                    }
                }
            }
            .scrollIndicators(.hidden)
            Text("Zeile 4: Regenwahrscheinlichkeit · Zeile 5: Wind in km/h")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.5))
        }
    }

    private var statsGrid: some View {
        let moon = MoonInfo.at(day.date.addingTimeInterval(12 * 3600))
        let items: [StatItem] = [
            StatItem("drop.fill", "Niederschlag", "\(day.precipSum.dec()) mm"),
            StatItem("umbrella.fill", "Regenwahrsch.", "\(day.precipProbMax.int) %"),
            StatItem("hourglass", "Regenstunden", "\(day.precipHours.int) Std."),
            StatItem("sun.max.fill", "UV-Index max.", "\(day.uvMax.dec()) · \(uvCategory(day.uvMax))"),
            StatItem("wind", "Wind max.", "\(day.windMax.int) km/h \(compassText(day.windDirection))"),
            StatItem("tornado", "Böen max.", "\(day.gustMax.int) km/h"),
            StatItem("sunrise.fill", "Sonnenaufgang", snapshot.fmt.time(day.sunrise)),
            StatItem("sunset.fill", "Sonnenuntergang", snapshot.fmt.time(day.sunset)),
            StatItem("sun.horizon.fill", "Tageslicht", durationText(day.daylight)),
            StatItem(moon.symbol, "Mond", moon.name),
        ]
        return LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            ForEach(items) { item in
                VStack(alignment: .leading, spacing: 6) {
                    Label(item.title.uppercased(), systemImage: item.icon)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.6))
                    Text(item.value).font(.headline)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
    }
}

private struct StatItem: Identifiable {
    let icon: String
    let title: String
    let value: String
    var id: String { title }
    init(_ icon: String, _ title: String, _ value: String) {
        self.icon = icon
        self.title = title
        self.value = value
    }
}
