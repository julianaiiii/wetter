import SwiftUI
import Charts

/// Zeigt, wie stark sich 5 Wettermodelle bei den Höchstwerten unterscheiden.
struct ModelComparisonCard: View {
    let comparison: ModelComparison
    let fmt: Fmt

    private var confidence: (text: String, color: Color) {
        let spreads = comparison.days.indices.prefix(5).compactMap { comparison.spread($0) }
        let avg = spreads.isEmpty ? 0 : spreads.reduce(0, +) / Double(spreads.count)
        return ModelComparison.confidence(for: avg)
    }

    var body: some View {
        let points = comparison.points
        let values = points.map(\.value)
        let lo = (values.min() ?? 0) - 2
        let hi = (values.max() ?? 20) + 2
        let conf = confidence
        Card("Modellvergleich") {
            HStack(spacing: 6) {
                Circle().fill(conf.color).frame(width: 7, height: 7)
                Text("Sicherheit \(conf.text.lowercased())")
                    .font(.subheadline.weight(.medium))
            }

            Chart(points) { p in
                LineMark(x: .value("Tag", p.day, unit: .day),
                         y: .value("Höchstwert", p.value))
                    .foregroundStyle(by: .value("Modell", p.model))
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 2))
            }
            .chartForegroundStyleScale(domain: comparison.models.map(\.name),
                                       range: comparison.models.map(\.color))
            .chartYScale(domain: lo...hi)
            .chartYAxis {
                AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { v in
                    AxisGridLine().foregroundStyle(Color.white.opacity(0.1))
                    AxisValueLabel { Text("\(v.as(Double.self)?.int ?? 0)°") }
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { v in
                    AxisValueLabel {
                        Text(v.as(Date.self).map { fmt.weekday($0) } ?? "")
                    }
                }
            }
            .chartLegend(position: .bottom, alignment: .leading, spacing: 10)
            .frame(height: 170)
        }
    }
}
