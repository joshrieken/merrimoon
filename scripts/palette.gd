class_name Palette
## Every color the game uses, by name. Scripts use these names, never hex.

## Gold: titles, prices, a met goal, Odile's name, the lamp and warm lights.
const GOLD := Color("ffd98a")

## Lock: a locked spot and the darker gold in pixel art.
const LOCK := Color("d9a640")

## Ink: main text on the dark windows, bright text everywhere, slipped letters.
const INK := Color("eeebff")

## Dim: secondary text and labels, the angler's hand.
const DIM := Color("b6b0dc")

## Frame: window borders, the HUD plate, letters still to type.
const FRAME := Color("cdc8f2")

## Frame dim: hints, unmet goals, typed letters, the plate's shade.
const FRAME_DIM := Color("6e68a0")

## Good: a done or positive mark, XP, filled pips, the starboard light.
const GOOD := Color("9ef5d6")

## Green: the alternate pips in the HUD bar.
const GREEN := Color("3fb89a")

## Pink: a hot fight meter, the cursor, difficulty pips, red lights and lanterns.
const PINK := Color("ff9ec0")

## Blue: the line-tension fill bar.
const BLUE := Color("8ea2ff")

## Bad: the backdrop on a mistyped letter.
const BAD := Color("9a3a6a")

## Warn: orange accents, the purse icon, lamp flicker, the home lantern.
const WARN := Color("f0a070")

## White: the masthead light and white flashes.
const WHITE := Color("ffffff")

## Shadow: text shadows, outlines, and dark ink on pale plates.
const SHADOW := Color("05040f")

## Window: the panel fill behind menus and screens.
const WINDOW := Color("2a2552")

## Window deep: the device's body and the darkest panel navy.
const WINDOW_DEEP := Color("16132e")

## Window hover: a button's fill when focused or hovered.
const WINDOW_HOVER := Color("3a2a7a")

## Glow: the device and comm teal, the lit hand-screen.
const GLOW := Color("6fd8c4")

## Device panel: dark teal fills on the device and comm windows.
const DEVICE_PANEL := Color("0d2328")

## Slate: the device's border and the hand-screen's body.
const SLATE := Color("3a3f55")

## Eye: the angler's eyes, comm waves, pale teal critters.
const EYE := Color("b7fff1")

## Cloak lit: the angler's cloak in light.
const CLOAK_LIT := Color("5d5880")

## Cloak: the angler's cloak, the ark's mast line.
const CLOAK := Color("241f3e")

## Deep night: the rod, reeds, and the darkest pixels.
const DEEP_NIGHT := Color("121024")

## Line: the fishing line and cool pale blue.
const LINE := Color("dfe3ff")

## Lily: lily pads on the water (drawn with alpha).
const LILY := Color("173535")

## Flower: lily flowers and rose critters.
const FLOWER := Color("f3d6ff")

## Reed head: the brown head of a reed and dark brown bits.
const REED_HEAD := Color("4a2e22")

## Wisp: floating wisps over the water.
const WISP := Color("8ff5e6")

## Firefly: the plain critter's body.
const FIREFLY := Color("f6ffa8")

## Firefly glow: the plain critter's halo.
const FIREFLY_GLOW := Color("d6ff6a")
## Bird: a swift crossing the day sky (style.css .bird-px).
const BIRD := Color("3a3258")
## Ribbon-tail: Stillglass's pale bird and its streamer (style.css .ribbon).
const BIRD_RIBBON := Color("f4f0ff")
const BIRD_TAIL := Color("fbe2ff")
## Lamp finch: the dark finch with a glowing heart (style.css .finch, .bird-heart).
const FINCH := Color("2a2a50")
const FINCH_HEART := Color("ffcf6a")
## The duck far out by day (style.css .duck-*).
const DUCK_BODY := Color("7a6550")
const DUCK_TAIL := Color("4a3c30")
const DUCK_HEAD := Color("2e6a52")
const DUCK_BEAK := Color("e6a13a")

## Cream: sparks and cream bits in the scenes.
const CREAM := Color("fff3d6")
## The bobber's water (style.css --water-4, --path): the shadow that comes round before a bite, the rings and
## churn on the water.
const WATER_DEEP := Color("07061c")
const WATER_PATH := Color("e4e8ff")
## A fish's run (style.css .water.running) and a typo's glow (slip-glow).
const RUN := Color("ff5a5a")
const RUN_DEEP := Color("ff3a5a")
const SLIP := Color("ff8278")
## Odile's notes on the report (style.css .report-odile): deep teal, a glowing rim, pale words.
const ODILE_NOTE := Color("0a1c22")
const ODILE_RIM := Color("6fd8c4")
const ODILE_INK := Color("dff7f1")
## The small fish that leaps out of the lake (style.css .leaper-*).
const LEAPER := Color("6fd8c4")
const LEAPER_BELLY := Color("c8fff2")
const LEAPER_FIN := Color("3fa898")
const LEAPER_EYE := Color("0e1a2a")

