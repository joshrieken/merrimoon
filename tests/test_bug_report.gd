extends GutTest
## The bug report a playtester copies from the menu: it says which build, and never the player's home folder.


func test_it_names_the_build_and_the_save() -> void:
	var t := BugReport.text()
	assert_string_contains(t, "Merrimoon " + BugReport.version())
	assert_string_contains(t, "Save: v")
	assert_ne(BugReport.version(), "0.0.0")


func test_the_home_folder_is_left_out() -> void:
	var home := OS.get_environment("HOME")
	push_warning("bug report check " + home + "/x")
	assert_false(home.length() > 1 and BugReport.text(400).contains(home))
