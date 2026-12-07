# Finishing Merrimoon: the process

Agreed with the owner on 2026-12-06. Read after `CLAUDE.md` and `DEVELOPING.md`. Change it only when the owner
changes their mind.

## Order: the demo first

Finish the demo before building anything new: the first visit (the space opening, the landing, Odile's calls)
and the two demo spots (Stillglass Lake's first two path spots, `Game.demo_spot?/1`). The demo is done when it
passes every quality pass below. New planets and spots (WORLDS.md) come after, each built to the same finish,
reusing what the demo proved.

When asked "what next?", pick the demo's weakest quality pass and propose the work that lifts it.

## The quality passes

The owner's checklist (2026-12-05). Check new work against it, in this order:

1. **Core loop works**: typing, fights, landing fish, money, tackle, the path of spots.
2. **Art direction**: the 320×180 pixel scene, a set palette, light sources, parallax, water shimmer, dithering,
   1px outlines, the pixel fonts (style.css header, STORY.md for the moon energy).
3. **Animation and life**: idle motion everywhere, easing, squash and stretch, particles, transitions.
4. **Juice**: pops, a shake or red flash on mistakes, hit-stop on big moments, buttons that answer hover and
   press, numbers ticking up.
5. **Audio**: the ambient bed (wind, water, the night or day animals); music with a solid beat that builds with
   intensity and ducks under effects; pitch variation on effects; volume and mute remembered; sound unlocked on
   the first press. Music: catchy, a solid beat in every song, legato with dynamics and sections that build,
   still a fishing game. Still unbuilt: separate master, music and effects volumes.
6. **Polish**: 60 fps, sharp on high-DPI screens, transitions, settings, no dead ends or stuck states.

## The pixel grid (owner, 2026-12-07)

16 px is the art's unit. Sprites, items and icons are 16x16 (fish 16x12; the angler 16 wide and two tiles
tall; Odile's portrait 24x24, a tile and a half); UI is laid out on an 8 px half-tile, which suits VT323 at
10-11. The 320x180 screen is 20 tiles across and 11.25 down: spots are painted layers, not tilemaps, so the
part tile is fine. New and replacement art (the Steam pass, PROVENANCE.md) is drawn to this grid.

## How a piece of work goes

1. **New art or a new look: sketch first.** Show a quick mockup (a rough version in the scene and a screenshot,
   or two or three options side by side) before building it fully. Build after the owner picks; they then react
   to the built version. Small fixes to existing art skip this (fix only the flaw: DEVELOPING.md).
2. **Build it**, following CLAUDE.md and DEVELOPING.md.
3. **Check it in a browser** (DEVELOPING.md): 390 and 1180 wide, light and dark, and the leftover-loops check
   after touching the scene.
4. **`mix precommit`**, then commit (Conventional Commits) with its changelog line under the next version.
5. **Report** what changed and keep a running list of what's committed but unreleased.

## Releases: batches when ready

Changes collect; nothing ships per change. When a batch hangs together (a feature with its fixes, or a pass
over one area), suggest a release with the list and a short playtest list (below). A production bug that can't
wait is the exception: say why. The `release` skill cuts it; the owner pushes (pushing deploys).

## Playtest: the dev zone

Before a release, the owner plays it at typecast.lccz.localhost (the dev zone runs this checkout, so
committed and uncommitted work alike; `hub/dev/up.sh` if it isn't running). With the release suggestion, give a short list of
what to try: each change in the batch and where to find it, and anything that needs a fresh player (a new
name at the development sign-in) or a returning one. What the owner finds goes into the batch before the
release is cut.
