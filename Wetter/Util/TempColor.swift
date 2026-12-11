import SwiftUI

enum TempColor {
    private static let stops: [(t: Double, r: Double, g: Double, b: Double)] = [
        (-20, 0.55, 0.35, 0.95),
        (-5, 0.35, 0.55, 1.00),
        (5, 0.30, 0.80, 0.95),
        (13, 0.40, 0.90, 0.60),
        (20, 0.95, 0.88, 0.30),
        (27, 1.00, 0.60, 0.20),
        (35, 0.95, 0.25, 0.25),
    ]

    static func color(_ t: Double) -> Color {
        if t <= stops.first!.t { let s = stops.first!; return Color(red: s.r, green: s.g, blue: s.b) }
        if t >= stops.last!.t { let s = stops.last!; return Color(red: s.r, green: s.g, blue: s.b) }
        for i in 0..<(stops.count - 1) where t >= stops[i].t && t <= stops[i + 1].t {
            let a = stops[i], b = stops[i + 1]
            let f = (t - a.t) / (b.t - a.t)
            return Color(red: a.r + (b.r - a.r) * f, green: a.g + (b.g - a.g) * f, blue: a.b + (b.b - a.b) * f)
        }
        return .white
    }

    static func gradient(from low: Double, to high: Double) -> [Color] {
        let steps = 4
        return (0...steps).map { color(low + (high - low) * Double($0) / Double(steps)) }
    }
}
