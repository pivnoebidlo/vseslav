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


func test_in_combat_the_sheet_reads_the_live_fighter() -> void:
	var db := RulesDb.load_dir(CombatSim.RULES_DIR)
	var party := Party.from_db(db)
	party.set_members(["ratnik", "lovchiy", "volkhv"])
	var data := CombatLoader.read_file(CombatSim.arena_path("doroga"))
	var errors: Array[String] = []
	var state := CombatLoader.new_combat(data, 42, db, errors, party)
	assert_eq(errors, [] as Array[String])
	var screen := HeroScreen.new()
	add_child_autofree(screen)
	screen.open(db, party, ["ratnik", "lovchiy", "volkhv"], "ratnik", state)
	assert_true(screen.visible)
	var live: Combatant = null
	for c in state.combatants:
		if c.template == "ratnik":
			live = c
	assert_not_null(live)
	assert_same(screen._hero_of("ratnik"), live, "in combat the sheet reads the live fighter")
	assert_not_same(screen._hero_of("ratnik"), screen._party.build_hero(db, "ratnik"))


func test_portraits_load_from_module_files() -> void:
	var content := ModuleLoader.load_all(["res://modules"])
	var portraits := PortraitCatalog.from_content(content)
	var face := portraits.portrait("ratnik")
	assert_not_null(face, "a placeholder portrait ships with the module")
	if face != null:
		assert_eq(face.get_width(), 512)
	var screen := HeroScreen.new()
	add_child_autofree(screen)
	screen.open(content.rules, Party.from_db(content.rules), ["ratnik"], "", null, portraits)
	assert_true(screen.visible)


func test_double_click_opens_the_bag_at_the_chosen_hero() -> void:
	var content := ModuleLoader.load_all(["res://modules"])
	var party := Party.from_db(content.rules)
	party.set_members(["ratnik", "lovchiy", "volkhv"])
	var bag := EquipmentScreen.new()
	add_child_autofree(bag)
	bag.open(content.rules, party, ["ratnik", "lovchiy", "volkhv"], "", "lovchiy")
	assert_true(bag.visible)
	assert_eq(bag._current, "lovchiy", "the bag opens at the chosen hero (ADR-0057)")
