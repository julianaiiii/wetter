import SwiftUI

private enum HourlyItem: Identifiable {
    case hour(HourPoint, isNow: Bool)
    case sun(Date, rise: Bool)

    var id: String {
        switch self {
        case .hour(let h, _): return "h\(h.date.timeIntervalSince1970)"
        case .sun(let d, let rise): return "s\(rise)\(d.timeIntervalSince1970)"
        }
    }

    var date: Date {
        switch self {
        case .hour(let h, _): return h.date
        case .sun(let d, _): return d
        }
    }
}

struct HourlyCard: View {
    let snapshot: WeatherSnapshot

    private var items: [HourlyItem] {
        let hours = Array(snapshot.upcomingHours.prefix(25))
        guard let first = hours.first, let last = hours.last else { return [] }
        var items: [HourlyItem] = hours.enumerated().map { .hour($1, isNow: $0 == 0) }
        for d in snapshot.days {
            for (date, rise) in [(d.sunrise, true), (d.sunset, false)] where date > first.date && date < last.date {
                items.append(.sun(date, rise: rise))
            }
        }
        return items.sorted { $0.date < $1.date }
    }

    var body: some View {
        Card(headline, icon: "clock") {
            ScrollView(.horizontal) {
                HStack(spacing: 4) {
                    ForEach(items) { item in
                        cell(item)
                    }
                }
            }
            .scrollIndicators(.hidden)
        }
    }

    private var headline: String {
        guard let today = snapshot.today else { return "Stündlich" }
        return WeatherCode(today.code).description + " · Böen bis \(today.gustMax.int) km/h"
    }

    @ViewBuilder
    private func cell(_ item: HourlyItem) -> some View {
        switch item {
        case .hour(let h, let isNow):
            VStack(spacing: 8) {
                Text(isNow ? "Jetzt" : snapshot.fmt.hourShort(h.date))
                    .font(.subheadline.weight(.semibold))
                VStack(spacing: 2) {
                    WeatherIcon(code: h.code, isDay: h.isDay, size: 22)
                    Text(h.precipProbability >= 20 ? "\(h.precipProbability.int) %" : " ")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.cyan)
                }
                Text((isNow ? snapshot.current.temperature : h.temperature).deg)
                    .font(.title3.weight(.medium))
            }
            .frame(width: 52)
        case .sun(let date, let rise):
            VStack(spacing: 8) {
                Text(snapshot.fmt.time(date))
                    .font(.subheadline.weight(.semibold))
                Image(systemName: rise ? "sunrise.fill" : "sunset.fill")
                    .symbolRenderingMode(.multicolor)
                    .font(.system(size: 22))
                    .frame(height: 26)
                Text(" ").font(.caption2)
                Text(rise ? "Aufgang" : "Untergang")
                    .font(.caption.weight(.medium))
            }
            .frame(width: 62)
        }
    }
}
