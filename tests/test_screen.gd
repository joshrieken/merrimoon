extends GutTest
## Screen's layout sums (the view itself comes from the window, so these set its fields by hand).


func after_each() -> void:
	Screen._update()
	Screen.keyboard = 0.0


func _portrait(h: float) -> void:
	Screen.size = Vector2(320, h)
	Screen.safe = Rect2(Vector2.ZERO, Screen.size)
	Screen.portrait = true
	Screen.frame = Rect2(Vector2.ZERO, Screen.BASE)


func test_landscape_has_no_room_under_the_picture() -> void:
	Screen.portrait = false
	assert_eq(Screen.under().size.y, 0.0)


func test_portrait_room_is_the_view_under_the_picture() -> void:
	_portrait(692)
	assert_eq(Screen.under(), Rect2(0, 180, 320, 512))
	assert_eq(Screen.under_at(304, 4), Vector2(8, 184))


func test_the_keyboard_takes_room_from_the_bottom() -> void:
	_portrait(692)
	Screen.keyboard = 300
	assert_eq(Screen.under().size.y, 212.0)


func test_the_home_bar_takes_room_too() -> void:
	_portrait(692)
	Screen.safe = Rect2(0, 16, 320, 660)
	assert_eq(Screen.under().size.y, 676.0 - 180.0)


func test_a_pretend_phone_gives_its_safe_area_in_view_pixels() -> void:
	Screen.sim = {"pts": Vector2(393, 852), "insets": [0, 59, 0, 34], "kb": 336}
	Screen.size = Vector2(393, 852)
	assert_eq(Screen._safe_rect(), Rect2(0, 59, 393, 852 - 59 - 34))
	assert_true(Screen.on_screen_keyboard())
	Screen.sim = {}


func test_a_pretend_keyboard_comes_up_while_typing() -> void:
	Screen.sim = {"pts": Vector2(393, 852), "kb": 336}
	Screen.size = Vector2(393, 852)
	Screen.want_keyboard(true)
	Screen._process(0.0)
	assert_eq(Screen.keyboard, 336.0)
	Screen.want_keyboard(false)
	Screen._process(0.0)
	assert_eq(Screen.keyboard, 0.0)
	Screen.sim = {}
