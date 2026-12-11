import SwiftUI

struct ContentView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.scenePhase) private var scenePhase
    @State private var showLocations = false

    var body: some View {
        @Bindable var app = app
        let selected = app.selectedPlace.map { app.model(for: $0) }
        let snapshot = selected?.snapshot
        let hour = selected?.scrubbedHour
        let condition = hour.map { WeatherCode($0.code).condition } ?? snapshot?.condition ?? .clear
        let isDay = hour?.isDay ?? snapshot?.current.isDay ?? true

        ZStack {
            WeatherBackground(condition: condition, isDay: isDay)
                .id("\(condition)-\(isDay)")
                .transition(.opacity)
                .animation(.easeInOut(duration: 0.6), value: "\(condition)-\(isDay)")

            if app.places.isEmpty {
                WelcomeView(
                    state: app.locationState,
                    useLocation: { Task { await app.refreshLocation() } },
                    search: { showLocations = true }
                )
            } else {
                TabView(selection: $app.selection) {
                    ForEach(app.places) { place in
                        PlaceWeatherView(model: app.model(for: place))
                            .tag(Optional(place.id))
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
            }
        }
        .safeAreaInset(edge: .bottom) {
            if !app.places.isEmpty {
                BottomBar(places: app.places, selection: app.selection) { showLocations = true }
            }
        }
        .sheet(isPresented: $showLocations) {
            LocationsView()
                .presentationBackground(.ultraThinMaterial)
        }
        .task { await app.refreshLocation() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task {
                    await app.refreshLocation()
                    if let place = app.selectedPlace { await app.model(for: place).loadIfNeeded() }
                }
            }
        }
    }
}

private struct BottomBar: View {
    let places: [Place]
    let selection: String?
    let onList: () -> Void

    var body: some View {
        HStack {
            Image(systemName: "map").opacity(0) // Platzhalter für Symmetrie
            Spacer()
            HStack(spacing: 7) {
                ForEach(places) { p in
                    if p.isCurrentLocation {
                        Image(systemName: "location.fill")
                            .font(.system(size: 9))
                            .opacity(p.id == selection ? 1 : 0.4)
                    } else {
                        Circle()
                            .frame(width: 7, height: 7)
                            .opacity(p.id == selection ? 1 : 0.4)
                    }
                }
            }
            Spacer()
            Button(action: onList) {
                Image(systemName: "list.bullet")
                    .font(.title3)
            }
            .accessibilityLabel("Orte verwalten")
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
    }
}

private struct WelcomeView: View {
    let state: LocationState
    let useLocation: () -> Void
    let search: () -> Void

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            Image(systemName: "cloud.sun.fill")
                .symbolRenderingMode(.multicolor)
                .font(.system(size: 90))
            Text("Wetter")
                .font(.largeTitle.bold())
            Text("Präzises Wetter für jeden Ort.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.8))
                .padding(.horizontal, 30)
            if state == .locating {
                ProgressView("Standort wird ermittelt …")
            } else {
                VStack(spacing: 12) {
                    if state != .denied {
                        Button(action: useLocation) {
                            Label("Meinen Standort verwenden", systemImage: "location.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                    } else {
                        Text("Standortzugriff ist deaktiviert. Du kannst ihn in den Einstellungen erlauben oder einen Ort suchen.")
                            .font(.footnote)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    Button(action: search) {
                        Label("Ort suchen", systemImage: "magnifyingglass")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
                .controlSize(.large)
                .padding(.horizontal, 40)
            }
            Spacer()
        }
        .foregroundStyle(.white)
    }
}
