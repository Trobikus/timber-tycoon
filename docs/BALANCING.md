# Balancing – die erste Stunde

> Stand: Phase 4 · reproduzierbar mit `tools/balance_report.gd` · abgesichert durch `tests/test_balancing.gd`

## 1. Verfahren

Balancing wird nicht „nach Gefühl“ geprüft, sondern mit einem deterministischen Spielermodell
(`scripts/economy/balance_simulator.gd`). Der Simulator steuert einen **echten `GameState`** – dieselben
Formeln, Systeme, Kosten und Inhalte wie im Spiel – und rechnet die Zeit so, wie die Darstellung sie verbraucht.

```bash
godot --headless --path . -s res://tools/balance_report.gd -- --seconds=900            # Standard (Best Value)
godot --headless --path . -s res://tools/balance_report.gd -- --seconds=900 --cheapest # Gegenprobe
godot --headless --path . -s res://tools/balance_report.gd -- --seconds=3600 --seed=42
```

Die CI erzeugt den 15-Minuten-Bericht bei jedem Push und lädt ihn als Artefakt `balancing-report` hoch. Gleicher
Seed → identisches Ergebnis (Test `test_balancing_is_deterministic`).

## 2. Annahmen des Spielermodells

| Annahme | Wert | Begründung |
|---|---|---|
| Ziel | immer der nächste stehende Baum | so spielt ein aktiver Spieler intuitiv |
| Laufweg | 215 px pro Baumplatz, Start eine Platzbreite vor dem ersten Baum | entspricht `ForestScene.SLOT_POSITIONS` |
| Laufgeschwindigkeit | `GameState.move_speed()` (360 px/s × Ausdauer) | identisch zur Holzfäller-Animation |
| Schlagdauer | `GameState.swing_seconds()` (0,6 s ÷ Fällgeschwindigkeit) | identisch zur Hack-Animation |
| Reaktions-/Zielzeit | 0,4 s pro Baum | menschliche Klickpause |
| Verkauf | nach jedem gefällten Baum alles | einfachster Spielstil |
| Kaufen | sofort, sobald sinnvoll (s. Strategien) | „aktiver“ Spieler, kein Optimierer |
| Arbeiter | laufen über `GameState.simulate` mit, exakt wie im Spiel | keine Parallel-Formeln |
| Komfort | Holzträger, Ochsenkarren und Nachtwache zählen mit 35 % des passiven Ertrags, den sie absichern | das Modell verkauft selbst nach jedem Baum und ist nie offline, kann ihren Nutzen also nicht direkt messen |
| Leerlauf | Wartezeit, wenn kein Baum steht (0,25-s-Schritte) | misst Nachwuchs-Engpässe |

**Strategien**

* **Best Value** (Standard): kauft die Option mit dem besten geschätzten Münzzuwachs pro Sekunde je Münze.
  Eigenes Fällen wird über die letzten 60 s gemessen (Gewichte: Schaden 1,0 · Holzpreis 1,0 ·
  Schlagtempo 0,9 · Nachwuchs 0,6 · Lauftempo 0,3), Arbeiter über ihre echte Produktionsrate. Ist die beste
  Option nicht bezahlbar, wird eine bezahlbare mit mindestens 50 % ihres Werts gekauft, sonst gespart.
  **Engpass-Regel**: Sind Fällkraft und Nachwuchs genau gleich, bringt ein einzelner Gehilfe oder Förster
  rechnerisch nichts; er wird dann mit 50 % seines Rohwerts bewertet, weil er erst mit einem Partner wirkt.
* **Cheapest First** (Gegenprobe): kauft immer das billigste bezahlbare Angebot (Axt, Upgrade, Arbeiter).

Nicht modelliert: Offline-Fortschritt und Pausen des Spielers. Level-Belohnungen zählen mit (sie sind Teil
des `GameState`).

## 3. Zielwerte (automatisch getestet)

| Ziel | Grenze | Test |
|---|---|---|
| Schneller Einstieg | erster Kauf ≤ 45 s, Level 2 ≤ 120 s | `test_quick_start` |
| Regelmäßiger Fortschritt | ≥ 20 Käufe in 15 min, längste Lücke ≤ 120 s, Leerlauf ≤ 10 % | `test_regular_progress_moments` |
| Spürbare Werkzeuge | Axt-Stufe ≥ 3 in 15 min, jede Stufe ≥ 1,5× Schaden | `test_tool_upgrades_are_noticeable` |
| Werkzeug-Upgrades relevant | jedes Werkzeug-Upgrade in 15 min mindestens einmal gekauft | `test_regular_progress_moments` |
| Arbeiter als Meilenstein | erster Gehilfe zwischen 3 und 10 min; nach 15 min 15–60 % passives Holz | `test_first_worker_is_a_mid_game_milestone` |
| Erste Stunde trägt | ≤ 120 s Lücke in 60 min, ≥ 100 Käufe, jede Rolle und jedes Upgrade genutzt, 50–95 % passives Holz | `test_first_hour_with_workers` |
| Keine Kostenexplosion | Kostensprung pro Stufe ≤ 2,0× | `test_no_cost_explosion_without_benefit` |
| Lange Sitzung | 2 h: Level ≥ 10, ≥ 60 Käufe, Save-Roundtrip | `test_long_session_stays_sane` |
| Keine Sackgasse | ohne Geld wächst der Wald in ≤ 30 s nach | `test_no_economic_dead_end` |

