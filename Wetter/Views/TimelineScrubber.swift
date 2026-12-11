import SwiftUI

/// Tagesverlauf über 24 Stunden: Temperaturkurve, Regenbalken und ein Griff zum Ziehen.
struct TimelineScrubber: View {
    let hours: [HourPoint]
    let fmt: Fmt
    @Binding var selection: Int?
    /// true, solange der Finger auf dem Verlauf liegt (sperrt das Scrollen)
    @Binding var isDragging: Bool

    private struct Geometry {
        let size: CGSize
        let count: Int
        let lo: Double
        let hi: Double
        let pad: CGFloat = 12
        var tempTop: CGFloat { 24 }
        var tempBottom: CGFloat { size.height - 64 }
        var barsBottom: CGFloat { size.height - 24 }
        var barMax: CGFloat { 28 }

        func x(_ i: Int) -> CGFloat {
            guard count > 1 else { return pad }
            return pad + CGFloat(i) * (size.width - 2 * pad) / CGFloat(count - 1)
        }

        func y(_ t: Double) -> CGFloat {
            let f = (t - lo) / max(hi - lo, 0.1)
            return tempBottom - CGFloat(f) * (tempBottom - tempTop)
        }

        func index(at xPos: CGFloat) -> Int {
            guard count > 1 else { return 0 }
            let step = (size.width - 2 * pad) / CGFloat(count - 1)
            let i = Int(((xPos - pad) / step).rounded())
            return min(max(i, 0), count - 1)
        }
    }

    var body: some View {
        GeometryReader { proxy in
            let temps = hours.map(\.temperature)
            let g = Geometry(size: proxy.size, count: hours.count,
                             lo: (temps.min() ?? 0) - 1, hi: (temps.max() ?? 10) + 1)
            Canvas { ctx, _ in
                draw(&ctx, g)
            }
            .contentShape(Rectangle())
            .highPriorityGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        if !isDragging { isDragging = true }
                        let i = g.index(at: value.location.x)
                        if selection != i { selection = i }
                    }
                    .onEnded { _ in
                        isDragging = false
                        // Ganz links losgelassen = zurück zu „Jetzt“
                        if selection == 0 { selection = nil }
                    }
            )
        }
        .sensoryFeedback(.selection, trigger: selection)
        .accessibilityElement()
        .accessibilityLabel("Tagesverlauf")
        .accessibilityHint("Zum Durchsehen der Stunden ziehen")
    }

    private func draw(_ ctx: inout GraphicsContext, _ g: Geometry) {
        guard hours.count > 1 else { return }

        // Regenbalken
        for (i, h) in hours.enumerated() where h.precipProbability >= 5 {
            let height = max(2, CGFloat(h.precipProbability / 100) * g.barMax)
            let rect = CGRect(x: g.x(i) - 3.5, y: g.barsBottom - height, width: 7, height: height)
            let base: Color = h.snowfall > 0 ? .white : .cyan
            ctx.fill(Path(roundedRect: rect, cornerRadius: 2),
                     with: .color(base.opacity(0.35 + h.precipProbability / 160)))
        }

        // Temperaturkurve (geglättet)
        let pts = hours.enumerated().map { CGPoint(x: g.x($0.offset), y: g.y($0.element.temperature)) }
        var curve = Path()
        curve.move(to: pts[0])
        for i in 1..<pts.count {
            let p0 = pts[max(i - 2, 0)], p1 = pts[i - 1], p2 = pts[i], p3 = pts[min(i + 1, pts.count - 1)]
            let c1 = CGPoint(x: p1.x + (p2.x - p0.x) / 6, y: p1.y + (p2.y - p0.y) / 6)
            let c2 = CGPoint(x: p2.x - (p3.x - p1.x) / 6, y: p2.y - (p3.y - p1.y) / 6)
            curve.addCurve(to: p2, control1: c1, control2: c2)
        }
        let stops = hours.enumerated().map {
            Gradient.Stop(color: TempColor.color($0.element.temperature),
                          location: CGFloat($0.offset) / CGFloat(hours.count - 1))
        }
        ctx.stroke(curve,
                   with: .linearGradient(Gradient(stops: stops),
                                         startPoint: CGPoint(x: pts[0].x, y: 0),
                                         endPoint: CGPoint(x: pts[pts.count - 1].x, y: 0)),
                   style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round))

        // Temperaturen alle 3 Stunden (nicht direkt am Griff)
        let selected = selection ?? 0
        for i in stride(from: 3, to: hours.count - 1, by: 3) where abs(i - selected) > 1 {
            let label = Text(hours[i].temperature.deg)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(Color.white.opacity(0.85))
            ctx.draw(label, at: CGPoint(x: g.x(i), y: g.y(hours[i].temperature) - 13))
        }

        // Uhrzeiten
        for i in stride(from: 0, to: hours.count, by: 3) {
            let label = Text(i == 0 ? "Jetzt" : fmt.hourShort(hours[i].date))
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(Color.white.opacity(0.55))
            ctx.draw(label, at: CGPoint(x: g.x(i), y: g.size.height - 8))
        }

        // Griff
        let sel = min(selection ?? 0, hours.count - 1)
        let hx = g.x(sel)
        let hy = g.y(hours[sel].temperature)
        var line = Path()
        line.move(to: CGPoint(x: hx, y: g.tempTop - 10))
        line.addLine(to: CGPoint(x: hx, y: g.barsBottom))
        ctx.stroke(line, with: .color(.white.opacity(0.7)), lineWidth: 1.5)
        ctx.fill(Path(ellipseIn: CGRect(x: hx - 10, y: hy - 10, width: 20, height: 20)), with: .color(.white))
        ctx.fill(Path(ellipseIn: CGRect(x: hx - 4.5, y: hy - 4.5, width: 9, height: 9)),
                 with: .color(TempColor.color(hours[sel].temperature)))
    }
}
