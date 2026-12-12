<div align="center">

# 🪓 TIMBER TYCOON

**An idle incremental forest management game.**
Start as a humble lumberjack and build your own timber empire.

*Developed by Grimoire Interactive with Godot 4.*

![Godot 4.8](https://img.shields.io/badge/Godot-4.8-478cbf?logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/language-GDScript-355570)
![Status](https://img.shields.io/badge/status-automation-orange)
![License](https://img.shields.io/badge/code-MIT-green)

![Timber Tycoon – forest scene](docs/screenshots/02_chopping.png)

</div>

## About

Timber Tycoon is a singleplayer idle / incremental / tycoon game. You begin with a rusty axe, a small log cabin
and a handful of trees. Chop, sell, upgrade, hire workers, build sawmills and production chains, research new
technology, open up new forest regions and eventually prestige into a timber empire.

**Your progress is visible in the world, not just in the numbers**: the woodpile grows with your stock, trees
regrow from stumps, and the cosy forest slowly turns into an industrial forestry operation.

### Vision

* Accessible in the first minute, deep after hours.
* A living, animated 2D world – not a wall of rectangular buttons.
* Fair: optional cosmetics only, **no pay-to-win**.
* All graphics are generated in code (vector drawing, shaders, particles) – no external asset packs.

## Features

| Playable now | Planned |
|---|---|
| Animated forest scene with parallax mountains, clouds, birds and wind | Research & prestige |
| Stylised lumberjack with walk, idle and chop animations (speed follows upgrades) | Production chains |
| Three tree species (birch, pine, oak) with unique procedural art | Research tree |
| Falling trees, wood chips, leaves, dust, flying logs | New forest regions |
| Forest regeneration (stump → sapling → tree) | Prestige system |
| Wood, coins, XP & levels with coin rewards, selling, six axe tiers | Sawmill & boards |
| **Workshop**: nine data-driven upgrades in two tabs (own tools / business) | Mobile builds |
| Purchase feedback: disabled buttons, reasons for failed purchases, effect preview | Full sound design pass |
| **Workers**: woodcutter helpers, foresters and carriers (rate × count) – visible in the forest | |
| Natural bottleneck: helpers never fell more than the back woods regrow | |
| Bulk buying ×1 / ×10 / Max | |
| Offline earnings (50 %, up to 100 % with the *night watch* upgrade), also after a hidden browser tab | |
| **Web build** (single-threaded, any static host) exported and smoke-tested in CI | |
| **Windows build**: single `TimberTycoon.exe` published as a GitHub Release | |
| **Pause menu** (Esc) that really stops the simulation | |
| **Settings**: master / music / effects volume, fullscreen, save reset with confirmation | |
| Procedurally synthesised sound effects and music – no audio files | |
| Robust save system (v2 with migrations), backup, deterministic offline progress | |

## Screenshots

| Start | Tree falling | Workshop & progress |
|---|---|---|
| ![](docs/screenshots/01_forest_start.png) | ![](docs/screenshots/03_tree_falling.png) | ![](docs/screenshots/05_progress_upgrades.png) |

| Workers in the forest | Business upgrades & bulk buying | Welcome back (offline earnings) |
|---|---|---|
| ![](docs/screenshots/09_workers.png) | ![](docs/screenshots/10_business_upgrades.png) | ![](docs/screenshots/11_welcome_back.png) |

| Pause menu | Settings | Reset confirmation |
|---|---|---|
| ![](docs/screenshots/06_pause_menu.png) | ![](docs/screenshots/07_settings.png) | ![](docs/screenshots/08_reset_confirmation.png) |

### Controls

| Input | Action |
|---|---|
| Left click on a tree | Walk there and chop (up to 3 queued swings) |
| Workshop panel (right) | Buy upgrades (tabs *Werkzeug* / *Betrieb*) – greyed out buttons explain what is missing |
| Business panel (left, from level 3) | Hire workers; ×1 / ×10 / Max switches the amount |
| Sell / axe buttons (bottom) | Sell all wood, buy the next axe |
| `Esc` or ⏸ button | Pause menu (resume, settings, reset, quit) |
| ⚙ button | Settings |

## Technology

* **Engine:** Godot 4.8 (GL Compatibility renderer – one path for PC, Web and Mobile)
* **Language:** statically typed GDScript
* **Architecture:** data (`Resource` files) → simulation (`RefCounted` systems, headless-testable) →
  presentation (scenes). One simulation loop, no per-entity processes, deterministic offline progress.
  Details: [docs/TECHNICAL_ARCHITECTURE.md](docs/TECHNICAL_ARCHITECTURE.md).

## Getting started

1. Install [Godot 4.8](https://godotengine.org/download) (standard build, no .NET required).
2. Clone the repository:
   ```bash
   git clone https://github.com/Trobikus/timber-tycoon.git
   ```
3. Open `project.godot` in Godot and press **F5** – or run from a terminal:
   ```bash
   godot --path timber-tycoon
   ```
   Add `-- --no-save` to start without loading or writing a save game.

### Running the tests

```bash
GODOT=/path/to/godot tools/run_tests.sh            # all tests
GODOT=/path/to/godot tools/run_tests.sh --filter=save
```
`run_tests.sh` first imports the project and fails on any script error (Godot's `--import` exits 0 even then),
and the test runner turns every engine/script error logged during a test into a failure.

Balancing report (first 15 minutes by default, `--seconds=3600` for the first hour) (see [docs/BALANCING.md](docs/BALANCING.md)):
```bash
godot --headless --path . -s res://tools/balance_report.gd -- --seconds=900
```
Screenshots for visual QA (needs `xvfb-run` on Linux): `tools/capture_screenshots.sh`.

### Web build

```bash
GODOT=/path/to/godot tools/export_web.sh   # needs the Godot 4.8 web export templates
```
Serve `build/web/` with any static web server. Details and measurements: [docs/WEB_BUILD.md](docs/WEB_BUILD.md).

### Windows build & releases

Download the latest `TimberTycoon.exe` from the [Releases page](https://github.com/Trobikus/timber-tycoon/releases)
(unsigned, so Windows SmartScreen may ask once: *More info → Run anyway*). Local export:
```bash
GODOT=/path/to/godot tools/export_windows.sh   # needs windows_release_x86_64.exe from the Godot 4.8 export templates
```
To publish a release, bump `application/config/version` in `project.godot`, then push a matching tag
(`git tag v0.2.0 && git push origin v0.2.0`) or run *Actions → Windows Release → Run workflow*. The workflow runs the
tests, exports the `.exe` (PCK embedded), smoke-tests it and attaches `TimberTycoon.exe`, a zip and `SHA256SUMS.txt`
to the GitHub Release.

## Project status

**Phases 1–4 are complete**: foundation, visual prototype, core gameplay and automation (workers with a natural
bottleneck, worker upgrades, bulk buying, offline earnings, web build, balancing of the first hour).
Next up: Phase 5 – economy (sawmill, boards, production chains).
See the full [roadmap](docs/ROADMAP.md).

## Documentation

* [Game Design Document](docs/GDD.md)
* [Technical Architecture](docs/TECHNICAL_ARCHITECTURE.md)
* [Gameplay Systems](docs/GAMEPLAY_SYSTEMS.md)
* [Progression Design](docs/PROGRESSION_DESIGN.md)
* [Balancing](docs/BALANCING.md)
* [Web Build](docs/WEB_BUILD.md)
* [Visual Direction](docs/VISUAL_DIRECTION.md)
* [Roadmap](docs/ROADMAP.md)

Design documents are written in German.

## License & copyright

This repository uses a **split license** (see [LICENSE](LICENSE)):

* **Source code** (GDScript, shaders, scenes, data resources, tests, tools) – **MIT License**.
  Learn from it, reuse it, build on it.
* **Name, brand and creative assets** – the names *Timber Tycoon* and *Grimoire Interactive*, logos/icons,
  everything in `assets/`, screenshots and the design documents – **© 2026 Grimoire Interactive, all rights
  reserved.** Forks must use their own name and branding.

**Why this split?** A permissive code license keeps the project open and attractive for contributors, while
copyleft licenses (GPL) or a blanket license for all content could oblige Grimoire Interactive to release future
game content, art and brand assets under the same terms. Keeping the brand and creative assets reserved protects
the game's identity and any future commercial (cosmetic) release.
Note: because the current art is generated by code, the drawing code itself is MIT-licensed; the protection of
the game's identity rests on the name, branding and non-code assets.

© 2026 Grimoire Interactive
