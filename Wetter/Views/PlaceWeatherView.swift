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
        VStack(spacing: 12) {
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
            footer
        }
    }

    private var footer: some View {
        Text("Daten: Open-Meteo")
            .font(.caption2)
            .foregroundStyle(.white.opacity(0.4))
            .padding(.top, 4)
    }
}

struct HeaderView: View {
    let place: Place
    let snapshot: WeatherSnapshot

    var body: some View {
        let c = snapshot.current
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                if place.isCurrentLocation {
                    Image(systemName: "location.fill").font(.system(size: 14))
                }
                Text(place.name)
                    .font(.system(size: 30, weight: .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            Text(c.temperature.deg)
                .font(.system(size: 104, weight: .thin))
                .contentTransition(.numericText())
                .padding(.leading, 26)
            Text(WeatherCode(c.code).description)
                .font(.title3.weight(.medium))
                .foregroundStyle(.white.opacity(0.85))
            if let today = snapshot.today {
                Text("↑ \(today.tMax.deg)   ↓ \(today.tMin.deg)")
                    .font(.title3)
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(.top, 2)
            }
        }
    }
}

struct InsightsCard: View {
    let insights: [Insight]

    var body: some View {
        if !insights.isEmpty {
            Card {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(insights) { i in
                        HStack(spacing: 12) {
                            Image(systemName: i.icon)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(i.tint)
                                .frame(width: 20)
                            Text(i.text)
                                .font(.callout.weight(.medium))
                        }
                    }
                }
            }
        }
    }
}
