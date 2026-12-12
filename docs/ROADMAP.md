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

## Phase 3 – Core Gameplay 🔄 (nächster Schritt)
- ✅ Holzfällen, Ressourcen, Verkauf, Werkzeuge, XP, Spielstand (Basis aus Prototyp)
- ⬜ Upgrade-System (datengetrieben): Schärfe, Ausdauer, Holzpreis, Fällgeschwindigkeit
- ⬜ Einstellungen (Lautstärke, Vollbild, Spielstand zurücksetzen) und Pause-Menü
- ⬜ Erste Sounds (prozedural/synthetisiert, lizenzfrei)
- ⬜ Balancing-Pass der ersten 15 Minuten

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
| Web-Export | Gerendert, aber noch nicht gebaut/gemessen | Export-Preset + Messung in Phase 3 |
| Offline-Schritte | 1-s-Ticks skalieren nicht mit vielen Systemen | Geschlossene Formeln für konstante Raten (Phase 4) |
| Klick-Ziel auf Mobile | Trefferflächen evtl. zu klein | Touch-Test, ggf. größere Hitboxen |
