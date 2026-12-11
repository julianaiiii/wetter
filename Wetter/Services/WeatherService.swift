import Foundation
import SwiftUI

enum WeatherError: LocalizedError {
    case server(String)
    case noData

    var errorDescription: String? {
        switch self {
        case .server(let reason): return "Der Wetterdienst meldet: \(reason)"
        case .noData: return "Es sind keine Wetterdaten für diesen Ort verfügbar."
        }
    }
}

// MARK: - Rohdaten der Open-Meteo API

/// Ein Objekt, dessen Werte alle Zahlen sind (z. B. `current`).
struct NumberDict: Decodable {
    let values: [String: Double?]
    init(from decoder: Decoder) throws {
        values = try decoder.singleValueContainer().decode([String: Double?].self)
    }
    subscript(_ key: String) -> Double? { values[key] ?? nil }
}

/// Zeitreihen (`hourly`, `daily`, `minutely_15`) – jede Variable ist ein Zahlen-Array.
struct SeriesDict: Decodable {
    let values: [String: [Double?]]
    init(from decoder: Decoder) throws {
        values = try decoder.singleValueContainer().decode([String: [Double?]].self)
    }
    var count: Int { values["time"]?.count ?? 0 }
    func at(_ key: String, _ i: Int) -> Double? {
        guard let a = values[key], a.indices.contains(i) else { return nil }
        return a[i]
    }
}

private struct APIErrorBody: Decodable { let reason: String? }

private struct ForecastResponse: Decodable {
    let timezone: String
    let utc_offset_seconds: Int
    let current: NumberDict
    let hourly: SeriesDict
    let daily: SeriesDict
    let minutely_15: SeriesDict?
}

private struct AirResponse: Decodable {
    let current: NumberDict
}

private struct ModelResponse: Decodable {
    let daily: SeriesDict
}

private struct GeoResponse: Decodable {
    struct Result: Decodable {
        let id: Int
        let name: String
        let latitude: Double
        let longitude: Double
        let country: String?
        let admin1: String?
    }
    let results: [Result]?
}

// MARK: - Service

