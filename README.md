# Weathery

Eine schlichte iOS-Wetter-App (SwiftUI, iOS 17+). Die IPA wird automatisch mit **GitHub Actions** gebaut.

## Funktionen

- **Tagesverlauf zum Ziehen:** Finger über den 24-Stunden-Verlauf ziehen – Temperatur, Wetter und Hintergrund zeigen die gewählte Stunde.
- **Ein Satz statt vieler Karten:** z. B. „Trocken bis 18:30, danach Regen bis etwa 0 Uhr.“
- **Regen-Countdown** als Live-Aktivität auf dem Sperrbildschirm und in der Dynamic Island.
- **Mehrere Quellen:** DWD-Messstation, MET Norway und 7 Wettermodelle im Vergleich (Temperatur antippen).
- Nächste 7 Tage, Sonnenzeiten, UV-Index, mehrere Orte.

Wetterdaten: [Open-Meteo](https://open-meteo.com) (CC BY 4.0), [Bright Sky](https://brightsky.dev) (DWD), [MET Norway](https://api.met.no).

## IPA herunterladen

1. Unter **Actions → Build IPA** den letzten erfolgreichen Lauf öffnen und das Artefakt `Weathery-ipa` laden,
   **oder** unter **Releases** die neueste `Weathery.ipa` herunterladen.
2. Die IPA ist **unsigniert**. Installieren kannst du sie mit:
   - **AltStore** / **SideStore**: IPA in der App öffnen
   - **Sideloadly** (Windows/Mac): iPhone anschließen, IPA hineinziehen, mit deiner Apple-ID signieren
   - **TrollStore**, falls verfügbar

> Mit einer kostenlosen Apple-ID läuft die Signatur nach 7 Tagen ab; AltStore und SideStore erneuern sie automatisch.

## Selbst bauen

Jeder Push auf `main` startet den Workflow `.github/workflows/build.yml`:

```
brew install xcodegen
xcodegen generate
xcodebuild -scheme Wetter -sdk iphoneos -configuration Release CODE_SIGNING_ALLOWED=NO build
```

Danach wird `Wetter.app` in `Payload/` gepackt und als `Weathery.ipa` gezippt.

## Projektstruktur

```
Wetter/
  App/        App-Einstieg, AppModel (Orte, Standort), PlaceWeatherModel (Laden je Ort)
  Models/     Datentypen (Vorhersage, Quellen)
  Services/   Open-Meteo, Quellenvergleich, Standortbestimmung
  Util/       Wettercodes, Formatierung, Zusammenfassung
  Views/      Alle SwiftUI-Ansichten und Karten
project.yml   XcodeGen-Projektdefinition
```
