import SwiftUI

struct WeatherBackground: View {
    let condition: WeatherCondition
    let isDay: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
            if !reduceMotion {
                TimelineView(.animation) { timeline in
                    Canvas { ctx, size in
                        let t = timeline.date.timeIntervalSinceReferenceDate
                        draw(&ctx, size: size, t: t)
                    }
                }
            }
        }
        .ignoresSafeArea()
    }

    private var colors: [Color] {
        func c(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(red: r, green: g, blue: b) }
        switch (condition, isDay) {
        case (.clear, true): return [c(0.16, 0.42, 0.85), c(0.42, 0.70, 0.97)]
        case (.clear, false): return [c(0.02, 0.04, 0.13), c(0.10, 0.14, 0.33)]
        case (.partlyCloudy, true): return [c(0.24, 0.45, 0.76), c(0.52, 0.68, 0.86)]
        case (.partlyCloudy, false): return [c(0.05, 0.07, 0.16), c(0.17, 0.20, 0.32)]
        case (.cloudy, true): return [c(0.36, 0.42, 0.50), c(0.56, 0.61, 0.68)]
        case (.cloudy, false): return [c(0.09, 0.10, 0.15), c(0.20, 0.22, 0.29)]
        case (.fog, true): return [c(0.45, 0.47, 0.50), c(0.66, 0.66, 0.68)]
        case (.fog, false): return [c(0.12, 0.12, 0.15), c(0.26, 0.26, 0.30)]
        case (.drizzle, true), (.rain, true), (.freezingRain, true): return [c(0.22, 0.27, 0.36), c(0.38, 0.44, 0.53)]
        case (.drizzle, false), (.rain, false), (.freezingRain, false): return [c(0.04, 0.06, 0.11), c(0.14, 0.17, 0.24)]
        case (.snow, true): return [c(0.45, 0.52, 0.63), c(0.68, 0.73, 0.80)]
        case (.snow, false): return [c(0.10, 0.12, 0.20), c(0.24, 0.27, 0.37)]
        case (.thunderstorm, _): return [c(0.10, 0.08, 0.18), c(0.27, 0.22, 0.35)]
        }
    }

    // Deterministischer Pseudo-Zufall, damit Partikel stabil bleiben.
    private func rnd(_ i: Int, _ salt: Double) -> Double {
        let x = sin(Double(i) * 12.9898 + salt * 78.233) * 43758.5453
        return x - floor(x)
    }

    private func draw(_ ctx: inout GraphicsContext, size: CGSize, t: Double) {
        switch condition {
        case .clear:
            if isDay { drawSun(&ctx, size: size, t: t) } else { drawStars(&ctx, size: size, t: t, count: 90) }
        case .partlyCloudy:
            if isDay { drawSun(&ctx, size: size, t: t) } else { drawStars(&ctx, size: size, t: t, count: 40) }
            drawClouds(&ctx, size: size, t: t, count: 4, opacity: 0.16)
        case .cloudy, .fog:
            drawClouds(&ctx, size: size, t: t, count: 7, opacity: condition == .fog ? 0.22 : 0.14)
        case .drizzle:
            drawClouds(&ctx, size: size, t: t, count: 5, opacity: 0.1)
            drawRain(&ctx, size: size, t: t, count: 60, speed: 500, length: 9)
        case .rain, .freezingRain:
            drawClouds(&ctx, size: size, t: t, count: 5, opacity: 0.1)
            drawRain(&ctx, size: size, t: t, count: 140, speed: 750, length: 16)
        case .thunderstorm:
            drawClouds(&ctx, size: size, t: t, count: 5, opacity: 0.1)
            drawRain(&ctx, size: size, t: t, count: 160, speed: 850, length: 18)
            drawLightning(&ctx, size: size, t: t)
        case .snow:
            drawSnow(&ctx, size: size, t: t)
        }
    }

    private func drawSun(_ ctx: inout GraphicsContext, size: CGSize, t: Double) {
        let pulse = 1 + 0.05 * sin(t * 0.8)
        let center = CGPoint(x: size.width * 0.82, y: size.height * 0.06)
        let r = size.width * 0.55 * pulse
        let rect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
        ctx.fill(Path(ellipseIn: rect), with: .radialGradient(
            Gradient(colors: [Color(red: 1, green: 0.9, blue: 0.6).opacity(0.55), .clear]),
            center: center, startRadius: 0, endRadius: r))
    }

    private func drawStars(_ ctx: inout GraphicsContext, size: CGSize, t: Double, count: Int) {
        for i in 0..<count {
            let x = rnd(i, 1) * size.width
            let y = rnd(i, 2) * size.height * 0.65
            let s = 0.8 + rnd(i, 3) * 1.6
            let twinkle = 0.35 + 0.65 * abs(sin(t * (0.3 + rnd(i, 4)) + Double(i)))
            ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: s, height: s)), with: .color(.white.opacity(twinkle)))
        }
    }

    private func drawClouds(_ ctx: inout GraphicsContext, size: CGSize, t: Double, count: Int, opacity: Double) {
        var layer = ctx
        layer.addFilter(.blur(radius: 30))
        for i in 0..<count {
            let w = size.width * (0.6 + rnd(i, 5) * 0.6)
            let h = w * 0.35
            let speed = 6 + rnd(i, 6) * 10
            let span = size.width + w * 2
            let x = (rnd(i, 7) * span + t * speed).truncatingRemainder(dividingBy: span) - w
            let y = size.height * (0.02 + rnd(i, 8) * 0.45)
            layer.fill(Path(ellipseIn: CGRect(x: x, y: y, width: w, height: h)),
                       with: .color(.white.opacity(opacity * (0.6 + rnd(i, 9) * 0.6))))
        }
    }

    private func drawRain(_ ctx: inout GraphicsContext, size: CGSize, t: Double, count: Int, speed: Double, length: Double) {
        var path = Path()
        let h = size.height + 40
        for i in 0..<count {
            let v = speed * (0.75 + rnd(i, 10) * 0.5)
            let y = (rnd(i, 11) * h + t * v).truncatingRemainder(dividingBy: h) - 20
            let x = rnd(i, 12) * (size.width + 60) - 30 - y * 0.08
            path.move(to: CGPoint(x: x, y: y))
            path.addLine(to: CGPoint(x: x - length * 0.15, y: y + length))
        }
        ctx.stroke(path, with: .color(.white.opacity(0.28)), lineWidth: 1.1)
    }

    private func drawSnow(_ ctx: inout GraphicsContext, size: CGSize, t: Double) {
        let h = size.height + 20
        for i in 0..<110 {
            let v = 25 + rnd(i, 13) * 45
            let y = (rnd(i, 14) * h + t * v).truncatingRemainder(dividingBy: h) - 10
            let x = rnd(i, 15) * size.width + sin(t * (0.5 + rnd(i, 16)) + Double(i)) * 18
            let s = 2 + rnd(i, 17) * 3.5
            ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: s, height: s)),
                     with: .color(.white.opacity(0.5 + rnd(i, 18) * 0.4)))
        }
    }

    private func drawLightning(_ ctx: inout GraphicsContext, size: CGSize, t: Double) {
        // Etwa alle 7 Sekunden ein kurzer Blitz.
        let cycle = t.truncatingRemainder(dividingBy: 7)
        guard cycle < 0.25 else { return }
        let flash = cycle < 0.08 || (cycle > 0.14 && cycle < 0.2) ? 0.35 : 0.0
        ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.white.opacity(flash)))
    }
}
