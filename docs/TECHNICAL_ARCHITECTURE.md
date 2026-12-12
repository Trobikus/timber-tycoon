# Technische Architektur (verbindlich)

> Stand: v0.1 · Godot 4.8 · Renderer: GL Compatibility (PC, Web, Mobile mit einem Pfad)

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
  core/                  Game (Autoload), GameState, ResourceLedger, SaveService, Migrationen, IDs
  data/                  Resource-Klassen: TreeSpecies, ToolDefinition, ContentCatalog
  systems/               ForestSystem, TreeSlot, OfflineProgress
  gameplay/              ToolSystem (später Worker-, Upgrade-Systeme)
  economy/               EconomyMath (reine Formeln), Market
  progression/           ProgressionSystem (XP/Level; später Forschung, Prestige)
  forest/                Darstellung der Waldszene (TreeView, TreeArt, Landschaft, FX, Hütte …)
  characters/            Lumberjack (Vektor-Rig + generierte Animationen)
  visual/                Palette, DrawUtils, DrawNode, TextureFactory
  ui/                    HUD, ThemeFactory, Icons, CounterLabel
shaders/                 wind_sway, sky
resources/               trees/, tools/, catalog.tres (+ workers/, buildings/, upgrades/ vorbereitet)
scenes/                  main/, forest/, characters/, ui/ (buildings/ vorbereitet)
tests/                   Test-Runner, Framework, Unit- und Integrationstests
tools/                   Katalog-Generator, Screenshot-Renderer, Shell-Wrapper
docs/                    Design- und Technikdokumentation, Screenshots
```

Abweichung vom Ursprungsplan: `scripts/data`, `scripts/forest`, `scripts/characters`, `scripts/visual` und
`shaders/` kamen hinzu, weil Datenklassen, Weltdarstellung und Zeichenwerkzeuge klar eigene Verantwortungen sind.
`assets/` ist bewusst fast leer – Grafik entsteht im Code.

## 3. Laufzeit-Komponenten

| Komponente | Typ | Verantwortung |
|---|---|---|
| `Game` | Autoload (Node) | Composition Root: lädt Katalog, erzeugt/lädt `GameState`, einzige Sim-Schleife, Autosave (30 s, beim Schließen/Pausieren), Offline-Fortschritt |
| `GameState` | RefCounted | Komponiert alle Systeme, bietet Spieleraktionen (`chop`, `sell_all_wood`, `upgrade_tool`), `to_dict`/`from_dict` |
| `ResourceLedger` | RefCounted | Zentrale Ressourcenverwaltung, nie negativ, atomare Mehrfachkosten, Lifetime-Statistik, Signal `changed` |
| `ForestSystem` / `TreeSlot` | RefCounted | Baumplätze, Schaden, Fällen, Nachwachsen, geseedete Artenauswahl |
| `ToolSystem` | RefCounted | Axt-Stufen, Level-Gate, atomarer Kauf |
| `ProgressionSystem` | RefCounted | XP-Kurve `20·L^1.55`, Mehrfach-Level-ups |
| `Market` / `EconomyMath` | RefCounted / statisch | Preise, Verkauf, Kostenformeln (geschlossene Form für Bulk-Käufe) |
| `SaveService` | RefCounted | JSON + SHA-256-Prüfsumme, atomare Writes (tmp → rename), rollierendes Backup |
| `SaveMigrations` | statisch | Versionierte, schrittweise Migration alter Spielstände |
| `OfflineProgress` | statisch | Kappung (8 h), Schutz gegen Uhr-Zurückdrehen, Simulation in 1-s-Schritten |
| `ForestScene` | Node2D | Baut Welt, übersetzt Input in Aktionen und Signale in Effekte |
| `Hud` | CanvasLayer | UI, liest Zustand, ruft Aktionen |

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
Payload enthält `version`, `ledger`, `progression`, `tools`, `forest`, `stats`, `last_tick_unix`.
Ladefehler (abgeschnitten, manipuliert, kein JSON) → automatischer Fallback auf `.bak`. Unbekannte
Baumarten werden beim Laden sicher neu gepflanzt; Werte werden geklemmt (keine negativen/NaN-Ressourcen).

## 6. Performance-Regeln

* Statische Kunst wird **einmal** in `_draw()` erzeugt und vom Renderer gecacht; `queue_redraw()` nur bei
  Zustandswechsel.
* Wind: ein gemeinsames `ShaderMaterial`; Phase aus der Weltposition → null CPU-Kosten pro Baum.
* Partikel: `CPUParticles2D` (kompatibel mit GL Compatibility/Web), One-Shot, selbstfreigebend.
* Arbeiter (Phase 4) werden **nicht** als einzelne simulierte Nodes modelliert: Produktion = Rate × Anzahl,
  Darstellung zeigt nur eine begrenzte Zahl animierter Figuren.
* Offline-Fortschritt: aktuell 1-s-Schritte (8 h = 28 800 Ticks, < 50 ms). Sobald Produktionsraten existieren,
  werden konstante Raten in geschlossener Form berechnet und nur ereignisbehaftete Teile schrittweise.

## 7. Architekturentscheidungen (ADR-Kurzform)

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

## 8. Tests & Werkzeuge

* `tools/run_tests.sh` – Unit- und Integrationstests headless (`tests/test_*.gd`).
* `tools/capture_screenshots.sh` – rendert den Prototyp unter Xvfb und schreibt `docs/screenshots/*.png`.
* `tools/build_catalog.gd` – regeneriert `resources/catalog.tres` nach neuen Inhalten.
* CI: `.github/workflows/tests.yml` lädt Godot 4.8 und führt alle Tests aus.