## Wood: the plant pot and soil.
const WOOD := Color("8a5a3a")

## Moss dark: the plant's deep greens.
const MOSS_DARK := Color("2a4a3a")
## The tackle box's window (style.css .tackle-slots): its green tray, a slot's dark well, an empty slot's dashes,
## and Odile's paper labels.
const TACKLE := Color("3f6a52")
const TACKLE_WELL := Color("142a20")
const TACKLE_LIT := Color("6a9c7c")
const PAPER := Color("f3e6b0")
const PAPER_INK := Color("3a2f1a")
## The pen loop round the word that matters on a paper note (the tackle box code).
const PAPER_MARK := Color("b0405a")

## Leaf: the plant's leaf greens.
const LEAF := Color("4f8264")

## Stone: grey tones in the home scene and the mast tip.
const STONE := Color("9aa2b0")

## Colorblind-safe: stand-ins for the colors that tell things apart (Okabe and Ito's set, apart in lightness as
## well as hue), used through Settings.safe() when colorblind-safe colors are on.
const SAFE_SKY := Color("56b4e9")
const SAFE_ORANGE := Color("e69f00")
const SAFE_YELLOW := Color("f0e442")

## --- drawn effects ---
## Lamp: the lit home lamp's pixel.
const LAMP := Color("ffe6a1")
## Lantern glow: the soft light around the home lantern.
const LANTERN_GLOW := Color("ffd173")
## Star trail: the shooting star's trail on the home sky.
const STAR_TRAIL := Color("d9e6ff")
## Spark trail: the pale specks a shooting star leaves behind.
const SPARK_TRAIL := Color("cce6ff")
## Spark shade: the dark smear under a shooting star's head.
const SPARK_SHADE := Color("131326")
## Warm flash: the warm cross of light at a shooting star's head.
const WARM_FLASH := Color("fff2cc")
## Word pale: the not-yet-typed word on the home sky and the opening's skip hint.
const WORD_PALE := Color("d9d4ff")
## Label shadow: the dark shadow under floating letters and labels on the home sky.
const LABEL_SHADOW := Color("0a081f")
## Hint violet: the hint text under the floating word.
const HINT_VIOLET := Color("b3ade6")
## Junk label: a junk item's floating label.
const JUNK_LABEL := Color("bfbdd9")
## Title glow: the faint violet glow behind the title letters.
const TITLE_GLOW := Color("8c80e6")
## Veil: the dark dim behind the map and screen windows.
const VEIL := Color("050314")
## Sub shadow: the shadow under the title's subtitle.
const SUB_SHADOW := Color("0d0a26")
## Day title: the title's letters by day, deep violet on the pale sky (style.css light --title).
const DAY_TITLE := Color("4528b0")
## Day subtitle: the subtitle by day (style.css light --subtitle).
const DAY_SUB := Color("2a2058")
## Lily sheen: the pale line under a lily pad.
const LILY_SHEEN := Color("bfd1ff")
## Icon dim: an unaffordable or locked icon's tint.
const ICON_DIM := Color("332e61")
## Passage tint: the pink tint on the passage box.
const PASSAGE_TINT := Color("ffccd9")
## Unknown dim: the dark tint on a not-yet-discovered spot or fish.
const UNKNOWN_DIM := Color("0d0a1f")
## Sky trail: the opening's falling sparks.
const SKY_TRAIL := Color("dbebff")
## Cone: the opening's light cone.
const CONE := Color("dbd6ff")
## Ping: the patch marker's expanding ring.
const PING := Color("d9f2ff")
## Halo: the shuttle's glow and halo.
const HALO := Color("a8f5e3")
## Shut tint: the map picture of a closed spot.
const SHUT_TINT := Color("9999b3")

## The weather (WeatherView): rain dimming the sky by night and by day, its streaks by night (white by day), the
## fog by night and by day, the hush snow puts over the night.
const RAIN_VEIL := Color("0e1024")
const RAIN_VEIL_DAY := Color("6c728a")
const RAIN_STREAK := Color("aab4dc")
const FOG := Color("8a90b8")
const FOG_DAY := Color("f2f0fa")
const SNOW_VEIL := Color("c8ccec")

## The rod's lit top edge, moonlight or daylight along it, so it shows against the night (owner, 2026-12-08).
const ROD_LIT := Color("9a92c8")
## The weather's cloud deck: gray cloud by night and by day, a storm's heavier.
const CLOUD_DECK := Color("2a2a44")
const CLOUD_DECK_DAY := Color("b9b8cc")
const STORM_DECK := Color("16162a")
const STORM_DECK_DAY := Color("70708a")
