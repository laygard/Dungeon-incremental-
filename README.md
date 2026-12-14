# Gier & Gruft

Ein rundenbasiertes, taktisches Dungeon-Incremental für Android im Comic-Noir-Stil, mit Push-your-Luck-Glücksspiel. Gebaut mit **Godot 4.5**, auf Deutsch und Englisch.

Das vollständige Spielkonzept steht in [`KONZEPT.md`](KONZEPT.md).

| Lager | Türwahl | Kampf |
|---|---|---|
| ![](docs/screenshots/01_hub.png) | ![](docs/screenshots/04_floor.png) | ![](docs/screenshots/06_combat_hit.png) |
| **Entscheidung** | **Mimik-Truhen** | **Helden & Schmiede** |
| ![](docs/screenshots/08_decision.png) | ![](docs/screenshots/10_chests.png) | ![](docs/screenshots/03_heroes.png) |

## Was der Prototyp kann (v0.1)

- **Taktischer Kampf:** 4 Helden mit 4 Energie pro Zug, vordere und hintere Reihe, Plätze tauschen und sichtbare Gegner-Absichten. Dazu kommen Statuseffekte (Brand, Gift, Betäubung, Verwundbar, Schwach, Provokation) und Untote, die einmal wieder aufstehen.
- **4 Helden und Klassen:** Brakka (Krieger), Finn (Schurke), Mirabell (Magierin) und Lucky Lou (Glücksritter). Jeder Held hat 4 Fähigkeiten, 2 von der Klasse und 2 von der Waffe.
- **Rundenablauf:** Du wählst eine Tür (Kampf, Elite, Schatz, Goblin-Höhle, Schrein oder Boss). Danach entscheidest du: **Sichern**, **Teilen** (mit Schieberegler), **Alles setzen** oder **Tiefer**.
- **Gierzähler:** Jede Etage, auf der du nicht sicherst, bringt +10 % Beute. Gefundene Waffen liegen ebenfalls im Beutel und sind erst nach dem Sichern sicher.
- **Glücksspiel:** Goblin-Würfel (Gewinnchance wird angezeigt) und Mimik-Truhen (×3, ×1,5 oder Mimik).
- **2 Dungeons mit Boss:** die Aschekrypta (10 Etagen, Boss: der Aschenfürst) und die Unterstadt des Rattenkönigs (12 Etagen). Nach dem Boss geht es auf Wunsch **in die Tiefe**, endlos weiter.
- **Fortschritt zwischen den Runs:**
  - Helden steigen im Level auf.
  - Waffen haben 5 Seltenheiten, ein Level ohne Obergrenze und lassen sich verbessern (+n, ab +6 kann das fehlschlagen).
  - Überzählige Waffen kannst du einschmelzen.
  - Seelen gibst du am Seelen-Altar für Talente aus.
- **Dämonenschuld:** Du schuldest Vorrax 66.666 Gold. Jedes abbezahlte Zehntel bringt eine Gunst-Stufe (+5 % Gold), danach folgt die nächste, höhere Schuld.
- **Komplett DE/EN:** Die Sprache folgt dem Gerät und lässt sich im Lager umschalten.

## Starten

1. [Godot 4.5](https://godotengine.org/download) installieren (Standard-Version, nicht .NET).
2. In Godot **Importieren** wählen und die Datei `project.godot` öffnen.
3. Mit **F5** starten. Am PC simuliert das Fenster ein Handy im Hochformat.

## Auf dem Android-Handy testen

1. In Godot unter *Editor → Export-Vorlagen verwalten* die Vorlagen herunterladen.
2. Unter *Editor-Einstellungen → Export → Android* das Android-SDK einrichten. Eine Anleitung gibt es in der [Godot-Doku](https://docs.godotengine.org/de/4.x/tutorials/export/exporting_for_android.html).
3. *Projekt → Exportieren → Android*: Die Vorlage ist schon da. Ändere `package/unique_name` (aktuell `com.example.gierundgruft`) auf eine eigene Kennung.
4. Ist das Handy per USB verbunden und USB-Debugging aktiv, startest du das Spiel über das Android-Symbol oben rechts im Editor direkt auf dem Gerät.

## Tests

```bash
# Logik, Übersetzungen, Balancing-Simulation, UI-Durchlauf
godot --headless --path . -s tests/run_tests.gd

# Screenshots aller Bildschirme (Linux mit xvfb)
xvfb-run godot --path . --rendering-driver opengl3 --resolution 720x1280 -s tests/screenshots.gd -- ./shots de
```

## Projektstruktur

```
scripts/
  autoload/game.gd      Spielstand, Meta-Progression, Run-Ablauf
  autoload/i18n.gd      Alle Texte DE/EN
  core/defs.gd          Spieldaten & Balancing-Formeln (hier wird getunt)
  core/combat.gd        Kampflogik ohne UI
  core/gamble.gd        Würfel- & Truhen-Logik
  ui/figure.gd          Comic-Noir-Figuren als Vektor-Code
  ui/screens/*.gd       Alle Bildschirme
tests/                  Headless-Tests & Screenshot-Skript
```
