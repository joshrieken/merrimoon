extends GutTest
## The save file: versioned, migrated in order, written safely with backups.

var _was := ""


func before_each() -> void:
	_was = Save.path
	Save.path = "user://test_save_file.json"
	Save.reset()


func after_each() -> void:
	Save.reset()
	Save.path = _was
	Save.load_save()


func test_a_version_1_save_is_migrated_and_marked_current() -> void:
	Save.data = Save.migrate({"version": 1, "trips": 3, "gold": 40, "notes_seen": []})
	assert_eq(int(Save.data["version"]), Save.VERSION)
	assert_true(Save.data["opened"])
	assert_true(Save.data["tutorial_done"])
	assert_has(Save.data["notes_seen"], "hello")
	assert_eq(int(Save.data["gold"]), 40)
	assert_eq(Save.data["log"], [], "newer fields come with their defaults")


func test_a_save_from_before_the_wipe_starts_over_and_is_kept_aside() -> void:
	var f := FileAccess.open(Save.path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": Save.WIPED_BEFORE - 1, "trips": 3, "gold": 40, "opened": true}))
	f.close()
	Save.load_save()
	assert_eq(int(Save.data["gold"]), 0)
	assert_false(Save.data["opened"], "the game starts from the beginning")
	assert_true(FileAccess.file_exists(Save.path + ".wiped"))
	Save.load_save()
	assert_eq(int(Save.data["version"]), Save.VERSION, "and stays started over")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.path + ".wiped"))


func test_writes_keep_three_backups_and_a_broken_save_falls_back() -> void:
	for g: int in [1, 2, 3, 4, 5]:
		Save.data["gold"] = g
		Save.write()
	assert_false(FileAccess.file_exists(Save.path + ".tmp"))
	assert_true(FileAccess.file_exists(Save.path + ".3"))
	assert_false(FileAccess.file_exists(Save.path + ".4"))
	var f := FileAccess.open(Save.path, FileAccess.WRITE)
	f.store_string("{ half a save")
	f.close()
	Save.load_save()
	assert_eq(int(Save.data["gold"]), 4, "the newest backup that reads")
