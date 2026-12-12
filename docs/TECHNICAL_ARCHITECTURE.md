# Technische Architektur (verbindlich)

> Stand: v0.3 (Phase 4) · Godot 4.8 · Renderer: GL Compatibility (PC, Web, Mobile mit einem Pfad)

## 1. Grundprinzipien

1. **Drei Schichten, eine Richtung**: *Daten* (Resources) → *Simulation* (RefCounted-Systeme, kein Node, kein
   Rendering) → *Darstellung* (Szenen/Nodes). Die Darstellung liest Zustand und ruft Aktionen auf; die
   Simulation kennt die Darstellung nicht und kommuniziert nur über Signale.
2. **Eine Simulationsschleife**: `Game._process` ruft genau einmal pro Frame `GameState.simulate(delta)`.
   Es gibt **keine Prozessschleifen pro Baum oder Arbeiter**; Bäume schwingen per Vertex-Shader, Animationen
   laufen über AnimationPlayer/Tween.
3. **Determinismus**: `simulate(a) + simulate(b) == simulate(a + b)`. Zufall nutzt geseedete RNGs pro Slot.
   Offline-Fortschritt verwendet denselben Codepfad in festen Schritten.
4. **Datengetrieben**: Spielinhalte sind `.tres`-Dateien. Ein neuer Baum oder eine neue Axt braucht keinen Code.
5. **Testbarkeit**: Die gesamte Simulation läuft headless; jedes System hat Unit-Tests.

## 2. Verzeichnisstruktur

```
project.godot            Engine-Konfiguration (Autoload "Game")
scripts/
  core/                  Game (Autoload), GameState, ResourceLedger, SaveService, Migrationen, IDs,
                         Purchase (Kaufergebnisse), SettingsService
  data/                  Resource-Klassen: TreeSpecies, ToolDefinition, UpgradeDefinition, WorkerDefinition,
                         ContentCatalog
  systems/               ForestSystem, TreeSlot, OfflineProgress
  gameplay/              ToolSystem, UpgradeSystem, WorkerSystem
  economy/               EconomyMath (reine Formeln), Market, BalanceSimulator
  audio/                 SoundSynth, MusicComposer (prozedural), AudioDirector
  progression/           ProgressionSystem (XP/Level; später Forschung, Prestige)
  forest/                Darstellung der Waldszene (TreeView, TreeArt, Landschaft, FX, Hütte, WorkerCrew …)
  characters/            Lumberjack, WorkerFigure (Vektor-Rigs + generierte Animationen)
  visual/                Palette, DrawUtils, DrawNode, TextureFactory
  ui/                    HUD (Komponist) + Komponenten: ResourceBar, ActionPanel, UpgradePanel/Row,
                         WorkerPanel/Row, BulkSelector, Toast,
                         PauseMenu, SettingsMenu, ConfirmDialog, UiKit, ThemeFactory, Icons, CounterLabel
shaders/                 wind_sway, sky
resources/               trees/, tools/, upgrades/, workers/, catalog.tres (+ buildings/ vorbereitet)
scenes/                  main/, forest/, characters/, ui/ (buildings/ vorbereitet)
tests/                   Test-Runner, Framework, Unit- und Integrationstests
tools/                   Katalog-Generator, Import-Prüfung, Balancing-Bericht, Screenshot-Renderer,
                         Web-Export und -Messung, Shell-Wrapper
docs/                    Design- und Technikdokumentation, Screenshots
```

Abweichung vom Ursprungsplan: `scripts/data`, `scripts/forest`, `scripts/characters`, `scripts/visual` und
`shaders/` kamen hinzu, weil Datenklassen, Weltdarstellung und Zeichenwerkzeuge klar eigene Verantwortungen sind.
`assets/` ist bewusst fast leer – Grafik entsteht im Code.

## 3. Laufzeit-Komponenten

