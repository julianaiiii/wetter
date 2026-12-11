import SwiftUI

struct Card<Content: View>: View {
    let title: String?
    let content: Content

    init(_ title: String? = nil, icon: String = "", @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title {
                Text(title)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.white.opacity(0.55))
            }
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial.opacity(0.85), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(.white.opacity(0.08), lineWidth: 0.5))
    }
}

/// Dünner Balken mit Farbverlauf und Markierung (UV, Luftqualität)
struct GradientMeter: View {
    let fraction: Double
    let colors: [Color]

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing))
                Circle()
                    .fill(.white)
                    .frame(width: 6, height: 6)
                    .shadow(color: .black.opacity(0.3), radius: 1)
                    .offset(x: max(0, min(1, fraction)) * (geo.size.width - 6))
            }
        }
        .frame(height: 4)
    }
}
