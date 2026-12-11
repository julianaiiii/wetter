import SwiftUI
import Charts

struct ModelComparisonCard: View {
    let comparison: ModelComparison
    let fmt: Fmt

    var body: some View {
        let points = comparison.points
        let values = points.map(\.value)
        let lo = (values.min() ?? 0) - 2
        let hi = (values.max() ?? 20) + 2
        Card("Modellvergleich · Höchstwerte", icon: "square.stack.3d.up.fill") {
            Text(summary)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)

            Chart(points) { p in
                LineMark(x: .value("Tag", p.day, unit: .day),
                         y: .value("Höchstwert", p.value))
                    .foregroundStyle(by: .value("Modell", p.model))
                    .interpolationMethod(.catmullRom)
                    .symbol(by: .value("Modell", p.model))
                    .symbolSize(20)
            }
            .chartForegroundStyleScale(domain: comparison.models.map(\.name),
                                       range: comparison.models.map(\.color))
            .chartYScale(domain: lo...hi)
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { v in
                    AxisGridLine()
                    AxisValueLabel {
                        Text(v.as(Date.self).map { fmt.weekday($0) } ?? "")
                    }
                }
            }
            .chartLegend(position: .bottom, alignment: .leading)
            .frame(height: 200)

            HStack(spacing: 0) {
                ForEach(Array(comparison.days.enumerated()), id: \.offset) { i, day in
                    VStack(spacing: 4) {
                        Text(fmt.weekday(day)).font(.caption2.weight(.semibold))
                        if let s = comparison.spread(i) {
                            let c = ModelComparison.confidence(for: s)
                            Circle().fill(c.color).frame(width: 9, height: 9)
                            Text("±\((s / 2).dec(0))°").font(.caption2).monospacedDigit()
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            Text("Punktfarbe = Vorhersagesicherheit (grün = Modelle einig, orange = unsicher).")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.5))
        }
    }

    private var summary: String {
        let spreads = comparison.days.indices.map { comparison.spread($0) ?? 0 }
        guard !spreads.isEmpty else { return "" }
        if let firstUnsure = spreads.firstIndex(where: { $0 >= 4 }) {
            if firstUnsure <= 1 {
                return "Die Wettermodelle sind sich schon kurzfristig uneinig – die Vorhersage ist unsicherer als sonst."
            }
            return "Bis \(fmt.weekdayLong(comparison.days[firstUnsure - 1])) sind sich \(comparison.models.count) Wettermodelle weitgehend einig, danach wird es unsicher."
        }
        return "\(comparison.models.count) unabhängige Wettermodelle sind sich die ganze Woche über einig – hohe Vorhersagesicherheit."
    }
}
