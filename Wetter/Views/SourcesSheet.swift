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
        return VStack(spacing: 4) {
            Text("\(average.dec(1))°")
                .font(.system(size: 64, weight: .thin))
            Text("Durchschnitt aus \(sources.count) Quellen")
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

