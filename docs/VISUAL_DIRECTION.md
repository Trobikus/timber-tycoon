# Visual Direction

## Stil

**Stylized 2D Cartoon / Vector Art** mit einheitlicher, warmer Outline (`Palette.OUTLINE`), flacher
Cel-Schattierung (3 Töne pro Material: dunkel, mittel, Highlight oben links) und weichen, runden Formen.
Atmosphäre: zu Beginn freundlich, sonnig, gemütlich – mit wachsendem Unternehmen zunehmend industriell.

## Technik

Alle Grafiken entstehen **im Code** – keine Bilddateien, keine externen Pakete, keine KI-Generatoren.

| Element | Technik |
|---|---|
| Himmel, Sonne | `shaders/sky.gdshader` (Verlauf, gebänderter Halo) |
| Wolken, Vögel | `CloudLayer`, `BirdFlock` – Vektorformen, Tween-Bewegung |
| Berge, Hügel, Waldsilhouetten | `LandscapeLayer` – 4 Parallax-Ebenen mit Luftperspektive |
| Wiese, Pfad, Blumen, Steine | `GroundLayer` – Polygon mit Vertex-Farbverlauf, deterministisch gestreut |
| Bäume | `TreeArt` – Arten-Painter (rund / Nadel / schlank), Seed-Variation, Outline per `Geometry2D.offset_polygon` |
| Wind | `shaders/wind_sway.gdshader` – höhenabhängige Vertex-Auslenkung, Phase aus Weltposition |
| Holzfäller | `Lumberjack` – Rig aus `DrawNode`-Teilen, Animationen `idle`/`walk`/`chop` im Code generiert |
| Effekte | `FxSpawner` – Späne, Blätter, Staub, Holzscheite, Funken (`CPUParticles2D`, Texturen aus `TextureFactory`) |
| UI | `ThemeFactory` (StyleBoxFlat), `ResourceIcon` (Vektor-Icons), `CounterLabel` (animierte Zahlen) |

## Animationen im Prototyp

* Bäume wiegen sich dauerhaft im Wind (inkl. Böen und Blattflattern).
* Treffer: Schwingen + Squash, Späne fliegen, Blätter rieseln, Kamera wackelt leicht.
* Fällen: kurzes Knarzen rückwärts, Fall mit Beschleunigung, Aufprall mit Staub, Nachfedern, Ausblenden,
  Holzscheite springen heraus, schwebende „+Holz/+XP“-Texte.
* Nachwuchs: Stumpf mit Jahresringen → Setzling poppt auf → Baum wächst elastisch heran (mit Funken).
* Holzfäller: Atmen im Idle, Laufzyklus, Ausholen/Schlag/Nachschwung mit exaktem Treffer-Frame.
* Welt: Rauch aus dem Schornstein, warmes Fensterlicht, ziehende Wolken und Vögel, fallendes Laub,
  Maus-Parallax der Hintergrundebenen, Holzstapel wächst mit dem Lagerbestand.

## Palette

Zentral in `scripts/visual/palette.gd`. Grundregeln: Himmel kühl, Boden warm-grün, Holz in drei Brauntönen,
UI in dunklem Holz mit Gold-Akzenten, Hauptaktionen Grün/Orange mit „3D“-Unterkante.

## Qualitätsregeln

1. Kein Element ohne Outline-Konvention oder bewusste Ausnahme (Hintergrund = keine Outline → Tiefe).
2. Tiefe über Luftperspektive: je weiter hinten, desto heller/blauer und weniger Kontrast.
3. Jede Spieleraktion erhält **Feedback in ≤ 100 ms** (Animation, Partikel oder Zahl).
4. Lesbarkeit vor Detail: Silhouetten der Baumarten müssen auf Daumennagelgröße unterscheidbar sein.

## Industrialisierung (Ausblick)

Mit Sägewerk/Phase 5 kommen dazu: Holzlager, Sägewerk mit rotierendem Sägeblatt (Shader), Dampf, Förderband
(scrollende UV), Lastkarren. Die Palette verschiebt sich pro Region/Fortschritt leicht (wärmeres Licht → Abend,
mehr Grau/Metall), ohne den freundlichen Grundton zu verlieren.
