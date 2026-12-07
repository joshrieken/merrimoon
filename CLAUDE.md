# Merrimoon (Godot)

The game client: Godot 4.7, GDScript, offline first. Read `docs/PORT.md` first (the plan and the owner's
decisions), then `docs/PROCESS.md` (how the game gets finished: the quality passes, sketch art first, batches),
`docs/STORY.md` (the story and how game text is written) and `docs/WORLDS.md` (systems, planets, spots).

The web prototype and the future online server live in `../typecast` (Phoenix; its `CLAUDE.md` and
`DEVELOPING.md` hold what the prototype taught). Port from it; don't add features there.

Rules for this repo:
- **The look**: 320x180 viewport, integer scaling, nearest filtering, pixel snapping (`project.godot`). Pixel art
  only, the palette and moon energy in STORY.md. Fonts are in `fonts/` (OFL, licenses beside them).
- **The device owns the save** (`user://`, versioned JSON). The server only checks trip reports for the
  leaderboards and keeps optional cloud saves (PORT.md).
- **Keyboard required for typing**; everything else works on a controller too. Keep the input kind in saves and
  trip reports.
- **Balance and text are data** in `data/` (exported from the prototype at first, PORT.md), never scattered
  through scripts. The passages and Odile's lines are the owner's text: move them word for word.
- **Writing**: American spelling, no captain pronouns, Odile's voice per STORY.md; offer 3-4 takes for new
  dialogue.
- **Tests**: GUT 9.7 (`addons/gut`), in `tests/`, porting the prototype's game tests so the numbers match. Run:
  `/Applications/Godot.app/Contents/MacOS/Godot --headless --path . -s addons/gut/gut_cmdln.gd`.
- **Data**: `data/*.json`, loaded by the `GameData` autoload. Regenerate from the prototype with
  `cd ../typecast && mix typecast.export` until Godot owns the data. JSON numbers load as floats: `int()` them.
- **Look at a frame**: `SHOT=/tmp/x.png /Applications/Godot.app/Contents/MacOS/Godot --path . -s tools/screenshot.gd`
  (opens a window for a moment; headless draws nothing).
- Run headless checks with `/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --quit-after 5`.
- Commits: Conventional Commits; no model names or Co-Authored-By lines. Never push unless the owner asks.
