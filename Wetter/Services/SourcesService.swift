import Foundation

/// Holt die aktuelle Temperatur aus mehreren unabhängigen Quellen.
enum SourcesService {
    private static let session: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 15
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: config)
    }()

    static func fetchAll(for place: Place) async -> [SourceReading] {
        async let station = try? brightSky(place)
        async let met = try? metNorway(place)
        async let models = try? openMeteoModels(place)

        var out: [SourceReading] = []
        if let s = await station { out.append(s) }
        if let m = await met { out.append(m) }
        out += await models ?? []
        return out.sorted { ($0.kind.rawValue, $0.name) < ($1.kind.rawValue, $1.name) }
    }

    private static func data(_ url: URL, userAgent: String? = nil) async throws -> Data {
        var request = URLRequest(url: url)
        if let userAgent { request.setValue(userAgent, forHTTPHeaderField: "User-Agent") }
        let (data, response) = try await session.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw WeatherError.noData }
        return data
    }

    private static func url(_ base: String, _ params: [String: String]) -> URL {
        var c = URLComponents(string: base)!
        c.queryItems = params.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
        return c.url!
    }

    // MARK: DWD-Messstationen über Bright Sky (nur Deutschland)

    private struct BrightSkyResponse: Decodable {
        struct Weather: Decodable { let temperature: Double? }
        struct Source: Decodable {
            let station_name: String?
            let distance: Double?
        }
        let weather: Weather
        let sources: [Source]?
    }

    private static func brightSky(_ place: Place) async throws -> SourceReading? {
        let u = url("https://api.brightsky.dev/current_weather", [
            "lat": String(format: "%.4f", place.latitude),
            "lon": String(format: "%.4f", place.longitude),
        ])
        let r = try JSONDecoder().decode(BrightSkyResponse.self, from: try await data(u))
        guard let t = r.weather.temperature else { return nil }
        let src = r.sources?.first
        var detail = "Messstation"
        if let name = src?.station_name {
            detail = "Messstation \(name.capitalized)"
        }
        if let d = src?.distance {
            detail += " · \(Int((d / 1000).rounded())) km"
        }
        return SourceReading(name: "DWD", detail: detail, temperature: t, kind: .station)
    }

    // MARK: MET Norway (yr.no)

    private struct METResponse: Decodable {
        struct Details: Decodable { let air_temperature: Double? }
        struct Instant: Decodable { let details: Details }
        struct DataBlock: Decodable { let instant: Instant }
        struct Step: Decodable { let data: DataBlock }
        struct Properties: Decodable { let timeseries: [Step] }
        let properties: Properties
    }

    private static func metNorway(_ place: Place) async throws -> SourceReading? {
        let u = url("https://api.met.no/weatherapi/locationforecast/2.0/compact", [
            "lat": String(format: "%.3f", place.latitude),
            "lon": String(format: "%.3f", place.longitude),
        ])
        let r = try JSONDecoder().decode(METResponse.self, from: try await data(u, userAgent: "Weathery/1.1 (iOS)"))
        guard let t = r.properties.timeseries.first?.data.instant.details.air_temperature else { return nil }
        return SourceReading(name: "MET Norway", detail: "Wetterdienst · yr.no", temperature: t, kind: .service)
    }

    // MARK: Wettermodelle über Open-Meteo

    private static let models: [(id: String, name: String, detail: String)] = [
        ("ecmwf_ifs025", "ECMWF", "Europäisches Modell"),
        ("icon_seamless", "ICON", "Deutscher Wetterdienst"),
        ("gfs_seamless", "GFS", "US-Wetterdienst"),
        ("meteofrance_seamless", "ARPEGE", "Météo-France"),
        ("ukmo_seamless", "UKMO", "UK Met Office"),
        ("gem_seamless", "GEM", "Kanadischer Wetterdienst"),
        ("jma_seamless", "JMA", "Japanischer Wetterdienst"),
    ]

    private struct ModelResponse: Decodable { let hourly: SeriesDict }

    private static func openMeteoModels(_ place: Place) async throws -> [SourceReading] {
        let u = url("https://api.open-meteo.com/v1/forecast", [
            "latitude": String(format: "%.4f", place.latitude),
            "longitude": String(format: "%.4f", place.longitude),
            "hourly": "temperature_2m",
            "models": models.map(\.id).joined(separator: ","),
            "past_hours": "1",
            "forecast_hours": "3",
            "timeformat": "unixtime",
        ])
        let r = try JSONDecoder().decode(ModelResponse.self, from: try await data(u))
        let times = (r.hourly.values["time"] ?? []).compactMap { $0 }
        let now = Date().timeIntervalSince1970
        guard let i = times.lastIndex(where: { $0 <= now }) else { return [] }
        let fraction = i + 1 < times.count ? (now - times[i]) / (times[i + 1] - times[i]) : 0

        return models.compactMap { m in
            let series = r.hourly.values["temperature_2m_\(m.id)"] ?? []
            guard let a = series[safe: i] ?? nil else { return nil }
            let b = (series[safe: i + 1] ?? nil) ?? a
            return SourceReading(name: m.name, detail: m.detail, temperature: a + (b - a) * fraction, kind: .model)
        }
    }
}
