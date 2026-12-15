# Gier & Gruft

Ein Dungeon-Incremental für Android (Querformat) im düsteren Pixel-Art-Stil, mit Push-your-Luck-Glücksspiel. Gebaut mit **Godot 4.5**, auf Deutsch und Englisch, ohne Werbung.

Das vollständige Spielkonzept steht in [`KONZEPT.md`](KONZEPT.md).

| Stadt | Dungeon-Karte | Auto-Kampf im Raum |
|---|---|---|
| ![](docs/screenshots/01_hub.png) | ![](docs/screenshots/04_floor.png) | ![](docs/screenshots/17_auto_battle.png) |
| **Auftragsbrett** | **Würfeln am Ausgang** | **Tutorial** |
| ![](docs/screenshots/02b_contract.png) | ![](docs/screenshots/09c_dice_done.png) | ![](docs/screenshots/21_tutorial_spot.png) |
| **Schmiede** | **Gildenhaus** | **Tempel-Talente** |
| ![](docs/screenshots/12_forge.png) | ![](docs/screenshots/15_guild.png) | ![](docs/screenshots/18_talents.png) |
| **Helden & Prestige** | **Krämerladen** | **Kampf (manuell)** |
| ![](docs/screenshots/03_heroes.png) | ![](docs/screenshots/13_store.png) | ![](docs/screenshots/06_combat_hit.png) |

## Was der Prototyp kann (v0.23)

- **25 neue Gegner für die normalen Dungeons.** Jeder Dungeon hat jetzt mindestens 6 Gegner vorne und 3 hinten:
  - Gruft: Gruftritter, Knochenschütze (steht einmal wieder auf), Ghast (heilt sich)
  - Kanalisation: Schlammling (heilt sich), Rattenschwarm, Blutegelpriester
  - Versunkene Kathedrale: Glöckner, Ertrunkene Statue (wirft Schaden zurück), Gezeitenirrlicht (flieht)
  - Glutminen: Erzgolem, Grubenspinne, Schmelzer, Lampenkobold
  - Schwarzmarkt: Halsabschneider (Hinrichtung), Pfandleiher (viel Beute), Wachhund
  - Spiegelabgrund: Splitterhund, Kaleidoskop, Quecksilber
  - Gierschlund: Gierling, Säurebrut (explodiert), Schlundprediger
  - Element-Dungeons: Yeti (Eis), Salamander (Feuer), Myconid (Gift)
- **Neue Gegner-Fähigkeiten:**
  - **Heilen:** Manche Gegner heilen sich jede Runde ein Stück.
  - **Rundumschlag:** Trifft die ganze vordere Reihe.
- **Waffenvergleich beim Händler:** Jedes Angebot steht direkt neben der Waffe, die der Held gerade trägt. Verglichen werden:
  - Seltenheit, Stufe, Verbesserung (+n), Stärke und die Stärke ab der nächsten Stufe
  - Boni
  - wie sich Angriff und Leben des Helden ändern würden
  - Besseres ist grün, Schlechteres rot.
- **Gefundene Waffen:**
  - Im Anlegen-Dialog im Lager der Schmiede gibt es denselben Vergleich, für jeden Helden, der die Waffe tragen kann.
  - Die Lager-Karten zeigen jetzt auch „▼ x % schwächer“.
  - Die Run-Auswertung sagt, wie viele Funde stärker als die angelegten Waffen sind.

### v0.22

- **21 neue Kapitelbosse in der Hauptgruft:** Jedes Kapitel hat seinen eigenen Wächter, drei je Thema. Beispiele:
  - Knochenkoloss Ossarion, Lich Mortax (steht einmal wieder auf), Pestmutter Ulma (explodiert)
  - Kaiman Grauzahn, Glockengolem Dröhn (betäubt), Der Eisenbohrer
  - Auktionator Vex (Beuteträger), Der Zersplitterte König (wirft viel Schaden zurück), Goldhydra Mammona
  - Vorrax' Schatten
