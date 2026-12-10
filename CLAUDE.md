# Merrimoon (Godot)

The game client: Godot 4.7, GDScript, offline first. Read `docs/PORT.md` first (the plan and the owner's
decisions), then `docs/DESIGN.md` (the game as a whole: length, what the player does, the loops, the non-typing mechanics; 2026-12-08), `docs/PROCESS.md` (how the game gets finished: the quality passes, sketch art first, batches),
`docs/STORY.md` (the story and how game text is written) and `docs/WORLDS.md` (systems, planets, spots).

The web prototype and the future online server live in `../typecast` (Phoenix; its `CLAUDE.md` and
`DEVELOPING.md` hold what the prototype taught). Port from it; don't add features there.

Rules for this repo:
- **The look**: 320x180 viewport, integer scaling, nearest filtering (`project.godot`); `Screen._fit_view` sets the whole-number zoom itself (`content_scale_factor`, mode disabled): Godot's integer mode got shrunk by macOS in fullscreen (2026-12-10). Sprites and drawing are not snapped to whole art pixels (2026-12-07), so motion glides a screen pixel at a time; controls are (`gui_snap_controls_to_pixels`), so anything that floats or slides slowly sits in a Node2D holder that moves (the opening's buttons, Odile's emote, the catch label; a theme doesn't pass through a Node2D, so the control under it gets `theme` set itself); never `round()` a bob or drift, nor a slow mover's position in a `_draw()` (2026-12-08: birds, the duck, fireflies, moths, clouds, reeds all read as jerky stepping whole art pixels; only quick effects like sparks may round). Any screen
  shape, no black bars (stretch aspect expand; PORT.md "Every screen shape"): `Screen.frame` is where the 320x180
  picture sits; a layer laid out at 320x180 calls `Screen.attach(layer)`, a veil `Screen.cover(control)`, anything
  pinned to the real edges uses `Screen.size`/`Screen.rect()`/`Screen.safe` and `Screen.follow()`. On a portrait
  screen (`Screen.portrait`) the picture is on top and a box that sits over it goes under it (`Screen.under_at`).
  Never assume the view is 320x180, and fit before scrolling. To see other devices: in a debug build F3 cycles the window
  through `DeviceSim`'s phones, tablets and the Steam Deck (notch, corners, home bar drawn, safe area applied), F4
  keeps a pretend phone keyboard up (it comes up by itself while typing); `tools/shapes.sh [out] [keys]` shoots every
  screen at every device into contact sheets (`<out>/sheets`, a few minutes, quiet windows). Test only what a
  change can break: name the devices that show the risk (`desktop` is the shortest, `iphone` portrait) and
  `PARTS=shapes` or `PARTS=playthrough` for one half; `STRESS=1` fills everything a player can grow or change to its extreme (huge money, level 40, 3-digit pace, every fish x 999, long key names) for any change to text or numbers; the whole sweep after a layout-wide change. Pixel art
  only, on a 16 px grid (8 px for UI; PROCESS.md "The pixel grid"), the palette and moon energy in STORY.md. Text is VT323 throughout (`UiTheme.font()`, ligatures off; the owner picked it over
  Pixelify Sans, unreadable at 320x180), at 10 or 11; small hints only in Tiny5 at 8 (`UiTheme.tiny()`, owner 2026-12-08), crisp at that size alone. Fonts are in `fonts/` (OFL, licenses beside them).
