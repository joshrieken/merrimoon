# Merrimoon in Godot: the port plan

Drafted 2026-12-06; the owner's answers are in "Decided" below. This file is the plan and changes only when they
change their mind.

## Decided (owner, 2026-12-06)

- **Keyboard required for typing**, on every platform with keys. Everything else (menus, the map, the shop,
  picking a patch) works on a controller too, so a keyboard on the lap is enough on a couch. Store pages say
  "Keyboard required for fishing" on consoles. The input kind stays in saves and trip reports (as phone trips
  are kept apart today) so a controller mode could come later without redoing the leaderboards; none is built now.
- **A new repo** for the Godot game: `merrimoon/`. This repo (`typecast/`) stays as the server.
- **The patches stay out of the web game**: they go straight into Godot. The work in progress is on branch
  `patches-wip` (e199168) for reference; `main` takes fixes only.
- **Steam**: yes to the Steamworks fee when the demo is ready.
- **Music and sound: new recorded pieces** with better instruments. The generated sounds are placeholders in the
  slice, then replaced.

## Decided (owner, 2026-12-07): how the game is built

- **The pixel grid**: 16 px art unit, 8 px for UI (PROCESS.md "The pixel grid").
- **One scene per screen** (the lake, the trip, the shop, the bag, the log) and a small screen switcher, in
  place of the single `main.gd`. Split as the shop, bag and log come in. (2026-12-07: the shop, bag, log, map,
  report, patch card, trip brief and passage box are their own pieces in `screens/`; `main.gd` is the lake and the
  trip's flow, ~1140 lines. The lake's drawing (lilies, line, bobber, the catch flight) moves out when the new art
  replaces it.)
- **One named palette** (`Palette`, about 32 colors from STORY.md): scripts use the names, never hex.
- **One UI theme** (`.tres`): pixel 9-slice panels and buttons on the 8 px grid; no StyleBoxFlat built in code.
- **New art**: Aseprite sources in `art/src/`, exported to sprite sheets, played with AnimatedSprite2D or
  AnimationPlayer. The parts ported from the prototype (code-drawn or rendered) stay until replaced.
- **The save has a `version`** and ordered migration steps, in place before any build leaves the Mac.
- **English first, translation kept possible.** UI words go through `tr()` with the English as the key (Godot's
  own, costs nothing now; done 2026-12-07: literals passed to helpers and format strings are wrapped, plain `x.text = "..."` is translated and extracted by Godot itself, static functions use `TranslationServer.translate`); game text stays in `data/*.json`, so a language could add its own files; layouts
  leave room for longer words. Translating means new passages per language (and its own keyboard rules), so
  doing it is a later decision. VT323 is Latin only: another script would need its own font.
- **Code checks**: Godot's untyped-code warnings on and treated as errors; gdtoolkit (format and lint; done 2026-12-07: `tools/check.sh`, `gdlintrc`) in the
  test step.
- **Accessibility baseline**: reduced motion, no flashing, remappable keys, a slower-pace option,
  colorblind-safe patch and fish colors.
