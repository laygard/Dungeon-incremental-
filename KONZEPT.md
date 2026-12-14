# 🎲 GIER & GRUFT — Spielkonzept (v0.5)

*Arbeitstitel. Rundenbasiertes, taktisches Dungeon-Incremental mit Push-your-Luck- und Gambling-Mechaniken für Android. Comic-Stil, Deutsch & Englisch, Godot 4.*

> **v0.5 – aktueller Stand (ersetzt ältere Angaben):** **Pixel-Art** statt Vektor-Comic · **Querformat** · modernes Mobile-UI (runde 3D-Buttons, Icon-Leiste unten) · **begehbare Etagen-Karten** in Draufsicht · **Auto-Kampf in den Räumen** plus Zauber des Spielers (manueller Kampf bleibt als Option) · **Start mit einem Helden**, die Gruppe wächst über Taverne und Gildenhaus · **Stadt** mit Schmiede (Waffen kombinieren, Waffen-EP), Krämerladen, Händler, Tempel (Talentbaum), Schatzkammer · **Prestige** mit Sternen · Expeditionen auch zum Trainieren.
>
> **v0.3:** Mehrere Dungeons mit je 10+ Etagen, jeder schwieriger als der vorige · Party aus **4 Helden** · Ton **düster-cool (Comic-Noir)** · Grafik als Vektor-Art aus Code (siehe §10.1).
>
> **v0.2 – Entscheidungen:** Comic-Stil statt Pixel-Art · Waffen-Leveling · „Mega-Progression“ · taktischer, **manueller** Kampf mit Fähigkeiten · mehrere Helden mit Klassen · Idle nur als Nebensystem (Expeditionen) · vorerst **keine Werbung / keine Monetarisierung** · Godot 4 · DE + EN.

---

## 1. Elevator Pitch

> Du führst deine Söldnertruppe durch eine Kette verfluchter Dungeons – jeder tiefer, dunkler und tödlicher als der letzte. Etage für Etage geht es hinab. Jede Etage füllt deinen **Beutel** mit Gold – aber der Beutel ist nicht sicher.
> Nach jeder Runde entscheidest du: **Sichern, Teilen, Alles setzen – oder tiefer gehen.**
> Wer stirbt, verliert den Beutel. Wer gierig ist und gewinnt, wird reich. Mit dem gesicherten Gold baust du dein Lager oben aus, wirst stärker – und gehst wieder runter.

