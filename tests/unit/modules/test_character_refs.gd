extends GutTest
## Портреты персонажей (ADR-0055): путь только внутрь модуля, файл должен существовать.


func _strings(keys: Array[String]) -> Dictionary:
	var d := {}
	for k in keys:
		d[k] = k
	return d


func before_each() -> void:
	ModuleFixture.fresh_root()


func after_all() -> void:
	ModuleFixture.remove_all()


func _files(portrait: String, with_png: bool) -> Dictionary:
	var who := {
		"id": "torgash",
		"name_key": "t.face",
		"class": "ratnik",
		"origin": "varyag",
		"origin_bonus": {"str": 2, "con": 1},
		"level": 1,
		"abilities": {"str": 10, "dex": 10, "con": 10, "int": 10, "wis": 10, "cha": 10},
	}
	if portrait != "":
		who["portrait"] = portrait
	var files := {
		"rules/characters.json": {"characters": [who]},
		"locales/ru.json": _strings(["t.face.title", "t.face"]),
	}
	if with_png:
		files["assets/portraits/torgash.png"] = "png bytes"
	return files


func test_missing_portrait_file_is_an_error() -> void:
	ModuleFixture.write(
		"t.face", ["vseslav.base"] as Array[String], _files("assets/portraits/torgash.png", false)
	)
	var content := ModuleLoader.load_all(["res://modules", ModuleFixture.ROOT] as Array[String])
	var found := false
	for err in content.errors:
		found = found or err.contains("portrait file not found: assets/portraits/torgash.png")
	assert_true(found, str(content.errors))


func test_portrait_with_file_loads_and_remember_the_module_dir() -> void:
	ModuleFixture.write(
		"t.face", ["vseslav.base"] as Array[String], _files("assets/portraits/torgash.png", true)
	)
	var content := ModuleLoader.load_all(["res://modules", ModuleFixture.ROOT] as Array[String])
	assert_eq(content.errors, [] as Array[String], str(content.errors))
	assert_true(content.character_dirs.has("torgash"), "the character's module dir is recorded")