- **Audio buses**: Master, then Music, Sfx, Ambience and Voice (Odile's blips), each with its own volume.
- **Every screen shape, no black bars** (owner, 2026-12-07: "everything fits on 1 screen, no scrolling unless
  it's absolutely necessary, all screen sizes, mobile too"). Stretch aspect "expand": the 320x180 picture scales
  by whole steps and the view grows past it one way (16:10 Steam Deck 320x200, 4:3 tablets 320x240, 20:9 phones
  390x180). The `Screen` autoload says where the picture sits (`Screen.frame`: centered across, on the bottom
  edge, so a taller screen shows more sky and the water and dock stay down); screens laid out at 320x180 sit on
  it (`Screen.attach`), veils cover the whole view (`Screen.cover`), the HUD, menu and pages use the whole view,
  and only a page's long list may scroll (pages grow first). **Never scrolling** (owner, 2026-12-07): the trip report
  and anything where Odile shows the way (her call, her notes, the trip brief) fit a 180-high screen at their
  fullest: the report puts Odile's notes in a column beside the goals, one at a time ("1 of 2", tap or Enter for
  the next), and the same fish together ("Sardine x3"); `tools/shapes.gd` shoots the fullest report. Until the art is drawn wider,
  the lake layers carry their edge pixels on (the sky above filled with the back's top color, the stars mirrored
  up). **Portrait** (a phone held upright, `Screen.portrait`): the picture at the top under the notch
  (`Screen.safe`), the lake's water carrying on below it, and the boxes that sit over the picture in landscape
  (the passage box and Odile's brief, the tuning, the guide tip, the patch card, Odile's call panel) move into the
  room under it (`Screen.under_at`); the HUD keeps to the safe area. Text stays the same size (a phone's width
  allows one whole step of scale either way). **On-screen keyboard** (2026-12-07): on a touch device the phone's
  keyboard comes up while the passage or the tuning takes typing (`Screen.want_keyboard`, from main each frame)
  and goes down after; a tap brings it back if it was put away; `Screen.keyboard` is its height (polled) and the
  room under the picture ends at its top. Its keys arrive as ordinary key events. The project follows how the
  device is held (`handheld/orientation` sensor). Landscape with a phone keyboard up leaves ~190 points: the
  passage box stays at the top and the guide tip moves under it, but portrait is the better way to type on a
  phone. **Phones are parked** (owner, 2026-12-07: "we won't go there yet"): the screen-shape, safe-area and
  keyboard groundwork stays (every layout keeps fitting phones, `tools/shapes.sh` keeps checking them), and the
  Android export preset is in `export_presets.cfg` with the back button as Esc. Waiting until phones are picked
  up again: the phone typing rules (punctuation fills in? capitals ignored? autocorrect and swipe? phone trips on
  their own boards?), installing a JDK 17 and the Android SDK, a release keystore, an Apple developer account
  for iOS, and a try on a real phone (the keyboard can't be shown on the Mac). Until then `DeviceSim` (debug builds, F3/F4) and
  `tools/shapes.sh` stand in for devices: their sizes, notches, safe areas and keyboard heights.
- **Godot owns `data/`** from now on: edited here, no more `mix typecast.export`.
- **Passages are plain ASCII**: curly quotes and dashes normalized on load, no accented letters (any keyboard
  layout can type them).
- **Losing focus** (the window, or the Deck asleep) pauses a trip and opens the menu.
- **Versions**: semver in `VERSION`, a CHANGELOG with New/Improved/Fixed bullets, git tags; Steam branches
  `demo` and `beta` later.
- **Cloud saves**: Steam Cloud for the save file; our server's merge only for leaderboard players, later.
- **No telemetry.** Crash logs stay on the device; the player may choose to send one.
- **Spots are single painted screens**, no scrolling; a bigger place is several screens joined.
- **Day and night** follow the device's local clock (the prototype's theme.js rule: day from a rough sunrise to
  sunset for the date), with Auto/Day/Night in settings (`DayNight`; a change while playing turns as time sped up).
- **Screen changes**: a 0.25 s fade through ink everywhere; the opening and trips keep their own moves.
- **Button prompts** follow the last device used (keyboard, Xbox, PlayStation, Switch), one free 16 px pixel
  icon set.
- **Focus**: a blinking gold 1 px outline on the selected thing, every screen; the mouse is optional everywhere.
- **Units and money**: lb and US number formats, one coin name and icon, all through one `Fmt` helper.
- **Folders**: `screens/<name>/` (its `.tscn` and `.gd`), shared code in `scripts/`, `tests/` mirroring them.
- **60 fps** on the Steam Deck and the web, on the Compatibility renderer.
- **Addons**: GUT, GodotSteam and an Aseprite importer only; any other needs a written reason in CLAUDE.md.
- **Dialogue** stays our own JSON with tags (no Dialogic, no Yarn).
- **Saves are written safely**: to a temp file, then renamed; the last 3 copies kept; a new game asks twice.
- **Debug overlay** (F1, debug builds only): speed x4, jump to a screen, add coins or fish, reset the save.
- **Missing files**: a magenta placeholder and a log line in debug builds, a quiet fallback in release, never a
  crash.
- **Audio levels**: music -16 LUFS, effects peaking at -6 dBFS, ogg quality 5, 44.1 kHz.
- **Steam** through GodotSteam behind one `Platform` wrapper (achievements, cloud, overlay); builds without
  Steam run without it.
- **Mac signing** stays ad hoc until launch; notarization (Apple's developer program, $99 a year) decided then.
- **A free itch.io page** for the web build beside the Steam demo, later.
- **Pay once**, with a free demo: no microtransactions, ads or loot boxes.
- **No Git LFS** while the repo is under about 500 MB; masters (wav, Aseprite, composer projects) live outside
  git in a backed-up folder, only the exported ogg/png are committed.
- **Work on `main`** in small commits; a branch only for something big that could break things.
- **The window**: on a desktop, the biggest whole-number scale that fits; fullscreen on the Deck and consoles;
  the player's choice remembered.
- **Odile's text speed**: Normal, Fast or Instant in settings, and a click finishes the line.
- **Rumble**: light on a bite and a landed fish, a short buzz on a lost one; an off switch.
- **Credits** are generated from PROVENANCE.md (who made each piece, its license).
- **Rated for everyone**: no violence, no chat; leaderboards show names only, filtered.

## Why move

The owner wants Merrimoon on consoles and playable offline, with online parts optional. The web game can't get
there: LiveView needs a live connection for every screen, and the server owns the economy (money, fish, stars).
A game engine client that keeps its own save does both, and the Phoenix server stays for the online parts.

The design moves; most code doesn't. Start a new Godot project, port the game into it a piece at a time, and keep
the web game live as the playable prototype with no new features.

## The engine: Godot 4

- Fits the look: a 320×180 pixel scene scaled up with integer scaling and pixel snapping; tilemaps, tweens,
  `AnimationPlayer`, particles and shaders (the water shimmer) are all built in.
- One project exports to Windows, macOS, Linux, Steam Deck (officially supported), Android, iOS, and the web.
- Free and MIT licensed. GDScript is quick to pick up; C# is there if ever wanted.
- **Consoles:** the Godot Foundation doesn't ship console exports, because console SDKs are under NDA. On
  2026-12-04 W4 Games donated its console porting tech to the Foundation, which says PS5 and Xbox Series support
  is coming soon, with Switch being worked on, free and MIT licensed (one report says during 2027). You still
  need to be an approved developer with each console maker. Until then, W4 offers paid porting services.
- **Web:** Godot 4.3+ exports single-threaded by default, which works on Safari and iOS too. It renders with
  WebGL 2 (the Compatibility renderer), which is plenty for a pixel game. A free browser demo stays possible.

Considered and not picked: Unity (console-ready, but licensing and weight), GameMaker (console exports cost
extra), Defold (console access by application). If consoles needed to ship before 2027, revisit this.

## Platforms, in order

1. **PC on Steam** (with Steam Deck). A keyboard is a given; this is where a typing game belongs first.
2. **A browser demo**, from the same project, replacing the web game when it catches up.
3. **Mobile**, if wanted (parked 2026-12-07; what's waiting is under "Every screen shape").
4. **Consoles**, once the Foundation's ports are out and the controller question below is answered.

## Controllers

Decided: keyboard required for typing (above). Switch 2, PS5 and Xbox accept USB keyboards where a game supports
them, so the console builds must support one; check each console maker's rules on keyboard-only play before
submitting.

## How it fits together

```
Godot client (offline, owns play)          Phoenix server (optional, online)
- the whole game, all its rules            - accounts (Authentik on PC; console accounts later)
- the save, on the device (user://)        - cloud saves
- trip reports for the leaderboards        - leaderboards: checks each trip report
                                           - multiplayer later, over Phoenix Channels
```

- **The save lives on the device** as versioned JSON (`user://save.json`), with the same fields as today's
  `anglers` row: gold, level, XP, upgrades, inventory, collection, stars, read, pace, notes seen. Offline saves
  can be edited; accept that.
- **The leaderboards stay honest** the way trips are checked today: the client sends each trip's report and the
  server runs the checks `Anglers.finish_trip/4` runs now (word count, keys, a speed no person types). A trip
  that fails is kept off the boards; nothing else changes.
- **Cloud saves** merge, not overwrite: the higher of each counter, the union of fish and stars. A save from
  another device can't take progress away.
- **Signing in is optional.** The game starts with no account. On PC, signing in opens the browser for
  Authentik (the device code flow) and links the save. Console accounts wait for consoles.
- **Talking to Phoenix:** plain HTTPS for saves and reports; Channels over Godot's `WebSocketPeer` for
  multiplayer. A small GDScript Channels client is needed (or an existing addon, checked first).

## What carries over, and how

| From the web game | Into Godot |
|---|---|
| Balance in `Typecast.Game`: fish, spots, goals, patches, upgrades, prices, the XP curve | JSON data files, exported by a mix task so there's one source of truth during the port; then Godot owns them |
| Passages (`Game.Passages`), Odile's calls and notes (`HomeLive`, `MapLive`, spot notes) | The same JSON export; the text is the owner's and moves word for word |
| STORY.md, WORLDS.md, PROCESS.md (quality passes), DEVELOPING.md lessons | Copied into the new repo; still the truth |
| The trip rules: bites, tension, snaps, streaks, landing quality (`plan_bites`, `land_fish`, hooks.js `Trip`) | Ported to GDScript, with the Elixir tests turned into GUT tests (Godot's unit test addon) so the numbers match |
| The scene (`TypecastWeb.Scene`: hand-placed SVG rects at 320×180) | Rendered to PNG layers (sky, hills, water, pier, angler parts) by a script, then cleaned up as sprites |
| Motion in style.css and hooks.js (walks, casts, Odile's face, the opening) | Remade with `AnimationPlayer` and tweens; the timings in the code are the reference |
| Sounds and music (made live with Web Audio in hooks.js `Sfx`, no files) | New recorded pieces with better instruments (owner's call); the generated ones rendered to WAV (`OfflineAudioContext`) only as placeholders, and as a brief for what each sound does |
| Fonts (Pixelify Sans, Jersey 10 and the rest, all OFL) | Used as they are |
| Accounts, guests, sign-in, hub summary | Stay on the server; the guest system goes (offline play needs no guest) |

## The first step: a vertical slice

One spot, start to finish, to prove the typing feels right before porting the rest:

- Stillglass Lake at night: the pier, the angler, the water shimmer.
- The patches: tap or arrow to one, its fish, Cast.
- One passage with a fight: tension, a snap, landing a fish into the bucket.
- The guided first cast, a trip report, the save written to disk and read back.
- Keyboard and controller navigation of the menus (typing itself on a keyboard).
- Exports for Windows, macOS and the web, each running offline.

It's done when the owner plays it and it feels at least as good as the web game's first trip.

## Milestones after the slice

1. **The demo**: the opening (STORY.md "The opening": space and Begin, the stars coming out, "In a galaxy a
   considerable distance away...", the ark drifting in and leading the view down to the lake, its light opening
   and Launch shuttle, the shuttle landing on the pier; hold Space to skip), Odile's two calls, the tuning,
   the first two path spots, the shop, the bag, the log. Last, before the playtest build: a left-out check
   (go through the prototype's demo screen by screen, its STORY.md, CHANGELOG and hooks.js effects, and list
   anything the port dropped: small touches like idle moves, sounds, Odile's reactions, first-visit notes,
   keyboard paths; the list found is `docs/LEFTOUT.md`) and a polish pass (PROCESS.md pass 6) over the whole demo. Steam page and a playtest build.
2. **The rest of Stillglass**, and mastery (every goal and every fish at a spot).
3. **Online**: cloud saves, leaderboards, sign-in.
4. **Steam release** of the demo, then the full game as planets and spots are built (WORLDS.md).
5. **Consoles** when the ports are out and the controller question is answered.
6. **Multiplayer**, once there's a design for it.

## What happens to the web game

- It stays live at merrimoon.lowcalcalzonezone.com as the prototype, with fixes only. The fixes since v0.6.0
  (on `main`) can ship as a patch release whenever the owner wants.
- The patches work in progress is on branch `patches-wip`, not on `main`.
- The server's later job: the online API above, in this repo.

## Decided 2026-12-07 (were open)

- **One save** per device (Start over on the menu; slots can come later through a save migration).
- **The angler is pointed**: pick a shimmer and the angler walks there, as the prototype; the keyboard stays for
  typing.
- **Audio stays placeholder** (the prototype's recorded music and synth sounds) through the demo and playtests;
  who makes the real music and sounds, and the budget, is decided when the Steam page is close.

## Decided 2026-12-08: weather

- **Kinds**: rain, fog, a storm, snow (and clear).
- **Not at first** (owner, 2026-12-08): the first mission (Stillglass Lake) is always clear; the weather starts
  turning on its own once a second spot is open (`Weather.unlocked`). A kind picked in the menu still shows.
- **When**: random now and then: clear most of the time; at launch and every 20-40 minutes a chance of each,
  waiting for a calm moment (home or the map, no call), easing in and out over 8 s (`Weather`).
- **Gameplay** (2026-12-08, the owner took the recommendation): some fish only come out in their weather or at
  their time (fish.json `when`, a spot's `extra`: at Stillglass Lake Dawnfry in the morning, Rainbell in rain or a
  storm, Moonfin at night; at the Reedbed Frostling in snow, Fogsnout in fog, Ember Perch in the evening). The
  weather changes a trip (`Rules.trip_params`): fog hides the passage past 14 letters ahead (the Floodlight sees
  through it), a storm's gale gusts against the line where the spot has no hazard of its own, snow makes a slip
  cost 30% more. Rain and clear leave the typing as it is.

## Decided 2026-12-08: the Moonpager

- **Name**: the angler's handheld is the **Moonpager** (was the Earshell: the angler holds it out in front, not
  to the ear). Code names (`Device`, save keys) can stay.
- **Calls on it**: every call with Odile, the first hello too, shows on the Moonpager's screen (her face and words,
  its case around them), not a separate panel. The Moonpager is bigger in general to fit.
- **Hello's last line**: "When you want me again, it's the same *Moonpager* you're holding now. Contacts, then
  me. Bye!"
- **Tackle box**: her code line "Small thing: I locked your tackle box. I had a lock and nothing to put it on. The
  code is *penny*." Clicking the locked box after that pops her note with the code beside it, the word floats over
  the box to type, and the note goes into Notes.
- **Apps**, each installed with `/install` as Odile brings it, in this order: Logbook, **Notes** (every note Odile
  gives: codes and secrets, her tips, rules as they're taught, scraps found in the world), Messages, Map, Forecast,
  Photos; and a **Settings** app with the Ringtone list (each plays a sample when chosen).
- **Ringtones**: some unlocked by progress, rarer ones bought in the Shop; a mix of kinds: bits of the game's own
  songs, odd in-world sounds (the ark's chirp, a bell buoy, bubbles) and old phone rings remade as chiptune.
- **Settings app**: Ringtone, Wallpaper (the screen's background) and Case color, the last two unlockable too.
- **Messages**: texts from Odile and, later, other people met on new worlds.
- **Map app**: the only way to Choose location; the dock's Fish button goes.
- **Forecast**: what the weather and the time of day turn to next, and about when.
- **Photos**: a snapshot taken by itself at each species' first catch, plus photos taken from the app (the
  Moonpager held up, the lake behind it).
- **Found scraps** in Notes: some junk catches are readable notes, things to click around the pier, a scrap or two
  at each new spot, and galley notes Odile sends.

## Decided 2026-12-10: multiplayer (split screen and online)

The owner wants both, "up to however many people Stardew supports": Stardew 1.6 allows 8 online on PC (4 on most
consoles) and 4 in split screen, and never both in one game.

| Question | Decided |
|---|---|
| How many | Online up to 8 (PC), split screen up to 4 on one machine; not both at once |
| Where players can be | Anywhere: different spots, different planets, home or away. Each half of a split screen is its own place |
| The other players' ships | Each has a **mini-ark** of their own (owner, 2026-12-10), docked to the Merrimoon like Stardew's cabins: their own tanks and shuttle, so they can fly elsewhere; home is the Merrimoon |
| Whose game | The host's: one world, one save on the host's device (the device still owns the save) |
| The story | The host's; Odile talks to everyone. No captain pronouns still holds |

**What it means for building** (do it before many more features; it gets harder the longer one world is assumed):
- **The world in a view.** Today `main.gd` is "the" spot, and day/night, weather, music, ambience, Odile's calls,
  the pause menu, screen fades, the shuttle and window sizing all assume one. Each player gets a view of the
  place they're in (a `SubViewport` per player for split screen), and those systems become per place or per
  player. Time of day and the day count stay shared, as in Stardew.
- **Input per player.** Each player owns a device (keyboard and mouse, or one controller); nothing merges every
  controller into one (the fishing test still does).
- **Pausing.** A player's menu doesn't stop the others once more than one is playing, as in Stardew.
- **Online.** Host-authoritative: the host's game runs the world, the others send input and get state. Godot's
  multiplayer API over Steam networking (GodotSteam) on Steam; the offline-first rule stands (playing alone
  needs no network).
- **Split screen at 320x180.** Two players at 1080p get 3x each (960x540); four get 2x. Text stays VT323 at 10,
  so 2x is the floor.

Still to decide: Odile's calls with several players (one at a time, or everyone's screen), music per place,
whether mini-arks can be upgraded, and what a guest keeps when they leave (a souvenir Log of their own catches).

## Decided 2026-12-10: time

The owner moved the game to a real-time day, like Stardew's, and started it over from the beginning:

| What | Decided |
|---|---|
| The clock | Runs on its own while playing: 18 real minutes to the whole day (45 s a game hour), a first guess at the pace, still to tune. Stops for the menu, the opening, a call and the rest and morning cards. |
| A day | Starts at 6:30 am, just before sunrise. Past 2 am the angler dozes off on the pier and wakes on the ark the next morning, tired; resting on the ark ends it sooner. |
| The look | Everything follows the hour and blends: dawn 4:30 to 7:30, dusk 6:30 to 9:30 pm darkening the day art into the night's, the sun setting behind the hills before dusk and the moon rising after, their light on the water following them. |
| Slots | Gone (the five slots of 2026-12-09). A fishing trip spends two hours for now. |
| The typing | Shelved while the day is built (`Rules.TYPING`): no practice words, tuning or trips. |
| Saves | Everyone's started over: saves older than version 4 begin again from the opening (the old file kept as `save.json.wiped`). |

Still to decide: the day's length, shop and visitor hours, what a trip costs in time, weather per planet and day,
and what tiredness does.

## Still open

- (Times of day, open until 2026-12-09, is settled: the day's slots set it, `Days` and DESIGN.md; morning,
  afternoon and evening are grades of the day art, `DayNight.LIGHTS`. Still to agree: looks for the two late slots.)

## Sources

- [Godot Foundation: console porting technology donated by W4 Games](https://godotengine.org/article/godot-foundation-receives-donation-of-console-porting-technology-from-w4-games)
- [Automaton: Godot console porting tools to be free](https://automaton-media.com/en/news/open-source-game-engine-godot-to-make-console-porting-tools-free-of-charge-eliminating-fees-of-at-least-800-per-year/)
- [Godot docs: console support](https://docs.godotengine.org/en/4.5/tutorials/platform/consoles.html)
- [Godot docs: exporting for the web](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html)
- [BGR: USB keyboards on Switch 2](https://bgr.com/2139590/how-to-plug-keyboard-into-nintendo-switch-2)