| Komponente | Typ | Verantwortung |
|---|---|---|
| `Game` | Autoload (Node) | Composition Root: lädt Katalog und Einstellungen, erzeugt/lädt `GameState`, einzige Sim-Schleife, Pause, Reset, Autosave (30 s, beim Schließen/Pausieren), Offline-Fortschritt |
| `GameState` | RefCounted | Komponiert alle Systeme, bietet Spieleraktionen (`chop`, `sell_all_wood`, `upgrade_tool`, `buy_upgrade`), abgeleitete Werte (Schaden, Schlagdauer, Lauftempo, Preis, Nachwuchs), Signale `purchase_succeeded`/`purchase_failed`/`stats_changed`/`level_reward`, `to_dict`/`from_dict` |
| `UpgradeSystem` | RefCounted | Upgrade-Stufen, Angebot (`quote`) für ×1/×10/Max, atomarer Kauf, Multiplikator je Effekt |
| `WorkerSystem` | RefCounted | Arbeiter pro Rolle (Zähler), Angebot/Kauf, Raten, exakte Produktion in geschlossener Form |
| `Purchase` | statisch | Einheitliche Kaufergebnisse für Werkzeuge und Upgrades + deutsche Fehlertexte |
| `SettingsService` | RefCounted | Lautstärken, Vollbild; ConfigFile `user://settings.cfg`; legt Audio-Busse an |
| `BalanceSimulator` | RefCounted | Deterministisches Spielermodell auf echtem `GameState` (Balancing-Tests, Bericht) |
| `ResourceLedger` | RefCounted | Zentrale Ressourcenverwaltung, nie negativ, atomare Mehrfachkosten, Lifetime-Statistik, Signal `changed` |
| `ForestSystem` / `TreeSlot` | RefCounted | Baumplätze, Schaden, Fällen, Nachwachsen, geseedete Artenauswahl |
| `ToolSystem` | RefCounted | Axt-Stufen, Level-Gate, atomarer Kauf |
| `ProgressionSystem` | RefCounted | XP-Kurve `20·L^1.55`, Mehrfach-Level-ups |
| `Market` / `EconomyMath` | RefCounted / statisch | Preise, Verkauf, Kostenformeln (geschlossene Form für Bulk-Käufe) |
| `SaveService` | RefCounted | JSON + SHA-256-Prüfsumme, atomare Writes (tmp → rename), rollierendes Backup |
| `SaveMigrations` | statisch | Versionierte, schrittweise Migration alter Spielstände |
| `OfflineProgress` | statisch | Kappung (8 h), Schutz gegen Uhr-Zurückdrehen, Simulation in 1-s-Schritten |
| `ForestScene` | Node2D | Baut Welt, übersetzt Input in Aktionen und Signale in Effekte |
| `Hud` | CanvasLayer | Setzt UI-Komponenten zusammen, übersetzt Signale in Feedback, Menüfluss (läuft auch in der Pause) |
| `AudioDirector` | Node | Hört auf Simulations- und Szenensignale und spielt synthetisierte Klänge (läuft auch in der Pause) |
| `WorkerCrew` | Node2D | Zeigt bis zu 8 Arbeiter-Figuren passend zur Anzahl; reine Darstellung, Tweens/AnimationPlayer |

## 4. Datenfluss eines Schlags

```
Klick → ForestScene.tree_at() → Lumberjack.request_chop()  (läuft hin, Swing-Queue max. 3)
     → AnimationPlayer "chop" → Method-Track _on_chop_impact → Signal impact
     → ForestScene → GameState.chop(slot) → ForestSystem.damage_tree → ResourceLedger.add
     → Signale (tree_chopped / tree_felled / changed) → TreeView-Animation, Partikel, HUD, Holzstapel
```

## 5. Speicherformat

