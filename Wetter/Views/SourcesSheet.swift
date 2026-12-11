import SwiftUI

/// Vergleich der aktuellen Temperatur über alle Quellen.
struct SourcesSheet: View {
    let sources: [SourceReading]
    let appTemperature: Double
    @Environment(\.dismiss) private var dismiss

    private var average: Double {
        guard !sources.isEmpty else { return appTemperature }
        return sources.map(\.temperature).reduce(0, +) / Double(sources.count)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if sources.isEmpty {
                        ProgressView().padding(.top, 80)
                    } else {
                        summary
                        SourcesStrip(sources: sources)
                            .frame(height: 44)
                            .padding(.horizontal, 4)
                        list
                    }
                }
                .padding()
            }
            .navigationTitle("Quellen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                }
            }
        }
        .foregroundStyle(.white)
    }

    private var summary: some View {
        let temps = sources.map(\.temperature)
        let spread = (temps.max() ?? 0) - (temps.min() ?? 0)
        return VStack(spacing: 4) {
            Text("\(average.dec(1))°")
                .font(.system(size: 64, weight: .thin))
            Text("Durchschnitt aus \(sources.count) Quellen · Spanne \(spread.dec(1))°")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.65))
        }
        .padding(.top, 8)
    }

    private var list: some View {
        VStack(spacing: 0) {
            ForEach(Array(sources.enumerated()), id: \.element.id) { index, s in
                if index > 0 {
                    Rectangle().fill(Color.white.opacity(0.08)).frame(height: 0.5)
                }
                HStack(spacing: 12) {
                    Circle()
                        .fill(s.kind == .station ? Color.cyan : Color.white.opacity(s.kind == .service ? 0.85 : 0.5))
                        .frame(width: 8, height: 8)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(s.name).font(.body.weight(.medium))
                        Text(s.detail).font(.caption).foregroundStyle(.white.opacity(0.55))
                    }
                    Spacer()
                    Text("\(s.temperature.dec(1))°")
                        .font(.title3.weight(.medium))
                        .monospacedDigit()
                }
                .padding(.vertical, 12)
                .padding(.horizontal, 16)
            }
        }
        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

/// Alle Quellen als Punkte auf einer Temperaturachse.
private struct SourcesStrip: View {
    let sources: [SourceReading]

    var body: some View {
        let temps = sources.map(\.temperature)
        let lo = floor((temps.min() ?? 0) - 0.5)
        let hi = ceil((temps.max() ?? 1) + 0.5)
        GeometryReader { geo in
            let w = geo.size.width
            let x = { (t: Double) in CGFloat((t - lo) / max(hi - lo, 0.1)) * w }
            ZStack(alignment: .topLeading) {
                Capsule()
                    .fill(LinearGradient(colors: TempColor.gradient(from: lo, to: hi),
                                         startPoint: .leading, endPoint: .trailing))
                    .opacity(0.5)
                    .frame(height: 4)
                    .offset(y: 10)
                ForEach(sources) { s in
                    Circle()
                        .fill(s.kind == .station ? Color.cyan : Color.white)
                        .frame(width: s.kind == .model ? 10 : 14, height: s.kind == .model ? 10 : 14)
                        .overlay(Circle().stroke(Color.black.opacity(0.25), lineWidth: 1))
                        .offset(x: x(s.temperature) - (s.kind == .model ? 5 : 7),
                                y: s.kind == .model ? 7 : 5)
                }
                Text("\(lo.int)°")
                    .font(.caption2).foregroundStyle(.white.opacity(0.55))
                    .offset(y: 28)
                Text("\(hi.int)°")
                    .font(.caption2).foregroundStyle(.white.opacity(0.55))
                    .frame(width: w, alignment: .trailing)
                    .offset(y: 28)
            }
        }
    }
}
