import SwiftUI

struct TempRangeBar: View {
    let low: Double
    let high: Double
    let globalLow: Double
    let globalHigh: Double
    var current: Double? = nil

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let span = max(globalHigh - globalLow, 1)
            let x0 = (low - globalLow) / span * w
            let x1 = (high - globalLow) / span * w
            ZStack(alignment: .leading) {
                Capsule().fill(Color.black.opacity(0.25))
                Capsule()
                    .fill(LinearGradient(colors: TempColor.gradient(from: low, to: high),
                                         startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(x1 - x0, 6))
                    .offset(x: x0)
                if let c = current {
                    Circle()
                        .fill(.white)
                        .overlay(Circle().stroke(Color.black.opacity(0.35), lineWidth: 1.5))
                        .frame(width: 7, height: 7)
                        .offset(x: min(max((c - globalLow) / span * w - 3.5, 0), w - 7))
                }
            }
        }
        .frame(height: 5)
    }
}

struct DailyCard: View {
    let snapshot: WeatherSnapshot
    @State private var selectedDay: DayPoint?

    var body: some View {
        let days = snapshot.upcomingDays
        let lo = days.map(\.tMin).min() ?? 0
        let hi = days.map(\.tMax).max() ?? 20
        Card("Vorhersage für \(days.count) Tage", icon: "calendar") {
            VStack(spacing: 0) {
                ForEach(Array(days.enumerated()), id: \.element.id) { index, day in
                    if index > 0 {
                        Divider().overlay(Color.white.opacity(0.15))
                    }
                    Button {
                        selectedDay = day
                    } label: {
                        row(day, isToday: index == 0, lo: lo, hi: hi)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .sheet(item: $selectedDay) { day in
            DayDetailView(day: day, snapshot: snapshot)
                .presentationDetents([.large])
                .presentationBackground(.ultraThinMaterial)
        }
    }

    private func row(_ day: DayPoint, isToday: Bool, lo: Double, hi: Double) -> some View {
        HStack(spacing: 10) {
            Text(isToday ? "Heute" : snapshot.fmt.weekday(day.date))
                .font(.body.weight(.medium))
                .frame(width: 52, alignment: .leading)
            VStack(spacing: 0) {
                WeatherIcon(code: day.code, size: 20)
                if day.precipProbMax >= 20 {
                    Text("\(day.precipProbMax.int) %")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.cyan)
                }
            }
            .frame(width: 40)
            Text(day.tMin.deg)
                .foregroundStyle(.white.opacity(0.6))
                .frame(width: 36, alignment: .trailing)
            TempRangeBar(low: day.tMin, high: day.tMax, globalLow: lo, globalHigh: hi,
                         current: isToday ? snapshot.current.temperature : nil)
            Text(day.tMax.deg)
                .frame(width: 36, alignment: .trailing)
        }
        .font(.body.weight(.medium))
        .monospacedDigit()
        .padding(.vertical, 9)
        .contentShape(Rectangle())
    }
}
