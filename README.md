# Brightwood High

A cozy, landscape isometric high-school management game for Android, built with
Godot 4 and GDScript. Students wander the campus on their own, attend lessons,
relax in the garden, and pay tuition while you build and upgrade facilities.
Everything you see is original pixel art generated procedurally with Python and
Pillow — no external or AI-made art.

![Campus](docs/screenshots/campus.png)

| Build drawer | Placing a building | On device |
| --- | --- | --- |
| ![Build](docs/screenshots/build.png) | ![Placement](docs/screenshots/placement.png) | ![Android](docs/screenshots/android.png) |

## Play

* **BUILD** opens the card drawer. Unlocked facilities are bright; locked ones
  show the reputation needed.
* Pick a card, tap the campus to position the ghost (green = valid), then
  **Place**.
* Tap a building to open its panel: **Upgrade** or **Remove**.
* One finger pans, two fingers pinch-zoom, the speed buttons run the day at
  1x/2x/3x, and the pause button stops time.
* The goal card in the corner walks you through the first steps: build a
  garden, upgrade a facility, reach 18 reputation, enjoy the school festival.

Progress saves automatically. Coming back after five minutes or more shows an
offline earnings summary (capped at four hours).

## Run

Requirements: Godot 4.7+ (4.7.2 used here).

```sh
godot --path .                 # play from the project
godot --editor --path .        # open in the editor
```

The main scene is `scenes/main.tscn`; it only hosts `scripts/main.gd`, which
builds the campus, camera and HUD in code.

## Tests

```sh
# Simulation: grid, pathfinding, building rules, class attendance and tuition,
# save round-trip, 13 simulated days, offline earnings, reputation growth.
godot --headless --path . tests/SimTest.tscn

# Screenshots at 1280x720 in tools/art/preview (visual review only).
godot --path . tests/ScreenshotTest.tscn
```

`SimTest` prints a per-section report and finishes with `SIMTEST PASS`.

## Android

The `Android` preset targets `com.brightwood.high` with the arm64-v8a slice only
(re-enable `architectures/x86_64` for a universal build) and excludes `tools/`,
`tests/` and `docs/`. The release APK is 26.9 MB; the x86_64 emulator runs it
through the ARM native bridge.

```sh
godot --headless --path . --export-debug "Android" build/brightwood.apk
adb install -r build/brightwood.apk
adb shell am start -n com.brightwood.high/com.godot.game.GodotAppLauncher
```

Game data ships in the APK; bitmap fonts are loaded through the importer so
they resolve from the exported PCK.

## Project layout

```
assets/            generated PNGs + Godot import files
  chars/           10 students (64x96) and 3 teachers (72x112) sheets
  facilities/      9 buildings + construction frames
  props/  tiles/  fx/  ui/  fonts/
docs/              conventions, screenshots
scenes/main.tscn   entry scene (Node2D + main.gd)
scripts/
  autoload/game_state.gd   save/load, offline award, speed, tutorial
  data/content.gd         facility, trait, event and unlock tables
  sim/school.gd           node-free simulation (the game's model)
  world/iso.gd            isometric projection helpers
  world/campus.gd         ground bake, y-sorted world, build ghost, taps
  world/camera_rig.gd     pan and pinch zoom
  world/student_view.gd   walk animation, shadow, emote bubble
  world/facility_view.gd  building art, level badge, FX, selection star
  ui/hud.gd, ui_kit.gd    all overlays and the pixel UI kit
tools/art/         deterministic Pillow generators
tests/             headless simulation and screenshot harnesses
```

## Art pipeline

All art is generated from code with fixed seeds:

```sh
python tools/art/build_all.py     # writes assets/ and tools/art/preview/
python tools/art/gen_sfx.py       # short 8-bit UI sounds in assets/sfx/
```

`tools/art/` contains one generator per family (`gen_students.py`,
`gen_facilities.py`, `gen_props.py`, `gen_ui.py`, `gen_font.py`, `gen_sfx.py`,
...) plus a contact sheet for review. Re-running produces identical bytes. See
[`docs/CONVENTIONS.md`](docs/CONVENTIONS.md) for the isometric grid, anchors and
lighting rules.

## Simulation notes

* Campus is 24x24 tiles. Ground tiles: grass, path, plaza, soil, water.
* `School` is a `RefCounted` model with no nodes, so it runs headless and can
  fast-forward. A* pathfinding connects facilities through walkable tiles.
* Students have needs (fun, energy, hunger), skills (academics, athletics,
  social) and friendships. They pick activities by need and walk to the
  matching facility.
* Income: tuition while students are in class, plus a small passive amount per
  facility. Building and upgrading raise reputation, which unlocks facility
  types and enrolls more students.
* Events (exams, festival, sports day, graduation) run on a gentle calendar and
  award reputation and money.
* Small generated sound effects (click, coin, build, upgrade) respect the sound
  setting.
* The economy is deliberately soft: there are no failure states, and the first
  build/upgrade/reputation goals complete within a few minutes.

Performance on the headless harness: 13 simulated days in ~1.3 s
(~0.33 ms per tick) on a desktop CPU.
