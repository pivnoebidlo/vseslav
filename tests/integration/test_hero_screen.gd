extends GutTest
## Лист героя (ADR-0053): строится на данных модулей, биография есть, двойной клик
## открывает лист выбранного героя.


func test_hero_window_builds_and_shows_bio() -> void:
	var content := ModuleLoader.load_all(["res://modules"])
	var party := Party.from_db(content.rules)
	party.set_members(["ratnik", "lovchiy", "volkhv"])
	var screen := HeroScreen.new()
	add_child_autofree(screen)
	screen.open(content.rules, party, ["ratnik", "lovchiy", "volkhv"], "lovchiy")
	assert_true(screen.visible)
	assert_eq(screen._current, "lovchiy", "double-click opens the chosen hero")
	assert_not_null(screen._bio_box(), "bio is built from module data")
	screen._on_tab("ratnik")
	assert_eq(screen._current, "ratnik")
	assert_not_null(screen._bio_box())
