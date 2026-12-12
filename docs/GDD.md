# Timber Tycoon – Game Design Document

> Stand: v0.1 (Phase 1/2) · Studio: Grimoire Interactive · Engine: Godot 4.8 · Sprache: GDScript

## 1. High Concept

Ein Idle-Incremental-Management-Spiel: Der Spieler beginnt als einfacher Holzfäller mit einer rostigen Axt vor
einer kleinen Hütte und baut über Werkzeuge, Arbeiter, Sägewerke, Forschung und neue Waldregionen ein
Holzindustrie-Imperium auf. **Fortschritt ist immer auch in der Spielwelt sichtbar** – der Holzstapel wächst,
Gebäude entstehen, der gemütliche Wald wird schrittweise zum industriellen Forstbetrieb.

| Eckdaten | |
|---|---|
| Genre | Idle Incremental / Management / Tycoon |
| Modus | Singleplayer |
| Plattform | PC (primär), Web und Mobile (perspektivisch) |
| Stil | Stylized 2D Cartoon / Vector Art, vollständig prozedural |
| Monetarisierung | optional kosmetisch, **kein Pay-to-Win** |
| Budget | 0 € – keine externen Assets, keine KI-Assetgeneratoren |

## 2. Design-Säulen

1. **Sichtbarer Fortschritt** – jede wichtige Zahl hat eine Entsprechung in der Welt.
2. **Zugänglich starten, langfristig tief** – die erste Minute braucht keine Erklärung, nach Stunden entstehen
   Optimierungsentscheidungen.
3. **Respekt vor der Zeit des Spielers** – Offline-Fortschritt, keine Zwangs-Wartezeiten, keine Dark Patterns.
4. **Qualität vor Umfang** – lieber wenige Systeme, die sich gut anfühlen.

## 3. Gameplay-Ebenen

| Ebene | Inhalt | Phase |
|---|---|---|
| **Micro** | Bäume anklicken/halten, Werkzeuge verbessern, seltene Baumarten | 2–3 |
| **Meso** | Arbeiter, Spezialisierungen, Sägewerk, Produktionsketten | 4–5 |
| **Macro** | Regionen, Forschung, Prestige | 6 |

### Core Loop (Prototyp)
`Baum anklicken → Holzfäller läuft hin und schlägt zu → Baum fällt → Holz + XP → Holz verkaufen → bessere Axt → schneller fällen`
Gefällte Bäume wachsen nach (Stumpf → Setzling → Baum).

### Erweiterter Loop (Zielbild)
`Holz → (Sägewerk) Bretter → (Werkstatt) Möbel/Bauholz → Geld → Arbeiter/Gebäude → mehr Holz` plus
`Forschungspunkte → Technologien`, `Prestige → dauerhafte Multiplikatoren`.

## 4. Ressourcen

| Ressource | Quelle | Verwendung | Status |
|---|---|---|---|
| Holz | Bäume fällen, Arbeiter | Verkauf, Verarbeitung | ✅ |
| Münzen (Geld) | Verkauf | Werkzeuge, Arbeiter, Gebäude | ✅ |
| Erfahrung (XP) | Fällen | Level → Freischaltungen | ✅ |
| Baumsetzlinge | seltene Drops, Baumschule | Wald gezielt bepflanzen | geplant (P4) |
| Forschungspunkte | Försterei | Technologie-Baum | geplant (P6) |
| Prestige („Goldene Eicheln“) | Neustart | permanente Boni | geplant (P6) |

## 5. Inhalte im Prototyp

**Baumarten** (`resources/trees/*.tres`)

| Art | HP | Holz | XP | Nachwuchs | Charakter |
|---|---|---|---|---|---|
| Birke | 3 | 2 | 1 | 8 s | schlank, hell, schneller Einstieg |
| Kiefer | 5 | 4 | 2 | 12 s | hoch, Nadeln, solider Ertrag |
| Eiche | 8 | 7 | 4 | 18 s | mächtig, knorrig, viel Holz |

**Äxte** (`resources/tools/*.tres`): Rostige Axt (1) → Eisenaxt (2, 25 Münzen) → Stahlaxt (4, 150, Lvl 3) →
Goldene Prunkaxt (8, 900, Lvl 5).

## 6. Bewusst verschoben / gestrichen

* **Klick-Kombos / kritische Treffer**: erst sinnvoll, wenn Arbeiter das manuelle Fällen relativieren (P4).
* **Wetter/Jahreszeiten**: hoher Grafikaufwand, geringer Spielwert für den Start – frühestens Phase 7.
* **Zufällige Events mit Popups**: unterbrechen den Idle-Charakter; wenn überhaupt, als optionale Weltobjekte.

Siehe auch: [GAMEPLAY_SYSTEMS.md](GAMEPLAY_SYSTEMS.md), [PROGRESSION_DESIGN.md](PROGRESSION_DESIGN.md),
[VISUAL_DIRECTION.md](VISUAL_DIRECTION.md), [ROADMAP.md](ROADMAP.md).
