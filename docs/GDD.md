# Timber Tycoon – Game Design Document

> Stand: v0.3 (Phase 4) · Studio: Grimoire Interactive · Engine: Godot 4.8 · Sprache: GDScript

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

### Core Loop (Phase 4)
`Baum anklicken → Holzfäller läuft hin und schlägt zu → Baum fällt → Holz + XP → Holz verkaufen → Axt oder Werkstatt-Upgrade kaufen → schneller fällen, mehr verdienen`

Ab Level 4 kommt der **Betrieb** dazu: `Münzen → Gehilfen / Förster / Träger → Holz und Münzen pro Sekunde (auch offline) → mehr Arbeiter und Betriebs-Upgrades`. Das eigene Fällen bringt XP und Level, die Arbeiter freischalten.
Gefällte Bäume wachsen nach (Stumpf → Setzling → Baum).

### Erweiterter Loop (Zielbild)
`Holz → (Sägewerk) Bretter → (Werkstatt) Möbel/Bauholz → Geld → Arbeiter/Gebäude → mehr Holz` plus
`Forschungspunkte → Technologien`, `Prestige → dauerhafte Multiplikatoren`.

## 4. Ressourcen

| Ressource | Quelle | Verwendung | Status |
|---|---|---|---|
| Holz | Bäume fällen, Gehilfen | Verkauf (von Hand oder durch Träger), Verarbeitung | ✅ |
| Münzen (Geld) | Verkauf | Werkzeuge, Upgrades, Arbeiter, Gebäude | ✅ |
| Erfahrung (XP) | Fällen | Level → Freischaltungen | ✅ |
| Baumsetzlinge | seltene Drops, Baumschule | Wald gezielt bepflanzen | geplant (P4) |
| Forschungspunkte | Försterei | Technologie-Baum | geplant (P6) |
| Prestige („Goldene Eicheln“) | Neustart | permanente Boni | geplant (P6) |

## 5. Inhalte (Stand Phase 3)

**Baumarten** (`resources/trees/*.tres`)

| Art | HP | Holz | XP | Nachwuchs | Charakter |
|---|---|---|---|---|---|
| Birke | 3 | 2 | 1 | 6 s | schlank, hell, schneller Einstieg |
| Kiefer | 5 | 4 | 2 | 9 s | hoch, Nadeln, solider Ertrag |
| Eiche | 8 | 7 | 4 | 13 s | mächtig, knorrig, viel Holz |

**Äxte** (`resources/tools/*.tres`): Rostige Axt (1) → Eisenaxt (2, 25 Münzen) → Stahlaxt (4, 150, Lvl 3) →
Goldene Prunkaxt (8, 450, Lvl 4) → Doppelaxt (16, 2 500, Lvl 7) → Titanaxt (32, 12 000, Lvl 10).

**Werkstatt-Upgrades** (`resources/upgrades/*.tres`, Details in [GAMEPLAY_SYSTEMS.md](GAMEPLAY_SYSTEMS.md)):

| Upgrade | Wirkung | Warum |
|---|---|---|
| Axtschärfe | +25 % Schaden je Stufe | feiner Fortschritt zwischen den großen Axtsprüngen |
| Ausdauer | +15 % Lauftempo | weniger Laufweg, spürbar in der Animation |
| Holzhandel | +20 % Holzpreis | zweite Achse neben dem Fällen: mehr Geld pro Holz |
| Fällgeschwindigkeit | +10 % Schlagtempo | die Hack-Animation wird sichtbar schneller |
| Aufforstung | +25 % Nachwuchstempo | eingeführt im Balancing-Pass: ohne sie wartete der Spieler 39 % der Zeit auf Bäume |

Kaufknöpfe sind gesperrt, solange Münzen oder Level fehlen; ein Klick darauf erklärt den Grund
(„Dir fehlen noch 12 Münzen.“, „Erfordert Holzfäller-Level 3.“). Jedes Level-up schenkt `5 × Level` Münzen.

**Arbeiter** (`resources/workers/*.tres`): Holzfäller-Gehilfe (fällt im Hinterwald, ab Level 4), Förster
(lässt den Hinterwald schneller nachwachsen, ab Level 5), Holzträger (verkauft Holz automatisch, ab Level 5).
Gehilfen fällen nie mehr, als nachwächst – wer nur Gehilfen einstellt, sieht den Hinweis auf Förster.
Offline arbeiten sie mit 50 % weiter, mit der Nachtwache bis 100 %. Details: [GAMEPLAY_SYSTEMS.md](GAMEPLAY_SYSTEMS.md).

**Komfort**: Mehrfachkauf ×1 / ×10 / Max, Pause-Menü (`Esc`), Einstellungen (Lautstärke Master/Musik/Effekte, Vollbild, Spielstand
zurücksetzen mit Sicherheitsabfrage), prozedurale Sounds und Musik.

## 6. Bewusst verschoben / gestrichen

* **Klick-Kombos / kritische Treffer**: Kandidat, um aktives Fällen neben den Arbeitern aufzuwerten (offen).
* **Arbeiter-Spezialisierungen, Setzlinge als Ressource**: auf Phase 5 verschoben (siehe Roadmap).
* **Wetter/Jahreszeiten**: hoher Grafikaufwand, geringer Spielwert für den Start – frühestens Phase 7.
* **Zufällige Events mit Popups**: unterbrechen den Idle-Charakter; wenn überhaupt, als optionale Weltobjekte.

Siehe auch: [GAMEPLAY_SYSTEMS.md](GAMEPLAY_SYSTEMS.md), [PROGRESSION_DESIGN.md](PROGRESSION_DESIGN.md),
[VISUAL_DIRECTION.md](VISUAL_DIRECTION.md), [ROADMAP.md](ROADMAP.md).
