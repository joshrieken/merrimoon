# Merrimoon: the star map

Agreed with the owner 2026-12-05 (decisions at the end). Built in stages ("Building it, in order"). This file is the truth for
systems, planets, spots and difficulty, the way STORY.md is for the story.

## Shape

Three levels, each with its own map:

- **Solar systems**, on the **star map**: a few stars far apart, joined by long jump routes. Each system has its
  own kind of light (a pale moon-sun, a dim red star, a hard blue one) that colors every planet in it.
- **Planets** in a system, on the **system map**: worlds circling that star, a short flight apart.
- **Spots** on a planet, on the **planet map** (today's Fish page): the levels, laid out as a path.

Getting around:

- Each spot has **three goals** (stars), e.g. land 3 fish, finish at 95% accuracy, hold a 30-key streak. Stars
  show how well you did and open the next spot.
- Each planet ends in a **trophy spot**: one named fish, a longer fight. The flight to the next planet opens with
  a first star at the spot before it (owner, 2026-12-09: no mastery needed to move on; DESIGN.md "Planet to
  planet"); the trophy is part of mastering the planet.
- The last planet's trophy in a system opens the **jump** to the next system: a bigger moment (the Merrimoon
  folds its sails, Odile counts down, the sky changes color on arrival).
- Money keeps its job: tackle, skills, and permits for side spots (off the main path: better fish, better pay).

## Difficulty: from your own speed, upward

The goal is to make you faster than you are now, whatever that is. So difficulty isn't a fixed number of words
a minute: it's set from **your pace** and climbs a little above it.

**The tuning (the placement test).** Before the first spot, after the shuttle lands: Odile tunes the reel to
your hands. "Before we start, let me tune your reel. Type the water for half a minute, your normal speed."
- About 30 seconds of a calm passage: no fish, no tension, no snaps. A timer ring fills; it ends mid-word.
- It measures words a minute and accuracy, and sets your **starting pace**. A phone measures under the phone
  rule (no punctuation or capitals) and keeps its own pace, since phone and keyboard speeds differ a lot.
- Your pace starts a little under the result (85%), so the first spots' goals are all within reach; your
  trips raise it from there (decided 2026-12-05).
- She says it back plainly: "40 words a minute, 96% clean. I've set the water a bit under that to start, at 34."
- Retune any time from the ☰ menu (it moves your pace to the new result).

**Your pace after that.** Measured from every trip's calm stretches (not the fights, where rhythm matters more
than speed): the median of your last 10 trips. It rises as you get faster. It falls only slowly, and never
below 80% of your best, so one bad night doesn't make the game easy again.

**Spots are set as a stretch over your pace.** Each spot has a stretch, and the water's pull (drag) is your
pace × stretch:

| Where | Stretch | Feels like |
|---|---|---|
| Stillglass spots 1 to 3 | 70% → 85% | Comfortable: learning the rules, not racing |
| Stillglass spots 4 to 6 | 90% → 100% | Your normal speed |
| Saltmere | 100% → 105% | Just past it |
| The Ember Reach | 105% → 110% | Pushing |
| Coldharbor | 110% → 115% | Hard |
| The Drift | 115% → 120% | Your best and a bit |
| Trophy fights | the planet's top + 5% | A real effort |
| Side spots | a step above their planet | Optional push |

Because your pace rises as you improve, every spot follows you: replaying Stillglass at 50 wpm still asks for
70% of 50, not of where you started. Tackle and skills still make the water easier, so a hard spot can be
bought down a little; nothing makes it trivially easy.

**Seeing it.** The Log shows your pace over time ("You started at 34. You're at 41."), with your best trip. A
spot's goals include one about pace (e.g. finish above your pace), so stars reward getting faster.

**Unchanged.** Rewards per spot are fixed (no extra pay for a low test). The speed board uses your actual words
a minute, so a low pace doesn't help there. Planets can be added later without changing anything here: a new
planet takes a stretch between its neighbors.

