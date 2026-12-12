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

## Phase 4 – Automation ✅ (Kern)
- ✅ Arbeiter (Holzfäller-Gehilfe, Förster, Holzträger) als Rate × Anzahl, datengetrieben
- ✅ Natürlicher Engpass: Gehilfen fällen nie mehr, als der Hinterwald nachwächst
- ✅ Arbeiterverbesserungen: Werkzeugschuppen, Baumschule, Ochsenkarren
- ✅ Automatischer Verkauf durch Holzträger
- ✅ Offline-Ertrag mit Faktor (50 %) und Upgrade „Nachtwache“ (bis 100 %), exakt in einem Schritt
- ✅ Nachholen nach Tab-/App-Pause (Browser-Tab im Hintergrund, Mobile)
- ✅ Mehrfachkauf ×1 / ×10 / Max für Upgrades und Arbeiter
- ✅ Sichtbare Arbeiter in der Szene, Betriebs-Panel mit Engpass-Hinweis
- ✅ Spielstand v3 mit Migration v2 → v3
- ✅ Balancing der ersten Stunde, Web-Build mit CI-Export und Messung ([WEB_BUILD.md](WEB_BUILD.md))
- ⬜ Spezialisierungen von Arbeitern (verschoben: braucht mehr Rollen, sinnvoll mit dem Sägewerk in Phase 5)
- ⬜ Setzlinge als eigene Ressource (verschoben: die Baumschule deckt den Nachwuchs vorerst als Upgrade ab)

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
| Passiver Anteil nach 60 min 83–88 % | Eigenes Fällen verliert an Gewicht | Prestige-Design (Phase 6) |
| Komfort-Gewicht im Balancing-Modell | Wert von Trägern/Nachtwache ist angenommen | Spieltests |
| Standardschrift von Godot | Wirkt weniger „cartoonig“ | OFL-Schrift (z. B. rund, verspielt) prüfen – Entscheidung mit Studio |
| Web-Build | 9,3 MB gzip (Engine), FPS nur mit Software-Rendering gemessen | Messung auf echten Geräten (Phase 7) |
| Audio nur synthetisch | Klang wirkt einfach; Musik ist eine 8-Takt-Schleife | Sounddesign-Pass in Phase 7 |
| Klick-Ziel auf Mobile | Trefferflächen evtl. zu klein | Touch-Test, ggf. größere Hitboxen |