```json
{ "format": "timber-tycoon-save", "hash": "<sha256(payload)>", "payload": "<JSON-String>" }
```
Payload enthält `version` (aktuell **3**), `ledger`, `progression`, `tools`, `upgrades`, `workers`, `forest`, `stats`,
`last_tick_unix`. `SaveMigrations.migrate()` arbeitet auf einer Kopie und hebt alte Stände schrittweise an
(v1 → v2: leeres `upgrades`, v2 → v3: leeres `workers`); fehlende Version gilt als v1, unbekannte Upgrade-IDs werden ignoriert, Stufen
geklemmt. Einstellungen liegen bewusst getrennt in `user://settings.cfg` – ein Spielstand-Reset behält sie.
Ladefehler (abgeschnitten, manipuliert, kein JSON) → automatischer Fallback auf `.bak`. Unbekannte
Baumarten werden beim Laden sicher neu gepflanzt; Werte werden geklemmt (keine negativen/NaN-Ressourcen).

## 6. Pause und Kaufablauf

* **Pause**: `Game.set_paused(true)` setzt `SceneTree.paused`. Die Simulationsschleife, Autosave-Timer und alle
  pausierbaren Nodes stehen; HUD, Menüs und `AudioDirector` laufen mit `PROCESS_MODE_ALWAYS`. Beim Fortsetzen
  wird `last_tick_unix` neu gesetzt, damit Pausenzeit nicht als Offline-Zeit nachsimuliert wird.
* **Kauf**: UI → `GameState.buy_upgrade(id)` → `UpgradeSystem.check()` → bei Erfolg atomarer Abzug im Ledger,
  Stufe +1, `_apply_stats()` → `purchase_succeeded` + `stats_changed` (Szene passt Lauf-/Schlagtempo an);
  bei Misserfolg `purchase_failed(kind, id, result, detail)` → HUD zeigt `Purchase.message()`. Auch ein Klick auf
  einen gesperrten Knopf geht an die Simulation, damit die Begründung aus einer Quelle kommt.

* **Offline und Tab-Pause**: Jeder Teil der Simulation ist für beliebige Zeitspannen exakt (Nachwuchs-Timer,
  Arbeiter-Produktion in geschlossener Form). `OfflineProgress.apply` ruft deshalb **einmal**
  `simulate(sekunden, offline_factor)` auf. `Game._process` erkennt Frame-Lücken > 5 s (Browser-Tab im
  Hintergrund, App pausiert) und behandelt sie ebenfalls als Offline-Zeit.
* **HUD-Aktualisierung**: Arbeiter ändern den Ledger jeden Frame. Das HUD sammelt Änderungen und zeichnet
  höchstens alle 0,1 s neu; Käufe und Verkäufe aktualisieren sofort.

## 7. Performance-Regeln

* Statische Kunst wird **einmal** in `_draw()` erzeugt und vom Renderer gecacht; `queue_redraw()` nur bei
  Zustandswechsel.
* Wind: ein gemeinsames `ShaderMaterial`; Phase aus der Weltposition → null CPU-Kosten pro Baum.
* Partikel: `CPUParticles2D` (kompatibel mit GL Compatibility/Web), One-Shot, selbstfreigebend.
* Arbeiter werden **nicht** als einzelne simulierte Nodes modelliert: Produktion = Rate × Anzahl (~2 µs pro
  Frame bei 453 Arbeitern), die Szene zeigt höchstens 8 animierte Figuren.
* Offline-Fortschritt: ein Aufruf, O(1) – 8 h in ~11 µs (vorher 28 800 Schritte).

## 8. Architekturentscheidungen (ADR-Kurzform)

