# Left out of the port (the demo's checklist)

Found 2026-12-07 by going through the web prototype screen by screen against the Godot demo (PORT.md "Milestones": the left-out check). Work through it in the polish pass; strike items as they land. Paths: H = ../typecast/priv/static/assets/js/hooks.js, S = its style.css, L = ../typecast/lib/typecast_web/live/.

Godot side is merrimoon/scripts or screens. Every item below was grepped in Godot and found absent unless marked "unverified".

## Top 10 (most noticeable first)
~~1. Idle moves of the standing angler: stretch, shuffle, stargaze + streak, bucket peek, toss/stone skim, hands clasped/rub, plus the five cloak bits (fish peeks out, moth to lantern, biscuit, airing the cloak, checking the comm). Only blink exists. [large]~~ (done)
~~2. Night ambience (breeze, pines, crickets, frog, owl; birds by day) under/between the music. Godot has only the opening's space hum. [large]~~ (done: recorded night loops, calm and open; no day birds, the game is night)
~~3. Trip countdown 3-2-1 with "count" sound, rod stowed/readied, cast on "1" (H:3326, 3220-3258). Godot casts, then you type at once. [medium]~~ (done)
~~4. Live trip counters WPM / Accuracy / Fish (trip_live.ex:150-153). Godot shows only passage, Line meter, Spares. [small]~~ (done)
~~5. Report: SUCCESS!/OUT OF LINE! banner, count-up of each number with "tick" sound, total XP row, "Your pace: N words a minute (up from M)", "Level N!" line (H:4286-4357, L/trip_live.ex:200-310). Godot report is static text; level-up is only a sound. [medium]~~ (done; the body scrolls when it would be taller than the screen)
~~6. Spot 7 "tight" note ("When the line tightens...") and the first-trip "phone" note are dropped: main.gd:556 queues only start and bite. Spot data has the line (data/spots.json:62). [small]~~ (done)
~~7. Odile's briefing note has no face/mood/emote and no "Press any key to start" gating look (H:3368-3452); Godot is a plain text box (main.gd:_next_note). Report notes also lose her face/mood (trip_live.ex:263-275). [medium]~~ (briefing done; report notes still plain)
~~8. Mood music during a fight: a pulse + shaker join at a bite, a heartbeat kick from 70% tension (Sfx.mood, H:3588, 3669; Sfx.rush H:3651). Godot music never reacts. [large]~~ (done: each song's layers recorded as stems in step, faded in by the trip)
~~9. Going to another spot: the shuttle comes down, angler boards with the bucket, ark glides off, shuttle sets them down at the new spot (H:2415-2536, Trip intro `dropoff` H:3224). Godot swaps the lake art in set_spot (main.gd:283) with no travel. [large]~~ (done)
~~10. Catch effects: the fish rides the line up to the rod (reelIn H:3987), splash, per-rarity water flash, "thrill" jump on rare/legendary (H:3641-3642), bobber/head bite reactions. Godot only floats text and plays sounds (main.gd:_float_fish). [medium]~~ (done)

## The angler (checked 2026-12-07 against style.css and hooks.js)
Ported: idle moves and the five cloak bits, breathing and mist, the look round and glances, the stride, the
Earshell out of the cloak, the four poke answers, the rod stowed and readied, the trip's eyes and legs, tense /
danger / rush / running, flinch and sore eyes, recoil at a snap, the thrill, cheer and slump, the bucket carried,
the hop up after a trip, the turn's eye slide, boarding the shuttle and being set down at another spot
(`Travel`). All of them are ported.

## Opening / landing
- ~~No gaps found beyond: hatch.ogg and ramp.ogg do not exist in audio/sfx, so opening.gd:312-316 plays nothing for hatch/ramp. [small]~~ (done: recorded from the prototype)
- ~~Reduced-motion version (comm just opens, no big hello) not present; see Accessibility. [small]~~ (done)

## Odile's calls (comm.gd, odile_face.gd)
- ~~Text speed setting (Slow/Normal/Fast/Fastest/Instant) and its menu switch (H:2353-2395; layouts.ex:200). Godot fixed at "normal" (comm.gd:18). [small]~~ (done)
- ~~Spoken hello is a recorded file per hello (hello_N.ogg), fine; the day/night-only hello filter (H:5150) unverified in comm.gd:229 (it picks any index). [small]~~ (done: day hellos never picked, the game is night)

## Home between trips (home.gd, hud.gd)
- ~~Idle moves (Top 10 #1); idle sounds idleStretch/Step/Star/Blub/Rub/Cloak/CloakShut/Moth/Crunch/Flap/Comm/Skip* exist as .ogg but are never played. [large]~~ (done)
- ~~Angler poke has 3 moves; web has a 4th: stands with hands clasped (H:4433-4449; home.gd:_poke_angler). [small]~~ (done)
- ~~Title sparkles winking every second or so and a moonlight band crossing the letters every ~12 s (Home.twinkle, H:4177-4205). [small]~~ (done)
- ~~Fish leaping out of the lake before Call Odile appears (FishFirst, H:4359-4395, two splashes). [small]~~ (done)
- ~~Secret word: typing "cast" on Home rains fish and gives $100 once a day (H:4160-4170; anglers.ex:172, flash "secret-cast"). Not in Godot. [small]~~ (done)
- ~~Lily poke: half the time a small fish leaps out beside the pad (H:4560); home.gd only rings/darts. [small]~~ (done)
- ~~Stone skim after a toss: rings with idleSkip, idleSkip1, idleSkip2 (H:4700-4712). [small]~~ (done)
- ~~Dock "fresh" unlock: new button pops in (scale from 0.2) and glows 4 times (S:1878-1881). hud.gd just shows tiles when unlocked. [small]~~ (done)
- ~~XP and level counters in the purse count up like money (Bump, H:4245-4284; hud.gd animates gold only). [small]~~ (done)
- ~~Tackle box: slot rows bump when bought (Bump on shop slots, shop_live.ex:62). [small]~~ (done)
- ~~Bag: sold rows sink out (phx-remove sink, inventory_live.ex:44); Godot just refreshes. [small]~~ (done)

## Map / spots (spot_map.gd)
- ~~Odile's first-time map note and the "Call Odile" button on the map (map_live.ex:17-56, 134-153). data/odile.json has chart.planet text but nothing reads it. [medium]~~ (done: the planet note; the chart and system views are still to come)
- Keyboard: Godot has arrows/Enter/Esc; web Retune link lives in logbook text (logbook_live.ex:67), Godot says "from the menu" (fine, not a gap).

## The trip (main.gd, fight.gd, trip.gd)
- ~~Countdown, live stats, notes, catch effects (Top 10 #3, 4, 6, 7, 10). [see above]~~ (done)
- ~~"A shadow comes round the bobber" two words before a bite (scene "stirring", H:3573-3575). [medium]~~ (done)
- ~~Run: during a fish's run the meter flashes and the water/scene shake (classes run/running, H:3472-3478); Godot only plays "run". [small]~~ (done)
- ~~Typo feedback: water "slipped" shake, head flinch, eyes "hurt" (H:3537-3547). Godot has angler.flinch and a bad-color highlight but no eyes-hurt/water slip. [small]~~ (done)
- ~~Bite feedback: bobber 'bite' plunge exists (bob_dip); scene 'bit' flash, "fish-on" scene state and rod bend (H:3590-3594) unverified. [small]~~ (done)
- ~~Snap (spot 7): recoil, eyes hurt, "snapped" state for 2 s with the line locked, announce text (H:3676-3705). Godot shows "Snap!" float and sound; lock/recoil unverified. [small]~~ (done: recoil, sore eyes, the 2 s lock in fight.gd)
- ~~Skill button: cooldown sweep animation (--rest) and 💥/icon float on use (H:3707-3731); Godot shows seconds on the button, no float. [small]~~ (done)
- ~~Report close: ✕ and Esc close; Cast again / Sell the catch / Other spots buttons (trip_live.ex:290-295). Godot has one "Back to the water" button. [small]~~ (done)
- Trophy line "The Stillfin is in the register" (not in demo spots, ignore).
- "Click or tap the water to keep typing" focus hint: not needed on desktop.

## Sound / music
- ~~Web Sfx names never played in Godot: count (countdown), idle* (12), pokeRustle/pokeRoar (spot scenes, not home). All have .ogg already except hatch/ramp (missing both file and effect). [small each]~~ (done: count and idle* play; pokeRustle/pokeRoar wait for spot scenes; hatch/ramp recorded)
- ~~Music ducks a little under every sound (H:752). Godot music does not duck. [small]~~ (done)
- ~~Music on/off switch and "Next song" with the name playing (layouts.ex:59-90). Godot: volumes only in menu.gd. [small]~~ (done)
- ~~Ambience volume slider (the night around the lake); Godot has an Ambience bus but no ambience. [small, with Top 10 #2]~~ (done)

## Menu
- ~~Start over (with the fade to dark, Dialog H:4967-4985). Godot menu: Resume, Leave trip, Tune, Fullscreen, volumes, Quit. [small] (maybe deliberate: save reset)~~ (done)
- ~~Text speed, Next song, Music toggle (above).~~ (done)

## Accessibility
- ~~Reduced motion everywhere (motionOk, ~40 call sites; S:1881 and others). Godot has no reduced-motion setting (PORT.md:35 lists it as baseline, not built). [medium]~~ (done: Settings.motion, Auto follows the device; the pause menu's Motion)
- ~~Screen-reader announcements (this.announce: bites, landings, snaps, briefing; H:3371-3441, 3639, 3699). [large]~~ (done: `Announce` autoload, a polite live region: the tuning, Odile's brief and comm lines and map note, bites, landings, bonus fish, snaps)
- ~~Remappable keys, slower-pace option, colorblind-safe colors (PORT.md:35): none in code. [medium]~~ (done: the pause menu's Accessibility page: Fish pull 100/80/60%, Colors Standard/Colorblind-safe, a row per key)
- Phone rule (relaxed case, skip punctuation) is touch-only; ignore.

## Unverified / maybe fine
- ~~Whether angler 'thrill' hop on a rare catch exists via angler.cheer (cheer is used only on a cleared passage, main.gd:_on_finished).~~ (done: angler.thrill on a rare or legendary catch)
- ~~Whether the hello's "hand wave" emoji rows from HELLOS[0] match odile.json; looked ported.~~ (checked: all 68 HELLOS rows match data/odile.json)
