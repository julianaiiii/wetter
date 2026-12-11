import Foundation
import Observation

@MainActor
@Observable
final class PlaceWeatherModel {
    let place: Place
    var snapshot: WeatherSnapshot?
    var air: AirQuality?
    var comparison: ModelComparison?
    /// Aktuelle Temperatur aus mehreren Quellen
    var sources: [SourceReading] = []
    var errorMessage: String?
    var isLoading = false
    /// Gewählte Stunde im Tagesverlauf (nil = jetzt)
    var scrubIndex: Int?

    /// Erster Ort in der Liste – steuert die Regen-Live-Aktivität.
    @ObservationIgnored var isPrimary = false

    @ObservationIgnored private var lastLoad: Date?

    init(place: Place) {
        self.place = place
    }

    func loadIfNeeded() async {
        if let last = lastLoad, snapshot != nil, Date().timeIntervalSince(last) < 10 * 60 { return }
        await load()
    }

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }

        let place = self.place
        async let forecast = WeatherService.forecast(for: place)
        async let airQuality = try? WeatherService.airQuality(for: place)
        async let models = try? WeatherService.modelComparison(for: place)
        async let sourceReadings = SourcesService.fetchAll(for: place)

        do {
            let s = try await forecast
            snapshot = s
            errorMessage = nil
            lastLoad = Date()
            if isPrimary {
                await RainActivityManager.update(place: place, snapshot: s)
            }
        } catch {
            if snapshot == nil {
                errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
        if let a = await airQuality { air = a }
        if let m = await models { comparison = m }
        let readings = await sourceReadings
        if !readings.isEmpty { sources = readings }
    }
}

extension PlaceWeatherModel {
    var scrubbedHour: HourPoint? {
        guard let i = scrubIndex, i > 0 else { return nil }
        return snapshot?.upcomingHours[safe: i]
    }
}