| # | Entscheidung | Begründung |
|---|---|---|
| 1 | GL Compatibility statt Forward+ | Ein Renderpfad für PC, Web und Mobile; 2D braucht kein Vulkan |
| 2 | Simulation als RefCounted statt Nodes | Headless testbar, keine Szenenabhängigkeit, deterministisch |
| 3 | Ein Autoload (`Game`) statt vieler Manager | Vermeidet God-Klassen und versteckte globale Abhängigkeiten |
| 4 | Explizites `ContentCatalog` statt Ordner-Scan | Export-sicher (keine `.remap`-Probleme), Fehler beim Laden sichtbar |
| 5 | JSON + Hash statt `store_var` | Lesbar, versionierbar, migrierbar, Korruption erkennbar |
| 6 | Prozedurale Grafik statt Bilddateien | 0 € Budget, verlustfrei skalierbar, Stil zentral steuerbar (Palette) |
| 7 | Animationen werden im Code erzeugt (AnimationPlayer) | Präzise Timing-Kontrolle inkl. Method-Track für den Treffermoment |
| 8 | Eigenes Mini-Testframework statt GUT | Keine externe Abhängigkeit, läuft in CI mit nacktem Godot-Binary |
| 9 | Upgrade-Effekte als Enum + Multiplikator statt Skript pro Upgrade | Neue Upgrades ohne Code; Effekte bleiben testbar und begrenzt |
| 10 | Kaufergebnis als Enum (`Purchase.Result`) statt bool | UI kann Gründe anzeigen, ohne Regeln zu duplizieren |
| 11 | Pause über `SceneTree.paused` statt eigener Flags pro System | Ein Schalter hält Simulation, Tweens und Timer zuverlässig an |
| 12 | Audio synthetisiert statt Audiodateien | 0 € Budget, keine Lizenzfragen, winzige Repo-Größe |
| 13 | Einstellungen getrennt vom Spielstand | Reset löscht Fortschritt, nicht die Lautstärke; anderes Format (ConfigFile) |
| 14 | Balancing per Simulator auf echtem `GameState` | Reproduzierbar, in CI testbar, keine Parallel-Formeln |
| 15 | Arbeiter als Zähler × Rate mit geschlossener Form | Konstante Kosten pro Tick, exakter Offline-Fortschritt, kein Schrittfehler |
| 16 | Engpass min(Fällkraft, Nachwuchs) statt verbrauchter Baum-Slots | Eigener Wald des Spielers bleibt unberührt; Förster bekommen eine klare Aufgabe |
| 17 | Arbeiter geben keine XP | Level bleiben an aktives Spiel gebunden und schalten Arbeiter frei |
| 18 | Web-Build Single-Threaded | Läuft ohne COOP/COEP-Header auf jedem statischen Hoster |

## 9. Tests & Werkzeuge

* `tools/run_tests.sh` – Import-Prüfung + Unit- und Integrationstests headless (`tests/test_*.gd`).
* `tests/run_tests.gd` registriert einen eigenen `Logger` (`OS.add_logger`): **jeder Engine- oder Skriptfehler
  während eines Tests lässt den Test scheitern**, ebenso ein nicht ladbares Testskript; globales Timeout 600 s.
* `tools/check_import.sh` – importiert das Projekt und scheitert bei Exit-Code ≠ 0 **oder** Fehlern im Log
  (Godots `--import` endet auch bei Skriptfehlern mit 0).
* `tools/build_catalog.gd` – regeneriert `resources/catalog.tres` deterministisch nach neuen Inhalten.
* `tools/balance_report.gd` – Balancing-Bericht als Markdown (siehe [BALANCING.md](BALANCING.md)).
* `tools/capture_screenshots.sh` – rendert 11 QA-Szenen unter Xvfb (inkl. Werkstatt, Pause, Einstellungen, Arbeiter, Willkommen zurück).
* `tools/export_web.sh` / `tools/measure_web.js` – Web-Export und Messung in Chromium ([WEB_BUILD.md](WEB_BUILD.md)).
* CI (`.github/workflows/tests.yml`): Job `test` – Godot laden (`curl -f`), Import prüfen, Katalog auf Aktualität
  prüfen (`git diff --exit-code`), Tests, Balancing-Bericht als Artefakt. Job `web-export` – Vorlagen (gecacht),
  Web-Export, Start in Chromium ohne Konsolenfehler, Build als Artefakt.
