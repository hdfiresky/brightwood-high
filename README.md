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

| Students | Research | Campus goals | Decisions |
| --- | --- | --- | --- |
| ![Students](docs/screenshots/students.png) | ![Research](docs/screenshots/research.png) | ![Goals](docs/screenshots/goals.png) | ![Decision](docs/screenshots/decision.png) |

## Play

* **BUILD** opens the card drawer. Unlocked facilities are bright; locked ones
  show the reputation needed.
* Pick a card, tap the campus to position the ghost (green = valid), then
  **Place**.
* Tap a building to open its panel: **Upgrade** or **Remove**.
* Tap a student to open their card and spend **$75** to mentor them once a day.
* The right-hand menu opens four live sheets:
  * **STUDENTS** - grades, credits, skills, mood and personal goals.
  * **STAFF** - hire and release teachers, see specialties and daily salaries.
  * **RESEARCH** - spend **insight** on 20 permanent projects, then endless
    repeatable grants.
  * **GOALS** - campus stars, the milestone chain, the current board request,
    long-term stats and the prestige option.
* One finger pans, two fingers pinch-zoom, the speed buttons run the day at
  1x/2x/3x, and the pause button stops time. Management sheets keep time running.
* Decisions arrive every few days as a short story with two or three options;
  the game pauses until you choose.
* The school year runs in 10-day terms. At each term boundary students earn
  credits and advance a grade; grade-4 students graduate and become alumni.
* **Insight** is earned from teaching, milestones, student goals and graduation.
* **Board requests** are short deadlines (earn, enrol, build, research, host a
  festival) that pay money and insight.
* Reach five campus stars to **found a legacy campus**: the school restarts with
  a permanent learning and income bonus per legacy level.

Progress saves automatically. Coming back after five minutes or more shows an
offline earnings summary (capped at four hours), including a little insight.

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
# research, staff, terms and graduation, decisions, board requests, save
# round-trip, milestones, prestige, 13 simulated days and offline earnings.
godot --headless --path . tests/SimTest.tscn

# Long-horizon pacing check: 150 simulated days with a greedy player.
godot --headless --path . tests/BalanceTest.tscn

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
  icon_*.png       launcher icon and Android adaptive layers
art/source/        editable .aseprite copy of every shipped PNG
docs/              conventions, screenshots
scenes/main.tscn   entry scene (Node2D + main.gd)
scripts/
  autoload/game_state.gd   save/load, offline award, speed, event routing
  data/content.gd         facility, trait, research, milestone, decision tables
  sim/school.gd           node-free simulation (the game's model)
  world/iso.gd            isometric projection helpers
  world/campus.gd         ground bake, y-sorted world, build ghost, taps
  world/camera_rig.gd     pan and pinch zoom
  world/student_view.gd   walk animation, shadow, emote bubble
  world/facility_view.gd  building art, level badge, FX, selection star
  ui/hud.gd, ui_kit.gd    top bar, build flow, events, toasts and modals
  ui/sheet_panel.gd       shared full-screen sheet chrome
  ui/roster_panel.gd      students, goals and mentoring
  ui/staff_panel.gd       teachers, levels and salaries
  ui/research_panel.gd    research tree and repeatable grants
  ui/goals_panel.gd       stars, milestones, board requests and prestige
  ui/choice_panel.gd      event decisions
tools/art/         deterministic Pillow generators (including gen_icon.py)
tests/             headless simulation, pacing and screenshot harnesses
```

## Art pipeline

All art is generated from code with fixed seeds:

```sh
python tools/art/build_all.py     # writes assets/ and tools/art/preview/
python tools/art/gen_sfx.py       # short 8-bit UI sounds in assets/sfx/
python tools/art/gen_music.py     # looping campus theme in assets/music/ (needs ffmpeg)
```

`tools/art/` contains one generator per family (`gen_characters.py`,
`gen_facilities.py`, `gen_props.py`, `gen_ui.py`, `gen_font.py`, `gen_icon.py`,
`gen_sfx.py`, ...) plus a contact sheet for review. Re-running produces
identical bytes. See [`docs/CONVENTIONS.md`](docs/CONVENTIONS.md) for the
isometric grid, anchors and lighting rules.

Every shipped PNG also has an editable Aseprite source at `art/source/`, written
by a pure-Python `.aseprite` encoder (no Aseprite install needed). Sizes are
pixel-identical to the PNGs; the four-frame effects are single files with a tag.

```sh
python tools/art/export_aseprite.py           # PNG -> art/source/*.aseprite
python tools/art/export_aseprite.py --check   # artkit validation report
python tools/art/export_aseprite.py --verify  # prove .aseprite matches PNGs
python tools/art/qa_pack.py                   # per-family audit sheets in tools/art/preview/qa
```

`build_all.py` refreshes `art/source/` as its last step, so the sources never
drift. The PNGs remain the runtime assets; edit art in `tools/art/gen_*.py`.

## Simulation notes

* Campus is 24x24 tiles. Ground tiles: grass, path, plaza, soil, water.
* `School` is a `RefCounted` model with no nodes, so it runs headless and can
  fast-forward. A* pathfinding connects facilities through walkable tiles.
* Students have needs (fun, energy, hunger), skills (academics, athletics,
  creativity, social) and friendships. They pick activities by need and walk to
  the matching facility.
* Students carry grade 1-4 and credits. A term ends every 10 days; credits are
  earned from academics and class attendance, grades advance, and grade-4
  students graduate into alumni who boost reputation and the alumni fund.
* Income: tuition while students are in class, plus a small passive amount per
  facility. Building and upgrading raise reputation, which unlocks facility
  types and enrolls more students. Teacher salaries are paid every day.
* Teachers have a specialty, gain experience each term and scale class learning;
  a specialist boosts their own subject.
* Research spends insight and money on permanent modifiers, then on repeatable
  grants with rising costs. Insight comes from teaching, goals and milestones.
* Events (exams, festival, sports day, graduation) run on a gentle calendar;
  random decisions offer two or three real trade-offs.
* Board requests give short repeating goals with money and insight rewards.
* Campus stars combine reputation, facilities, academics, alumni and research.
  Five stars unlock prestige, which keeps permanent legacy bonuses.
* Small generated sound effects (click, coin, build, upgrade) respect the sound
  setting.
* A generated 32-bar campus theme loops under play; sound effects and music have
  separate settings toggles.
* The economy is deliberately soft: there are no failure states. The first
  build/upgrade goals complete within minutes, while the research tree,
  graduation pipeline and prestige runs carry the long game.

Performance on the headless harness: 13 simulated days in ~0.7 s
(~0.17 ms per tick) on a desktop CPU.