- **Zweite Phase:** Unter 50 % Leben wechseln Bosse ihre Taktik. Sie werden um 15 % stärker und legen sich einen Schild an.
- **Hinrichtung:** Neue Boss-Absicht, die immer den Helden mit dem wenigsten Leben trifft. Spott lenkt sie um.
- **Doppelboss:** Alle 25 Ebenen kämpft der Siegelhüter zusammen mit dem Kapitelboss, der dann nur 60 % Leben hat.
- **Boss-Generator:** Nach den 21 handgemachten Bossen, also ab Ebene 110, entsteht jedes Kapitel ein eigener, fester Boss. Der Generator kombiniert dafür:
  - 32 Gestalten und 20 Herkünfte (z. B. „Maskenherzog der Tausend Schulden“)
  - 7 Kampfstile mit zweiter Phase
  - 6 Eigenarten (Rückstrahlen, Explodieren, Beuteträger, zäh, wild oder keine)
  - 10 Farben
- **Wächter-Vorschau:** Der Hauptgruft-Tab in der Gilde zeigt den Wächter des gewählten Kapitels mit Figur.
- **Waffen-Generator:** Ab „Selten“ ist jede Waffe ein Unikat mit Beinamen, z. B. Dolche »Goldfluch« oder Stab »Sternensänger«. Dazu kommt ein Bonus: Angriff, Leben, Krit, Lebensraub, Startschild, Gold oder EP. Legendäre Waffen haben zwei. Waffen aus älteren Spielständen bekommen ihren Beinamen nachträglich.
- **Helden-Generator:** Rekruten und Heldenaufträge haben jetzt Nachnamen, z. B. „Runa Rabenfeder“ oder auf Englisch „Runa Ravenfeather“. Dazu kommen 41 Vornamen und 14 Farben. Ab „Episch“ bringen Helden eine zweite Eigenschaft mit.

### v0.21

- **Vorrax-Brut:** Diese Gegner gibt es nur in der Hauptgruft. Je tiefer du kommst, desto häufiger tauchen sie auf (von 12 % bis zu 45 %). Ab Kapitel 2 steht einer davon als Leibwache neben dem Kapitelboss.
  - Kettenghul (betäubt), Seelenfresser (saugt Leben ab und wird wütend), Gierwicht (klaut und flieht mit der Beute), Gefallener Held (sieht aus wie einer deiner Helden), Siegelwächter (schirmt die Gruppe ab und wirft Schaden zurück), Herold des Vorrax (schützt die anderen und schwächt die Helden), Schuldeneintreiber (raubt allen etwas).
- **Der Siegelhüter:** Alle 25 Ebenen wartet statt des Kapitelbosses dieser gekrönte Kettenkoloss.
- **Full-Auto:** Du wählst 1, 3, 5, 10 oder 25 Ebenen, in der Hauptgruft auch „bis zum Rastplatz“. Die Gruppe erkundet, kämpft und steigt dann selbst hinab.
  - Am Ziel sichert sie die Beute am Rastplatz, am Ausgang oder beim Schlepper.
  - Ereignisse lässt sie aus.
  - Fällt ein Held oder sinkt das Leben der Gruppe unter 30 %, hält sie an der Treppe an.
  - An jeder Treppe kannst du sie mit „Anhalten“ stoppen.
- **Fehler behoben:** Benutzt du beim Laufen einen Trank, springt die Gruppe nicht mehr an den Startpunkt zurück.

### v0.20.1

- **Tabs statt Scrollen:** Das Gildenbrett hat jetzt die Tabs Hauptgruft, Aufträge, Kopfgelder und Täglich. Aufträge zeigt 6 Zettel je Seite (◀ Seite x/y ▶).
- **Blättern statt Scrollen:** Helden, Schmiede (Waffen und Lager) und Pakt-Segen werden auf Seiten verteilt. Die zuletzt offene Seite bleibt gemerkt.
- **Neues Treppen-Symbol:** Ein gemauerter Bogen mit Schlussstein, aus dem eine Treppe ins Dunkel hinabführt.

