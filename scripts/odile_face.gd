class_name OdileFace
extends Control
## Odile's portrait on the comm (the prototype's odile_face and its style.css): her cabin behind her, her body,
## her head (moving as one: a tilt, a nod, a mood's own move), and one set of eyes and one mouth at a time,
## picked by her mood, her habits (blink, wink, a happy squint) and her talking (the mouth shapes). Parts are
## rendered from the prototype (art/odile, 24x24 each); drawn at `scale` pixels per pixel.

const SIZE := 24
## The part of the 48 px face shown at 1x: her head.
const CLOSE := Rect2(12, 6, 24, 24)
## Moods with eyes of their own (her habits' blinks and winks still show through).
const OWN_EYES := ["laugh", "surprised", "sad", "worried", "grin", "beam"]
const MOOD_MOUTH := {
	"grin": "grin",
	"smirk": "smirk",
	"beam": "beam",
	"joy": "joy",
	"happy": "happy",
	"calm": "calm",
	"deadpan": "deadpan",
	"surprised": "o",
	"sad": "frown",
	"worried": "wobble"
}

var mood := "":
	set(v):
		mood = v
		_mood_t = 0.0
		queue_redraw()
## How she laughs this time: "open" (eyes open, a D smile) or "shut" (eyes squeezed, corners up).
var laugh := "open"
## A habit for a moment: "shut" (a blink), "wink", "happy" (a squint).
var eyes := ""
## Talking: "small", "open", "wide", or "" between words.
var mouth := ""
## A head move for a moment: "tilt-l", "tilt-r", "nod".
var head_move := ""
var px := 1
var _tex := {}
var _mood_t := 0.0
var _head_t := 0.0


func _init(pixel_scale := 1) -> void:
	px = pixel_scale
	custom_minimum_size = Vector2(SIZE, SIZE) * px
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## At twice the size or more (an even scale), her 48 px face (art/odile48, owner 2026-12-09: twice the detail at
## the same pixel size, as the genre's portraits); at 1x a close-up of it, her head at full detail (CLOSE: owner,
## 2026-12-09, on the Moonpager, over the 24 px face halved); otherwise the 24 px one.
func _tx(name: String) -> Texture2D:
	if not _tex.has(name):
		var big := "res://art/odile48/%s.png" % name
		_tex[name] = load(big) if _big() and ResourceLoader.exists(big) else load("res://art/odile/%s.png" % name)
	return _tex[name]


func _big() -> bool:
	return px == 1 or px % 2 == 0


## One layer into `r`: the whole picture, or at 1x the close-up of it.
func _put(name: String, r: Rect2, tint := Color.WHITE) -> void:
	if px == 1:
		draw_texture_rect_region(_tx(name), r, CLOSE, tint)
	else:
		draw_texture_rect(_tx(name), r, false, tint)


func _process(delta: float) -> void:
	_mood_t += delta
	_head_t += delta
	queue_redraw()


## A habit or head move for `secs` seconds.
func flash_eyes(what: String, secs: float) -> void:
	eyes = what
	get_tree().create_timer(secs).timeout.connect(
		func() -> void:
			if eyes == what:
				eyes = ""
	)


func flash_head(what: String, secs: float) -> void:
	head_move = what
	_head_t = 0.0
	get_tree().create_timer(secs).timeout.connect(
		func() -> void:
			if head_move == what:
				head_move = ""
	)


func _eye_set() -> String:
	if eyes in ["shut", "wink"]:
		return eyes
	match mood:
		"grin", "beam":
			return "happy"
		"laugh":
			return "squeeze" if laugh == "shut" else "open"
		"surprised":
			return "wide"
		"sad":
			return "sad"
		"worried":
			return "open"
	return "happy" if eyes == "happy" else "open"


func _mouth_set() -> String:
	if mouth != "":
		return mouth
	if mood == "laugh":
		return "laugh_up" if laugh == "shut" else "laugh"
	return MOOD_MOUTH.get(mood, "rest")


func _blush() -> float:
	if mood in ["happy", "grin", "laugh", "beam", "joy"] or eyes == "happy":
		return 1.0
	if mood in ["sad", "worried", "surprised"]:
		return 0.3
	return 0.75


## The head's nudge now: a habit's move, else the mood's own (style.css head-laugh, head-pop, head-droop,
## head-shiver).
func _head_off() -> Vector2:
	match head_move:
		"tilt-l", "tilt-r":
			var k := _head_t / 0.9
			if k > 0.15 and k < 0.85:
				return Vector2(-1 if head_move == "tilt-l" else 1, 0)
			return Vector2.ZERO
		"nod":
			var k := _head_t / 0.5
			return Vector2(0, 1) if k > 0.2 and k < 0.5 else Vector2.ZERO
	match mood:
		"laugh":
			if _mood_t < 0.32 * 5 and fmod(_mood_t, 0.32) >= 0.16:
				return Vector2(0, -1)
		"surprised":
			var k := _mood_t / 0.6
			if k > 0.15 and k < 0.6:
				return Vector2(0, -1)
		"sad":
			if _mood_t / 0.8 > 0.3:
				return Vector2(0, 1)
		"worried":
			var k := fmod(_mood_t, 2.4) / 2.4
			if k < 0.21:
				var step := int(k / 0.03)
				return Vector2(1 if step % 2 == 1 else -1, 0) if step > 0 and step < 7 else Vector2.ZERO
	return Vector2.ZERO


func _draw() -> void:
	var s := Vector2(SIZE, SIZE) * px
	var r := Rect2(Vector2.ZERO, s)
	_put("bg", r)
	var h := Rect2(_head_off() * px, s)
	_put("head_back", h)
	_put("body", r)
	_put("head", h)
	_put("blush", h, Color(1, 1, 1, _blush()))
	if mood == "worried":
		_put("sweat", h)
	_put("e_" + _eye_set(), h)
	_put("m_" + _mouth_set(), h)
	# The screen's scanlines and a faint flicker (style.css .comm-face::after), light enough not to gray her face.
	var dim := 0.6 if fmod(_mood_t + 1.5, 3.2) / 3.2 > 0.47 and fmod(_mood_t + 1.5, 3.2) / 3.2 < 0.48 else 1.0
	for y in range(0, SIZE, 3):
		draw_rect(Rect2(0, y * px, s.x, px), Color(0, 0, 0, 0.06 * dim))
