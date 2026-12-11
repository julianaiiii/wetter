import CoreLocation

enum LocationError: LocalizedError {
    case denied
    var errorDescription: String? { "Der Zugriff auf deinen Standort wurde nicht erlaubt." }
}

@MainActor
final class LocationManager: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var locationContinuation: CheckedContinuation<CLLocation, Error>?
    private var authContinuation: CheckedContinuation<Void, Never>?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    var isDenied: Bool {
        let s = manager.authorizationStatus
        return s == .denied || s == .restricted
    }

    func currentLocation() async throws -> CLLocation {
        if manager.authorizationStatus == .notDetermined {
            await withCheckedContinuation { (c: CheckedContinuation<Void, Never>) in
                authContinuation = c
                manager.requestWhenInUseAuthorization()
            }
        }
        if isDenied { throw LocationError.denied }
        if let recent = manager.location, recent.timestamp.timeIntervalSinceNow > -300 {
            return recent
        }
        // Eine eventuell noch laufende Anfrage sauber beenden.
        locationContinuation?.resume(throwing: CancellationError())
        locationContinuation = nil
        return try await withCheckedThrowingContinuation { (c: CheckedContinuation<CLLocation, Error>) in
            locationContinuation = c
            manager.requestLocation()
        }
    }

    static func placeName(for location: CLLocation) async -> String? {
        let placemarks = try? await CLGeocoder().reverseGeocodeLocation(location, preferredLocale: Locale(identifier: "de_DE"))
        guard let p = placemarks?.first else { return nil }
        return p.locality ?? p.subAdministrativeArea ?? p.name
    }

    // MARK: Delegate

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            guard status != .notDetermined else { return }
            self.authContinuation?.resume()
            self.authContinuation = nil
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        Task { @MainActor in
            self.locationContinuation?.resume(returning: location)
            self.locationContinuation = nil
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            self.locationContinuation?.resume(throwing: error)
            self.locationContinuation = nil
        }
    }
}
