import SwiftUI

struct LocationsView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var query = ""
    @State private var results: [Place] = []
    @State private var isSearching = false
    @State private var searchError: String?

    var body: some View {
        NavigationStack {
            List {
                if query.trimmingCharacters(in: .whitespaces).isEmpty {
                    savedSections
                } else {
                    searchSection
                }
            }
            .scrollContentBackground(.hidden)
            .navigationTitle("Orte")
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Stadt oder Ort suchen")
            .autocorrectionDisabled()
            .task(id: query) { await search() }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !app.saved.isEmpty { EditButton() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                }
            }
        }
    }

    @ViewBuilder
    private var savedSections: some View {
        Section {
            if let current = app.currentPlace {
                row(current)
            } else if app.locationState == .denied {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Standortzugriff ist deaktiviert.")
                    Button("In den Einstellungen erlauben") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                }
            } else {
                Button {
                    Task { await app.refreshLocation() }
                } label: {
                    Label(app.locationState == .locating ? "Standort wird ermittelt …" : "Meinen Standort verwenden",
                          systemImage: "location.fill")
                }
            }
        } header: {
            Text("Mein Standort")
        }

        Section {
            if app.saved.isEmpty {
                Text("Suche oben nach einem Ort, um ihn hinzuzufügen.")
                    .foregroundStyle(.secondary)
            }
            ForEach(app.saved) { place in
                row(place)
            }
            .onDelete { app.remove(at: $0) }
            .onMove { app.move(from: $0, to: $1) }
        } header: {
            Text("Gespeicherte Orte")
        }
    }

    @ViewBuilder
    private var searchSection: some View {
        if isSearching && results.isEmpty {
            HStack { Spacer(); ProgressView(); Spacer() }
        } else if let searchError {
            Text(searchError).foregroundStyle(.secondary)
        } else if results.isEmpty {
            ContentUnavailableView.search(text: query)
        } else {
            ForEach(results) { place in
                Button {
                    app.add(place)
                    dismiss()
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(place.name).font(.headline)
                            Text(place.subtitle).font(.subheadline).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if app.saved.contains(where: { $0.id == place.id }) {
                            Image(systemName: "checkmark").foregroundStyle(.tint)
                        } else {
                            Image(systemName: "plus.circle.fill").foregroundStyle(.tint)
                        }
                    }
                }
                .foregroundStyle(.primary)
            }
        }
    }

    private func row(_ place: Place) -> some View {
        let snap = app.cachedSnapshot(for: place)
        return Button {
            app.selection = place.id
            dismiss()
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 5) {
                        if place.isCurrentLocation { Image(systemName: "location.fill").font(.caption) }
                        Text(place.name).font(.title3.weight(.semibold))
                    }
                    Text(snap.map { WeatherCode($0.current.code).description } ?? place.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if let snap {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(snap.current.temperature.deg).font(.system(size: 34, weight: .light))
                        if let t = snap.today {
                            Text("H: \(t.tMax.deg) T: \(t.tMin.deg)").font(.caption)
                        }
                    }
                }
            }
            .padding(.vertical, 4)
        }
        .foregroundStyle(.primary)
    }

    private func search() async {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard q.count >= 2 else {
            results = []
            searchError = nil
            return
        }
        try? await Task.sleep(for: .milliseconds(300))
        guard !Task.isCancelled else { return }
        isSearching = true
        defer { isSearching = false }
        do {
            let r = try await WeatherService.search(q)
            guard !Task.isCancelled else { return }
            results = r
            searchError = nil
        } catch {
            if !Task.isCancelled {
                searchError = "Suche fehlgeschlagen. Bitte Internetverbindung prüfen."
            }
        }
    }
}