### v0.20

- **Hauptgruft (Hauptstory):** Eine lange Gruft, die immer tiefer führt, bis hinab zu Vorrax.
  - Alle 5 Ebenen wartet ein Wächter (der Boss des Kapitels), dahinter ein Rastplatz.
  - Am Rastplatz sicherst du alles ohne Gebühr und gehst zurück in die Stadt. Oder du rastest und gehst voll geheilt weiter.
  - Beim nächsten Mal startest du ab Ebene 1 oder ab jedem erreichten Rastplatz.
  - Kapitel: Krypta → Kanal → Kathedrale → Minen → Schwarzmarkt → Spiegel → Gierschlund. Danach geht es mit Eis-, Feuer- und Gift-Varianten weiter.
  - Jede Ebene ist schwerer, und ab Ebene 36 zieht die Schwierigkeit zusätzlich an. Die Ebenen werden länger, auf bis zu etwa 17 Räume.
  - An jedem Rastplatz erzählt Mortis ein Stück der Geschichte. Die Tiefe bringt beim Pakt zusätzliche Siegel.
- **Kopfgelder (Monsterjagd):** Jeden Tag gibt es neue Steckbriefe, zum Beispiel „Erlege 12× Pestbeule“, dazu ein großes Kopfgeld auf einen Boss. Sie zählen über alle Runs hinweg und bringen Gold, Seelen und Material.
- **Fehler behoben:** Lange Titel im Kopfbereich eines Runs verschwanden.

### v0.19

- **14 neue Gegner, zwei je Dungeon, mit neuen Fähigkeiten:**
  - Betäuben: Ein Held setzt einen Zug aus.
  - Lebenssaugen: Der Gegner heilt sich um den Schaden, den er anrichtet.
  - Rasen: Der Angriff des Gegners steigt.
  - Explodieren beim Tod: trifft alle Helden.

  Die Gegner sind:
  - Krypta: Pestbeule, Grabgeist
  - Kanal: Kanalechse, Rattenschamane
  - Kathedrale: Wasserspeier, Weihrauchmönch
  - Minen: Pulverkobold, Stollenfledermaus
  - Schwarzmarkt: Türsteher, Kredithai
  - Spiegel: Echo, Prismenfee
  - Gierschlund: Schlundhund, Gallespucker
- **Fehler behoben:** Helden und Lichter der Karte erschienen über Ereignis-Fenstern und Auswahl-Menüs.

- **Einfacher manueller Kampf:** Eine Fähigkeit antippen genügt. Das Ziel wird automatisch gewählt, und danach ist der nächste Held dran. Wer will, tippt vorher einen Gegner an und legt so das Ziel fest. Jede Fähigkeit zeigt ihre Wirkung direkt auf dem Knopf, z. B. „12 Schaden · alle Gegner“, „heilt 8“ oder „bereit in 2 Runden“. Ist keine Aktion mehr möglich, sind die Gegner automatisch dran. Mit „Auto-Zug“ spielt die KI den Rest des Zugs. „Nach vorne“ erscheint nur, wenn ein Nahkämpfer hinten steht.
- **Räume in vielen Formen und Größen:** Es gibt Oval, Achteck, Kreuz, L-Form, T-Form, abgerundete Räume und Rechtecke, in klein, mittel und groß. Alle Räume sind deutlich größer, die Gänge dazwischen länger; die Kamera folgt der Gruppe über die große Karte. Kampf- und Bossräume dehnen sich zusätzlich in freie Nachbarfelder aus, damit die Figuren nicht gedrängt stehen; der Bossraum ist dabei am größten.
- **Vier neue Heldenklassen:**
  - Druidin Elowen: Dornen, Gift und Heilung
  - Hexenjäger Kaspar: Markieren und Hinrichten
  - Schamanin Yara: Totems und Gewitter
  - Klingentänzerin Liora: Ausweichen und Klingensturm
  Jede Klasse hat eigene Waffen und einen eigenen Heldenpfad.

