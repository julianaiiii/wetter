import SwiftUI

struct AirQualityCard: View {
    let air: AirQuality

    private let aqiColors: [Color] = [.green, Color(red: 0.6, green: 0.85, blue: 0.3), .yellow, .orange, .red, .purple]

    var body: some View {
        Card("Luftqualität & Pollen", icon: "aqi.medium") {
            if let aqi = air.europeanAQI, let cat = air.category {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("\(aqi.int)").font(.system(size: 34, weight: .semibold))
                    Text(cat.text).font(.title3.weight(.semibold)).foregroundStyle(cat.color)
                    Spacer()
                    if let us = air.usAQI {
                        Text("US-AQI \(us.int)").font(.caption).foregroundStyle(.white.opacity(0.6))
                    }
                }
                GradientMeter(fraction: aqi / 100, colors: aqiColors)
                Text(cat.advice).font(.subheadline)
            }

            HStack {
                pollutant("PM2,5", air.pm25)
                pollutant("PM10", air.pm10)
                pollutant("NO₂", air.no2)
                pollutant("O₃", air.ozone)
            }
            .padding(.top, 4)

            if !air.pollen.isEmpty {
                Divider().overlay(Color.white.opacity(0.15))
                Text("Pollenflug").font(.subheadline.weight(.semibold))
                ForEach(air.pollen.sorted { $0.value > $1.value }) { p in
                    let level = p.level
                    HStack {
                        Text(p.name).frame(width: 80, alignment: .leading)
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.white.opacity(0.12))
                                Capsule().fill(level.color).frame(width: max(6, geo.size.width * level.fraction))
                            }
                        }
                        .frame(height: 6)
                        Text(level.text)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(level.color)
                            .frame(width: 70, alignment: .trailing)
                    }
                    .font(.subheadline)
                }
            }
        }
    }

    private func pollutant(_ name: String, _ value: Double?) -> some View {
        VStack(spacing: 2) {
            Text(value.map { "\($0.int)" } ?? "–").font(.headline).monospacedDigit()
            Text(name).font(.caption2).foregroundStyle(.white.opacity(0.6))
            Text("µg/m³").font(.system(size: 9)).foregroundStyle(.white.opacity(0.4))
        }
        .frame(maxWidth: .infinity)
    }
}
