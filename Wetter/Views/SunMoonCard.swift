import SwiftUI

struct SunMoonCard: View {
    let snapshot: WeatherSnapshot

    var body: some View {
        Card("Sonne & Mond", icon: "sun.horizon.fill") {
            if let today = snapshot.today {
                SunArc(sunrise: today.sunrise, sunset: today.sunset)
                    .frame(height: 90)
                HStack {
                    VStack(alignment: .leading) {
                        Label(snapshot.fmt.time(today.sunrise), systemImage: "sunrise.fill")
                        Text("Aufgang").font(.caption).foregroundStyle(.white.opacity(0.6))
                    }
                    Spacer()
                    VStack {
                        Text(durationText(today.daylight)).font(.subheadline.weight(.semibold))
                        Text(daylightChange).font(.caption).foregroundStyle(.white.opacity(0.7))
                    }
                    Spacer()
                    VStack(alignment: .trailing) {
                        Label(snapshot.fmt.time(today.sunset), systemImage: "sunset.fill")
                        Text("Untergang").font(.caption).foregroundStyle(.white.opacity(0.6))
                    }
                }
                .symbolRenderingMode(.multicolor)
                .font(.headline)
            }
            Divider().overlay(Color.white.opacity(0.15))
            moon
        }
    }

    private var daylightChange: String {
        guard let t = snapshot.today, let y = snapshot.yesterday else { return "" }
        let diff = t.daylight - y.daylight
        let m = Int(abs(diff)) / 60
        let s = Int(abs(diff)) % 60
        return "\(diff >= 0 ? "+" : "–")\(m):\(String(format: "%02d", s)) Min. ggü. gestern"
    }

    private var moon: some View {
        let now = Date()
        let info = MoonInfo.at(now)
        let full = info.next(targetPhase: 0.5, from: now)
        let new = info.next(targetPhase: 0.0, from: now)
        return HStack(spacing: 14) {
            Image(systemName: info.symbol)
                .font(.system(size: 44))
                .foregroundStyle(.white)
            VStack(alignment: .leading, spacing: 3) {
                Text(info.name).font(.headline)
                Text("Beleuchtung \(Int((info.illumination * 100).rounded())) %").font(.subheadline)
                Text("Vollmond: \(full.formatted(.dateTime.day().month(.wide).locale(Locale(identifier: "de_DE"))))  ·  Neumond: \(new.formatted(.dateTime.day().month(.wide).locale(Locale(identifier: "de_DE"))))")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
    }
}

struct SunArc: View {
    let sunrise: Date
    let sunset: Date

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            Canvas { ctx, size in
                let progress = (context.date.timeIntervalSince(sunrise)) / max(sunset.timeIntervalSince(sunrise), 1)
                let baseY = size.height - 8
                let w = size.width
                func point(_ p: Double) -> CGPoint {
                    CGPoint(x: w * p, y: baseY - sin(p * .pi) * (size.height - 20))
                }
                // Horizont
                var horizon = Path()
                horizon.move(to: CGPoint(x: 0, y: baseY))
                horizon.addLine(to: CGPoint(x: w, y: baseY))
                ctx.stroke(horizon, with: .color(.white.opacity(0.3)), lineWidth: 1)
                // Bahn
                var arc = Path()
                for i in 0...60 {
                    let p = Double(i) / 60
                    if i == 0 { arc.move(to: point(p)) } else { arc.addLine(to: point(p)) }
                }
                ctx.stroke(arc, with: .color(.white.opacity(0.35)), style: StrokeStyle(lineWidth: 1.5, dash: [3, 4]))
                // Bereits zurückgelegter Teil
                if progress > 0 {
                    var done = Path()
                    let end = min(progress, 1)
                    for i in 0...60 {
                        let p = Double(i) / 60 * end
                        if i == 0 { done.move(to: point(p)) } else { done.addLine(to: point(p)) }
                    }
                    ctx.stroke(done, with: .color(.yellow.opacity(0.8)), lineWidth: 2.5)
                }
                // Sonne
                if progress >= 0 && progress <= 1 {
                    let c = point(progress)
                    let glow = CGRect(x: c.x - 16, y: c.y - 16, width: 32, height: 32)
                    ctx.fill(Path(ellipseIn: glow), with: .radialGradient(
                        Gradient(colors: [.yellow.opacity(0.7), .clear]), center: c, startRadius: 0, endRadius: 16))
                    ctx.fill(Path(ellipseIn: CGRect(x: c.x - 7, y: c.y - 7, width: 14, height: 14)), with: .color(.yellow))
                }
            }
        }
    }
}