- **Alle sieben Dungeons spielbar:** Im *Spiegelabgrund* werfen Spiegelwesen einen Teil des Schadens auf den Angreifer zurück, und Spiegelbilder sehen aus wie deine eigenen Helden. Der Boss ist Narziss, Herr der Scherben. Im *Gierschlund* fressen sich Schlundwürmer und Gierdämonen jede Runde stärker, Münzgespenster klauen Beute. Der Boss ist der Gierschlund selbst.
- **Heldenpfade im Tempel:** Neuer Reiter neben dem Talentbaum. Jede der 11 Klassen hat einen eigenen Ast:
  - Pfad: Angriff und Leben
  - Passiv: Schutzhaltung, Dornenpanzer, Lebensraub oder Krit
  - eine neue Signatur-Fähigkeit, z. B. Schlachtruf, Schattenstoß, Kettenblitz, Jackpot oder Zitterpalme
  - Verstärkung dieser Fähigkeit
  - Meisterschaft
- **Auto-Upgrade:** In der Schmiede levelt „Auto-Upgrade“ die Waffen der Party reihum, solange Gold und Material reichen. Riskantes +n-Schmieden macht es nicht. Im Tempel steckt „Auto-Lernen“ die Seelen in die jeweils günstigsten Talente.
- **Fünf spielbare Dungeons:** Neu sind die *Ertrunkene Kathedrale* (Ertrunkene, Tiefenaale, Geisterchor, Boss: die Ertrunkene Äbtissin), die *Glutminen von Karrag* (Koboldhauer, Amok-Loren, Glutgeister, Boss: Karrag der Glutschmied) und der *Schwarzmarkt der Verdammten* (Taschendiebe klauen Beute und geben sie zurück, wenn man sie erwischt; dazu Mimik-Truhen, Meuchler, Giftmischer und als Boss Hehlerfürst Morvan). Jeder Dungeon hat sein eigenes Aussehen: Flutwasser, Erzadern oder Teppiche.
- **Goldene Schatzkammer (ganz selten):** Hängt nur in manchen Stunden funkelnd am Gildenbrett. Sie hat 5 Level, bringt ×3,5 Gold und viele Schätze. Goldgoblins verlieren bei jedem Treffer Münzen und fliehen nach 3 Runden mit ihrer Beute. Boss ist Goblinkönig Klunker.
- **Auswertung am Run-Ende:** Gold nach Quelle (Kämpfe, Schätze, Ereignisse), Zähler für Kämpfe, Elite, Bosse und Truhen sowie die gefundenen Waffen. Für jeden Helden stehen Schaden, Kills, Heilung, erlittener und geblockter Schaden da; der stärkste Held wird als MVP markiert.
- **Rüstung entwickelt sich:** Mit der Evolutionsstufe wird die Rüstung zu Stahl, Silber mit blauer Emaille, Gold mit Purpur und schließlich Weißgold.
- **Auftragsbrett der Abenteurergilde:** Zettel an der Wand. Hauptaufträge führen durch ganze Dungeons, Gildenaufträge (alle 6 h neu) bringen **Feuer, Eis oder Gift** und Schwierigkeitsgrade von Normal bis Verdammnis – mit Anforderungen, empfohlener Kampfkraft und Belohnung.
- **Tagesaufgaben:** Jeden Tag drei neue Aufgaben am Gildenbrett (Gegner besiegen, Level erreichen, Würfelspiele gewinnen …) mit Belohnung und Tagesbonus.
- **Tutorial:** Mortis, der Gruftwächter, erklärt alles Schritt für Schritt mit Spotlight auf dem jeweiligen Element (überspringbar, in der Stadt neu startbar).
- **Würfeltisch:** Würfelbecher schütteln, aufknallen, Würfel kullern lassen. Wer die Gruft verlässt, trifft am Ausgang auf Mortis und kann ein letztes Mal zocken.
- **Level statt Etagen:** Ein Dungeon hat mehrere Level (z. B. 7, 10 oder 12), jedes Level besteht aus ca. 5–8 Räumen. Wie viele Räume es sind, steht auf dem Auftragszettel.
- **Schlepper & Händlerin an der Treppe:** An manchen Treppen wartet Schlepper Grimbart. Er bringt dich gegen 12 % des Beutels sicher hinaus oder trägt einen Teil des Beutels hoch, während du weitermachst. Wanderhändlerin Ilse verkauft dort Tränke, Bomben und Riechsalz gegen Gold aus dem Beutel. Wer ohne Schlepper abhaut, lässt die Hälfte des Beutels liegen.
- **Begehbare Dungeons:** Jedes Level ist eine Karte aus Räumen und Gängen in Draufsicht. Die Party läuft als Kette, Nebel verdeckt Unentdecktes. Nach jedem Raum wählst du, wohin es weitergeht. Vor der Treppe steht immer eine Wache. Auf Wunsch erkundet die Party selbst (**Auto-Erkunden**).
- **Auto-Kampf im Raum:** Kämpfe laufen direkt im Raum ab (Tempo ×1–3), mit Schadenszahlen und Geschossen. Du wirkst dazu **Zauber** mit Mana (Meteor, Heilwelle, Schutzschild, Frost) und nutzt Verbrauchsgüter (Trank, Riechsalz, Bombe, Laterne). Wer lieber selbst kämpft, schaltet Auto-Kampf ab und bekommt den taktischen Kampf in Seitenansicht.
- **Allein starten, Gruppe aufbauen:** Du beginnst nur mit Brakka. Weitere Helden heuerst du in der Taverne an, Rekruten mit Eigenschaften (zäh, brutal, gierig, gelehrig, gesegnet, Schmied) und Seltenheit gibt es im Gildenhaus. Mehr Helden bedeuten mehr Gegner, aber auch mehr Energie.
- **Push-your-Luck:** Nach jedem Level geht es **tiefer**, aussteigen kannst du nur beim Schlepper, am Ausgang (nach dem Boss) oder per teurer Flucht. Der Gierzähler erhöht die Beute pro Level. Gewürfelt wird vor allem im Dorf: am **Würfeltisch in der Taverne** (Einsatz aus dem Tresor, max. 25 %). In der Gruft ist die Goblin-Höhle selten.
- **Materialien (ab v0.13):** Gebäude und Waffen kosten neben Gold auch Materialien. Jede Gruft und jedes Element liefert etwas anderes:
  - Knochen und Rostschrott gibt es überall.
  - Grabsilber und Ätzschleim gibt es erst ab Ebene 5.
  - Glutstein, Frostkristall und Giftdrüse kommen aus Element-Aufträgen.
  - Obsidian gibt es ab höherer Schwierigkeit, Seelensteine von Bossen.
  - Abyss-Splitter gibt es nur ganz selten im Abgrund.

  Wie Gold sind die Materialien erst sicher, wenn du die Gruft verlässt.