Vorbilder (Mechanik, nicht Inhalt):
- **Balatro / Luck be a Landlord** – Zufall, den der Spieler durch Builds *kontrollieren* kann; großer „Zahlen explodieren“-Moment.
- **Tap Titans 2 / Melvor Idle** – Incremental-Loop, Prestige, Offline-Fortschritt, kurze Sessions.
- **Brettspiel-Push-your-Luck (Can't Stop, Incan Gold)** – „Aufhören oder weiter?“ als zentrale Spannung.

---

## 2. Design-Säulen

| Säule | Bedeutung |
|---|---|
| **Gier vs. Vernunft** | Jede Runde endet mit einer echten Entscheidung, bei der etwas auf dem Spiel steht. |
| **Zahlen werden groß** | Incremental-Gefühl: 10 → 10K → 10 Mio → 1e30. Multiplikatoren stapeln sich sichtbar. |
| **Kontrollierter Zufall** | Glück ist ein *Build-Werkzeug*: Upgrades verändern Quoten, Würfelseiten, Truhen-Inhalte. |
| **Taktik zuerst** | Das Hauptspiel wird aktiv gespielt: Positionen, Fähigkeiten, Energie, Gegner-Absichten. Idle ist nur Beiwerk. |
| **Mega-Progression** | Helden-Level, Waffen-Level, Sterne, Klassen-Talente, Meisterschaften, Prestige – ständig wird irgendetwas besser. |
| **Kurze Runden, mittellange Runs** | Eine Runde = ein Kampf (1–2 min) + eine Entscheidung; ein Run 10–20 min, jederzeit pausierbar. |
| **Immer Fortschritt** | Auch ein verlorener Run gibt Seelen (Meta-Währung) → kein „alles umsonst“-Frust. |

---

## 3. Core Loop

```
        ┌──────────────────────────────────────────────┐
        │                 OBERWELT (Lager)              │
        │  Gold → Schmiede, Helden, Expeditionen...    │
        └───────────────┬──────────────────────────────┘
                        │ Run starten
                        ▼
   ┌────────────── RUNDE (= 1 Etage) ──────────────┐
   │ 1. Taktischer Kampf (4 Helden, manuell)        │
   │ 2. Beute → in den BEUTEL (ungesichert)          │
   │ 3. ENTSCHEIDUNG:                                │
   │    🏦 Sichern   – Beutel heim, Run endet        │
   │    ✂️ Teilen    – X % sichern, Rest weiter      │
   │    🎲 Alles setzen – Glücksspiel um den Beutel  │
   │    ⬇️ Tiefer    – Multiplikator ↑, Risiko ↑     │
   └───────────────┬──────────────────────────────────┘
                   │ Tod = Beutel weg (Sicheres bleibt)
                   ▼
          Seelen (Prestige-Währung) je nach Tiefe
```

### 3.1 Eine Runde im Detail
1. **Etage betreten** – Karte zeigt 2–3 Türen (Kampf ⚔️, Elite 💀, Schatz 💰, Spielhölle 🎰, Schrein ⛩️). Spieler wählt.
2. **Kampf** – rundenbasiert-taktisch und **manuell** (siehe §5.6). Dauer 1–2 Minuten.
3. **Beute** – Gold × **Tiefen-Multiplikator** (z. B. ×1,15 pro Etage, multiplikativ) landet im **Beutel**.
4. **Entscheidung** (siehe 4.) – das Herzstück.

### 3.2 Der Beutel-Multiplikator („Gierzähler“)
- Jede Etage, die du *ohne Sichern* überstehst, erhöht den **Gierzähler** (+10 % auf alles im Beutel).
- Sicherst du, wird der Zähler zurückgesetzt.
- → Erzeugt den klassischen „nur noch eine Etage…“-Sog.

### 3.3 Dungeon-Kette (Welten)
Das Spiel besteht aus einer **Kette von Dungeons**. Jeder Dungeon hat **10–15 Etagen + Boss**. Besiegst du den Boss, wird der nächste, deutlich schwerere Dungeon freigeschaltet.

| # | Dungeon | Etagen | Eigenheit (neue Mechanik) |
|---|---|---|---|
| 1 | **Die Aschekrypta** | 10 + Boss | Einführung; Untote, die nach dem Tod 1× aufstehen |
| 2 | **Rattenkönigs Unterstadt** | 12 + Boss | Gift überall; Schwärme (viele schwache Gegner) |
| 3 | **Die Ertrunkene Kathedrale** | 12 + Boss | Wasserstand steigt pro Zug – Kämpfe unter Zeitdruck |
| 4 | **Glutminen von Karrag** | 14 + Boss | Lava-Felder: Positionen wechseln kostet HP |
| 5 | **Der Schwarzmarkt der Verdammten** | 14 + Boss | Dämonen-Händler; Gambling-Räume häufiger, Einsätze höher |
| 6 | **Spiegelabgrund** | 15 + Boss | Gegner kopieren deine Fähigkeiten |
| 7 | **Gierschlund** (Endgame) | 15 + Boss | Der Dungeon „frisst“ Gold aus dem Beutel pro Etage |

**Schwierigkeitssprung pro Dungeon:** Gegnerstärke ×4, Beute ×3,5 – du musst zwischen den Dungeons stärker werden (Helden, Waffen, Meisterschaft), das treibt die Progression.

**Nach dem Boss – die Tiefe:** Wer den Boss besiegt hat, kann wählen: mit dem Beutel heimkehren **oder** in die **Tiefe** hinabsteigen – endlose Bonus-Etagen, die immer schneller schwerer werden, mit verdoppeltem Gierzähler und eigener Bestenliste. Push-your-Luck in Reinform.

**Albtraum-Stufen (Prestige-Verknüpfung):** Nach einem Prestige lassen sich alle Dungeons auf *Albtraum I, II, III …* spielen (wie Schwierigkeitsgrade in Action-RPGs): Gegner stärker, aber neue Seltenheiten, mehr Seelen und Dungeon-spezifische Legendäre Waffen.

---

## 4. Gambling-System (Kernfeature)

### 4.1 Die vier Optionen nach jeder Runde

| Option | Effekt | Gefühl |
|---|---|---|
| **🏦 Sichern** | 100 % des Beutels in den Tresor, Run endet. | Sicherheit, Erleichterung |
| **✂️ Teilen** | Schieberegler 10–90 %: Anteil wird gesichert, Rest bleibt im Beutel und spielt weiter. Gierzähler wird nur *anteilig* reduziert. | Absicherung, „ich bin klug“ |
| **🎲 Alles setzen** | Ganzen Beutel (oder Teil) in ein Glücksspiel – Gewinn bis ×2…×10, Verlust = weg. | Adrenalin |
| **⬇️ Tiefer** | Nächste Etage; mehr Beute, stärkere Gegner, Gierzähler +1. | Gier |

**Teilen ist die zentrale Neuerung:** Es macht die Entscheidung nicht binär. Der Spieler kann z. B. 40 % sichern, 30 % beim Würfeln riskieren und mit 30 % weitergehen. Das gibt Kontrolle und verhindert, dass ein einziger Fehler alles zerstört – was längere Sessions erzeugt.

### 4.2 Glücksspiel-Minispiele (thematisch, kein Casino-Look)
Bewusst als **Dungeon-Rituale** inszeniert, nicht als Spielautomaten oder Kartentische (siehe §9 Compliance).

| Minispiel | Regel | Basisquote | Upgrade-Hebel |
|---|---|---|---|
| **Goblin-Würfel** | 2W6 gegen einen Goblin, höher gewinnt ×2. | ~45 % | Gezinkte Würfel (Seiten ersetzen), Neuwurf-Token |
| **Mimik-Truhen** | 3 Truhen: ×3, ×1,5, 💀 Mimik (Verlust). | 33/33/33 | „Röntgenblick“ deckt 1 Truhe auf, 4. Truhe |
| **Seelenrad** | Glücksrad mit Feldern ×0 … ×10. | EV ≈ 0,9 | Felder kaufen/entfernen (deckbuilding-artig) |
| **Höher/Tiefer (Runen)** | Runen-Kette, jede richtige Vorhersage ×1,4, jederzeit aussteigen. | 50 %/Stufe | Nächste Rune 1× vorsehen |
| **Dämonen-Pakt** | Verdopple den Beutel *jetzt* – zahlst aber mit einem Fluch für die nächsten 3 Etagen. | 100 % | Fluch-Resistenz |

**Kernprinzip:** Basis-EV leicht *unter* 1 (Haus gewinnt minimal), aber durch Upgrades & Relikte kann der Spieler den EV **über 1** drücken. Glücksspiel wird so zu einem **Build-Pfad** („Gambler-Build“) statt reinem Zufall – genau das macht Balatro stark.

### 4.3 Klare Information bei jeder Entscheidung
Jede Entscheidungsansicht zeigt immer:
- 🔒 Was ist sicher (Tresor)
- 💰 Was ist im Risiko (Beutel)
- 📈 Was bringt die nächste Etage (Prognose)
- ☠️ Todeswahrscheinlichkeit / Gewinnquote (ab einem frühen Upgrade sichtbar)

---

## 5. Incremental-/Meta-Progression

### 5.1 Währungen
| Währung | Quelle | Verwendung | Reset bei Prestige? |
|---|---|---|---|
| **Gold** | Gesicherte Beute | Lager-Gebäude, Ausrüstung | Ja |
| **Seelen** | Tiefe beim Run-Ende (auch bei Tod) | Permanente Talente | Nein |
| **Glücksmünzen** | Seltene Drops, Gambling-Jackpots | Gambling-Upgrades, Relikte | Nein |
| **Splitter der Gier** | Prestige („Opfer an die Gruft“) | Globale Multiplikatoren | Nein |

### 5.2 Das Lager (Oberwelt-Gebäude)
- **Schmiede** – Angriff/HP (klassisch exponentielle Kosten: `Kosten = Basis × 1,15^Level`).
- **Taverne** – Helden anwerben, Party zusammenstellen, Helden auf **Expeditionen** schicken (Idle-Teil, siehe §5.7).
- **Spielhalle der Goblins** – schaltet Minispiele frei, verbessert Quoten.
- **Tresorkammer** – Zinsen auf gesichertes Gold (kleiner %-Satz pro Run) → belohnt Sichern.
- **Altar** – Relikte ausrüsten (passive Run-Modifikatoren).

### 5.3 Prestige-Schichten
1. **Run** (5–10 min) – Beutel, Gierzähler.
2. **Abstieg / Prestige 1** (alle ~1–3 h) – Gold & Gebäude zurücksetzen → *Splitter der Gier* (globaler Multiplikator). Dungeons bleiben freigeschaltet; neue **Albtraum-Stufe** (siehe §3.3).
3. **Ewige Gier / Prestige 2** (spät) – setzt Splitter zurück, schaltet neue Klassen & Minispiele frei.

Jede Schicht öffnet **neue Mechaniken**, nicht nur größere Zahlen (gegen das „Prestige als Krücke“-Problem).

### 5.4 Helden & Klassen
Du führst eine **Party aus 4 Helden** in die Gruft (2 vorne, 2 hinten). Helden sammelst du über die Taverne (feste Freischaltungen durch Fortschritt, Bosse und Erfolge – **kein** Gacha/Zufallskauf). Jeder Held hat eine **Klasse**, eine **persönliche Passive** und eine eigene Persönlichkeit (Comic-Sprüche!).

| Klasse | Rolle | Lieblingswaffen | Klassen-Mechanik |
|---|---|---|---|
| **Krieger** | Tank, Front | Schwert & Schild, Axt | *Provokation*, Schaden abfangen, Konter |
| **Schurke** | Burst, Kritisch | Dolche, Wurfmesser | *Stehlen* (Gold direkt in den Beutel), Combo-Punkte |
| **Magier** | Flächenschaden | Stab, Zauberbuch | *Elemente* kombinieren (Feuer + Öl = Explosion) |
| **Kleriker** | Heilung, Schutz | Streitkolben, Reliquie | *Segen* & *Wiederbelebung* (1× pro Run) |
| **Waldläufer** | Fernkampf, Kontrolle | Bogen, Armbrust | *Markieren*, Fallen legen, hintere Reihe treffen |
| **Berserker** | Risiko-DPS | Großwaffen | Stärker, je weniger HP – passt zum Gier-Thema |
| **Glücksritter** | Gambling-Spezialist | Würfel-Handschuh, Kartenklinge | Fähigkeiten mit **Münzwurf/Würfel-Effekten**, +Gambling-Gewinne |
| **Geizhals** (Spezial) | Ökonomie | Geldsack-Keule | „Teilen“ sichert +10 % extra; Schaden skaliert mit Beutel |

**Beispiel-Helden:** *Brakka* (Krieger, Zwergin, Passive: +1 Konter pro Runde), *Finn Fingerflink* (Schurke, stiehlt doppelt bei Krits), *Mirabell* (Magierin, Feuer verbreitet sich), *Lucky Lou* (Glücksritter, 1 Neuwurf pro Kampf).

**Helden-Progression (pro Held):**
- **Level** 1 → ∞ (Erfahrung aus Kämpfen; Werte skalieren exponentiell, Incremental-typisch).
- **Klassen-Talentbaum** (3 Äste je Klasse, z. B. Krieger: *Bollwerk / Klinge / Raserei*).
- **Aufstieg (Sterne ★1–★6):** schaltet neue Fähigkeits-Slots und Passive frei – kostet Seelen + Klassen-Embleme.
- **Synergien:** Party-Boni bei Kombinationen (z. B. Krieger + Kleriker = „Heilige Mauer“, Schurke + Glücksritter = „Gaunerpack“: +Gold).

### 5.5 Waffen-Progression (Kernsystem)
Waffen sind die **zweite große Progressionsachse** und bestimmen die Fähigkeiten.

| Ebene | Beschreibung |
|---|---|
| **Seltenheit** | Gewöhnlich → Selten → Episch → Legendär → Mythisch → *Verflucht* (besonders stark, mit Nachteil) |
| **Waffen-Level** | 1 → ∞, mit Gold in der Schmiede: `Kosten = 25 × 1,12^Level`, Schaden `×1,08` pro Level |
| **Sterne** | Doppelte Waffen verschmelzen → ★1–★5, jeder Stern +50 % Basiswert und neuer Effekt |
| **Verbesserung +1 … +15** | Schmiede-Glücksspiel: ab +7 Chance auf Fehlschlag (Stufe bleibt / sinkt). Schutzrunen verhindern Abstieg. **Nur Spielwährung.** |
| **Waffenfähigkeiten** | Jede Waffe bringt 1–2 aktive Fähigkeiten mit; Legendäre verändern Klassen-Mechaniken |
| **Runen-Sockel** | 1–3 Sockel für Runen (Feuer, Lebensraub, Gier: +Beute) |
| **Meisterschaft** | Pro Waffentyp und Held – bleibt **auch nach Prestige** erhalten (permanente %-Boni) |

Beispiel: *„Gierschlund“* (Legendäre Axt) – Fähigkeit *Fressen*: Schaden +1 % pro 1.000 Gold im Beutel. Passt perfekt zum „Tiefer oder Sichern?“-Dilemma.

Waffen droppen in Elite- und Schatzräumen, bei Bossen (garantierte Seltenheit) und kommen von Expeditionen. Die Drop-Quoten sind im Spiel einsehbar.

### 5.6 Taktischer Kampf (Hauptspiel, manuell)
Inspiriert von Darkest Dungeon (Positionen) und Slay the Spire (angezeigte Gegner-Absichten) – aber schneller und für Touch gebaut.

- **Rundenbasiert:** Pro Zug hast du **4 Energie** für die ganze Party (nicht jeder Held kann jeden Zug alles – du musst priorisieren). Jeder Held hat 4 Fähigkeiten (2 von Klasse, 2 von Waffe) mit Energiekosten 0–3 und Abklingzeiten.
- **Positionen:** Vordere & hintere Reihe. Manche Fähigkeiten treffen nur vorne, Fernkampf trifft hinten; Helden können tauschen (kostet 1 Energie).
- **Gegner-Absichten sichtbar:** Über jedem Gegner steht, was er als Nächstes tut (Angriff 12, Blocken, Fluch…). → Planen statt Glück.
- **Statuseffekte & Combos:** Brennen, Gift, Betäubung, Markiert, Verwundbar. Elemente kombinieren (Öl + Feuer, Wasser + Blitz).
- **Ultimative Fähigkeit:** Füllt sich durch Treffer; pro Held ein großer Comic-Moment mit Vollbild-Panel („KA-BLAMM!“).
- **Kampf-Wette (optional):** Vor einem Kampf kannst du eine Wette annehmen („Gewinne in ≤ 3 Zügen → Beute ×2“). Verbindet Taktik und Gambling.
- **Schnellkampf** ist erst für Etagen freigeschaltet, die du schon deutlich überlevelt hast – das Hauptspiel bleibt aktiv.

### 5.7 Expeditionen (Idle-/Hintergrund-Teil)
Helden, die nicht in deiner Party sind, kannst du auf **Expeditionen** schicken – sie laufen in Echtzeit, auch wenn die App geschlossen ist.
- Dauer 30 min – 12 h; Belohnungen: Gold, Erz für die Schmiede, Waffen-Splitter, Helden-EP.
- Erfolgschance hängt von Klassen-Kombination und Level ab (Kleriker senkt Risiko, Schurke erhöht Gold).
- **Riskante Expedition:** höhere Belohnung, aber Held kann „verwundet“ zurückkommen (6 h Pause) – kleines Push-your-Luck auch im Idle-Teil.
- Bewusst **gedeckelt**: Idle liefert Material und Komfort, die großen Sprünge gibt es nur im aktiven Dungeon.

---

## 6. Relikte (Build-Vielfalt)
Beispiele (pro Run 3–6 Slots, Drop aus Elite/Schatz-Räumen):
- **Glückliche Hasenpfote** – Erster verlorener Einsatz pro Run wird erstattet.
- **Gierige Waage** – Teilen bei ≥ 50 % gibt +1 Gierzähler statt −.
- **Verfluchter Ring** – Alle Gambling-Multiplikatoren +1, aber 10 % HP-Verlust pro Wette.
- **Mimik-Ei** – Mimiken in Truhen werden zu Verbündeten.
- **Bankiers Siegel** – Bei Tod bleiben 20 % des Beutels erhalten.

Synergien sind das Ziel („Gambler-Build“, „Turtle/Sicher-Build“, „Tiefen-Rausch-Build“).

---

## 7. Retention / Was es fesselnd macht

| Hook | Umsetzung |
|---|---|
| **Near-Miss & Fast-Gewonnen** | Truhen/Würfel zeigen nach Verlust, was gewesen wäre. |
| **„Nur noch eine Etage“** | Gierzähler + sichtbare Prognose für die nächste Etage. |
| **Juice** | Zahlen-Popups, Screen-Shake, Münzregen, Haptik-Feedback bei Jackpots. |
| **Expeditionen kehren zurück** | „Brakka ist zurück: +2,3 Mio Gold, 1 epische Axt!“ beim Öffnen. |
| **Ständiges Level-Up** | Held, Waffe, Meisterschaft – fast jeder Kampf füllt irgendeine Leiste. |
| **Tägliche Gruft** | Täglicher Seed mit festen Modifikatoren + Bestenliste. |
| **Wöchentliche Herausforderung** | Spezielle Regeln (z. B. „Kein Sichern erlaubt“). |
| **Sammeln** | Relikt-Kodex, Monster-Bestiarium, Erfolge. |
| **Kurze Sessions** | Jederzeit pausierbar; ein Run passt in eine Busfahrt. |

**Fairness-Leitplanken** (wichtig für Ratings & Spielerbindung ohne Frust):
- Ein verlorener Run gibt *immer* Seelen → Fortschritt garantiert.
- Keine Echtgeld-Käufe, die direkt in Glücksspiel-Einsätze fließen.
- Optionale Session-Erinnerung („Du spielst seit 60 Min“).

---

## 8. Monetarisierung

**Entscheidung v0.2: vorerst keine Werbung und keine Käufe.** Das Spiel wird zuerst als reines, faires Spiel entwickelt.

Spätere Optionen (nur falls gewünscht), die mit §9 vereinbar sind:
- Einmalkauf / Premium-Version oder Unterstützer-Paket.
- Kosmetik (Helden-Skins, Comic-Effekte, Würfel-Designs).
- **Niemals:** käufliche Lootboxen/Gacha, Echtgeld-Währung für Glücksspiele.

---

## 9. Rechtliches & Store-Compliance (⚠️ wichtig)

Recherche-Ergebnisse (vor Release unbedingt aktuelle Texte prüfen):

- **Google Play** verbietet laut Richtlinie „Real-Money Gambling, Games, and Contests“ in Spiele-Apps *simulierte Glücksspiel-Inhalte* wie Social-Casino-Apps und virtuelle Spielautomaten. Ein Indie-Entwickler (*Luck be a Landlord*) wurde in 13 Ländern geblockt, weil das Spiel als „glücksspielähnlich“ eingestuft wurde.
  → **Konsequenz:** Kein Casino-Look (keine Slot-Walzen, keine Poker-/Roulette-Tische, keine Chips). Glücksspiel als **Fantasy-Push-your-Luck** in den Dungeon einbetten (Würfel-Goblin, Mimik-Truhen, Dämonen-Pakt). Push-your-Luck in Spielen (z. B. Jetpack Joyride hat einen Slot-Mechanismus und ist E10+) ist verbreitet, aber die Grenze ist unscharf.
- **PEGI**: Seit 2020 bekommen Spiele mit *simuliertem Glücksspiel* PEGI 18 – egal ob Echtgeld involviert ist. Seit Juni 2026 erhalten Spiele mit **käuflichen Zufallsitems** (Lootboxen) mind. PEGI 16.
- **USK** (Deutschland) bewertet seit 2023 zusätzlich „Kaufdruck“, „Handlungsdruck“ und „Druck zum exzessiven Spielen“.
- **Loot-/Zufallsmechaniken gegen Echtgeld** müssen bei Google Play die Quoten offenlegen.

→ **Designregeln daraus:**
1. Kein Echtgeld rein in Glücksspiel, nie etwas mit realem Wert raus.
2. Visuell & sprachlich Dungeon-Fantasy statt Casino.
3. Quoten im Spiel transparent anzeigen.
4. Kein Kauf von Zufallsitems → keine PEGI-16-Pflicht durch Lootboxen.
5. Vor Release: IARC-Fragebogen ehrlich ausfüllen, mit realistischer Einstufung 12–16 (ggf. 18) planen.

---

## 10. Technik-Vorschlag

| Bereich | Empfehlung | Warum |
|---|---|---|
| Engine | **Godot 4** (GDScript) | Kostenlos, leichtgewichtig, sehr gut für 2D & Android-Export. |
| Große Zahlen | Eigene `BigNumber`-Klasse (Mantisse + Exponent) | Incrementals brauchen Werte > 1e308. |
| Zufall | Seeded RNG pro Run | Tägliche Gruft, Reproduzierbarkeit, Anti-Cheat. |
| Speicherung | Lokal (JSON, verschlüsselt) + optional Cloud-Save (Play Games Services) | |
| Offline-Fortschritt | Zeitstempel-Differenz beim Start, gedeckelt | |
| Grafik | **Comic-Noir**: tiefschwarze Schatten, harte Kontraste, dicke Outlines, stark reduzierte Palette (Schwarz, Knochenweiß, Grau + **eine Akzentfarbe pro Dungeon**, z. B. Blutrot, Giftgrün, Glut-Orange); Schraffuren, Lautmalerei in kantiger Schrift („KRACK.“). 2D-Skelett-Animation (Godot `Skeleton2D` oder Spine) für Helden | Ausdrucksstark, eigenständig, Animationen wiederverwendbar |
| UI | Hochformat, Kampf im oberen Drittel, Fähigkeiten-Leiste unten (Daumen-Zone) | Einhand-Bedienung |
| Lokalisierung | **Deutsch & Englisch** von Anfang an über Godot-Übersetzungen (`.csv`/`.po`), keine festen Texte im Code; Zahlenformat je Sprache (1.000 vs. 1,000) | Nachträgliches Übersetzen ist teuer |
| Daten | Helden, Waffen, Gegner, Fähigkeiten als Godot-`Resource`-Dateien | Balancing ohne Code-Änderungen |

### 10.1 Grafik-Produktion
Ich (Claude) kann **keine gemalten Bilder erzeugen**, aber ich kann **Vektor-Grafiken als Code** (SVG) schreiben und Effekte in Godot-Shadern bauen. Der Comic-Noir-Stil passt dazu sehr gut, weil er von Silhouetten, harten Kontrasten und wenigen Farben lebt:

| Was | Wie | Qualität |
|---|---|---|
| Helden & Gegner | SVG-Silhouetten mit Highlight-Kanten + Akzentfarbe, in Teile zerlegt (Kopf, Torso, Arme, Waffe) → in Godot animiert | gut & stimmig, eher stilisiert als detailliert |
| Waffen & Icons | SVG, pro Seltenheit andere Kontur/Glow | sehr gut |
| UI, Rahmen, Sprechblasen | SVG + Godot-Themes | sehr gut |
| Effekte | Godot-Shader: Schraffur/Halftone, Outline, Blitz, Blut-Splatter, Screen-Shake | sehr gut |
| Hintergründe | Ebenen aus Silhouetten (Bögen, Säulen, Ketten) + Nebel-Shader | gut |

**Plan:** Prototyp komplett mit meiner Vektor-Art. Später können einzelne Teile (z. B. Helden-Porträts, Boss-Splash-Art) durch einen Künstler oder Bild-Tools ersetzt werden – das Projekt ist darauf ausgelegt, dass Grafiken einfach ausgetauscht werden können.

---

## 11. Balancing-Beispiel (Startwerte)

```
Beute pro Etage        = 10 × 1.15^Etage × 3.5^(Dungeon−1) × Gierzähler-Bonus
Gegner-HP              = 20 × 1.18^Etage × 4^(Dungeon−1) × Albtraum-Faktor
Gierzähler-Bonus       = 1 + 0.10 × Etagen_ohne_Sichern
Seelen bei Run-Ende    = floor(Etage^1.3 / 3)
Schmiede-Kosten        = 50 × 1.15^Level
Goblin-Würfel          = 45 % ×2   (EV 0.90; mit Upgrades bis 60 % → EV 1.20)
Mimik-Truhen           = ×3 / ×1.5 / ×0   (EV 1.50)
Helden-EP bis Level n  = 100 × 1.10^n
Helden-Werte           = Basis × 1.07^Level × (1 + 0.5 × Sterne)
Waffen-Level-Kosten    = 25 × 1.12^Level      (Schaden ×1.08 pro Level)
Verbesserung +n        = Erfolg 100 % bis +6, dann −8 % pro Stufe (+15: 28 %)
Meisterschaft          = +1 % Waffentyp-Schaden pro Stufe, permanent
```
*Mimik-Truhen EV = (3 + 1,5 + 0)/3 = 1,5 — absichtlich positiv, dafür nur 1× pro Run verfügbar (Schatzraum).*

Ziel-Pacing:
- Run 1: Tod auf Etage ~5–8 im 1. Dungeon, 8–12 Minuten.
- Nach ~1 Stunde: 1. Boss besiegt, Dungeon 2 offen.
- Nach ~1 Tag: Dungeon 3–4, erste Prestige-Option / Albtraum I.
- Nach 1–2 Wochen: Dungeon 7, Prestige 2.

---

## 12. MVP-Umfang (Prototyp, 6–8 Wochen)

- [ ] Taktischer Kampf: 4er-Party, Energie, Positionen, Gegner-Absichten, 4 Statuseffekte
- [ ] 3 Klassen (Krieger, Schurke, Magier) + Glücksritter, je 1 Held
- [ ] Waffen: 4 Waffentypen, 3 Seltenheiten, Level + Verbesserung (+1…+10)
- [ ] 2 Dungeons (Aschekrypta, Unterstadt) mit je 10–12 Etagen + Boss, 12 Gegnertypen
- [ ] Runden-Loop mit allen 4 Entscheidungen (Sichern / Teilen / Alles setzen / Tiefer)
- [ ] 2 Minispiele: Goblin-Würfel, Mimik-Truhen
- [ ] Lager: Schmiede, Taverne, Expeditionen (Idle)
- [ ] Seelen + Helden-Level + 1 Talentbaum pro Klasse
- [ ] 15 Relikte
- [ ] BigNumber, Speichern/Laden, DE/EN-Übersetzung
- [ ] Comic-Juice: Lautmalerei-Popups, Screen-Shake, Vibration

**Später:** weitere Klassen & Helden, Sterne/Aufstieg, Runen, Meisterschaften, Prestige-Schichten, weitere Biome, Tägliche Gruft, Bestenliste, Cloud-Save.

---

## 13. Entscheidungen & nächste offene Fragen

| Thema | Entscheidung |
|---|---|
| Grafik | Düstere Pixel-Art (16×16-Sprites), Querformat, modernes Mobile-UI |
| Struktur | Dungeon-Kette, je 10–15 Etagen + Boss, danach „Tiefe“ |
| Party | Start mit 1 Held, bis zu 4 Helden; Rekruten mit Eigenschaften |
| Kampf | Auto-Kampf im Raum + Zauber; manueller Taktik-Kampf optional; Idle über Expeditionen |
| Progression | Helden, Klassen, Waffen-Leveling, Sterne, Meisterschaft, Prestige |
| Monetarisierung | Vorerst keine (keine Werbung) |
| Engine | Godot 4 |
| Sprache | Deutsch & Englisch |

| Name | „Gier & Gruft“ (EN: „Greed & Grave“) |
| Story | Beiwerk: Die Söldnertruppe schuldet dem Dämon **Vorrax** 66.666 Gold. Tilgen bringt Gunst (+Gold), danach kommt eine höhere Schuld |

**Prototyp v0.5:** liegt im Repo (siehe `README.md`).

---

## Quellen
- Push-your-Luck-Design: [noobfeed.com](https://www.noobfeed.com/articles/push-luck-risk-reward-loops-modern-games), [seeles.ai](https://www.seeles.ai/resources/blogs/how-to-make-a-push-your-luck-game-with-ai), [Magpie Games](https://magpiegames.com/blogs/news/gametech-push-your-luck), [Risk'Em All (itch.io)](https://bayblok.itch.io/riskm-all), [CloverPit Review](https://clouddosage.com/cloverpit-game-review/)
- Idle/Incremental-Design: [GameAnalytics – Idle Games](https://www.gameanalytics.com/blog/how-to-make-an-idle-game-adjust), [Adjust – How to make an idle game](https://www.adjust.com/blog/how-to-make-an-idle-game), [GameAnalytics – Engagement](https://www.gameanalytics.com/blog/how-to-keep-players-engaged-and-coming-back-to-your-idle-game), [Math of Idle Games III](https://gamedeveloper.com/design/the-math-of-idle-games-part-iii), [Doomscroll Devlog](https://dev.to/tanishpaul1106/the-idle-game-loop-that-keeps-players-coming-back-a-doomscroll-2077-devlog-3j91)
- Balatro-Analysen: [Game Wisdom](https://game-wisdom.com/analysis/balatro), [Mechanics of Magic](https://mechanicsofmagic.com/2026/05/22/critical-play-on-games-of-chance-and-addiction-balatro/), [Shacknews Review](https://www.shacknews.com/article/138994/balatro-review-score?amphtml=1)
- Taktik-Vorbilder: Darkest Dungeon (Positionen), Slay the Spire (Gegner-Absichten)
- Beispiele Idle-RPG: [Android Authority](https://www.androidauthority.com/best-idle-rpgs-android-3263720/), [Pocket Tactics](https://www.pockettactics.com/best-idle-games-mobile)
- Compliance: [Google Play Gambling Policy](https://support.google.com/googleplay/android-developer/answer/9877032), [Luck be a Landlord geblockt](https://gamedeveloper.com/business/-i-luck-be-a-landlord-i-gets-evicted-from-13-countries-on-google-play-store), [PEGI-Labels](https://www.pegi.info/what-do-the-labels-mean), [PEGI 18 bei Glücksspiel](https://gamedeveloper.com/business/gambling-in-your-game-will-now-automatically-land-it-a-pegi-18-rating), [Osborne Clarke – PEGI 2026](https://www.osborneclarke.com/insights/games-loot-boxes-get-16-plus-age-rating-europe-under-pegi-overhaul), [GT Law – PEGI Update](https://www.gtlaw.com/en/insights/2026/3/pegi-updates-eu-video-game-age-rating-system)
