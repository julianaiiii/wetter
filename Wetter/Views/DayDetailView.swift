import SwiftUI
import Charts

extension View {
    func hourAxis(_ fmt: Fmt, every: Int = 6) -> some View {
        chartXAxis {
            AxisMarks(values: .stride(by: .hour, count: every)) { value in
                AxisGridLine()
                AxisValueLabel {
                    Text(value.as(Date.self).map { fmt.hourShort($0) } ?? "")
                }
            }
        }
    }
}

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
                Text("↑ \(day.tMax.deg)  ↓ \(day.tMin.deg)").font(.headline).foregroundStyle(.white.opacity(0.8))
            }
            Spacer()
        }
        .padding(.vertical, 8)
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
        return Card {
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
        }
    }

    private var statsGrid: some View {
        let items: [StatItem] = [
            StatItem("", "Regen", "\(day.precipSum.dec()) mm"),
            StatItem("", "Regenrisiko", "\(day.precipProbMax.int) %"),
            StatItem("", "Wind", "\(day.windMax.int) km/h"),
            StatItem("", "UV", "\(day.uvMax.int)"),
        ]
        return LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            ForEach(items) { item in
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.title)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.white.opacity(0.5))
                    Text(item.value).font(.title3.weight(.medium))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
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
