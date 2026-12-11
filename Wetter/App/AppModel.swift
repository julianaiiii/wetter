import Foundation
import Observation

enum LocationState {
    case unknown, locating, available, denied, failed
}

@MainActor
@Observable
final class AppModel {
    private(set) var saved: [Place] = []
    private(set) var currentPlace: Place?
    var locationState: LocationState = .unknown
    var selection: String?

    @ObservationIgnored let location = LocationManager()
    @ObservationIgnored private var cache: [String: PlaceWeatherModel] = [:]

    private static let savedKey = "savedPlaces"
    private static let currentKey = "lastCurrentPlace"

    init() {
        let d = UserDefaults.standard
        if let data = d.data(forKey: Self.savedKey), let p = try? JSONDecoder().decode([Place].self, from: data) {
            saved = p
        }
        if let data = d.data(forKey: Self.currentKey), let p = try? JSONDecoder().decode(Place.self, from: data) {
            currentPlace = p
        }
        selection = places.first?.id
    }

    var places: [Place] {
        (currentPlace.map { [$0] } ?? []) + saved
    }

    var selectedPlace: Place? {
        places.first { $0.id == selection } ?? places.first
    }

    func model(for place: Place) -> PlaceWeatherModel {
        let m = cache[place.cacheKey] ?? PlaceWeatherModel(place: place)
        cache[place.cacheKey] = m
        m.isPrimary = place.id == places.first?.id
        return m
    }

    func cachedSnapshot(for place: Place) -> WeatherSnapshot? {
        cache[place.cacheKey]?.snapshot
    }

    // MARK: Standort

    func refreshLocation() async {
        guard locationState != .locating else { return }
        locationState = .locating
        do {
            let loc = try await location.currentLocation()
            let name = await LocationManager.placeName(for: loc) ?? "Mein Standort"
            let place = Place(id: "current", name: name, subtitle: "Mein Standort",
                              latitude: loc.coordinate.latitude, longitude: loc.coordinate.longitude,
                              isCurrentLocation: true)
            currentPlace = place
            locationState = .available
            if let data = try? JSONEncoder().encode(place) {
                UserDefaults.standard.set(data, forKey: Self.currentKey)
            }
        } catch LocationError.denied {
            locationState = .denied
            currentPlace = nil
            UserDefaults.standard.removeObject(forKey: Self.currentKey)
        } catch {
            locationState = .failed
        }
        if selection == nil || !places.contains(where: { $0.id == selection }) {
            selection = places.first?.id
        }
    }

    // MARK: Gespeicherte Orte

    func add(_ place: Place) {
        if !saved.contains(where: { $0.id == place.id }) {
            saved.append(place)
            persist()
        }
        selection = place.id
    }

    func remove(at offsets: IndexSet) {
        saved.remove(atOffsets: offsets)
        persist()
        if !places.contains(where: { $0.id == selection }) { selection = places.first?.id }
    }

    func move(from source: IndexSet, to destination: Int) {
        saved.move(fromOffsets: source, toOffset: destination)
        persist()
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(saved) {
            UserDefaults.standard.set(data, forKey: Self.savedKey)
        }
    }
}
