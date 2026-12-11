import ActivityKit
import Foundation

@MainActor
enum RainActivityManager {
    /// Startet, aktualisiert oder beendet die Regen-Live-Aktivität anhand der 15-Minuten-Vorhersage.
    static func update(place: Place, snapshot: WeatherSnapshot) async {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let pts = Array(snapshot.upcomingNowcast.prefix(12))
        let existing = Activity<RainActivityAttributes>.activities.first

        let wetNow = (pts.first?.precipitation ?? 0) >= 0.1
        let start: Date? = wetNow ? Date() : pts.first(where: { $0.precipitation >= 0.1 })?.date

        guard let start, start.timeIntervalSinceNow < 60 * 60 else {
            if let existing {
                await existing.end(nil, dismissalPolicy: .immediate)
            }
            return
        }

        let afterStart = pts.filter { $0.date > start }
        let end = afterStart.first(where: { $0.precipitation < 0.05 })?.date
            ?? pts.last.map { $0.date.addingTimeInterval(15 * 60) }
            ?? start.addingTimeInterval(3600)

        let state = RainActivityAttributes.ContentState(
            start: start,
            end: end,
            isRaining: wetNow,
            intensities: pts.map { $0.precipitation * 4 },
            firstSlot: pts.first?.date ?? Date()
        )
        let content = ActivityContent(state: state, staleDate: end)

        if let existing {
            await existing.update(content)
        } else {
            _ = try? Activity.request(
                attributes: RainActivityAttributes(placeName: place.name),
                content: content,
                pushType: nil
            )
        }
    }
}