## 4. Ergebnisse (Seed 1337, Stand Phase 4)

| Kennzahl | 15 min Best Value | 15 min Cheapest | 60 min Best Value | 60 min Cheapest |
|---|---|---|---|---|
| Erster Kauf | 13 s | 10 s | 13 s | 10 s |
| Käufe | 48 | 49 | 143 | 143 |
| Längste Lücke ohne Fortschritt | 75 s | 28 s | 84 s | 46 s |
| Leerlauf | 1,9 % | 0,9 % | 0,5 % | 0,3 % |
| Level | 7 | 7 | 14 | 14 |
| Axt-Stufe | 3 | 2 | 4 | 4 |
| Arbeiter (Gehilfen/Förster/Träger) | 5/3/2 | 5/2/3 | 23/18/12 | 19/16/15 |
| Passives Holz | 2,5/s (43 %) | 2,5/s (42 %) | 29,9/s (88 %) | 19,0/s (83 %) |
| Verdiente Münzen | 5,27K | 5,10K | 188K | 128K |

Meilensteine (Best Value): Axtschärfe 1 nach 0:12 · Level 2 + Eisenaxt 0:37 · Stahlaxt 3:53 ·
**erster Gehilfe 6:50** · Goldene Prunkaxt 8:29 · erster Förster 11:35 · Level 7 nach 12 min.

## 5. Was die Balancing-Pässe verändert haben

### Phase 3: die ersten 15 Minuten

| Befund vorher | Änderung |
|---|---|
| 39 % Leerlauf – der Spieler wartete auf nachwachsende Bäume | Nachwuchs 8/12/18 s → 6/9/13 s; neues Upgrade **Aufforstung** (+25 % Nachwuchstempo je Stufe) |
| Goldene Axt erst nach > 15 min, danach kein Werkzeugziel | Preis 900 → 450, Level 5 → 4; neue Stufen Doppelaxt (16, 2 500, L7) und Titanaxt (32, 12 000, L10) |
| Upgrades nach ~8 min ausgereizt | höhere Maximalstufen, flachere Kostenkurven (1,42–1,55) |
| Level-ups ohne greifbaren Nutzen | Level-Belohnung: 5 × neues Level in Münzen |
| „Best Value“ sparte zu lange | 50-%-Regel für bezahlbare Alternativen (realistischeres Spielerverhalten) |

### Phase 4: Arbeiter

| Befund vorher | Änderung |
|---|---|
| Phase 3: ab ~20 min bis zu 472 s ohne Fortschritt (60-min-Lauf) | Arbeiter ab Level 4/5; längste Lücke in 60 min jetzt 84 s |
| Erste Arbeiter-Werte (Gehilfe 0,6 Holz/s für 60 Münzen, Wachstum 1,14) ließen das passive Holz nach 15 min auf 83 % und nach 60 min auf 97 % steigen – eigenes Fällen wäre bedeutungslos geworden | Gehilfe 0,4 Holz/s für 100 Münzen, Förster 0,5 für 180 (natürlicher Nachwuchs 1,5 Holz/s), Träger 1,0 für 150; Wachstum 1,22–1,25; Werkzeugschuppen/Baumschule ×1,6 |
| Greedy-Spieler blieb bei genau ausgeglichenem Wald stehen (6 Gehilfen, 2 Förster) | Engpass-Regel im Spielermodell (s. o.) |

## 6. Bekannte Grenzen

* Nach 60 min kommen 83–88 % des Holzes von Arbeitern. Für ein Idle-Spiel ist das gewollt; eigenes Fällen
  bleibt durch Axt und Werkzeug-Upgrades relevant, verliert aber an Gewicht. Prestige (Phase 6) soll das
  Verhältnis nach jedem Neustart wieder zugunsten des aktiven Spiels verschieben.
* Die Titanaxt (12 000 Münzen) kauft der Best-Value-Spieler in der ersten Stunde nicht mehr, weil Arbeiter
  pro Münze mehr bringen. Das ist eine Entscheidung, keine Sackgasse.
* Holzträger, Ochsenkarren und Nachtwache werden mit einem angenommenen Komfort-Gewicht bewertet; ihr
  wirklicher Wert hängt davon ab, wie oft ein Spieler selbst verkauft und wie lange er offline ist.
* Das Modell kennt keine Ermüdung, keine Pausen und keinen Offline-Ertrag; echte Spieler werden langsamer sein.
  Die Grenzwerte haben deshalb Puffer (z. B. 45 s statt gemessener 13 s für den ersten Kauf).
