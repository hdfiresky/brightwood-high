# Technical conventions

## Projection
- Logical viewport 640x360 (landscape). Rendering stretched with `canvas_items`, aspect `expand`.
- Isometric 2:1. Ground tile 32x16 px. Tile vertex (tx,ty) projects to
  `screen = ((tx - ty) * 16, (tx + ty) * 8)`.
- A tile `(x, y)` occupies the diamond whose top vertex is at
  `((x - y) * 16, (x + y) * 8)`.
- Facility footprint `w x h` tiles has base diamond corners (relative, before offset):
  `A=(0,0) B=(w*16, w*8) C=((w-h)*16, (w+h)*8) D=(-h*16, h*8)`.
- Building sprites are anchored by their **base bottom vertex** (`C`). In Godot the
  sprite is positioned at the world point of that vertex and offset so that the
  bottom vertex lies on the node origin.
- Shadows fall down-right (light from upper-left). Left wall face is lit, right
  wall face is in shade, roof is brightest.

## Asset sizes
| Asset | Size |
|---|---|
| Ground tile | 32x16 |
| Student | 16x24 (sheet 64x96: 4 frames x 4 directions) |
| Teacher | 18x28 (sheet 72x112: 4 frames x 4 directions) |
| Furniture / prop | 32x32 (tall props 32x48) |
| Small facility | 64x64 (footprint 2x2) |
| Large facility | 128x96 (footprint 3x3) |
| Item icon | 16x16, 24x24 |
| UI nine-slice | 32x32 with 8 px borders |

Direction row order in character sheets: 0 = down, 1 = left, 2 = right, 3 = up.
Four walk frames per row.

## Art rules
- Source generation: Python 3 + Pillow only, deterministic (fixed seeds). Every
  script lives in `tools/art/` and writes into `assets/`.
- No palette restriction: materials use their own hand-picked ramps.
- 1 px dark keyline on characters, props and furniture; facility silhouettes are
  keyed against the ground with a darker outline and a cast shadow.
- No blur, no anti-aliasing on final sprites. Nearest-neighbour filtering.
- Text is rendered with a generated 5x7 bitmap font (BMFont `.fnt`).

## Simulation
- Fixed sim tick of 0.25 s real time; a game day is 240 s at 1x speed.
  Game clock runs 07:00 -> 22:00.
- Grid 24x24. Building footprints are unwalkable; paths are walkable.
- Student needs: energy, hunger, fun. Skills: academics, athletics,
  creativity, social. Mood derives from needs.
- Terms last 10 days (4 terms per year). At a term boundary students earn
  credits from academics and attendance, advance a grade, and grade-4 students
  graduate into alumni.
- Money sources: tuition (per student per class), events, milestones, board
  requests and graduation gifts. Daily teacher salaries and research project
  costs are the recurring sinks.
- Insight sources: daily teaching, milestones, personal student goals and
  graduation. Research projects apply permanent simulation modifiers.
- Offline: elapsed real seconds converted to game time at 25% efficiency, capped
  at 8 hours, credited as tuition + facility income + a little insight on load.

## Quality gates
1. `python tools/art/build_all.py` regenerates every asset deterministically.
2. `godot --headless --path . tests/SimTest.tscn` passes all sim tests.
3. Screenshot harness renders 640x360 gameplay frames; visual review before a
   milestone is accepted.
4. Android debug APK builds and installs on the emulator.
5. Git commit after each verified milestone.
