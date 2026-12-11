import SwiftUI

struct SectionTitle: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text.uppercased())
            .font(.footnote.weight(.semibold))
            .foregroundStyle(.white.opacity(0.5))
            .padding(.horizontal, 4)
            .padding(.top, 24)
            .padding(.bottom, 8)
    }
}

struct TempRangeBar: View {
    let low: Double
    let high: Double
    let globalLow: Double
    let globalHigh: Double

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let span = max(globalHigh - globalLow, 1)
            let x0 = (low - globalLow) / span * w
            let x1 = (high - globalLow) / span * w
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.1))
                Capsule()
                    .fill(LinearGradient(colors: TempColor.gradient(from: low, to: high),
                                         startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(x1 - x0, 6))
                    .offset(x: x0)
            }
        }
        .frame(height: 4)
    }
}

struct DaysList: View {
    let snapshot: WeatherSnapshot
    @State private var selectedDay: DayPoint?

    var body: some View {
        let days = Array(snapshot.upcomingDays.prefix(7))
        let lo = days.map(\.tMin).min() ?? 0
        let hi = days.map(\.tMax).max() ?? 20
        VStack(alignment: .leading, spacing: 0) {
            SectionTitle("Nächste Tage")
            ForEach(Array(days.enumerated()), id: \.element.id) { index, day in
                if index > 0 {
                    Rectangle().fill(Color.white.opacity(0.08)).frame(height: 0.5)
                }
                Button {
                    selectedDay = day
                } label: {
                    HStack(spacing: 12) {
                        Text(index == 0 ? "Heute" : snapshot.fmt.weekday(day.date))
                            .frame(width: 52, alignment: .leading)
                        WeatherIcon(code: day.code, size: 20)
                            .frame(width: 28)
                        Group {
                            if day.snowSum >= 0.1 {
                                Text(day.snowSum < 1 ? "<1 cm" : "\(day.snowSum.int) cm")
                                    .foregroundStyle(.white.opacity(0.9))
                            } else {
                                Text(day.precipProbMax >= 20 ? "\(day.precipProbMax.int) %" : "")
                                    .foregroundStyle(.cyan)
                            }
                        }
                        .font(.caption.weight(.bold))
                        .frame(width: 42, alignment: .leading)
                        Text(day.tMin.deg)
                            .foregroundStyle(.white.opacity(0.5))
                            .frame(width: 34, alignment: .trailing)
                        TempRangeBar(low: day.tMin, high: day.tMax, globalLow: lo, globalHigh: hi)
                        Text(day.tMax.deg)
                            .frame(width: 34, alignment: .trailing)
                    }
                    .font(.body.weight(.medium))
                    .monospacedDigit()
                    .padding(.vertical, 12)
                    .padding(.horizontal, 4)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .sheet(item: $selectedDay) { day in
            DayDetailView(day: day, snapshot: snapshot)
                .presentationDetents([.large])
                .presentationBackground(.ultraThinMaterial)
        }
    }
}
