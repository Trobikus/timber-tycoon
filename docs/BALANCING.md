# Balancing – die ersten 15 Minuten

> Stand: Phase 3 · reproduzierbar mit `tools/balance_report.gd` · abgesichert durch `tests/test_balancing.gd`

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
| Leerlauf | Wartezeit, wenn kein Baum steht (0,25-s-Schritte) | misst Nachwuchs-Engpässe |

**Strategien**

* **Best Value** (Standard): kauft die Option mit dem besten Ertragszuwachs pro Münze
  (Gewichte: Schaden 1,0 · Holzpreis 1,0 · Schlagtempo 0,9 · Nachwuchs 0,6 · Lauftempo 0,3). Ist sie
  nicht bezahlbar, wird eine bezahlbare Option mit mindestens 50 % ihres Werts gekauft, sonst gespart.
* **Cheapest First** (Gegenprobe): kauft immer das billigste bezahlbare Upgrade bzw. die nächste Axt.

Nicht modelliert: Offline-Fortschritt und Pausen des Spielers. Level-Belohnungen zählen mit (sie sind Teil
des `GameState`).

## 3. Zielwerte (automatisch getestet)

| Ziel | Grenze | Test |
|---|---|---|
| Schneller Einstieg | erster Kauf ≤ 45 s, Level 2 ≤ 120 s | `test_quick_start` |
| Regelmäßiger Fortschritt | ≥ 20 Käufe in 15 min, längste Lücke ≤ 120 s, Leerlauf ≤ 10 % | `test_regular_progress_moments` |
| Spürbare Werkzeuge | Axt-Stufe ≥ 3 in 15 min, jede Stufe ≥ 1,5× Schaden | `test_tool_upgrades_are_noticeable` |
| Alle Upgrades relevant | jedes Upgrade mindestens einmal gekauft | `test_regular_progress_moments` |
| Keine Kostenexplosion | Kostensprung pro Stufe ≤ 2,0× | `test_no_cost_explosion_without_benefit` |
| Lange Sitzung | 2 h: Level ≥ 10, ≥ 60 Käufe, Save-Roundtrip | `test_long_session_stays_sane` |
| Keine Sackgasse | ohne Geld wächst der Wald in ≤ 30 s nach | `test_no_economic_dead_end` |

## 4. Ergebnisse (Seed 1337, 900 s)

| Kennzahl | Best Value | Cheapest First |
|---|---|---|
| Erster Kauf | 13 s | 10 s |
| Käufe | 40 | 42 |
| Längste Lücke ohne Fortschritt | 103 s | 41 s |
| Leerlauf | 1,8 % | 1,0 % |
| Level nach 15 min | 7 | 7 |
| Axt-Stufe | 3 (Goldene Prunkaxt) | 2 (Stahlaxt) |
| Gefällte Bäume | 564 | 571 |
| Verdiente Münzen | 4,07K | 4,18K |

Meilensteine (Best Value): Axtschärfe 1 nach 0:12 · Level 2 + Eisenaxt 0:37 · Level 3 1:48 ·
Stahlaxt 3:53 · Level 5 6:05 · Goldene Prunkaxt 8:05 · Level 7 12:12.

Über 60 min: Level 14, Axt-Stufe 5 (Titanaxt), 62 Käufe, Leerlauf 0,5 %.

## 5. Was der Pass verändert hat

| Befund vorher | Änderung |
|---|---|
| 39 % Leerlauf – der Spieler wartete auf nachwachsende Bäume | Nachwuchs 8/12/18 s → 6/9/13 s; neues Upgrade **Aufforstung** (+25 % Nachwuchstempo je Stufe) |
| Goldene Axt erst nach > 15 min, danach kein Werkzeugziel | Preis 900 → 450, Level 5 → 4; neue Stufen Doppelaxt (16, 2 500, L7) und Titanaxt (32, 12 000, L10) |
| Upgrades nach ~8 min ausgereizt | höhere Maximalstufen, flachere Kostenkurven (1,42–1,55) |
| Level-ups ohne greifbaren Nutzen | Level-Belohnung: 5 × neues Level in Münzen |
| „Best Value“ sparte zu lange | 50-%-Regel für bezahlbare Alternativen (realistischeres Spielerverhalten) |

## 6. Bekannte Grenzen

* Nach ca. 20–30 min werden die Lücken länger (60-min-Lauf: längste Lücke 472 s vor der Titanaxt). Das ist
  gewollt der Übergang zu Phase 4 (Arbeiter/Automation), die diese Lücke füllen muss.
* Das Modell kennt keine Ermüdung, keine Pausen und keinen Offline-Ertrag; echte Spieler werden langsamer sein.
  Die Grenzwerte haben deshalb Puffer (z. B. 45 s statt gemessener 13 s für den ersten Kauf).
