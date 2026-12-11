import SwiftUI

struct PlaceWeatherView: View {
    let model: PlaceWeatherModel

    var body: some View {
        ScrollView {
            Group {
                if let snapshot = model.snapshot {
                    WeatherContent(place: model.place, snapshot: snapshot, air: model.air, comparison: model.comparison)
                } else if let error = model.errorMessage {
                    ErrorStateView(place: model.place, message: error) {
                        Task { await model.load() }
                    }
                } else {
                    VStack(spacing: 14) {
                        Text(model.place.name).font(.largeTitle)
                        ProgressView().controlSize(.large)
                    }
                    .padding(.top, 160)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 30)
        }
        .scrollIndicators(.hidden)
        .refreshable { await model.load() }
        .task { await model.loadIfNeeded() }
        .foregroundStyle(.white)
    }
}

private struct ErrorStateView: View {
    let place: Place
    let message: String
    let retry: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Text(place.name).font(.largeTitle)
            Image(systemName: "exclamationmark.icloud.fill").font(.system(size: 50))
            Text(message).multilineTextAlignment(.center).foregroundStyle(.white.opacity(0.8))
            Button("Erneut versuchen", action: retry).buttonStyle(.borderedProminent)
        }
        .padding(.top, 140)
    }
}

struct WeatherContent: View {
    let place: Place
    let snapshot: WeatherSnapshot
    let air: AirQuality?
    let comparison: ModelComparison?

    var body: some View {
        VStack(spacing: 14) {
            HeaderView(place: place, snapshot: snapshot)
                .padding(.top, 30)
                .padding(.bottom, 16)
            InsightsCard(insights: InsightEngine.make(snapshot))
            NowcastCard(snapshot: snapshot)
            HourlyCard(snapshot: snapshot)
            ChartCard(snapshot: snapshot)
            DailyCard(snapshot: snapshot)
            if let comparison {
                ModelComparisonCard(comparison: comparison, fmt: snapshot.fmt)
            }
            if let air {
                AirQualityCard(air: air)
            }
            DetailsGrid(snapshot: snapshot)
            SunMoonCard(snapshot: snapshot)
            ClothingCard(items: ClothingAdvisor.advice(snapshot))
            footer
        }
    }

    private var footer: some View {
        VStack(spacing: 4) {
            Text("Wetterdaten: Open-Meteo.com (CC BY 4.0)")
            Text("Aktualisiert um \(snapshot.fetched.formatted(date: .omitted, time: .shortened)) · Ortszeit \(snapshot.fmt.time(Date()))")
        }
        .font(.caption2)
        .foregroundStyle(.white.opacity(0.5))
        .padding(.top, 6)
    }
}

struct HeaderView: View {
    let place: Place
    let snapshot: WeatherSnapshot

    var body: some View {
        let c = snapshot.current
        VStack(spacing: 2) {
            HStack(spacing: 6) {
                if place.isCurrentLocation {
                    Image(systemName: "location.fill").font(.footnote)
                }
                Text(place.name).font(.system(size: 34, weight: .regular))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            if place.isCurrentLocation {
                Text("MEIN STANDORT").font(.caption.weight(.semibold)).foregroundStyle(.white.opacity(0.7))
            }
            Text(c.temperature.deg)
                .font(.system(size: 100, weight: .thin))
                .contentTransition(.numericText())
                .padding(.leading, 24)
            HStack(spacing: 6) {
                WeatherIcon(code: c.code, isDay: c.isDay, size: 20)
                Text(WeatherCode(c.code).description)
            }
            .font(.title3.weight(.medium))
            if let today = snapshot.today {
                Text("H: \(today.tMax.deg)  T: \(today.tMin.deg)")
                    .font(.title3.weight(.medium))
            }
            Text("Gefühlt \(c.apparent.deg) · Wind \(c.windSpeed.int) km/h \(compassText(c.windDirection))")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.75))
                .padding(.top, 2)
        }
        .shadow(color: .black.opacity(0.25), radius: 6, y: 2)
    }
}

struct InsightsCard: View {
    let insights: [Insight]

    var body: some View {
        if !insights.isEmpty {
            Card("Auf einen Blick", icon: "sparkles") {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(insights) { i in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Image(systemName: i.icon)
                                .foregroundStyle(i.tint)
                                .frame(width: 22)
                            Text(i.text)
                                .font(.subheadline)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        }
    }
}

struct ClothingCard: View {
    let items: [String]

    var body: some View {
        if !items.isEmpty {
            Card("Was soll ich anziehen?", icon: "tshirt.fill") {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(items, id: \.self) { item in
                        Text(item).font(.subheadline)
                    }
                    Text("Basierend auf der gefühlten Temperatur der nächsten 12 Stunden.")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.55))
                }
            }
        }
    }
}
