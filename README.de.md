<p align="center"><img src="docs/Icon.png" width="92" alt="Orbit-Symbol"></p>
<h1 align="center">Orbit für Mac</h1>
<p align="center"><strong>Finde doppelte Fotos, vergleiche ähnliche Aufnahmen und entdecke deine Bilder auf einem 3D-Globus.</strong></p>
<p align="center"><a href="https://github.com/oyoungsoo97-hub/Orbit-Photos-Mac/releases/download/v1.4.0/Orbit-Mac-1.4.zip"><strong>Orbit 1.4 für Mac laden</strong></a> · <a href="https://oyoungsoo97-hub.github.io/Orbit-Photos-Mac/de.html">13 Sekunden Vorschau</a> · <a href="README.md">English</a> · <a href="README.ko.md">한국어</a></p>

[![Globus aus Beispielfotos](docs/Globe.png)](https://oyoungsoo97-hub.github.io/Orbit-Photos-Mac/de.html)

Orbit sortiert Fotos aus **Apple Fotos und Finder-Ordnern** direkt auf deinem Mac. Bei ähnlichen Bildern zeigt Orbit, welche Aufnahme es behalten würde und warum. **Orbit löscht und verschiebt keine Originale.**

**Ab macOS 14** · Apple Silicon und Intel · Englisch als Standard · Deutsch · 한국어 · Kein Konto oder KI-Abo erforderlich

## Ohne Zugriff auf deine Fotos ausprobieren

1. Lade die [ZIP-Datei](https://github.com/oyoungsoo97-hub/Orbit-Photos-Mac/releases/download/v1.4.0/Orbit-Mac-1.4.zip), entpacke sie und kopiere **Orbit.app** nach „Programme“. Die [SHA-256-Prüfsumme](https://github.com/oyoungsoo97-hub/Orbit-Photos-Mac/releases/download/v1.4.0/SHA256SUMS.txt) findest du bei der Veröffentlichung.
2. Wähle unten links **Deutsch** oder öffne das Menü **Language**. Orbit merkt sich deine Wahl.
3. In der Demo mit **19 Beispielfotos** wird aus einem Globus eine Gruppe von Planeten. Klicke auf **Ergebnis abspielen**, ziehe zum Drehen und scrolle zum Zoomen. Ein Klick auf einen Planeten öffnet die Kategorie. Die Positionen zeigen keine Aufnahmeorte.
4. Unter **Aufräumtipps** siehst du zwei Fotos und die Gründe für den Vorschlag. Ändere die Auswahl unter **Ähnliche & Duplikate**.

> Die App hat eine lokale Ad-hoc-Signatur und keine Apple-Notarisierung. macOS kann den Start blockieren. Lies [Apples Hinweise](https://support.apple.com/de-de/102445) oder erstelle die App selbst aus dem Quellcode.

## Welche Analyse passt?

Wähle unter **Fotos verbinden** ein Album und einen Zeitraum oder über **Ordner wählen** einen Ordner samt Unterordnern.

| Modus | Umfang |
| --- | --- |
| **Vollständige Analyse** · Standard | Acht Kategorien, Gesichter, Text auf Screenshots, Belichtung, Schärfe und ähnliche Motive. |
| **Schnelle Duplikatsuche** | Die Vorauswahl nutzt in „Fotos“ Auflösung und Vorschaubilder, in Ordnern die Dateigröße. Nur bei gleicher Bytezahl und identischem SHA-256-Wert der Standbilddaten erscheint ein Treffer. Unterschiedliche Vorschaubilder oder fehlende Dateien können Duplikate verbergen. |

![Live-Vorschau mit Ergebnissen und Fortschritt der Analyse](docs/Scan-de.png)

Identische Standbilder können unterschiedliche Alben, Notizen, Bearbeitungen oder Live-Photo-Videos haben. Favoriten, RAW-Dateien und Dokumente sind besonders geschützt. Alter und Qualitätswarnungen allein führen zu keiner automatischen Markierung.

## Datenschutz und Speichern

- Die Analyse läuft mit Apple Vision auf deinem Mac. Orbit sendet keine Bilder an externe KI-Dienste. iCloud-Downloads sind anfangs ausgeschaltet. Bei synchronisierten Ordnern kann dein Anbieter Dateien nachladen.
- Der lokale Cache speichert Kategorien, Bildmerkmale, Vergleichswerte und teils Dateinamen. Originale, Vorschaubilder, vollständige Pfade, Koordinaten und erkannte Texte werden darin nicht gespeichert. In der Hilfe oder beim Verbinden mit „Fotos“ kannst du die Wiederverwendung deaktivieren oder **Verlauf leeren** wählen.
- **Alben erstellen** benötigt vollen Zugriff auf „Fotos“. iCloud kann neue Alben synchronisieren. **Fotos kopieren** braucht zusätzlichen Platz. „Datum & Ort“ schreibt ungefähre Koordinaten in die Namen. Sichere deine Auswahl vor dem Schließen oder vor einer neuen Analyse.

## Selbst bauen und testen

Mit Swift und dem macOS SDK aus Xcode oder den Command Line Tools auf einem Mac ausführen.

```sh
git clone https://github.com/oyoungsoo97-hub/Orbit-Photos-Mac.git
cd Orbit-Photos-Mac
bash build.command
bash Tools/check.command
```

Das Ergebnis liegt in `Build/Orbit.app`. Die Tests verwenden Beispielfotos. Der Test mit 97.000 vorberechneten Merkmalsvektoren misst nur den Abgleich und die Empfehlungen.

[Fehler melden](https://github.com/oyoungsoo97-hub/Orbit-Photos-Mac/issues/new?template=bug.yml) · [Idee einreichen](https://github.com/oyoungsoo97-hub/Orbit-Photos-Mac/issues/new?template=idea.yml) · [Vorschau teilen](https://oyoungsoo97-hub.github.io/Orbit-Photos-Mac/de.html)

Bitte veröffentliche keine privaten Fotos, Dateinamen oder Ortsdaten. Kartendaten von [Natural Earth](https://www.naturalearthdata.com/downloads/110m-physical-vectors/). Beispielfotos wurden mit OpenAI erzeugt.
