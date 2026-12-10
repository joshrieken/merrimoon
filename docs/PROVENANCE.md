# Who made what

Everything players see or hear, and who made it. The owner's aim (2026-12-06): every piece of it made by the
owner before release, so the store disclosures (Steam's content survey and the rest; PORT.md) can truthfully
say no AI-generated content. Code isn't listed: AI help with code needs no disclosure. If anything marked
"AI draft" is still in a build that ships, disclose it.

Marks: **AI draft** (made with AI, a placeholder), **owner** (made by the owner), **owner, AI notes** (the owner's
work, with AI only pointing out problems, never writing it).

**For now** (owner, 2026-12-06): Claude writes the text, with the owner editing, until a full game works; all of
it stays marked AI draft. Then we loop back with the steps below.

How content gets replaced, later: Claude gives briefs (what a line, passage or sprite needs to do), checks the owner's work
against the rules (STORY.md, WORLDS.md, lengths, spelling) and says what's wrong; it doesn't write or draw the
replacement.

| Content | Where | Now | Notes |
|---|---|---|---|
| Passages (8 per spot) | prototype `Game.Passages` → `data/` | AI draft | owner approved each; to be rewritten |
| Odile's calls and notes | prototype `HomeLive`, `MapLive`, spot notes; `data/odile.json` (calls, the 68 hellos) | AI draft | |
| Home text (practice words, junk names, tackle box labels, Odile's tackle box note, the title's subtitle) and the call and Moonpager UI (Answer, Skip, Back, Next, Contacts, Keypad, Apps) | `data/home.json`, `scripts/comm.gd`, `scripts/device.gd`, `scripts/home.gd`, copied from the prototype | AI draft | |
| Story and world (STORY.md, WORLDS.md) | `docs/` | AI draft | design docs, not shipped; the in-game text from them is what counts |
| UI text (buttons, guide, labels) | prototype `GuideLive`, layouts, ShopLive, InventoryLive, LogbookLive, MapLive; `scripts/main.gd`, `scripts/tuning.gd`, `scripts/hud.gd`, `screens/` (hint, guide tip, card, report, the dock, the shop, the bag, the logbook, the map) | AI draft | |
| Dock and app icons (home, fish, shop, bag, log, notes; 12x12) | `scripts/hud.gd`, drawn in code | AI draft | redraw |
| Text icons (110, 9 px tall, one per emoji the game writes) | `art/src/icons.aseprite` → `art/icons/`, packed into `fonts/icons.ttf` by `tools/build_icons.py` | AI draft | redraw |
| Mouse pointers (arrow, hand, cast ring) | `art/src/cursors.aseprite` → `art/cursors/` | AI draft | redraw |
| Fish, spot, upgrade names | prototype `Typecast.Game` | AI draft | |
| Scene art (the lake, the angler, the ark) | `art/stillglass/*.png`, rendered from prototype `TypecastWeb.Scene` | AI draft | layers in `art/src/stillglass.aseprite`: sky, galaxy, stars, moon, ark, clouds, hills, trees, near hills, water, reflection (reflection_7 the Reedbed's), ripples, star glints, glitter, lantern glow, reeds, shimmer, pier, bucket; spot thumbnails in `art/src/map.aseprite` (64x36, drawn from the lake's layers at that size, each spot's look kept); each layer's day art as its `<layer>_day` layer (2026-12-08: carried over from the prototype's light-theme render, its colors mapped onto our layers; the sun-moon its rays stepped); fireflies, moths, day birds, the duck and reeds drawn by code (`Critters`, `SpotFeatures`); redraw as sprites |
| The angler (parts: legs, bodies, shin, head) | `art/angler/*.png`, rendered from prototype `TypecastWeb.Scene`; moved by `scripts/angler.gd` | AI draft | redraw as a sprite sheet |
| Fish sprites (13, 16x12) | `art/fish/*.png`, drawn by `tools/art/fish.py` | AI draft | replace the emoji in cards, report, catches; redraw fresh from a brief, not traced |
| Odile's portrait and poses | `art/odile/*.png` (24x24 layers: eyes, mouths, head, body), rendered from prototype `GameComponents.odile_face`; posed by `scripts/odile_face.gd`, her caller poses in `data/odile.json` | AI draft | redraw |
| The title lettering ("Merrimoon" on the lake) | `art/src/title.aseprite` → `art/title/`, the Pirata One font (OFL, `fonts/`) set as pixels at 34 px; its depth and moonlight band drawn by `scripts/home.gd` | AI draft | hand-drawn logo |
| Opening art (space layers, the big ark, the shuttle) | `art/opening/*.png`, rendered from prototype `TypecastWeb.Scene`; motion from its style.css in `data/opening.json` | AI draft | redraw |
| Opening text ("In a galaxy", "a considerable distance away...", ..., *sigh*, "You're okay. Let's get you up." over a Get up button (was Begin, then Start fresh; owner picked it 2026-12-09; the line was "Up you get." until it read too British), Launch shuttle, the skip hint) | `scripts/opening.gd`, copied from the prototype | AI draft | |
| Days text (the slot names in `data/constants.json` `slots`; the rest card: "Rest on the ark?", "Tomorrow starts in the morning.", "You dozed off on the pier and woke up on the ark.", "Yesterday: ...", Rest, Not yet, Morning) | `data/constants.json`, `screens/rest/rest_card.gd` | AI draft | |
| The rising-sun emote on Get up | `art/src/emotes.aseprite` layer `1f305-sunrise` (scripted first pass) | AI draft | repaint |
| Sound effects | `audio/sfx/*.ogg`, recorded from prototype hooks.js `Sfx` (87 sounds, the space hum among them, and Odile's 68 spoken hellos; `tools/port/sfx.js`) | AI draft | to be replaced by new recordings |
| Ambience | `audio/ambience/night_calm.ogg`, `night_open.ogg`: the night around the lake; `day_calm.ogg`, `day_open.ogg`: the day (birds, `TIME=day`), recorded from prototype hooks.js `Ambient` as seamless loops (`tools/port/ambience.js`, `ambience.py`) | AI draft | to be replaced by new recordings |
| Music | `audio/music/*.ogg` (7 songs in rotation) and `audio/music/trial/` (4 trial songs), recorded from prototype hooks.js `Music`; the rotation's songs re-recorded with their trip layers as stems in step (`audio/music/stems/`, `tools/port/stems.js`) | AI draft | new recorded pieces (PORT.md) |
| Fonts | `fonts/` | third party (OFL) | not AI; credit in README |
| Store page (text, capsule art, trailer) | Steam | not made | |
