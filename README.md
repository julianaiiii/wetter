# Weathery

Eine iOS-Wetter-App (SwiftUI, iOS 17+), die mehr kann als Apple Wetter. Die IPA wird automatisch mit **GitHub Actions** gebaut.

## Was sie besser macht als Apple Wetter

| Funktion | Apple Wetter | Diese App |
|---|---|---|
| Niederschlag in 15-Minuten-Schritten | nur in einigen Ländern | weltweit, mit Diagramm und Zeitangabe („Regen beginnt in ca. 25 Min.“) |
| **Vergleich mit gestern** | – | „Heute 4° wärmer als gestern“ |
| **Vergleich von 5 Wettermodellen** (ECMWF, ICON, GFS, Météo-France, UKMO) | – | Diagramm und Vorhersagesicherheit pro Tag |
| Vorhersage | 10 Tage | **16 Tage** |
| Interaktive 48-Stunden-Diagramme | eingeschränkt | Temperatur/gefühlt, Regen, Wind/Böen, UV – zum Antippen und Ziehen |
| **Smarte Hinweise** | – | beste Zeit für draußen, Frostwarnung, Sturmböen, UV-Spitze, Gewitter |
| **Was soll ich anziehen?** | – | Kleidungsempfehlung für die nächsten 12 Stunden |
| Pollenflug | – | Gräser, Birke, Erle, Beifuß, Ambrosia, Olive (Europa) |
| Luftdruck-Trend | nur Wert | steigend/fallend, mit Deutung |
| Tageslicht | – | Änderung der Tageslänge gegenüber gestern |
| Mond | Phase | Phase, Beleuchtung, nächster Voll- und Neumond |
| Tagesdetails | ja | Diagramm, Stundentabelle, 10 Kennzahlen |

Außerdem: animierte Hintergründe (Regen, Schnee, Sterne, Wolken, Blitze), mehrere gespeicherte Orte zum Wischen, Uhrzeiten in der Ortszeit des jeweiligen Ortes.

Wetterdaten: [Open-Meteo](https://open-meteo.com), kostenlos und ohne API-Key (CC BY 4.0).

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
  Models/     Datentypen (Vorhersage, Luftqualität, Modellvergleich)
  Services/   Open-Meteo-API, Standortbestimmung
  Util/       Wettercodes, Formatierung, Hinweise, Kleidung, Mondphase
  Views/      Alle SwiftUI-Ansichten und Karten
project.yml   XcodeGen-Projektdefinition
```
