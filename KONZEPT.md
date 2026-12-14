# 🎲 GIER & GRUFT — Spielkonzept (v0.1)

*Arbeitstitel. Rundenbasiertes Dungeon-Incremental mit Push-your-Luck- und Gambling-Mechaniken für Android.*

---

## 1. Elevator Pitch

> Du steigst Etage für Etage in eine verfluchte Gruft hinab. Jede Etage füllt deinen **Beutel** mit Gold – aber der Beutel ist nicht sicher.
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
| **30-Sekunden-Runden, 5-Minuten-Runs** | Perfekt fürs Handy: eine Runde = ein Kampf + eine Entscheidung. |
| **Immer Fortschritt** | Auch ein verlorener Run gibt Seelen (Meta-Währung) → kein „alles umsonst“-Frust. |

---

## 3. Core Loop

```
        ┌──────────────────────────────────────────────┐
        │                 OBERWELT (Lager)              │
        │  Gold ausgeben → Schmiede, Taverne, Altar...  │
        └───────────────┬──────────────────────────────┘
                        │ Run starten
                        ▼
   ┌────────────── RUNDE (= 1 Etage) ──────────────┐
   │ 1. Begegnung (Auto-Kampf, 1–3 Taps Fähigkeiten) │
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
2. **Kampf** – rundenbasiert-automatisch; Spieler hat 1–3 aktive Fähigkeiten (Cooldown in Runden). Dauer 10–20 s.
3. **Beute** – Gold × **Tiefen-Multiplikator** (z. B. ×1,15 pro Etage, multiplikativ) landet im **Beutel**.
4. **Entscheidung** (siehe 4.) – das Herzstück.

### 3.2 Der Beutel-Multiplikator („Gierzähler“)
- Jede Etage, die du *ohne Sichern* überstehst, erhöht den **Gierzähler** (+10 % auf alles im Beutel).
- Sicherst du, wird der Zähler zurückgesetzt.
- → Erzeugt den klassischen „nur noch eine Etage…“-Sog.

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
- **Taverne** – Söldner: verdienen **offline** Gold (Idle-Komponente), max. 8–12 h Speicher.
- **Spielhalle der Goblins** – schaltet Minispiele frei, verbessert Quoten.
- **Tresorkammer** – Zinsen auf gesichertes Gold (kleiner %-Satz pro Run) → belohnt Sichern.
- **Altar** – Relikte ausrüsten (passive Run-Modifikatoren).

### 5.3 Prestige-Schichten
1. **Run** (5–10 min) – Beutel, Gierzähler.
2. **Abstieg / Prestige 1** (alle ~1–3 h) – Gold & Gebäude zurücksetzen → *Splitter der Gier* (globaler Multiplikator). Neue Gruft-Biome.
3. **Ewige Gier / Prestige 2** (spät) – setzt Splitter zurück, schaltet neue Klassen & Minispiele frei.

Jede Schicht öffnet **neue Mechaniken**, nicht nur größere Zahlen (gegen das „Prestige als Krücke“-Problem).

### 5.4 Klassen (freischaltbar)
- **Söldner** – solide Stats, Startklasse.
- **Spieler** – +25 % Gambling-Gewinne, −20 % HP.
- **Geizhals** – „Teilen“ sichert +10 % extra, aber kein „Alles setzen“.
- **Berserker** – Gierzähler wächst doppelt, kann aber nicht teilen.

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
| **Offline-Gewinne** | „Während du weg warst: +2,3 Mio Gold“ beim Öffnen. |
| **Tägliche Gruft** | Täglicher Seed mit festen Modifikatoren + Bestenliste. |
| **Wöchentliche Herausforderung** | Spezielle Regeln (z. B. „Kein Sichern erlaubt“). |
| **Sammeln** | Relikt-Kodex, Monster-Bestiarium, Erfolge. |
| **Kurze Sessions** | Jederzeit pausierbar; ein Run passt in eine Busfahrt. |

**Fairness-Leitplanken** (wichtig für Ratings & Spielerbindung ohne Frust):
- Ein verlorener Run gibt *immer* Seelen → Fortschritt garantiert.
- Keine Echtgeld-Käufe, die direkt in Glücksspiel-Einsätze fließen.
- Optionale Session-Erinnerung („Du spielst seit 60 Min“).

---

## 8. Monetarisierung (Vorschlag)

Empfehlung: **Premium-light / faire F2P** – ähnlich Melvor Idle.
- **Rewarded Ads** (optional): Offline-Gewinn ×2, ein Gratis-Neuwurf pro Tag, Beutel-Rettung nach Tod 1×/Tag.
- **Einmalkauf „Gruftschlüssel“** (~3–5 €): Werbung weg, permanenter ×1,5 Offline-Bonus, zusätzliche Relikt-Slots.
- **Kosmetik**: Würfel-Skins, Truhen-Skins, Helden-Skins.
- **Keine** käuflichen Lootboxen und **keine** Echtgeld-Währung, die in Glücksspiele eingesetzt werden kann.

Begründung: siehe §9 – vermeidet PEGI-16/-18-Pflichten durch „paid random items“ und Konflikte mit Google-Play-Richtlinien.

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
| Alternative | Kotlin + Jetpack Compose | Falls rein UI-basiert ohne Animationen. |
| Große Zahlen | Eigene `BigNumber`-Klasse (Mantisse + Exponent) | Incrementals brauchen Werte > 1e308. |
| Zufall | Seeded RNG pro Run | Tägliche Gruft, Reproduzierbarkeit, Anti-Cheat. |
| Speicherung | Lokal (JSON, verschlüsselt) + optional Cloud-Save (Play Games Services) | |
| Offline-Fortschritt | Zeitstempel-Differenz beim Start, gedeckelt | |
| Grafik | Pixel-Art 32×32, Hochformat, Einhand-Bedienung | Günstig produzierbar, Genre-typisch |

---

## 11. Balancing-Beispiel (Startwerte)

```
Beute pro Etage        = 10 × 1.15^Etage × Gierzähler-Bonus
Gegner-HP              = 20 × 1.18^Etage
Gierzähler-Bonus       = 1 + 0.10 × Etagen_ohne_Sichern
Seelen bei Run-Ende    = floor(Etage^1.3 / 3)
Schmiede-Kosten        = 50 × 1.15^Level
Goblin-Würfel          = 45 % ×2   (EV 0.90; mit Upgrades bis 60 % → EV 1.20)
Mimik-Truhen           = ×3 / ×1.5 / ×0   (EV 1.50)
```
*Mimik-Truhen EV = (3 + 1,5 + 0)/3 = 1,5 — absichtlich positiv, dafür nur 1× pro Run verfügbar (Schatzraum).*

Ziel-Pacing:
- Run 1: Tod auf Etage ~5–8, 2–4 Minuten.
- Nach 30 Minuten: Etage 15–20, erste Prestige-Option sichtbar.
- Nach 1 Woche: Prestige 2 freigeschaltet.

---

## 12. MVP-Umfang (Prototyp, 4–6 Wochen)

- [ ] 1 Klasse, 1 Biom, 10 Gegnertypen, 1 Boss alle 10 Etagen
- [ ] Runden-Loop mit allen 4 Entscheidungen (Sichern / Teilen / Alles setzen / Tiefer)
- [ ] 2 Minispiele: Goblin-Würfel, Mimik-Truhen
- [ ] 3 Lager-Gebäude: Schmiede, Taverne (Offline), Spielhalle
- [ ] Seelen + 10 permanente Talente
- [ ] 15 Relikte
- [ ] BigNumber, Speichern/Laden, Offline-Gewinne
- [ ] Juice: Partikel, Zahlen-Popups, Vibration

**Später:** Prestige-Schichten, weitere Klassen & Biome, Tägliche Gruft, Bestenliste, Cloud-Save, Monetarisierung.

---

## 13. Offene Fragen an dich

1. **Grafikstil:** Pixel-Art, handgezeichnet-2D oder minimalistisch/UI-lastig?
2. **Kampf:** vollautomatisch (mehr Idle) oder taktisch mit Fähigkeiten (mehr aktiv)?
3. **Monetarisierung:** komplett kostenlos/Hobby, Einmalkauf oder F2P mit Werbung?
4. **Engine:** Godot 4 ok, oder hast du Vorerfahrung mit Unity/Kotlin/Flutter?
5. **Sprache:** Deutsch, Englisch oder beides?

---

## Quellen
- Push-your-Luck-Design: [noobfeed.com](https://www.noobfeed.com/articles/push-luck-risk-reward-loops-modern-games), [seeles.ai](https://www.seeles.ai/resources/blogs/how-to-make-a-push-your-luck-game-with-ai), [Magpie Games](https://magpiegames.com/blogs/news/gametech-push-your-luck), [Risk'Em All (itch.io)](https://bayblok.itch.io/riskm-all), [CloverPit Review](https://clouddosage.com/cloverpit-game-review/)
- Idle/Incremental-Design: [GameAnalytics – Idle Games](https://www.gameanalytics.com/blog/how-to-make-an-idle-game-adjust), [Adjust – How to make an idle game](https://www.adjust.com/blog/how-to-make-an-idle-game), [GameAnalytics – Engagement](https://www.gameanalytics.com/blog/how-to-keep-players-engaged-and-coming-back-to-your-idle-game), [Math of Idle Games III](https://gamedeveloper.com/design/the-math-of-idle-games-part-iii), [Doomscroll Devlog](https://dev.to/tanishpaul1106/the-idle-game-loop-that-keeps-players-coming-back-a-doomscroll-2077-devlog-3j91)
- Balatro-Analysen: [Game Wisdom](https://game-wisdom.com/analysis/balatro), [Mechanics of Magic](https://mechanicsofmagic.com/2026/05/22/critical-play-on-games-of-chance-and-addiction-balatro/), [Shacknews Review](https://www.shacknews.com/article/138994/balatro-review-score?amphtml=1)
- Beispiele Idle-RPG: [Android Authority](https://www.androidauthority.com/best-idle-rpgs-android-3263720/), [Pocket Tactics](https://www.pockettactics.com/best-idle-games-mobile)
- Compliance: [Google Play Gambling Policy](https://support.google.com/googleplay/android-developer/answer/9877032), [Luck be a Landlord geblockt](https://gamedeveloper.com/business/-i-luck-be-a-landlord-i-gets-evicted-from-13-countries-on-google-play-store), [PEGI-Labels](https://www.pegi.info/what-do-the-labels-mean), [PEGI 18 bei Glücksspiel](https://gamedeveloper.com/business/gambling-in-your-game-will-now-automatically-land-it-a-pegi-18-rating), [Osborne Clarke – PEGI 2026](https://www.osborneclarke.com/insights/games-loot-boxes-get-16-plus-age-rating-europe-under-pegi-overhaul), [GT Law – PEGI Update](https://www.gtlaw.com/en/insights/2026/3/pegi-updates-eu-video-game-age-rating-system)
