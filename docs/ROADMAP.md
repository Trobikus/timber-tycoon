# Roadmap

Legende: ✅ erledigt · 🔄 in Arbeit · ⬜ offen

## Phase 1 – Project Foundation ✅
- ✅ Umgebung geprüft (Ubuntu 24.04, Git 2.43, Godot 4.8 headless, GitHub-Zugang)
- ✅ Öffentliches Repository `timber-tycoon`
- ✅ Godot-Projekt (GL Compatibility, 1920×1080, Stretch `canvas_items`/`expand`)
- ✅ Dokumentation (GDD, Architektur, Systeme, Progression, Visual, Roadmap)
- ✅ Kernsysteme: Ledger, Economy, Forest, Tools, Progression, Save, Offline
- ✅ Test-Runner + CI-Workflow

## Phase 2 – Visual Prototype ✅
- ✅ Waldszene mit Himmel, Sonne, Wolken, Vögeln, 4 Parallax-Ebenen, Wiese, Pfad, Hütte mit Rauch
- ✅ Stilisierter Holzfäller mit Lauf-, Idle- und Hack-Animation
- ✅ Drei Baumarten (Birke, Kiefer, Eiche) mit Wind
- ✅ Fallende Bäume, Staub, Späne, Blätter, Holzscheite
- ✅ Waldregeneration (Stumpf → Setzling → Baum)
- ✅ HUD: Ressourcen, Level/XP, Holzhandel, Werkzeug, Hinweise, Level-up-Banner, Willkommen-zurück
- ✅ Screenshot-QA

## Phase 3 – Core Gameplay ✅
- ✅ Holzfällen, Ressourcen, Verkauf, Werkzeuge, XP, Spielstand (Basis aus Prototyp)
- ✅ Upgrade-System (datengetrieben): Axtschärfe, Ausdauer, Holzhandel, Fällgeschwindigkeit + Aufforstung
- ✅ Werkstatt-HUD mit Stufe, Kosten, Effekt-Vorschau, gesperrten Kaufknöpfen und Feedback
- ✅ Zwei weitere Axtstufen (Doppelaxt, Titanaxt), Münzbelohnung pro Level
- ✅ Spielstand v2 mit Migration v1 → v2
- ✅ Einstellungen (Master/Musik/Effekte, Vollbild, Spielstand zurücksetzen mit Abfrage), persistent
- ✅ Pause-Menü (Simulation steht wirklich still)
- ✅ Prozedurale Sounds und Musik (selbst synthetisiert, keine fremden Dateien)
- ✅ Balancing-Pass der ersten 15 Minuten mit reproduzierbarem Simulator ([BALANCING.md](BALANCING.md))
- ✅ CI: Importfehler und Laufzeit-Skriptfehler lassen den Build scheitern; Katalog-Prüfung; Balancing-Bericht

## Phase 4 – Automation
- ⬜ Arbeiter (Holzfäller, Träger, Förster) als Rate × Anzahl
- ⬜ Arbeiterverbesserungen, Spezialisierung
- ⬜ Automatische Produktion, Setzlinge, Baumschule
- ⬜ Offline-Ertrag mit Faktor und Upgrade

## Phase 5 – Economy
- ⬜ Sägewerk, Bretterproduktion, Puffer/Lager
- ⬜ Weitere Kette (z. B. Möbelwerkstatt), Gebäudeverbesserungen
- ⬜ Wirtschaftliche Skalierung, große Zahlen

## Phase 6 – Long-Term Progression
- ⬜ Weitere Regionen, Forschung, Spezialisierungen, Prestige, erweiterte Automatisierung

## Phase 7 – Polish & QA
- ⬜ Visuelle Überarbeitung, Sounddesign, Balancing, Performance (Web/Mobile-Builds), Release-Vorbereitung

## Technische Schulden / Risiken
| Thema | Risiko | Maßnahme |
|---|---|---|
| Standardschrift von Godot | Wirkt weniger „cartoonig“ | OFL-Schrift (z. B. rund, verspielt) prüfen – Entscheidung mit Studio |
| Web-Export | Gerendert, aber noch nicht gebaut/gemessen | Export-Preset + Messung in Phase 4 |
| Fortschrittslücke ab ~20 min | Spieler wartet bis zu 8 min auf die nächste Axt | Arbeiter/Automation (Phase 4) |
| Audio nur synthetisch | Klang wirkt einfach; Musik ist eine 8-Takt-Schleife | Sounddesign-Pass in Phase 7 |
| Kein Bulk-Kauf in der Werkstatt | Viele Klicks im späteren Spiel | ×10/Max-Kauf mit `EconomyMath.bulk_cost` (Phase 4) |
| Offline-Schritte | 1-s-Ticks skalieren nicht mit vielen Systemen | Geschlossene Formeln für konstante Raten (Phase 4) |
| Klick-Ziel auf Mobile | Trefferflächen evtl. zu klein | Touch-Test, ggf. größere Hitboxen |