- **How it's built** (PORT.md "how the game is built", 2026-12-07): one scene per screen, the `Palette` names
  (no hex in scripts), one UI theme `ui/theme.tres` (no StyleBoxFlat in code: give a control its `theme_type_variation`; `UiTheme.make()` loads it, `tools/make_theme.gd` first wrote it), Aseprite sources in `art/src/` (one file per group, a layer per piece; `tools/export_art.sh [names]` writes each layer to `art/<group>/<layer>.png`; edit the source, never the PNG), a versioned
  save with ordered migrations, English first (UI words via `tr()`, translation kept possible), typed GDScript (untyped warnings are errors), audio buses Music /
  Sfx / Ambience / Voice, the accessibility baseline, `screens/<name>/` folders, one ink fade between screens,
  a gold focus outline, `Fmt` for lb and coins. Addons only GUT, GodotSteam, an Aseprite importer; Steam only
  through `Platform`; F1 debug overlay in debug builds (with test keys while it shows: F2 past the opening's words to Launch shuttle, F5 money, F6 gear, F7 master this spot, F8 open every spot, F9 straight to fishing); saves written temp-then-rename with 3 backups.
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
  Before a commit run `tools/check.sh` (gdformat at 120 columns, gdlint per `gdlintrc`, compile, tests; `--fix` formats
  first). Needs gdtoolkit 4 (`pip install "gdtoolkit==4.*"`). gdtoolkit can't parse a one-line lambda with an `if`
  in it (`func() -> void: if x: y`): write it over several lines.
- **Data**: `data/*.json`, loaded by the `GameData` autoload, owned here (edited by hand since 2026-12-07; the
  prototype's `mix typecast.export` is retired). Passages plain ASCII. JSON numbers load as floats: `int()` them.
- **Look at a frame**: `SHOT=/tmp/x.png /Applications/Godot.app/Contents/MacOS/Godot --path . --disable-vsync
  --audio-driver Dummy --position 9000,9000 -s tools/screenshot.gd` (a silent window off the screen: headless
  draws nothing, and macOS draws nothing for a minimized window, so the run would hang). Add `--resolution 704x396`
  (16:9), `640x400` (16:10), `640x480` (4:3) or `780x360` (20:9) to see another shape: a window sized on the command
  line keeps its size and place; without it the game sizes the window to 90% of the screen and centers it (don't
  use 640x360, the default size, which it would fit too). Every test run with a
  window uses those flags, so it never plays sound or covers the owner's screen. `tools/playthrough.gd` tunes the reel and plays a first
  trip by itself and saves a frame at each stage (`OUT=/dir/`, `SPEED=4` to run it four times faster, `SPOT=7` at another spot, `SKILLS=1` owning skills and using one), on its own save.
- **Exports**: `export_presets.cfg` has Windows, macOS (universal, ad-hoc signed), Web (no threads) and Android
  (arm64 APK, `com.lowcalcalzonezone.merrimoon`; needs a JDK 17 and the Android SDK set in Editor Settings, not yet
  installed, and a release keystore the owner makes; the back button is Esc):
  `Godot --headless --path . --export-release macOS` (or Windows, Web) into `build/` (ignored by git and by
  Godot via `build/.gdignore`). Templates for 4.7.2 are installed on the Mac. A playtest build: `tools/build.sh` (macOS and Windows zips named by `application/config/version` in
  `project.godot`; bump it first). The web demo (owner, 2026-12-09): `tools/publish_web.sh` exports the Web build and puts it at
  https://merrimoon.lowcalcalzonezone.com/play/ behind a password (`deploy/web/`: nginx behind Traefik in
  `/opt/merrimoon-play` on the server; the password is set there with `set-password.sh`, never in git; the name is
  "merrimoon"). It's separate from the web game's releases. Playtesters send what the pause menu's "Copy a bug report" copies (`BugReport`:
  version, device, screen, save and settings summary, the log's end, the home folder as ~).
- **The screen** (for now one scene, `scripts/main.gd`): on a first launch the opening (`Opening`: space, Begin,
  the ark leading the view down (`PanArrival`: the lake's layers rising into place faster the nearer they are, the
  sun or moon coming up from behind the hills, by day stepped light rays, the light on the water coming on; every
  layer lands exactly in place), Launch shuttle, the landing; hold any key to skip; its keyframes are the
  prototype's, in `data/opening.json` via `Keyframes`; the save's `opened` says it has played; every launch after it, the ark glides in and the shuttle sets the angler down on the pier: `Travel` with `landing_only`), Odile's hello call (`Comm`: the ring, the answer, her big hello, the panel of lines; her face is `OdileFace`), home between trips (`Home`: the title, the tackle box, pokes, practice casts, the Moonpager `Device` as an icon at the bottom left once a practice word has been caught, an arrow beside it when Odile wants a call; calling her is choosing her in its Contacts), the frame (`Hud`: the purse and the dock, unlocked over the first trips), the pages over the lake (`ScreenWindow` in `screens/`: `Shop`, `Bag`, `Logbook`; money moves through `Purse`), Choose location (only once a second spot is open; `SpotMap` in `screens/map/`: the spots one at a time, Cast here; the save's `spot` is where you fish; `Rules.in_build` keeps the demo to the first two path spots), going to another spot (`Travel`: the shuttle picks the angler up, the ark glides off and back, the quick drop-off; the ship and its trail are `Shuttle`, shared with the opening), the lake layers (`Main.LAYERS`, back to front, from `art/src/stillglass.aseprite`; a spot's own version of a layer as `<layer>_<id>.png`, its features in `SpotFeatures`, fireflies and moths in `Critters`), the tuning (`Tuning`, before the first trip: twenty
  seconds of Odile's galley notes sets the pace), the pause menu (`Menu`: Esc or Start; pauses the tree, so a trip's
  game clock stops), the angler (`Angler`: parts rendered from the prototype, posed
  and moved as its style.css did), the patches (`PatchMarker`), the card and
  Cast, the trip (Odile's first-visit notes, the guide tip on the very first trip, the passage, the line's
  tension), the patch card (`PatchCard` in `screens/trip/`, emits `cast`), Odile's brief before a trip (`TripBrief`), the trip's box (`PassageBox` in `screens/trip/`: the passage, line meter, spares, stats, skills, countdown and flashes; main runs the trip and tells it what to show), the report (`Report` in `screens/report/`, emits `closed`). `UiBits` has the shared label and fish picture. `Settings` keeps device settings (fullscreen, bus volumes, music on, Odile's text speed, motion, fish pull, colorblind-safe colors, CRT, pointer size, time of day, weather, keys) in `user://settings.cfg` (run with `-s`, as tests and every tool script are, it uses `user://tool_settings.cfg` from the start and never goes fullscreen: a run must never read or change the owner's settings or cover the screen); anything that moves big checks `Settings.motion_ok()` (reduced motion: Auto follows the device); a color that tells things apart goes through `Settings.safe()`; keys other than typing are actions in `Settings.KEYS` (pause, skills, Odile's next/back), remappable on the menu's Controls page (the pause menu: a short first page, then Sound, Display, Accessibility and Controls pages). `Music` plays `audio/music/*.ogg` (the theme first, then a shuffle, quiet between; recorded from the
  prototype), with each song's trip layers as stems a trip brings in (`set_mood`, `set_rush`). `Ambience` loops the night around the lake (`audio/ambience/`, calm or open by spot, under half under a song, its own slider). `Ink.through(change)` is the one fade between screens (pages, the map, the dock; PORT.md "Screen changes"). `Announce.say()` tells a screen reader what just happened (a polite live region, the prototype's announce). `Sfx` plays `audio/sfx/*.ogg` (recorded from the
  prototype's synth as placeholders). `Trip` does the bookkeeping, `Fight` the typing, `Rules` the numbers, `Save` the file.
- Untyped declarations are errors (`project.godot` [debug]), loop variables included. Tool scripts run with `-s` must not name game classes in types (`var t: Node`, not `Tuning`): that compiles them before the autoloads exist. Throwaway film scripts can start with `@warning_ignore_start("untyped_declaration", "inferred_declaration")`.
- **Drawings are sprites** (owner, 2026-12-09): anything that is a picture (a creature, a prop, scenery, a device
  part) lives in an Aseprite source, never drawn shape by shape in code, so the owner can repaint it. Code draws
  only motion and effects (sparkles, ripples, rain, trails, glows, lines) and moves, mirrors and picks frames. A
  first pass may be scripted (`tools/art/*.py` writes PNGs, `tools/art/emotes_to_aseprite.lua` with `w`/`h` makes
  the source once); the source is the truth after that (critters, catch, device, spots, emotes, odile48).
- **Crisp art** (owner, 2026-12-07: "none of the art blurry or otherwise off"): draw art at the size it's shown and
  show it pixel for pixel; never a linear filter, never 2x art at scale 0.5, never a static sprite at a fractional
  scale (a thing that shrinks in flight may, with nearest filtering). Nothing baked into a background that is its
  own thing (moon, clouds, a ship): its own layer, in the prototype's stacking order. No soft glows (owner,
  2026-12-08): `tools/step_glow.lua` steps a layer's blur in its source: `rings` for a halo (the moon, the lantern
  on the pier), `dither` for a haze (the galaxy, space, the ark's thrusters, the lantern's reflection). Whole-pixel steps
  read as choppy (the owner noticed Begin's bob at once): place static things on whole pixels, let moving ones glide.
- **Icons, not emoji** (owner, 2026-12-08: the same on every platform, pixel art like the rest): every emoji the
  game writes draws as its pixel icon. Add one as a layer `<hex>-<word>` (hex: the emoji's code, no FE0F; 9 rows,
  up to 10 wide, sitting on row 8) in `art/src/icons.aseprite`, then `tools/export_art.sh icons` and
  `python3 -I tools/build_icons.py` (packs `fonts/icons.ttf`, a color font behind VT323, and `data/icons.json`),
  then `--import`. `Icons.swap()` writes them in: GameData swaps all its text; code writing an emoji goes through
  it. `tests/test_icons.gd` fails on any emoji with no icon. CRT filter: `Crt` (`shaders/crt.gdshader`, Settings.crt off/soft/strong; off in tools unless `CRT=1`).
  Pointers: `Cursors` (`art/src/cursors.aseprite`),
  drawn by the game over everything with the system pointer hidden (a custom system pointer is sized and placed
  wrong on a Mac); a button gets the hand, a `cast_target` the cast ring, typing hides it. `ui/theme.tres` is also the project
  theme (`gui/theme/custom`), so a tooltip or a control outside the UI tree still gets VT323.
- **Nothing moves when values change** (the menus, pages, report): give a control whose text changes the width of its
  longest text (`ScreenWindow.even_widths`, a measured `custom_minimum_size`), `clip_text` free text, dim rather
  than hide a row, keep a removed row's space while the page is open, and make a panel's pages one size.
- **Day and night**: every lake layer has a `<layer>_day` layer in `art/src/stillglass.aseprite`; a layer's
  `shaders/day_night.gdshader` shows one or the other by `DayNight.follow`'s `day` parameter. In every canvas
  shader's fragment(), COLOR already holds the texture pixel times modulate: multiply by the vertex COLOR (a
  `tint` varying), never by COLOR again (it squared the clouds and the ark, faint pixels vanished). The same shader's
  `twinkle` makes each star fade on its own (stars, star glints, the opening's far stars). No stars in the lit day
  sky (their `_day` layers are empty). The opening comes straight down into whichever it is, no turn: by day
  `space_base_day` (the prototype light theme's long dusk gradient), `space_dusk_day` (pink high wisps, the evening
  star) and `space_far_day` (stars thinning as the dusk lightens); `DayNight.locked` holds a time-of-day change
  until the view has landed. The time runs in real time (owner, 2026-12-10, PORT.md "Decided 2026-12-10: time"):
  `Days` owns the clock (day and hour in the save, 18 minutes a day from 6:30 am, held by the opening, a call, the
  menu's pause and anything in the `Days.HOLDS` group like `RestCard`); past 2 am the angler dozes off, poking the ark
  asks to rest, and `RestCard` sums up each new morning. `DayNight` only draws the hour: the lights blended through
  the day (a dusk grade darkens the day art into night), the sun and moon on `BODY_PATH`, their light on the water by
  `Gleam`; a jump in time eases over (`DayNight.ease_in`). Debug overlay: F12 holds a time of day, Shift+F12 a day in
  a minute, Ctrl+F12 three hours on; a release build always runs on the clock. The typing is shelved for now
  (`Rules.TYPING` false: no practice words, so nothing leads on to the tuning or trips).
- **Weather** (`Weather` autoload, PORT.md "weather"): clear, rain, fog, storm, snow; `WeatherView` in the lake
  scene draws it over everything but the UI (rain streaks and rings, fog banks by `shaders/fog.gdshader`, lightning,
  snow; the stars, galaxy and moon fade under cloud), `Ambience` plays its loops (`tools/port/weather_sounds.py`
  synthesized them, and the thunder). Weather is not a player setting either (owner, 2026-12-09): F10 in the debug overlay steps `Settings.weather`; a release build always runs on Auto (those random turns).
- **Layer order follows the prototype's scene**: `Main.LAYERS` back to front as `TypecastWeb.Scene` draws them
  (stars just above the galaxy, behind the moon, ark and clouds). Check scene.ex before adding or moving a layer.
- **Star fields**: thickened by hand need a lumpy density and mixed brightness (mostly faint, some middling, few
  bright, a few blue or rose); an even spread at one brightness reads as a grid.
- **Centered vertically, everywhere** (owner, 2026-12-08: "consistency"): words, icons and rings sit on the middle of
  what holds them. Center a line of text by its capitals (`UiTheme.CAP_10`, 5.5 px at size 10), not the font box.
  A button's middle is its face's (rows 1 to h-4 of the art: under the outline and lit row, above the two shade
  rows); its style's content margins are top 0, bottom 2 (MainButton's top 1, bottom 3), which puts every button's
  words within a quarter pixel of it (`tools/button_centers.gd` measures). An icon or drawn symbol on a button is centered on the button's whole inside instead (rows 1 to h-2; owner, 2026-12-08: on a small dark button the shade rows read as face), and drawn rather than a lowercase letter (which sits low by the capitals' height); give it a height that centers it exactly. Measure from a render, never guess.
