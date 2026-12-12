# Gameplay-Systeme

Status: ✅ implementiert & getestet · 🟡 vorbereitet · ⬜ geplant

| # | System | Status | Ort | Kern |
|---|---|---|---|---|
| 1 | Tree System | ✅ | `data/tree_species.gd`, `systems/tree_slot.gd` | Art-Daten, HP, Ertrag, Nachwuchszeit, Kunstparameter |
| 2 | Forest System | ✅ | `systems/forest_system.gd` | Plätze, Schaden, Fällen, Nachwachsen, geseedete Artenwahl, Level-Freischaltung |
| 3 | Resource System | ✅ | `core/resource_ledger.gd` | Zentrale Mengen, atomare Kosten, Lifetime-Werte |
| 4 | Tool System | ✅ | `gameplay/tool_system.gd` | Axt-Stufen mit Preis und Level-Gate |
| 5 | Worker System | ⬜ P4 | `resources/workers/` | Rollen (Holzfäller, Träger, Förster), Rate × Anzahl |
| 6 | Economy System | ✅ Basis | `economy/` | Preise, Verkauf, Kostenkurven, Zahlformat |
| 7 | Production System | ⬜ P5 | – | Rezepte: Eingang → Ausgang pro Sekunde, Puffer |
| 8 | Upgrade System | ⬜ P3 | `resources/upgrades/` | Datengetriebene Multiplikatoren |
| 9 | Research System | ⬜ P6 | – | Technologiebaum mit Forschungspunkten |
| 10 | Progression System | ✅ Basis | `progression/` | XP-Kurve, Level-ups |
| 11 | Prestige System | ⬜ P6 | – | Neustart gegen permanente Boni |
| 12 | Offline Progression | ✅ | `systems/offline_progress.gd` | Gekappt, manipulationssicher, deterministisch |
| 13 | Save System | ✅ | `core/save_service.gd` | Atomar, Prüfsumme, Backup, Migrationen |

## Regeln für neue Systeme

1. Ein System ist eine `RefCounted`-Klasse mit klarer Zuständigkeit und `to_dict()`/`from_dict()`.
2. Es wird in `GameState` komponiert; zeitabhängige Logik hängt an `GameState.simulate(delta)`.
3. Kommunikation nach außen nur über Signale; keine Node-Referenzen in der Simulation.
4. Konfigurierbare Werte gehören in eine Resource-Klasse unter `scripts/data/` und `.tres` unter `resources/`.
5. Kein Merge ohne Tests für Formeln, Kanten­fälle (0, negativ, NaN) und Save-Roundtrip.

## Geplante Arbeiter-Mechanik (Entwurf, Phase 4)

* Arbeiter haben **keine eigene Prozessschleife**. `WorkerSystem.tick(delta)` berechnet
  `Σ Rate(rolle, stufe) × Anzahl × Multiplikatoren` und schreibt einmal in den Ledger.
* Holzfäller-Arbeiter „verbrauchen“ stehende Bäume: Ertrag ist durch die Nachwuchsrate des Waldes begrenzt
  → natürlicher Engpass, der Förster/Setzlinge sinnvoll macht.
* Darstellung: bis zu N animierte Figuren, die zufällige Bäume bearbeiten; die Zahl ist rein kosmetisch.
