import ActivityKit
import SwiftUI
import WidgetKit

private let rainColor = Color(red: 0.35, green: 0.78, blue: 0.98)

private func title(_ s: RainActivityAttributes.ContentState) -> String {
    let time = { (d: Date) in d.formatted(date: .omitted, time: .shortened) }
    if s.isRaining || s.start <= Date() { return "Regen bis \(time(s.end))" }
    return "Regen ab \(time(s.start))"
}

/// Zählt bis zum Regenbeginn (bzw. -ende) herunter – aktualisiert sich vom System selbst.
private struct Countdown: View {
    let state: RainActivityAttributes.ContentState

    var body: some View {
        let target = state.isRaining ? state.end : state.start
        if target > Date() {
            Text(timerInterval: Date()...target, countsDown: true, showsHours: false)
                .monospacedDigit()
        } else {
            Text("Jetzt")
        }
    }
}

private struct RainBars: View {
    let values: [Double]

    var body: some View {
        let maxValue = max(values.max() ?? 0, 2)
        GeometryReader { geo in
            HStack(alignment: .bottom, spacing: 4) {
                ForEach(Array(values.enumerated()), id: \.offset) { _, v in
                    Capsule()
                        .fill(rainColor.opacity(v >= 0.2 ? 1 : 0.3))
                        .frame(height: max(3, geo.size.height * min(v / maxValue, 1)))
                }
            }
            .frame(maxHeight: .infinity, alignment: .bottom)
        }
    }
}

private struct LockScreenView: View {
    let context: ActivityViewContext<RainActivityAttributes>

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: "umbrella.fill")
                    .font(.title2)
                    .foregroundStyle(rainColor)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title(context.state)).font(.headline)
                    Text(context.attributes.placeName)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.6))
                }
                Spacer()
                Countdown(state: context.state)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(rainColor)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 90, alignment: .trailing)
            }
            RainBars(values: context.state.intensities)
                .frame(height: 32)
        }
        .foregroundStyle(.white)
        .padding(16)
    }
}

struct RainLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RainActivityAttributes.self) { context in
            LockScreenView(context: context)
                .activityBackgroundTint(Color.black.opacity(0.6))
                .activitySystemActionForegroundColor(rainColor)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: "umbrella.fill")
                        .font(.title2)
                        .foregroundStyle(rainColor)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Countdown(state: context.state)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(rainColor)
                        .frame(maxWidth: 70, alignment: .trailing)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(title(context.state)).font(.headline)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    RainBars(values: context.state.intensities)
                        .frame(height: 28)
                        .padding(.top, 4)
                }
            } compactLeading: {
                Image(systemName: "umbrella.fill").foregroundStyle(rainColor)
            } compactTrailing: {
                Countdown(state: context.state)
                    .foregroundStyle(rainColor)
                    .frame(maxWidth: 44)
            } minimal: {
                Image(systemName: "umbrella.fill").foregroundStyle(rainColor)
            }
        }
    }
}
