import SwiftUI
import Charts

struct NowcastCard: View {
    let snapshot: WeatherSnapshot

    private var points: [NowcastPoint] { snapshot.upcomingNowcast }

    var body: some View {
        let pts = points
        Card("Niederschlag · nächste 3 Std.", icon: "umbrella.fill") {
            if pts.isEmpty {
                Text("Keine Kurzfristvorhersage verfügbar.").font(.subheadline)
            } else {
                Text(summary(pts)).font(.subheadline.weight(.medium))
                let maxRate = max(pts.map { $0.precipitation * 4 }.max() ?? 0, 2)
                Chart {
                    ForEach(pts) { p in
                        BarMark(
                            x: .value("Zeit", p.date),
                            y: .value("mm/h", p.precipitation * 4),
                            width: .fixed(14)
                        )
                        .foregroundStyle(Color.cyan.gradient)
                        .cornerRadius(3)
                    }
                }
                .chartYScale(domain: 0...maxRate)
                .chartYAxis {
                    AxisMarks(values: [0, maxRate / 2, maxRate]) { v in
                        AxisGridLine()
                        AxisValueLabel {
                            Text(label(for: v.as(Double.self) ?? 0, max: maxRate))
                        }
                    }
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .minute, count: 30)) { v in
                        AxisGridLine()
                        AxisValueLabel {
                            Text(v.as(Date.self).map { snapshot.fmt.time($0) } ?? "")
                        }
                    }
                }
                .frame(height: 110)
            }
        }
    }

    private func label(for value: Double, max: Double) -> String {
        if value == 0 { return "" }
        if value >= max { return "stark" }
        return "mäßig"
    }

    private func summary(_ pts: [NowcastPoint]) -> String {
        let total = pts.map(\.precipitation).reduce(0, +)
        if total < 0.1 { return "Trocken – kein Niederschlag erwartet." }
        let peak = pts.max { $0.precipitation < $1.precipitation }!
        let rate = peak.precipitation * 4
        let intensity = rate < 2.5 ? "leichter" : (rate < 7.6 ? "mäßiger" : "starker")
        return "Bis zu \(intensity) Niederschlag gegen \(snapshot.fmt.time(peak.date)) · insgesamt \(total.dec()) mm"
    }
}
