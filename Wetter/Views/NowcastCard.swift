import SwiftUI
import Charts

/// Wird nur angezeigt, wenn in den nächsten 3 Stunden Niederschlag erwartet wird.
struct NowcastCard: View {
    let snapshot: WeatherSnapshot

    var body: some View {
        let pts = snapshot.upcomingNowcast
        if pts.contains(where: { $0.precipitation >= 0.1 }) {
            let maxRate = max(pts.map { $0.precipitation * 4 }.max() ?? 0, 2)
            Card(title(pts)) {
                Chart {
                    ForEach(pts) { p in
                        BarMark(x: .value("Zeit", p.date),
                                y: .value("mm/h", p.precipitation * 4),
                                width: .fixed(12))
                            .foregroundStyle(Color.cyan.gradient)
                            .cornerRadius(3)
                    }
                }
                .chartYScale(domain: 0...maxRate)
                .chartYAxis(.hidden)
                .chartXAxis {
                    AxisMarks(values: .stride(by: .hour)) { v in
                        AxisValueLabel {
                            Text(v.as(Date.self).map { snapshot.fmt.time($0) } ?? "")
                        }
                    }
                }
                .frame(height: 80)
            }
        }
    }

    private func title(_ pts: [NowcastPoint]) -> String {
        let fmt = snapshot.fmt
        if (pts.first?.precipitation ?? 0) >= 0.1 {
            if let dry = pts.dropFirst().first(where: { $0.precipitation < 0.05 }) {
                return "Regen bis \(fmt.time(dry.date))"
            }
            return "Regen in den nächsten 3 Stunden"
        }
        if let wet = pts.first(where: { $0.precipitation >= 0.1 }) {
            return "Regen ab \(fmt.time(wet.date))"
        }
        return "Niederschlag"
    }
}
