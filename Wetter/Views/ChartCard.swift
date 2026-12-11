import SwiftUI
import Charts

enum ChartMetric: String, CaseIterable, Identifiable {
    case temperature = "Temperatur"
    case precipitation = "Regen"
    case wind = "Wind"
    case uv = "UV"
    var id: String { rawValue }
}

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

struct ChartCard: View {
    let snapshot: WeatherSnapshot
    @State private var metric: ChartMetric = .temperature
    @State private var selectedDate: Date?

    private var hours: [HourPoint] { Array(snapshot.upcomingHours.prefix(48)) }

    private var selected: HourPoint? {
        guard let d = selectedDate else { return nil }
        return hours.min { abs($0.date.timeIntervalSince(d)) < abs($1.date.timeIntervalSince(d)) }
    }

    var body: some View {
        let hours = self.hours
        let sel = selected
        Card("Verlauf · 48 Stunden", icon: "chart.xyaxis.line") {
            Picker("Messwert", selection: $metric) {
                ForEach(ChartMetric.allCases) { m in
                    Text(m.rawValue).tag(m)
                }
            }
            .pickerStyle(.segmented)

            Text(headline(sel ?? hours.first, isSelection: sel != nil))
                .font(.subheadline.weight(.medium))
                .monospacedDigit()
                .frame(maxWidth: .infinity, alignment: .leading)

            Group {
                switch metric {
                case .temperature:
                    TemperatureChart(hours: hours, fmt: snapshot.fmt, selected: sel, selectedDate: $selectedDate)
                case .precipitation:
                    PrecipitationChart(hours: hours, fmt: snapshot.fmt, selected: sel, selectedDate: $selectedDate)
                case .wind:
                    WindChart(hours: hours, fmt: snapshot.fmt, selected: sel, selectedDate: $selectedDate)
                case .uv:
                    UVChart(hours: hours, fmt: snapshot.fmt, selected: sel, selectedDate: $selectedDate)
                }
            }
            .frame(height: 190)

            Text("Tippe und ziehe im Diagramm für Details.")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.5))
        }
    }

    private func headline(_ h: HourPoint?, isSelection: Bool) -> String {
        guard let h else { return " " }
        let when = isSelection ? "\(snapshot.fmt.weekday(h.date)), \(snapshot.fmt.hour(h.date))" : "Jetzt"
        switch metric {
        case .temperature:
            return "\(when) · \(h.temperature.deg) · gefühlt \(h.apparent.deg)"
        case .precipitation:
            let total = hours.map(\.precipitation).reduce(0, +)
            return "\(when) · \(h.precipProbability.int) % · \(h.precipitation.dec()) mm   (48 Std.: \(total.dec()) mm)"
        case .wind:
            return "\(when) · \(h.windSpeed.int) km/h \(compassText(h.windDirection)) · Böen \(h.windGusts.int) km/h"
        case .uv:
            return "\(when) · UV \(h.uv.dec()) (\(uvCategory(h.uv)))"
        }
    }
}

private struct TemperatureChart: View {
    let hours: [HourPoint]
    let fmt: Fmt
    let selected: HourPoint?
    @Binding var selectedDate: Date?

    var body: some View {
        let temps = hours.map(\.temperature) + hours.map(\.apparent)
        let lo = (temps.min() ?? 0) - 2
        let hi = (temps.max() ?? 10) + 2
        let gradient = LinearGradient(colors: [Color.orange.opacity(0.45), Color.orange.opacity(0.02)],
                                      startPoint: .top, endPoint: .bottom)
        Chart {
            ForEach(hours) { h in
                AreaMark(x: .value("Zeit", h.date),
                         yStart: .value("Basis", lo),
                         yEnd: .value("Temperatur", h.temperature))
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(gradient)
            }
            ForEach(hours) { h in
                LineMark(x: .value("Zeit", h.date),
                         y: .value("Temperatur", h.temperature),
                         series: .value("Reihe", "Temperatur"))
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 2.5))
                    .foregroundStyle(Color.orange)
            }
            ForEach(hours) { h in
                LineMark(x: .value("Zeit", h.date),
                         y: .value("Gefühlt", h.apparent),
                         series: .value("Reihe", "Gefühlt"))
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                    .foregroundStyle(Color.white.opacity(0.6))
            }
            if let s = selected {
                RuleMark(x: .value("Auswahl", s.date))
                    .foregroundStyle(Color.white.opacity(0.5))
                PointMark(x: .value("Zeit", s.date), y: .value("Temperatur", s.temperature))
                    .foregroundStyle(Color.white)
            }
        }
        .chartYScale(domain: lo...hi)
        .chartXSelection(value: $selectedDate)
        .hourAxis(fmt)
    }
}

