import SwiftUI

enum WeatherCondition: Equatable {
    case clear, partlyCloudy, cloudy, fog, drizzle, rain, freezingRain, snow, thunderstorm

    var isWet: Bool { [.drizzle, .rain, .freezingRain, .thunderstorm].contains(self) }
}

/// WMO-Wettercodes → Beschreibung, Symbol und Zustand.
struct WeatherCode {
    let code: Int
    init(_ code: Int) { self.code = code }

    var condition: WeatherCondition {
        switch code {
        case 0, 1: return .clear
        case 2: return .partlyCloudy
        case 3: return .cloudy
        case 45, 48: return .fog
        case 51, 53, 55: return .drizzle
        case 56, 57, 66, 67: return .freezingRain
        case 61, 63, 65, 80, 81, 82: return .rain
        case 71, 73, 75, 77, 85, 86: return .snow
        case 95, 96, 99: return .thunderstorm
        default: return .cloudy
        }
    }

    var isSnow: Bool { condition == .snow }

    var description: String {
        switch code {
        case 0: return "Klar"
        case 1: return "Überwiegend klar"
        case 2: return "Teilweise bewölkt"
        case 3: return "Bedeckt"
        case 45: return "Nebel"
        case 48: return "Reifnebel"
        case 51: return "Leichter Nieselregen"
        case 53: return "Nieselregen"
        case 55: return "Starker Nieselregen"
        case 56, 57: return "Gefrierender Nieselregen"
        case 61: return "Leichter Regen"
        case 63: return "Regen"
        case 65: return "Starker Regen"
        case 66, 67: return "Gefrierender Regen"
        case 71: return "Leichter Schneefall"
        case 73: return "Schneefall"
        case 75: return "Starker Schneefall"
        case 77: return "Schneegriesel"
        case 80: return "Leichte Regenschauer"
        case 81: return "Regenschauer"
        case 82: return "Heftige Regenschauer"
        case 85: return "Leichte Schneeschauer"
        case 86: return "Schneeschauer"
        case 95: return "Gewitter"
        case 96, 99: return "Gewitter mit Hagel"
        default: return "Unbekannt"
        }
    }

    func symbol(isDay: Bool = true) -> String {
        switch code {
        case 0: return isDay ? "sun.max.fill" : "moon.stars.fill"
        case 1: return isDay ? "sun.max.fill" : "moon.fill"
        case 2: return isDay ? "cloud.sun.fill" : "cloud.moon.fill"
        case 3: return "cloud.fill"
        case 45, 48: return "cloud.fog.fill"
        case 51, 53, 55: return "cloud.drizzle.fill"
        case 56, 57, 66, 67: return "cloud.sleet.fill"
        case 61, 63: return "cloud.rain.fill"
        case 65: return "cloud.heavyrain.fill"
        case 80, 81: return isDay ? "cloud.sun.rain.fill" : "cloud.moon.rain.fill"
        case 82: return "cloud.heavyrain.fill"
        case 71, 73, 75, 77, 85, 86: return "cloud.snow.fill"
        case 95: return isDay ? "cloud.sun.bolt.fill" : "cloud.moon.bolt.fill"
        case 96, 99: return "cloud.bolt.rain.fill"
        default: return "cloud.fill"
        }
    }
}

struct WeatherIcon: View {
    let code: Int
    var isDay: Bool = true
    var size: CGFloat = 22

    var body: some View {
        Image(systemName: WeatherCode(code).symbol(isDay: isDay))
            .symbolRenderingMode(.multicolor)
            .font(.system(size: size))
            .frame(height: size * 1.2)
    }
}
