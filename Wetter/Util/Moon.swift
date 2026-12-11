import Foundation

struct MoonInfo {
    static let synodicMonth = 29.530588853
    /// Referenz-Neumond: 6. Januar 2000, 18:14 UTC
    static let referenceNewMoon = Date(timeIntervalSince1970: 947_182_440)

    let phase: Double // 0 = Neumond, 0.5 = Vollmond

    static func at(_ date: Date) -> MoonInfo {
        let days = date.timeIntervalSince(referenceNewMoon) / 86_400
        var p = (days / synodicMonth).truncatingRemainder(dividingBy: 1)
        if p < 0 { p += 1 }
        return MoonInfo(phase: p)
    }

    var illumination: Double { (1 - cos(phase * 2 * .pi)) / 2 }

    var name: String {
        switch phase {
        case ..<0.0339: return "Neumond"
        case ..<0.216: return "Zunehmende Sichel"
        case ..<0.284: return "Erstes Viertel"
        case ..<0.466: return "Zunehmender Mond"
        case ..<0.534: return "Vollmond"
        case ..<0.716: return "Abnehmender Mond"
        case ..<0.784: return "Letztes Viertel"
        case ..<0.966: return "Abnehmende Sichel"
        default: return "Neumond"
        }
    }

    var symbol: String {
        switch phase {
        case ..<0.0339: return "moonphase.new.moon"
        case ..<0.216: return "moonphase.waxing.crescent"
        case ..<0.284: return "moonphase.first.quarter"
        case ..<0.466: return "moonphase.waxing.gibbous"
        case ..<0.534: return "moonphase.full.moon"
        case ..<0.716: return "moonphase.waning.gibbous"
        case ..<0.784: return "moonphase.last.quarter"
        case ..<0.966: return "moonphase.waning.crescent"
        default: return "moonphase.new.moon"
        }
    }

    func next(targetPhase: Double, from date: Date) -> Date {
        var delta = targetPhase - phase
        if delta <= 0.01 { delta += 1 }
        return date.addingTimeInterval(delta * MoonInfo.synodicMonth * 86_400)
    }
}