## Planet 1: Stillglass, the beginner planet (Lanternfall system)

The home planet: the moonlit lake and pier the game has now. Its job is to teach. It starts with the tuning
(above), then: **One new thing per spot**,
taught by Odile's one-line notes on the comm (a small strip, not the full call) on the first visit to that spot.
Nothing but the passage shows while typing (2026-12-06), so the rules (start, bite, tight, the phone rule) wait over
the water before the countdown until a key or tap, and what she says about how it went (a first fish, a snapped
line, a first streak) is on the trip report. The first-visit call shrinks to 4 lines: hello, the Merrimoon up there, the job, let's tune
your reel.

| # | Spot | Teaches | How it's set up |
|---|---|---|---|
| 1 | **Stillglass Lake** | Typing the water | Short passage (about 90 characters), one bite, the line can't snap (tension stops short of full). No streak bar, no counters. Odile: "Just type what's on the water. Steady beats fast." At the bite: "That's one! Keep the rhythm through the underlined words." |
| 2 | **The Reedbed** | Tension and spare lines | Two bites. Tension is real and forgiving; the spare lines show. On the first slip: "See the line tighten? Right keys calm it." First snap: "That's a spare gone. You've got three." |
| 3 | **Lantern Shallows** | Streaks | The streak bar appears. A rare fish here only comes to a streak. At 30 clean keys: "Streak! Now the shy ones come up." |
| 4 | **Mistfall Creek** | A hazard (mist hides words) | First hazard, mild. (The Shop still comes in after the second trip.) |
| 5 | **Old Weir** | Skills (`[ ] \`) | The first skill is free here, with a note when it's worth using. |
| 6 | **The Glass Deep** (trophy) | A trophy fight | **The Stillfin**, a pale fish that's been in the lake longer than the town. Longer fight, three bites in a row. Landing it opens the system map and the flight to Saltmere. |

Side spots (permits): Koi Garden (today's Quiet Pond: koi and lanterns), Night Ferry Landing.

Phone rule note (punctuation and capitals optional) moves to the first trip on a phone, as a one-line note.

## Looks: every planet distinct, every spot distinct

Owner's rule (2026-12-05): each planet must feel like its own world, and each spot on a planet like its own
place. Two layers:

- **The planet** sets the palette (sky, hills, water, the star's light), the sky's contents, and how its water
  behaves (still, tidal, glowing, frozen, heaving). Nothing on one planet's spots should pass for another's.
- **The spot** adds one signature thing you'd recognize from a thumbnail, its own water tint, how clearly the
  sky reflects (`--reflect`), and the color of its rare drifting motes (`--drift`).

Every place also gets the shared water life (Scene): the sky reflected, fish shadows cruising past, rise
rings, a shadow round the bobber before a bite, rings when it takes, churn while it runs, a splash when it
comes out, and once in a long while motes of light lifting off the water.

Stillglass (built):

| Spot | Signature | Water |
|---|---|---|
| Stillglass Lake | Wisps and lilies; the sky lies in the water almost whole | Glass (`--reflect` 0.34) |
| The Reedbed | Reeds on the far shore and close by, cattails, swaying; lilies; firefly-green motes | Greener, reeds break the reflection |
| Lantern Shallows | Lamps on poles standing in the shallows, their light rippling on the water; stones showing through; gold motes | Clear and shallow, bluer |
| Mistfall Creek | The falls off the far hills, white water at their foot; fog | The fog hides the sky in it |
| Old Weir | A low stone weir across the water, broken in one place, spilling white; foam running | River water, the sky broken up |
| The Glass Deep | Something very big and pale far down, once in a long while; silver motes | Darkest and stillest: the clearest mirror |

Side spots keep their own (koi and paper lanterns, the racing river, the cavern, the storm, the eclipse).

## Planet 2: Saltmere (draft, waiting for the owner's yes)

Lanternfall's second planet. White tidal flats to the horizon, shallow water that moves, and two moons: Hale,
big and pale like Stillglass's, and Pip, small and quick, which crosses the sky while you fish. The town,
also Saltmere, stands on stilts over the flats and tells time by the tide (tide tables nailed to every
door). It buys your catch like Stillglass's town does.

**Getting there.** Landing the Stillfin opens the system map: the pale star in the middle, Stillglass and
Saltmere circling it. Picking Saltmere plays the flight: the shuttle takes you up to the Merrimoon, the
Merrimoon crosses (stars sliding past, Odile saying where you are), the shuttle sets you down on Saltmere's
stilt walkway. The first time is the full scene; after that it's short, and holding a key skips it as now.

**The tide (the planet's hazard).** The tide comes in and goes out over a trip. As it comes in, the lines
below the one you're on drift down a little and blur, as if under deeper water; as it goes out they come
back up. The line you're typing never moves. Mild at the first spot, stronger later.

**Look.** Pale sand and salt-white ground instead of hills, low dunes, the stilt town on the skyline with
lit windows; a teal-violet night with two moons, both reflected; by day bright, washed, almost white. The
water is shallow and clear, the sand ridges showing through it.

**Spots** (the path; stretch from 100% to 105%, the trophy at 110%):

| # | Spot | Teaches | Signature | Water |
|---|---|---|---|---|
| 1 | **The Flats** | The tide, gently | Ankle-deep water to the horizon, sand ridges under it, both moons reflected whole | Clearest, palest |
| 2 | **Stilt Row** | Fish that dart between posts (shorter, quicker bites) | Under the stilt houses: posts, hanging nets, lamplight falling from windows above | Dark between the posts |
| 3 | **The Channel** | Current that turns with the tide | Sandbars either side, the water's lines running one way, then the other | Deeper blue, moving |
| 4 | **Shell Banks** | Longer fights | Banks of pale shells that chime when the water moves over them (their own sound) | Bright, glinting |
| 5 | **The Barge** | Two fish at once (a bite during a fight) | An old cargo barge half sunk on the flats, crabs on its rail | Gray-green, still round the hull |
| 6 | **Warden's Pool** (trophy) | A trophy fight | A deep round pool left by the tide, ringed with black rock, glass-still while the flats move | Black and very still |

Side spot (permit): **The Race**, a tidal race between two islands (today's Fast River, id 3), a step above
the planet at 108%.

**Fish** (invented, from here on):

| Fish | Rarity | What it is |
|---|---|---|
| Sandskipper | common | A flat, sand-colored fish that skips along the bottom |
| Glassback | common | Clear enough to see the sand through |
| Stiltfin | uncommon | Long thin fins it stands on in the shallows |
| Lampeye | uncommon | One pale glowing eye; the town hangs their skulls as night lights |
| Shellguard | uncommon | Lives in a borrowed shell and won't leave it |
| Twin-moon Bream | rare | Two pale spots, one big, one small |
| Brine Eel | rare | Long, silver, comes up when the tide turns |
| **The Tidewarden** | trophy | Huge and slow, crusted with shells; the town says it decides when the tide turns |

**Goals** follow Stillglass's pattern (fish, accuracy or a clear, pace), with one new kind: *land a fish
while the tide is in*.

**Passages** (eight per spot, Saltmere's own, read in order: logs, letters, notices): digging bait at low tide, reading a tide table, the
neighbors in the next stilt house, Pip crossing, salt crust on your boots, nets drying on a rail, the
barge's old name painted over, the shells chiming at night, the walk back before the water comes in.

**Open questions for the owner:** the moons' names (Hale and Pip); the tide as described, or something
milder; the full flight scene the first time; the fish names.

## The rest (sketches)

Each planet: its own palette and sky (tinted by its star), a town that buys your catch, one odd fact, its own
passages (eight per spot, same rules as now), 5 to 6 spots, invented fish, a trophy.

**System 1, Lanternfall** (home). A pale star that looks like a big moon; nights are long and silver. The jump
out of it is the first time the sky goes a different color.

| Planet | Look | Odd fact | Hazard | Trophy |
|---|---|---|---|---|
| **Stillglass** | The moonlit lake and pier (the game today) | The lake is so still the town uses it as a mirror | Mist (late spots) | The Stillfin |
| **Saltmere** | White tidal flats, a sky with two moons | The town tells time by the tide, not the sun | Tide: the water's words shift a line now and then | The Tidewarden |

**System 2, The Ember Reach.** A dim red star; everything is warm-lit and close.

| Planet | Look | Odd fact | Hazard | Trophy |
|---|---|---|---|---|
| **Underlight** | A cave world, water that glows from below | The town eats only at night, and night is most of the year | Dark: words fade in and out | The Lampjaw |
| **Cinderwell** | Hot springs, steam, black rock | The water is warm enough to cook in | Steam: bursts blur the water | The Ember Carp |

**System 3, Coldharbor.** A hard blue-white star; sharp shadows, cold air.

| Planet | Look | Odd fact | Hazard | Trophy |
|---|---|---|---|---|
| **Hush** | A frozen world, fishing through holes in the ice | Sound doesn't carry; the town signs | Frost: stop too long and words ice over | The Quiet One |
| **Galewater** | Open ocean, storms, a floating town | The town moves with the weather | Gale and swell: the box heaves | The Long Marlin |

**System 4, The Drift.** No star at all: a dark patch where the Merrimoon lost its tanks. One planet, lit only
by the ark's own lamps.

| Planet | Look | Odd fact | Hazard | Trophy |
|---|---|---|---|---|
| **The Drift** | Black water, wreckage | No town; only someone else's register pages | All of the above, in turns | To decide (the dawnfin is now the mastery ending, DESIGN.md) |

The Drift ends the main story (STORY.md "Last season", "The unnamed tank").

## What happens to today's seven regions

Saves keep everything. Today's region ids map onto the new spots, and a permit already bought stays bought:

| Today | Becomes |
|---|---|
| Stillglass Lake (0) | Stillglass Lake, Stillglass spot 1 |
| Quiet Pond (1) | Koi Garden, a Stillglass side spot |
| Misty Creek (2) | Mistfall Creek, Stillglass spot 4 |
| Fast River (3) | A Saltmere side spot (a tidal race) |
| Deep Cavern (4) | Underlight (Ember Reach) |
| Stormy Ocean (5) | Galewater (Coldharbor) |
| The Abyss (6) | The Drift |

Anglers already past the tutorial get its spots marked done (one star each) so nobody repeats it. Anyone who
already owns a later region's permit can fly or jump there straight away.

## Building it, in order

1. **Stillglass as the tutorial** (built 2026-12-05, unreleased): the tuning and pace (stored per angler, keyboard and phone apart), spots 1 to 6, Odile's one-line notes, spot goals and stars, the call cut to 4 lines,
   the Stillfin. The Fish page becomes Stillglass's planet map. Old regions mapped as above. (One release.)
2. **The system map and Saltmere**: Lanternfall's map (two planets round the pale star), the Merrimoon's flight
   between them, Saltmere's spots, fish, passages and look. (One release.)
3. **The star map and the jump**: the systems view, the jump scene, the Ember Reach with Underlight. (One release.)
4. **One planet per release after that**: Cinderwell, Hush, Galewater, The Drift.

## Decided (2026-12-05, the owner took every proposal)

- Names as above. 4 systems, 7 planets to start; planets can be added later.
- Stars from a spot's goals open the next spot; permits (money) only for side spots.
- Earth fish names on Stillglass; invented fish from Saltmere on.
- Stillglass's notes show the first time only.
- The tuning is 30 seconds and required before the first spot.
- The stretches above are the starting values, to tune once people play.
