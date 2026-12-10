extends GutTest
## The prototype's CSS animations as Keyframes plays them, and the shuttle's flights on their own clock.


func test_named_and_bezier_timings() -> void:
	assert_almost_eq(Keyframes.timing("linear", 0.3), 0.3, 0.0001)
	# ease-in-out is cubic-bezier(0.42, 0, 0.58, 1): the same curve written out gives the same answer.
	for k: float in [0.1, 0.5, 0.8]:
		assert_almost_eq(Keyframes.timing("cubic-bezier(0.42,0,0.58,1)", k), Keyframes.timing("ease-in-out", k), 0.0001)
	assert_almost_eq(Keyframes.timing("cubic-bezier(0.5,0,0.9,0.6)", 1.0), 1.0, 0.0001)


func test_new_animations_are_extracted() -> void:
	# The pickup and the leaving flight (tools/port/keyframes.py), with from/to keyframes read as 0% and 100%.
	for name: String in ["shuttle-pick", "board", "bucket-board", "tackle-board", "shuttle-leave", "leave-ramp"]:
		assert_gt(Keyframes.frames(name).size(), 1, name)
	assert_almost_eq(Keyframes.value("leave-ramp", "sx", 0.0), 1.0, 0.0001)
	assert_almost_eq(Keyframes.value("leave-ramp", "sx", 1.0), 0.0, 0.0001)


func test_a_flight_ends_by_itself() -> void:
	var s := Shuttle.new()
	add_child_autofree(s)
	watch_signals(s)
	s.fly("leave")
	assert_true(s.visible)
	# 0.45 s held on its first frame, then 5.2 s of flight (the climb, a pause at its top, over to the ark).
	s._process(5.5)
	assert_signal_not_emitted(s, "flown")
	s._process(0.2)
	assert_signal_emitted(s, "flown")
	assert_false(s.visible)