enum WeatherService {
    private static let session: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 20
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: config)
    }()

    private static func get<T: Decodable>(_ base: String, _ params: [String: String]) async throws -> T {
        var comps = URLComponents(string: base)!
        comps.queryItems = params.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
        let (data, response) = try await session.data(from: comps.url!)
        if let http = response as? HTTPURLResponse, http.statusCode != 200 {
            let reason = (try? JSONDecoder().decode(APIErrorBody.self, from: data))?.reason
            throw WeatherError.server(reason ?? "HTTP \(http.statusCode)")
        }
        return try JSONDecoder().decode(T.self, from: data)
    }

    private static func coords(_ place: Place) -> [String: String] {
        ["latitude": String(format: "%.4f", place.latitude),
         "longitude": String(format: "%.4f", place.longitude)]
    }

    // MARK: Vorhersage

    static func forecast(for place: Place) async throws -> WeatherSnapshot {
        var params = coords(place)
        params["current"] = "temperature_2m,relative_humidity_2m,apparent_temperature,is_day,precipitation,weather_code,cloud_cover,pressure_msl,wind_speed_10m,wind_direction_10m,wind_gusts_10m"
        params["hourly"] = "temperature_2m,apparent_temperature,precipitation_probability,precipitation,snowfall,weather_code,wind_speed_10m,wind_gusts_10m,wind_direction_10m,uv_index,is_day,relative_humidity_2m,dew_point_2m,visibility,cloud_cover,pressure_msl"
        params["daily"] = "weather_code,temperature_2m_max,temperature_2m_min,apparent_temperature_max,apparent_temperature_min,sunrise,sunset,daylight_duration,uv_index_max,precipitation_sum,precipitation_probability_max,precipitation_hours,wind_speed_10m_max,wind_gusts_10m_max,wind_direction_10m_dominant"
        params["minutely_15"] = "precipitation"
        params["forecast_minutely_15"] = "12"
        params["past_minutely_15"] = "1"
        params["past_days"] = "1"
        params["forecast_days"] = "16"
        params["timezone"] = "auto"
        params["timeformat"] = "unixtime"
        let r: ForecastResponse = try await get("https://api.open-meteo.com/v1/forecast", params)
        return try build(r)
    }

    private static func build(_ r: ForecastResponse) throws -> WeatherSnapshot {
        let tz = TimeZone(identifier: r.timezone) ?? TimeZone(secondsFromGMT: r.utc_offset_seconds) ?? .current
        func date(_ v: Double?) -> Date { Date(timeIntervalSince1970: v ?? Date().timeIntervalSince1970) }

        let c = r.current
        guard let temp = c["temperature_2m"] else { throw WeatherError.noData }
        let current = CurrentWeather(
            date: date(c["time"]),
            temperature: temp,
            apparent: c["apparent_temperature"] ?? temp,
            humidity: c["relative_humidity_2m"] ?? 0,
            isDay: (c["is_day"] ?? 1) > 0.5,
            precipitation: c["precipitation"] ?? 0,
            code: Int(c["weather_code"] ?? 0),
            cloudCover: c["cloud_cover"] ?? 0,
            pressure: c["pressure_msl"] ?? 1013,
            windSpeed: c["wind_speed_10m"] ?? 0,
            windDirection: c["wind_direction_10m"] ?? 0,
            windGusts: c["wind_gusts_10m"] ?? 0
        )

        let h = r.hourly
        var hours: [HourPoint] = []
        hours.reserveCapacity(h.count)
        for i in 0..<h.count {
            guard let t = h.at("time", i), let tt = h.at("temperature_2m", i) else { continue }
            hours.append(HourPoint(
                date: Date(timeIntervalSince1970: t),
                temperature: tt,
                apparent: h.at("apparent_temperature", i) ?? tt,
                precipProbability: h.at("precipitation_probability", i) ?? 0,
                precipitation: h.at("precipitation", i) ?? 0,
                snowfall: h.at("snowfall", i) ?? 0,
                code: Int(h.at("weather_code", i) ?? 0),
                windSpeed: h.at("wind_speed_10m", i) ?? 0,
                windGusts: h.at("wind_gusts_10m", i) ?? 0,
                windDirection: h.at("wind_direction_10m", i) ?? 0,
                uv: h.at("uv_index", i) ?? 0,
                isDay: (h.at("is_day", i) ?? 1) > 0.5,
                humidity: h.at("relative_humidity_2m", i) ?? 0,
                dewPoint: h.at("dew_point_2m", i) ?? tt,
                visibility: h.at("visibility", i) ?? 0,
                cloudCover: h.at("cloud_cover", i) ?? 0,
                pressure: h.at("pressure_msl", i) ?? 1013
            ))
        }

        let d = r.daily
        var days: [DayPoint] = []
        for i in 0..<d.count {
            guard let t = d.at("time", i),
                  let hi = d.at("temperature_2m_max", i),
                  let lo = d.at("temperature_2m_min", i) else { continue }
            let dayDate = Date(timeIntervalSince1970: t)
            days.append(DayPoint(
                date: dayDate,
                code: Int(d.at("weather_code", i) ?? 0),
                tMax: hi,
                tMin: lo,
                feelsMax: d.at("apparent_temperature_max", i) ?? hi,
                feelsMin: d.at("apparent_temperature_min", i) ?? lo,
                sunrise: d.at("sunrise", i).map { Date(timeIntervalSince1970: $0) } ?? dayDate.addingTimeInterval(6 * 3600),
                sunset: d.at("sunset", i).map { Date(timeIntervalSince1970: $0) } ?? dayDate.addingTimeInterval(18 * 3600),
                daylight: d.at("daylight_duration", i) ?? 0,
                uvMax: d.at("uv_index_max", i) ?? 0,
                precipSum: d.at("precipitation_sum", i) ?? 0,
                precipProbMax: d.at("precipitation_probability_max", i) ?? 0,
                precipHours: d.at("precipitation_hours", i) ?? 0,
                windMax: d.at("wind_speed_10m_max", i) ?? 0,
                gustMax: d.at("wind_gusts_10m_max", i) ?? 0,
                windDirection: d.at("wind_direction_10m_dominant", i) ?? 0
            ))
        }

        var nowcast: [NowcastPoint] = []
        if let m = r.minutely_15 {
            for i in 0..<m.count {
                guard let t = m.at("time", i) else { continue }
                nowcast.append(NowcastPoint(date: Date(timeIntervalSince1970: t), precipitation: m.at("precipitation", i) ?? 0))
            }
        }

        guard !hours.isEmpty, !days.isEmpty else { throw WeatherError.noData }
        return WeatherSnapshot(timeZone: tz, current: current, hours: hours, days: days, nowcast: nowcast)
    }

    // MARK: Luftqualität & Pollen

    static func airQuality(for place: Place) async throws -> AirQuality {
        var params = coords(place)
        params["current"] = "european_aqi,us_aqi,pm10,pm2_5,nitrogen_dioxide,ozone,alder_pollen,birch_pollen,grass_pollen,mugwort_pollen,olive_pollen,ragweed_pollen"
        params["timezone"] = "auto"
        params["timeformat"] = "unixtime"
        let r: AirResponse = try await get("https://air-quality-api.open-meteo.com/v1/air-quality", params)
        let c = r.current
        let pollenNames: [(String, String)] = [
            ("grass_pollen", "Gräser"), ("birch_pollen", "Birke"), ("alder_pollen", "Erle"),
            ("mugwort_pollen", "Beifuß"), ("ragweed_pollen", "Ambrosia"), ("olive_pollen", "Olive"),
        ]
        let pollen = pollenNames.compactMap { key, name in c[key].map { Pollen(name: name, value: $0) } }
        return AirQuality(
            europeanAQI: c["european_aqi"], usAQI: c["us_aqi"],
            pm25: c["pm2_5"], pm10: c["pm10"], no2: c["nitrogen_dioxide"], ozone: c["ozone"],
            pollen: pollen
        )
    }

    // MARK: Modellvergleich

    static let comparedModels: [(id: String, name: String, color: Color)] = [
        ("ecmwf_ifs025", "ECMWF", .orange),
        ("icon_seamless", "ICON (DWD)", .cyan),
        ("gfs_seamless", "GFS (USA)", .pink),
        ("meteofrance_seamless", "Météo-France", .mint),
        ("ukmo_seamless", "UK Met Office", .purple),
    ]

    static func modelComparison(for place: Place) async throws -> ModelComparison {
        var params = coords(place)
        params["daily"] = "temperature_2m_max,temperature_2m_min,precipitation_sum"
        params["models"] = comparedModels.map(\.id).joined(separator: ",")
        params["forecast_days"] = "7"
        params["timezone"] = "auto"
        params["timeformat"] = "unixtime"
        let r: ModelResponse = try await get("https://api.open-meteo.com/v1/forecast", params)
        let days = (r.daily.values["time"] ?? []).compactMap { $0 }.map { Date(timeIntervalSince1970: $0) }
        let models: [ModelForecast] = comparedModels.compactMap { m in
            let tMax = r.daily.values["temperature_2m_max_\(m.id)"] ?? []
            guard tMax.contains(where: { $0 != nil }) else { return nil }
            return ModelForecast(
                id: m.id, name: m.name, color: m.color,
                tMax: tMax,
                tMin: r.daily.values["temperature_2m_min_\(m.id)"] ?? [],
                precip: r.daily.values["precipitation_sum_\(m.id)"] ?? []
            )
        }
        guard models.count >= 2 else { throw WeatherError.noData }
        return ModelComparison(days: days, models: models)
    }

    // MARK: Ortssuche

    static func search(_ query: String) async throws -> [Place] {
        let r: GeoResponse = try await get("https://geocoding-api.open-meteo.com/v1/search", [
            "name": query, "count": "15", "language": "de", "format": "json",
        ])
        return (r.results ?? []).map { g in
            Place(
                id: "geo-\(g.id)",
                name: g.name,
                subtitle: [g.admin1, g.country].compactMap { $0 }.joined(separator: ", "),
                latitude: g.latitude,
                longitude: g.longitude
            )
        }
    }
}