private struct PrecipitationChart: View {
    let hours: [HourPoint]
    let fmt: Fmt
    let selected: HourPoint?
    @Binding var selectedDate: Date?

    var body: some View {
        Chart {
            ForEach(hours) { h in
                BarMark(x: .value("Zeit", h.date, unit: .hour),
                        y: .value("Wahrscheinlichkeit", h.precipProbability))
                    .foregroundStyle(Color.cyan.opacity(0.35 + 0.65 * min(h.precipitation / 2, 1)))
            }
            if let s = selected {
                RuleMark(x: .value("Auswahl", s.date, unit: .hour))
                    .foregroundStyle(Color.white.opacity(0.5))
            }
        }
        .chartYScale(domain: 0...100)
        .chartYAxis {
            AxisMarks(values: [0, 50, 100]) { v in
                AxisGridLine()
                AxisValueLabel {
                    Text("\(v.as(Int.self) ?? 0) %")
                }
            }
        }
        .chartXSelection(value: $selectedDate)
        .hourAxis(fmt)
    }
}

private struct WindChart: View {
    let hours: [HourPoint]
    let fmt: Fmt
    let selected: HourPoint?
    @Binding var selectedDate: Date?

    var body: some View {
        let hi = (hours.map(\.windGusts).max() ?? 20) + 5
        Chart {
            ForEach(hours) { h in
                AreaMark(x: .value("Zeit", h.date),
                         yStart: .value("Wind", h.windSpeed),
                         yEnd: .value("Böen", h.windGusts))
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(Color.teal.opacity(0.3))
            }
            ForEach(hours) { h in
                LineMark(x: .value("Zeit", h.date), y: .value("Wind", h.windSpeed))
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 2.5))
                    .foregroundStyle(Color.teal)
            }
            if let s = selected {
                RuleMark(x: .value("Auswahl", s.date))
                    .foregroundStyle(Color.white.opacity(0.5))
                PointMark(x: .value("Zeit", s.date), y: .value("Wind", s.windSpeed))
                    .foregroundStyle(Color.white)
            }
        }
        .chartYScale(domain: 0...hi)
        .chartXSelection(value: $selectedDate)
        .hourAxis(fmt)
    }
}

private struct UVChart: View {
    let hours: [HourPoint]
    let fmt: Fmt
    let selected: HourPoint?
    @Binding var selectedDate: Date?

    private func color(_ uv: Double) -> Color {
        switch uv {
        case ..<3: return .green
        case ..<6: return .yellow
        case ..<8: return .orange
        case ..<11: return .red
        default: return .purple
        }
    }

    var body: some View {
        let hi = max(hours.map(\.uv).max() ?? 0, 6) + 1
        Chart {
            ForEach(hours) { h in
                BarMark(x: .value("Zeit", h.date, unit: .hour), y: .value("UV", h.uv))
                    .foregroundStyle(color(h.uv))
            }
            if let s = selected {
                RuleMark(x: .value("Auswahl", s.date, unit: .hour))
                    .foregroundStyle(Color.white.opacity(0.5))
            }
        }
        .chartYScale(domain: 0...hi)
        .chartXSelection(value: $selectedDate)
        .hourAxis(fmt)
    }
}
