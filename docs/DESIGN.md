# Merrimoon: the game as a whole

The shape of the whole game: how long it is, what a player does, and what keeps them playing. Agreed with the
owner 2026-12-08. STORY.md is the truth for the story, WORLDS.md for systems, planets, spots and difficulty,
PORT.md for how it's built; this file is the truth for the game's design as a whole. Change it first when the
design changes.

## The aim

A cozy game in the genre of Stardew Valley (owner, 2026-12-08: "a Stardew Valley type scenario if the features can
justify it"): a place you build up, people you get to know, reasons to come back each day, and a long optional
tail. Our own design, never a copy of any game.

- **Length**: a main path of about **8 to 12 hours**, ending at the Drift (STORY.md), then a long optional tail
  for players who love it: finishing the register, building up the ark, daily requests, their pace. Some will play
  30 hours; nobody has to.
- **Not all typing** (owner, 2026-12-08: "it might be too much for it to be entirely typing"). Typing is tiring in
  a way most game verbs aren't (full attention, the hands working), so sessions of 20 to 45 minutes are natural,
  and the typing alone would carry maybe 5 to 8 hours. The game gives the hands and the focus a rest between
  outings with other things to do.
- **Half and half**: fishing stays the heart of it, but about half of a session goes to the ark, the towns and
  the rest, the session flowing between them.

## What the player does

**Fishing (typing)**: the outing as it is (the passage, bites, tension, spares, streaks, hazards, skills). It must
keep changing as you go: each world adds a twist to how you type, not just harder numbers (WORLDS.md: Saltmere's
tide blurring lines, fish that dart, two fish at once; frost icing words over; and so on).

**The ark (building up a place)**: the game's farm, so to speak, and the collection's payoff.
- **Tank keeping**: every species you've caught in its tank; feed, clean, set the water and the light; happy tanks
  glow, fish grow and show off. Empty tanks stay dark until their species is found.
- **Arranging the hull**: place tanks, rooms, plants, lights and signs along the glass.
- **Visitors**: open the ark as a traveling aquarium on each world; visitors stroll through and pay to see it,
  more for rare fish and nicer rooms.
- **Breeding and settling** (later): pairs breed; young can be settled on worlds whose water has gone quiet, and
  those spots change over time (more fish, wildlife, people fishing there). This is the story's mission made
  playable (STORY.md: some fish "get settled on worlds whose own water has gone quiet").

**On the ground (towns and people)**:
- **Walking each world's town and shore**: the angler moves around, talks to people, pokes at things, finds scraps
  (the pier's pokes grown into places).
- **People**: a handful per world (the chandler, a client, a kid on the pier...); talk, fill their orders, give
  fish; friendships grow with small stories.
- **Client orders**: people order fish; filling orders pays well and tells small stories.

**Around a trip (light choices)**:
- **Bait and tackle**: pick a bait or lure before casting; it changes which fish come (with the weather, the time
  of day and the Moonpager's Forecast, a small puzzle).
- **The galley**: cook spare catch into meals that help the next outings; Odile has opinions about recipes.
- **Photos**: snapshots of each species' first catch, and photos taken from the Moonpager (PORT.md "the
  Moonpager").

Not chosen for now: flying the shuttle by hand, charting jumps on the star map.

## What keeps them playing

- **Getting faster**: the pace system (WORLDS.md) follows you up; the Log shows it over time, with personal bests
  and a better-than-last-week line. Typing has this built in, rare in games.
- **Collecting**: the register and the ark's tanks; rarities; fish that come only on a streak, in certain weather,
  at a certain time.
- **Coming back each day**: Odile's daily request (one fish or a goal, with a reward), client orders, time-and-
  weather fish (dawn, night, fog, snow), the daily secret cast, your pace over the week. These suit typing's short
  sessions.
- **The story pulling forward**: the passages read in order as a serial on each spot, Odile, and the mystery of
  the last run, the unnamed tank and the Drift (STORY.md).
- **Building something**: the ark growing room by room, visitors, settled worlds changing.

## Fishing and selling (owner, 2026-12-09)

Fish are caught and sold, as now ("Sell the catch" stays): one of each species is kept on the ark, the rest sold
in town. The worlds fished are ones whose water is in trouble, and the game makes a quiet point about the circle of
life (STORY.md "Fishing, honestly"), never a lecture. Settling fish on worlds whose water has gone quiet stays part
of the ark's later play.

## Where money goes

Selling fish (and later visitors, orders, bounties) keeps the ark flying, and money keeps a purpose all game:
- **Gear per planet**: each planet's harder water has its own tiers of tackle.
- **Ark upgrades**: tank rooms, lights, decorations.
- **Cosmetics**: shuttle looks, Moonpager cases, wallpapers and ringtones, angler cloaks.
- **Fuel for travel**: flights between planets and jumps between systems cost money, so selling fish funds
  exploring.
- Permits for side spots, as now.

## Building it: prove the core first

Before building the rest, make Stillglass's first 1 to 2 hours really good, put it in front of a few playtesters
(PROCESS.md), and watch where they stop: that tells whether the typing holds attention, which no plan can. Then
stage the rest, one piece at a time, each one small and good: likely the ark's tanks (the collection's payoff)
first, then the first town and its people, then bait and the galley.

Each of the big pieces (the ark, walkable towns) is about as much work as the fishing itself; the writing (passages,
people, orders) is the cost only the owner can pay (PROVENANCE.md). Keep the counts modest.

## Decided 2026-12-08 (the first questions)

- **Days are in-game days**: a day runs morning to night over about 6 to 8 outings (20 to 30 minutes of play),
  then you rest on the ark. Time-of-day fish become something you plan for; a player can play as many days as
  they like in a sitting. The menu's time-of-day setting goes once days are built.
- **Seasons where they fit, per world**: different worlds circle different stars, so no shared calendar. One day
  count runs for everything; a world that has seasons turns through its own kinds at its own pace (Stillglass's
  ordinary seasons, Saltmere's high and low water, Hush's long winter and short thaw), each changing the look, a
  few fish and maybe a spot; the rest stay in one season all the time (owner, 2026-12-08: an ice world always frozen, a lava world always burning, a cave, the Drift), which is part of their character. The Moonpager shows
  each world's season.
- **People**: 3 to 4 per world (the chandler, a client, a local character, maybe a kid), about 25 in all.
- **The ark's first version**: walk the tanks. Ride the shuttle up and walk the hull: every species caught swims
  in its own tank, empty tanks dark, with simple care (feeding). Visitors, decorating, breeding and settling come
  after.

## Decided 2026-12-08 (days, nights, the Moonpager)

- **A day is five slots** (morning, midday, afternoon, evening, night), the light moving by slot; the number is one
  value in the data, to tune after playtests. (Built 2026-12-09: `Days` autoload, the slots in `data/constants.json`
  `slots` with the two late ones; a fishing outing spends a slot when its report closes; poking the ark at home
  asks to rest; a card sums up the day each morning; Save `tired` is set when the angler dozes off, for the
  tiredness still to build. A new afternoon light joined morning, noon, evening and night; the late slots share
  night's look for now.) In the manner of the time-blocks genre (owner: "like in Recettear"),
  big activities each cost a slot and every slot is a choice:
  - a **fishing outing** (new species, the catch to sell, the passages' story);
  - **opening the ark to visitors** (steady money, more for rare fish and nicer rooms);
  - a **town errand** (orders, the market, a visit with someone).
  Small things are free: feeding tanks, arranging the hull, Odile, the Moonpager, cooking a meal, short walks.
  This is also how the hands rest: a player tired of typing spends a slot on the ark or in town and the day still
  moves.
- **Resting**: resting on the ark ends the day (it saves, sums up the day: catch, money, tomorrow's forecast); a
  natural place to stop a session (a day is about 25 to 30 minutes).
- **An erratic schedule is allowed**: you can push on past the five slots into the late night. Tiredness builds
  (the reel feels heavier, a little more line pull per slip; the angler yawns); rest clears it; it never blocks
  play. Staying up has its rewards: night-only fish (some only on certain worlds or moons), strange events (a
  meteor shower, the lake glowing, the big pale thing in the Glass Deep surfacing; photographable), night people
  (a ferryman, a stargazer, with their own orders and stories) and story moments (Odile awake late; clues about the
  last run).
- **The Moonpager in this design**: Messages carry townspeople's orders and news (and Odile's); Map travels between
  spots, worlds and up to the ark; Forecast shows tomorrow's weather, the world's season and which baits suit it;
  a new **Calendar** app shows the day count, each world's season, requests due and events.

## Decided 2026-12-08 (the town, bait, the galley)

- **Stillglass's town**: a small lakeside town, a short street up from the pier: the chandler's (the Shop), a
  market stall that buys fish, a few houses, a notice board for orders; walked left and right, a screen or two wide.
- **A town errand** (a slot) can be: filling orders (the notice board, Messages; good pay, small stories), market
  day (selling the catch, prices moving with the season and with how much of a fish has been sold), visiting
  someone (a short scene, a gift, the friendship growing), or an errand job (a small non-fishing task: mend a net,
  deliver a parcel, help at the ferry, as a little scene).
- **Bait**: picked before casting, one per outing; a few kinds, each drawing certain fish (worms for the common
  ones, glowbait at night, sweet dough for koi...); bought, cooked in the galley or dug up.
- **The galley**: cook spare fish into meals; one eaten gives a boost for the day (less tiredness, a steadier line,
  rarer bites); some recipes found or traded.

- **A town slot is one trip to town**: walk the street and do what you like there (fill orders, sell, chat);
  shopping and selling never cost extra, but a visit with someone or an errand job ends the trip.
- **Late nights**: two late slots (late night, the small hours); after them the angler dozes off on the pier and
  wakes on the ark, a little tired the next day.

- **A hydroponics bay on the ark** (owner, 2026-12-08), small and free (tending costs no slot): a few planters,
  plants ready over in-game days, seeds from the chandler's and from new worlds. It grows for the fishing: bait
  ingredients (grain for dough, glowmoss for night bait, worm beds in the compost), tank plants (happier tanks,
  nicer for visitors), the galley's herbs and greens, and fish food (algae, duckweed). It supports fishing and
  never competes with it.

## Planet to planet (owner, 2026-12-09)

- **No mastery needed to move on**: the next planet opens with a first star at the spot before the trophy spot
  (on Stillglass, Old Weir), which opens the trophy spot and the flight onward together. By then the planet has
  taught what it teaches; everything else stays as reasons to come back. On Stillglass that's about 30 to 45
  minutes in: six spots opening in a line (any one star opens the next), the gear for the far water.
- **What stays optional** on each planet: the other stars (18 on Stillglass), the trophy (the Stillfin needs the
  far water: a Line, then a long last fight), the far and rarer fish (Lure 2, Line 2), the weather-and-time fish,
  the side spots (permits), the passages read to the end, the skills.
- **Mastering a planet**: every star, its trophy, every species of it in the register. Friendships are not part
  of it (they depend on writing and time; they have their own rewards: recipes, baits, scenes). A small reward
  for each planet mastered: its badge on the star map and something for the ark (a showpiece tank, a decoration,
  a cosmetic).
- **Every planet mastered: the unnamed tank** (the grand prize, and the story's ending):
  1. From the register pages filled on every world, Odile works out where the species lost on the last run (the
     dawnfin, STORY.md "Last season") might still survive: a hidden world opens on the star map, quiet and
     strange, no town.
  2. The last fish is not a monster fight: a long, steady catch, the hardest rhythm in the game, typed over a
     passage that is the story's last letter.
  3. The tank that sat dark all game is lit.
  4. You settle the species back on its home world, which comes alive again over the following days.
  5. Odile comes down for the first time, in a little body she built, and stands on the shore with you.
- **Afterwards: master mode**: every world remixed and harder, golden variants of every fish; the leviathan (the
  galaxy's biggest fish, a fight in stages) as an optional challenge there.
- **Every friendship mastered**: a festival night on the ark: everyone you befriended on every world comes aboard
  to see the aquarium.
- **The Drift** still ends the main path (WORLDS.md): it tells what happened on the last run and points the way;
  the dawnfin itself is the mastery ending, so the Drift's trophy needs a new fish (to decide).

## Next (owner, 2026-12-08)

Finish Stillglass first: make its first 1 to 2 hours really good and playtest them before building days, the ark
or the town.

## Still to decide

- Tiredness in numbers (after playtests).
- Photos in detail (PORT.md "the Moonpager" has the outline).
- People: who the 3 to 4 on Stillglass are, their stories and orders.