- **Dungeon-Themen (ab v0.13.1):** Jede Gruft sieht nach ihrem Typ aus: Eis mit Reif, Eiszapfen und blauem Licht, Feuer mit glühenden Lavarissen und roten Flammen, Gift mit Schleimpfützen und grünem Licht, Kanalisation mit Wasserrinnen und Moos, Krypta mit Knochen. Das gilt für die Karte und für den Kampfraum.
- **Element-Gegner (ab v0.14):** Eis-Dungeons haben Frostgeister, Eisgolems, Schneewölfe, Frosthexen und die Gletscherkönigin. In Feuer-Dungeons warten Glutteufel, Magmagolems, Höllenhunde, Flammenpriester und der Glutwurm. Gift-Dungeons bringen Giftspinnen, Sumpfkröten, Grubenvipern, Sumpfhexen und die Spinnenkönigin.
- **Volleres Gildenbrett (ab v0.14):** 8 Gildenaufträge statt 4 (jede Stunde neu), dazu Auftragsarten: Kopfgeldjagd (viele Eliten), Schatzsuche (mehr Materialien), Säuberung (doppelte Seelen) und Rätselgruft (Ereignisse). Das Brett scrollt. Es gibt 6 statt 3 Tagesaufgaben aus 15 Sorten, und der Tagesbonus ist größer.
- **Evolution im Bild (ab v0.15):** Helden ändern ihr Aussehen mit dem Fortschritt: Rekrut, Veteran (ab Stufe 10, silberner Umriss), Elite (1 Stern, goldener Umriss), Champion (2 Sterne, Krone) und Legende (4 Sterne, größere Krone, leuchtende Aura, Funkeln). Waffen zeigen ihre Seltenheit als farbigen Umriss; ab „Episch“ funkeln sie, und ab +5 bekommen sie einen zweiten, leuchtenden Rand.
- **Handy-Anzeige (ab v0.14.3):** Kamera-Loch, Statusleiste und Gestenleiste werden ausgespart, die Stadtkarte füllt die ganze Breite.
- **Verbesserungen übertragen (ab v0.14.2):** Im Lager der Schmiede eine Waffe antippen, um sie einem Helden anzulegen. Wahlweise wandern dabei die Verbesserungen (+n) der alten Waffe auf die neue; die alte fällt auf +0 zurück. Das kostet die Hälfte der nächsten Verbesserung der alten Waffe. Der Dialog zeigt, um wie viel Prozent die Gruppe mit und ohne Übertragen stärker wird.
- **Eigene Zettel je Auftrag (ab v0.14.1):** Jeder Auftrag hat einen eigenen Ortsnamen (z. B. Frostgrotte, Spinnennest, Glutkammer) und zeigt seinen Leitgegner. Die Papierfarbe richtet sich nach dem Element, die Form nach der Auftragsart: Steckbrief „Gesucht: …“ bei der Kopfgeldjagd, Schatzkarte mit Pfad und X, Säuberungsbefehl mit rotem Band, dunkles Rätselpergament mit Runen. Neue Gildenaufträge gibt es jede Stunde. Geschaffte Hauptaufträge tragen den Stempel „BESIEGT“, und am Ende eines Laufs zeigt „Auftrag erfüllt!“ den Abschluss.
- **Waffenfunde lohnen sich (ab v0.14):** Neue Waffen kommen mit einer Stufe nahe der eigenen besten Waffe dieser Art (ca. 80 %), und höhere Seltenheit zählt mehr. Lager und Beute zeigen, um wie viel Prozent ein Fund stärker ist als die angelegte Waffe.
- **Gebäude-Evolution (ab v0.13):** Jedes Haus hat 5 Evolutionsstufen: Hütte, Haus, Ausgebaut, Prachtbau, Legendär. Mit jeder Stufe wächst es sichtbar (Sockel, Laternen, zweites Stockwerk, goldener First und Banner, goldener Schein). Ausgebaut wird im Gebäude selbst, oben in der Ausbau-Leiste.
- **Ereignisräume (ab v0.12):** Blutaltar, Mondquelle, gefangener Wicht, goldener Götze, gefallener Abenteurer. Jedes Ereignis bietet eine Entscheidung mit Risiko und Lohn.
- **Stadt mit Gebäuden:** Taverne, Schmiede, Krämerladen, Händler, Gildenhaus, Tempel und Schatzkammer lassen sich ausbauen.
  - **Schmiede:** 3 gleiche Waffen zu einer seltenere verschmelzen, Waffen leveln und verbessern. Waffen sammeln im Kampf **EP**.
  - **Händler:** wechselnde Angebote alle 4 Stunden, gegen Gold neu würfeln.
  - **Schatzkammer:** produziert Gold, auch offline (bis 8 h).
