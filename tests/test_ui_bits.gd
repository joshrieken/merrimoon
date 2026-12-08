extends GutTest
## The typed-text markup: the same look as coloring letter by letter, in runs.


func _strip(bb: String) -> String:
	return RegEx.create_from_string("\\[[^\\]]*\\]").sub(bb.replace("[lb]", "\u0001"), "", true).replace("\u0001", "[")


func test_it_keeps_every_letter_in_order() -> void:
	var t := "Ship's log [one] two"
	for i: int in [0, 5, t.length() - 1]:
		assert_eq(_strip(UiBits.typed_markup(t, i, false, Palette.FRAME_DIM, Palette.FRAME, 7, 15)), t)


func test_it_uses_a_few_runs_not_a_tag_per_letter() -> void:
	var t := "a".repeat(2000)
	var bb := UiBits.typed_markup(t, 1000, false, Palette.FRAME_DIM, Palette.FRAME)
	assert_lt(bb.count("[color="), 4)


func test_the_next_letter_is_lit_and_underlines_wrap_their_run() -> void:
	var bb := UiBits.typed_markup("abcdef", 2, true, Palette.FRAME_DIM, Palette.FRAME, 1, 4)
	assert_string_contains(bb, "[bgcolor=#%s]" % Palette.BAD.to_html(false))
	assert_eq(bb.count("[u]"), 3)