- **Standing rules** (owner, 2026-12-10): (1) everything on a button is centered properly, horizontally and
  vertically: measure the ink from a render (icon, words, the pair) against the face, never trust a label's own
  centering (it centers its advance, not its ink; Rise needed a quarter pixel, `BEGIN_WORD_X`); a sub-pixel nudge
  goes on a Node2D holder. (2) Always blend animations: never cut from one pose, turn or position to another; ease
  between them (a state ending, a move starting, a clock-driven loop picking up again; `Angler._ease_head` is the
  pattern).
- **Button colors by role** (owner, 2026-12-09): the screen's one main action is peach (`MainButton`: Rise,
  Launch shuttle, Cast, Go fishing, Choose location, Rest; at most one per screen); everything else the dark violet
  (`MenuItem` and the default); Odile's call its own (`Comm*`); something that can't be undone keeps its words pink
  (Start over). No colors per screen or per page.
- **Theme lookups before the tree**: a control not yet in the tree gets an empty stylebox from
  `get_theme_stylebox()`; take it from `UiTheme.make().get_stylebox(name, variation)` instead (the caller card's
  name lost its box that way).
- **The typing box is introduced by showing** (owner, 2026-12-08): the tuning is the player's first typing box and
  looks exactly like a trip's (`PassageBox`: the text, then a 23 px row); a `KeyHint` keycap taps out the first
  letter at the start of the row until it's typed (every tuning, the first trip); on the first trip the passage
  writes itself in as the angler sits; Odile's notes sit under the box with a small gold arrow up to it. No words
  telling the player what to do where a picture can show it.
- **Odile's words type in** everywhere (`UiBits.type_in`: laid out whole first, so the box has room for all of it),
  and windows ease in (`UiBits.fade_in`). Keys pressed right after typing ends go nowhere for a moment (the
  tuning's `_cool`), so a word still being typed can't press the next button.
- **Art from the prototype**: `tools/port/render_*.js` (Playwright against the typecast dev server on
  localhost:4999) render its scene a group per PNG; to split baked art into layers that still add up to the old
  picture, composite the rendered layers and solve the leftover per pixel into the right layer (the reflection
  came out that way). Compare before and after with a lake shot, not `tools/screenshot.gd` (a fresh save shows
  the opening), and `git stash -u` to get the old build, `--import` after each switch.
- Run headless checks with `/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --quit-after 5`.
- Commits: Conventional Commits; no model names or Co-Authored-By lines. Never push unless the owner asks.