- **Meta-Progression:**
  - **Prestige:** Ab Level 15 steigt ein Held auf (zurück auf Level 1) und bekommt einen Stern (+25 % Werte).
  - **Tempel:** Seelen kaufen Talente in einem endlosen Fertigkeitsbaum. Alle 5 Talentstufen wächst eine neue Ebene, jede 5. Ebene ist ein Schlüsselknoten.
  - **Expeditionen:** Helden ziehen im Hintergrund los oder **trainieren**, um zu leveln.
  - **Heldenaufträge (Gildenhaus, ab v0.11):** Du gibst gegen Gold einen Aushang auf und bekommst einen zufälligen Helden. Grade: Gewöhnlich ★, Selten ★★, Episch ★★★, Legendär ★★★★, Heroisch ★★★★★. Der Grad wirkt auf Werte (×0,85 bis ×2,1) und Eigenschaft. Der einfache Aushang ist günstig, der große bringt mindestens Selten. Spätestens jeder 10. Auftrag ist episch oder besser. Elf Klassen, davon vier nur über Aufträge: **Paladin, Nekromantin, Mönch, Bardin**.
  - **Pakt mit Vorrax (großes Prestige, ab v0.10):** Nach der ersten getilgten Schuld kannst du einen Pakt schließen. Dann gehen Gold, Seelen, Gebäude, Talente, Heldenstufen, Waffen und Gruften an Vorrax. Helden mit ihren Sternen und besiegte Bosse bleiben. Dafür gibt es **Siegel**: 3 × √(gezahltes Gold / 66.666) plus 1 je freigeschaltete Gruft. Siegel kaufen 8 dauerhafte **Paktsegen**: Goldgier, Seelenhunger, Dämonenkraft, Verbotenes Wissen, Bodenlose Gier, Blutgeld (Startgold), Kumpel des Schleppers und Schneller Abgang.
