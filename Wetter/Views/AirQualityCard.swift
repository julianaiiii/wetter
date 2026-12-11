import SwiftUI

struct AirQualityCard: View {
    let air: AirQuality

    private let aqiColors: [Color] = [.green, Color(red: 0.6, green: 0.85, blue: 0.3), .yellow, .orange, .red, .purple]

    /// Nur Pollen mit nennenswerter Belastung.
    private var relevantPollen: [Pollen] {
        air.pollen.filter { $0.value >= 10 }.sorted { $0.value > $1.value }
    }

    var body: some View {
        Card("Luftqualität") {
            if let aqi = air.europeanAQI, let cat = air.category {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text("\(aqi.int)").font(.system(size: 32, weight: .medium))
                    Text(cat.text).font(.headline).foregroundStyle(cat.color)
                }
                GradientMeter(fraction: aqi / 100, colors: aqiColors)
            }
            if !relevantPollen.isEmpty {
                HStack(spacing: 8) {
                    ForEach(relevantPollen.prefix(3)) { p in
                        HStack(spacing: 5) {
                            Circle().fill(p.level.color).frame(width: 6, height: 6)
                            Text(p.name)
                        }
                        .font(.caption.weight(.medium))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(.white.opacity(0.1), in: Capsule())
                    }
                }
                .padding(.top, 4)
            }
        }
    }
}
