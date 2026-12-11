import SwiftUI

struct PlaceWeatherView: View {
    @Bindable var model: PlaceWeatherModel
    @State private var showSources = false

    var body: some View {
        ScrollView {
            if let snapshot = model.snapshot {
                VStack(spacing: 0) {
                    HeroView(place: model.place, snapshot: snapshot, air: model.air, scrubIndex: $model.scrubIndex,
                             onTemperatureTap: { showSources = true })
                        .containerRelativeFrame(.vertical)
                    DaysList(snapshot: snapshot)
                        .padding(.horizontal, 16)
                    BentoGrid(snapshot: snapshot, air: model.air, comparison: model.comparison,
                              sources: model.sources, onSourcesTap: { showSources = true })
                        .padding(.horizontal, 16)
                    Text("Daten: Open-Meteo")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.4))
                        .padding(.vertical, 28)
                }
            } else if let error = model.errorMessage {
                ErrorStateView(place: model.place, message: error) {
                    Task { await model.load() }
                }
            } else {
                VStack(spacing: 14) {
                    Text(model.place.name).font(.title2.weight(.medium))
                    ProgressView().controlSize(.large)
                }
                .padding(.top, 200)
                .frame(maxWidth: .infinity)
            }
        }
        .scrollIndicators(.hidden)
        .scrollDisabled(model.scrubIndex != nil)
        .refreshable { await model.load() }
        .task { await model.loadIfNeeded() }
        .foregroundStyle(.white)
        .sheet(isPresented: $showSources) {
            SourcesSheet(sources: model.sources,
                         appTemperature: model.snapshot?.current.temperature ?? 0)
                .presentationDetents([.medium, .large])
                .presentationBackground(.ultraThinMaterial)
        }
    }
}

private struct ErrorStateView: View {
    let place: Place
    let message: String
    let retry: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Text(place.name).font(.title2.weight(.medium))
            Image(systemName: "icloud.slash").font(.system(size: 44, weight: .light))
            Text(message).multilineTextAlignment(.center).foregroundStyle(.white.opacity(0.8))
            Button("Erneut versuchen", action: retry).buttonStyle(.borderedProminent)
        }
        .padding(.horizontal, 30)
        .padding(.top, 180)
        .frame(maxWidth: .infinity)
    }
}