- **Dungeon-Kette:** Aschekrypta (10 Level) und Unterstadt (12 Level), jeweils mit Boss. Danach geht es endlos in die Tiefe.
- **Dämonenschuld:** Du schuldest Vorrax 66.666 Gold. Abbezahlte Zehntel bringen Gunst (+Gold).
- **Komplett DE/EN:** Die Sprache folgt dem Gerät und lässt sich in der Stadt umschalten.

## Starten

1. [Godot 4.5](https://godotengine.org/download) installieren (Standard-Version, nicht .NET).
2. In Godot **Importieren** wählen und die Datei `project.godot` öffnen.
3. Mit **F5** starten. Am PC simuliert das Fenster ein Handy im Querformat (1280×720).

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
xvfb-run godot --path . --rendering-driver opengl3 --resolution 1280x720 -s tests/screenshots.gd -- ./shots de
```

## Projektstruktur

```
scripts/
  autoload/game.gd      Spielstand, Meta-Progression, Run-Ablauf
  autoload/i18n.gd      Alle Texte DE/EN
  core/defs.gd          Spieldaten & Balancing-Formeln (hier wird getunt)
  core/combat.gd        Kampflogik ohne UI
  core/gamble.gd        Würfel- & Truhen-Logik
  core/floor_map.gd     Etagen-Karte (Räume, Gänge, Wegfindung)
  ui/pixel_sprites.gd   Pixel-Art-Sprites (16×16, Sweetie-16-Palette)
  ui/map_view.gd        Draufsicht-Karte, Laufen, Auto-Kampf im Raum
  ui/ui_kit.gd          Modernes Mobile-UI (Buttons, Karten, Schriften)
  ui/screens/*.gd       Alle Bildschirme
tests/                  Headless-Tests & Screenshot-Skript
```

## Schriften

- [Nunito](https://github.com/googlefonts/nunito) und [Pixelify Sans](https://github.com/eifetx/Pixelify-Sans), beide unter der SIL Open Font License (`assets/fonts/*OFL*`).
