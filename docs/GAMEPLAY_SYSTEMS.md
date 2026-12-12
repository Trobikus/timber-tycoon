# Gameplay-Systeme

Status: ✅ implementiert & getestet · 🟡 vorbereitet · ⬜ geplant

| # | System | Status | Ort | Kern |
|---|---|---|---|---|
| 1 | Tree System | ✅ | `data/tree_species.gd`, `systems/tree_slot.gd` | Art-Daten, HP, Ertrag, Nachwuchszeit, Kunstparameter |
| 2 | Forest System | ✅ | `systems/forest_system.gd` | Plätze, Schaden, Fällen, Nachwachsen, geseedete Artenwahl, Level-Freischaltung |
| 3 | Resource System | ✅ | `core/resource_ledger.gd` | Zentrale Mengen, atomare Kosten, Lifetime-Werte |
| 4 | Tool System | ✅ | `gameplay/tool_system.gd` | Axt-Stufen mit Preis und Level-Gate |
| 5 | Worker System | ⬜ P4 | `resources/workers/` | Rollen (Holzfäller, Träger, Förster), Rate × Anzahl |
| 6 | Economy System | ✅ Basis | `economy/` | Preise, Preis-Multiplikator (Holzhandel), Verkauf, Kostenkurven, Zahlformat, Balancing-Simulator |
| 7 | Production System | ⬜ P5 | – | Rezepte: Eingang → Ausgang pro Sekunde, Puffer |
| 8 | Upgrade System | ✅ | `data/upgrade_definition.gd`, `gameplay/upgrade_system.gd`, `resources/upgrades/` | 5 datengetriebene Upgrades mit Stufen, Kostenkurve, Level-Anforderung, multiplikativen Effekten |
| 9 | Research System | ⬜ P6 | – | Technologiebaum mit Forschungspunkten |
| 10 | Progression System | ✅ Basis | `progression/` | XP-Kurve, Level-ups, Münzbelohnung pro Level |
| 11 | Prestige System | ⬜ P6 | – | Neustart gegen permanente Boni |
| 12 | Offline Progression | ✅ | `systems/offline_progress.gd` | Gekappt, manipulationssicher, deterministisch |
| 13 | Save System | ✅ | `core/save_service.gd`, `core/save_migrations.gd` | Atomar, Prüfsumme, Backup, Format v2 mit Migration v1 → v2 |
| 14 | Settings | ✅ | `core/settings_service.gd` | Master/Musik/Effekte, Vollbild, persistent in `user://settings.cfg` |
| 15 | Pause | ✅ | `core/game.gd` | Hält Simulation, Autosave-Uhr und Szenen-Animationen an; Pausenzeit zählt nicht als Offline-Zeit |
| 16 | Audio | ✅ | `audio/` | Prozedural synthetisierte Effekte und Musik, an Simulationssignale gebunden |

## Upgrade-System (Phase 3)

* **Daten**: Jedes Upgrade ist eine `UpgradeDefinition` (`resources/upgrades/*.tres`): Effekt, Effekt pro Stufe,
  Maximalstufe, Grundkosten, Kostenwachstum, Level-Anforderung (Basis + Schrittweite pro Stufe), Anzeige-Label,
  Sortierung. Ein neues Upgrade braucht **keinen Code**, nur eine `.tres` und `tools/build_catalog.gd`.
* **Simulation**: `UpgradeSystem` hält nur Stufen (`id → level`). `check(id, coins, level)` liefert ein
  `Purchase.Result` (OK, zu wenig Münzen, Level zu niedrig, Maximalstufe, unbekannt), `buy()` ist atomar.
  `multiplier(effect)` multipliziert alle Upgrades mit diesem Effekt.
* **Wirkung**: `GameState` leitet daraus abgeleitete Werte ab – `damage_per_hit()`, `swing_seconds()`,
  `move_speed()`, `wood_price()`, `regrowth_multiplier()` – und meldet Änderungen per `stats_changed`.
* **Darstellung**: Die Werkstatt (`ui/upgrade_panel.gd`) baut ihre Zeilen aus `state.upgrades.definitions()`;
  Texte für Fehlschläge kommen aus `Purchase.message()`. In der UI stehen keine Upgrade-Daten.

| Upgrade | Wirkung je Stufe | Max | Grundkosten | Wachstum | Level ab |
|---|---|---|---|---|---|
| Axtschärfe | +25 % Schaden | 25 | 12 | ×1,42 | 1 (+1 je 2,5 Stufen) |
| Ausdauer | +15 % Lauftempo | 10 | 10 | ×1,50 | 1 (+1 je 2 Stufen) |
| Holzhandel | +20 % Holzpreis | 25 | 30 | ×1,45 | 2 (+1 je 2,5 Stufen) |
| Fällgeschwindigkeit | +10 % Schlagtempo | 15 | 25 | ×1,55 | 2 (+1 je 2 Stufen) |
| Aufforstung | +25 % Nachwuchstempo | 20 | 20 | ×1,45 | 2 (+1 je 2,5 Stufen) |

## Einstellungen, Pause, Audio (Phase 3)

* **Einstellungen** werden sofort angewendet und gespeichert (`SettingsService`, ConfigFile). Lautstärken
  steuern die Busse `Master`, `Music`, `SFX` (im Code erzeugt); 0 schaltet stumm.
* **Pause** (`Esc` oder Pause-Knopf): `Game.set_paused()` setzt `SceneTree.paused`; dadurch laufen weder
  `GameState.simulate()` noch Autosave-Timer noch Szenen-Tweens. HUD, Menüs und Audio laufen mit
  `PROCESS_MODE_ALWAYS` weiter. Menü: Fortsetzen, Einstellungen, Spielstand zurücksetzen (mit Sicherheitsabfrage),
  Beenden (speichert vorher; im Web ausgeblendet).
* **Audio**: `SoundSynth` erzeugt Axthieb, Knarzen, Aufprall, Holz einsammeln, Verkauf, Upgrade, Level-up,
  Klick und Fehler als `AudioStreamWAV`; `MusicComposer` erzeugt eine 8-taktige Loop-Musik im Hintergrund-Thread.
  `AudioDirector` hört nur auf Signale – die Simulation weiß nichts von Audio.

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
