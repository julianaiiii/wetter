import Foundation

struct CurrentWeather {
    let date: Date
    let temperature: Double
    let apparent: Double
    let humidity: Double
    let isDay: Bool
    let precipitation: Double
    let code: Int
    let cloudCover: Double
    let pressure: Double
    let windSpeed: Double
    let windDirection: Double
    let windGusts: Double
}

struct HourPoint: Identifiable {
    var id: Date { date }
    let date: Date
    let temperature: Double
    let apparent: Double
    let precipProbability: Double
    let precipitation: Double
    let snowfall: Double
    let code: Int
    let windSpeed: Double
    let windGusts: Double
    let windDirection: Double
    let uv: Double
    let isDay: Bool
    let humidity: Double
    let dewPoint: Double
    let visibility: Double
    let cloudCover: Double
    let pressure: Double
}

struct DayPoint: Identifiable {
    var id: Date { date }
    let date: Date
    let code: Int
    let tMax: Double
    let tMin: Double
    let feelsMax: Double
    let feelsMin: Double
    let sunrise: Date
    let sunset: Date
    let daylight: Double
    let uvMax: Double
    let precipSum: Double
    let precipProbMax: Double
    let precipHours: Double
    /// Neuschnee in cm
    let snowSum: Double
    let windMax: Double
    let gustMax: Double
    let windDirection: Double
}

struct NowcastPoint: Identifiable {
    var id: Date { date }
    let date: Date
    let precipitation: Double
}

final class WeatherSnapshot {
    let timeZone: TimeZone
    let fmt: Fmt
    let fetched: Date
    let current: CurrentWeather
    let hours: [HourPoint]
    let days: [DayPoint]
    let nowcast: [NowcastPoint]
    let todayIndex: Int

    init(timeZone: TimeZone, current: CurrentWeather, hours: [HourPoint], days: [DayPoint], nowcast: [NowcastPoint]) {
        self.timeZone = timeZone
        self.fmt = Fmt(timeZone: timeZone)
        self.fetched = Date()
        self.current = current
        self.hours = hours
        self.days = days
        self.nowcast = nowcast
        let cal = fmt.calendar
        self.todayIndex = days.firstIndex { cal.isDate($0.date, inSameDayAs: current.date) } ?? 0
    }

    var condition: WeatherCondition { WeatherCode(current.code).condition }
    var today: DayPoint? { days[safe: todayIndex] }
    var yesterday: DayPoint? { todayIndex > 0 ? days[safe: todayIndex - 1] : nil }
    var tomorrow: DayPoint? { days[safe: todayIndex + 1] }
    var upcomingDays: [DayPoint] { Array(days.dropFirst(todayIndex)) }

    /// Stunden ab der aktuellen Stunde.
    var upcomingHours: [HourPoint] {
        let start = Date().addingTimeInterval(-3600)
        return hours.filter { $0.date > start }
    }

    var currentHour: HourPoint? { upcomingHours.first }

    /// Kurzfrist-Vorhersage (15-Minuten-Raster) ab jetzt.
    var upcomingNowcast: [NowcastPoint] {
        let start = Date().addingTimeInterval(-15 * 60)
        return nowcast.filter { $0.date > start }
    }

    func hours(for day: DayPoint) -> [HourPoint] {
        hours.filter { fmt.calendar.isDate($0.date, inSameDayAs: day.date) }
    }
}

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

extension HourPoint {
    /// Fällt in dieser Stunde Schnee?
    var isSnow: Bool { snowfall > 0 || WeatherCode(code).isSnow }
}
