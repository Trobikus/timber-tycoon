# Web-Build

> Stand: Phase 4 · Godot 4.8 · Preset „Web“ in `export_presets.cfg`

## Bauen

```bash
GODOT=/pfad/zu/godot tools/export_web.sh      # schreibt build/web/, druckt Größen
node tools/measure_web.js 3 1600 900          # misst in Headless-Chromium (braucht Playwright)
```

Voraussetzung: Godot-4.8-Exportvorlagen (`web_nothreads_release.zip`) im Vorlagenordner von Godot. Die CI
(`web-export`-Job) lädt sie, cacht sie, exportiert, startet den Build in Chromium und lädt Build, Größen und
Messwerte als Artefakt `web-build` hoch.

**Entscheidung: Single-Threaded-Variante** (`variant/thread_support=false`). Sie braucht keine
COOP/COEP-Header und läuft damit auf jedem statischen Hoster (itch.io, GitHub Pages). In dieser Variante hat
der `WorkerThreadPool` keine echten Threads; die Musik-Erzeugung lief im Test trotzdem fehlerfrei, und der Start
blieb bei ~2,5 s.

## Messung (12.12.2026, Container mit 4 CPU-Kernen, ohne GPU)

| Datei | Größe | gzip |
|---|---|---|
| index.wasm (Engine) | 31,3 MB | 9,3 MB |
| index.pck (Spiel) | 0,28 MB | 0,23 MB |
| index.js | 0,28 MB | 0,07 MB |

| Messung | Wert |
|---|---|
| Start bis spielbar (lokaler Server, 3 Läufe) | 2,4–2,7 s |
| JS-Heap | ~14 MB |
| Konsolenfehler | keine |
| Eingabe | Klick auf Baum → Holzfäller läuft hin und hackt (geprüft per Screenshot) |
| FPS 1600×900 / 960×540 | 5,5 / 8,7 – **nur Software-Rendering (SwiftShader)** |
| Simulation pro Frame (453 Arbeiter, nativ) | ~2 µs |
| Offline-Fortschritt 8 h (nativ) | ~11 µs (ein Schritt statt 28 800) |

**Bewertung**: Das Spiel selbst ist winzig (230 KB gzip); fast der ganze Download ist die Engine. Die FPS-Werte
skalieren mit der Pixelzahl, sind also durch das Software-Rendering begrenzt, nicht durch die Spiellogik.
Aussagekräftige FPS brauchen ein Gerät mit GPU – das ist für Phase 7 eingeplant.

## Bekannte Web-Besonderheiten

* **Audio startet erst nach dem ersten Klick** (Browser-Autoplay-Regel). Danach laufen Musik und Effekte normal.
* **Hintergrund-Tab**: Browser pausieren das Spiel. Beim Zurückkehren wird die Zeit als Offline-Zeit nachgeholt
  (`Game.SUSPEND_THRESHOLD`, 5 s), mit dem Offline-Faktor der Arbeiter.
* **Beenden** ist im Web ausgeblendet; gespeichert wird bei Fokusverlust und automatisch alle 30 s.
* **Schrift**: Die eingebaute Schrift enthält keine Pfeil-Glyphe „→“; UI-Texte verwenden deshalb „»“.
