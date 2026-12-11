import SwiftUI

private struct Tile: View {
    let title: String
    let value: String
    let caption: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.white.opacity(0.5))
            Text(value)
                .font(.system(size: 22, weight: .medium))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(caption)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.6))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

/// Drei Kacheln: Quellen, Sonne, UV.
struct BentoGrid: View {
    let snapshot: WeatherSnapshot
    var sources: [SourceReading] = []
    var onSourcesTap: () -> Void = {}

    var body: some View {
        VStack(spacing: 10) {
            if !sources.isEmpty {
                Button(action: onSourcesTap) { sourcesTile }
                    .buttonStyle(.plain)
            }
            HStack(spacing: 10) {
                if let today = snapshot.today {
                    Tile(title: "Sonne",
                         value: "\(snapshot.fmt.time(today.sunrise)) – \(snapshot.fmt.time(today.sunset))",
                         caption: durationText(today.daylight))
                        .layoutPriority(1)
                }
                let uv = snapshot.currentHour?.uv ?? 0
                Tile(title: "UV", value: "\(uv.int)", caption: uvCategory(uv))
                    .frame(width: 110)
            }
        }
        .padding(.top, 24)
    }

    private var sourcesTile: some View {
        let temps = sources.map(\.temperature)
        let lo = temps.min() ?? 0
        let hi = temps.max() ?? 0
        let value = lo.int == hi.int ? lo.deg : "\(lo.deg) bis \(hi.deg)"
        let caption = sources.first { $0.kind == .station }
            .map { "Gemessen \($0.temperature.dec(1))°" } ?? "Laut \(sources.count) Quellen"
        return HStack {
            Tile(title: "\(sources.count) Quellen", value: value, caption: caption)
        }
        .overlay(alignment: .trailing) {
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.white.opacity(0.4))
                .padding(.trailing, 16)
        }
    }
}
