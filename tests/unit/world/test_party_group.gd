extends GutTest
## Выбор героя и сцепка в исследовании (ADR-0030).


func _group() -> PartyGroup:
	return PartyGroup.new(["lovchiy", "ratnik", "volkhv"] as Array[String])


func test_everyone_starts_chained_first_selected() -> void:
	var g := _group()
	assert_eq(g.selected, "lovchiy")
	assert_eq(g.followers(), ["ratnik", "volkhv"] as Array[String])
	assert_eq(g.movers(), ["lovchiy", "ratnik", "volkhv"] as Array[String])


func test_selecting_another_hero_leads_the_chain() -> void:
	var g := _group()
	g.select("volkhv")
	assert_eq(g.followers(), ["lovchiy", "ratnik"] as Array[String])
	g.select("nobody")
	assert_eq(g.selected, "volkhv", "unknown id ignored")


func test_unchained_hero_stays_behind() -> void:
	var g := _group()
	g.toggle_chain("ratnik")
	assert_false(g.is_chained("ratnik"))
	assert_eq(g.followers(), ["volkhv"] as Array[String])


func test_selected_unchained_hero_walks_alone() -> void:
	var g := _group()
	g.toggle_chain("ratnik")
	g.select("ratnik")
	assert_eq(g.movers(), ["ratnik"] as Array[String])
	g.toggle_chain("ratnik")
	assert_eq(g.followers(), ["lovchiy", "volkhv"] as Array[String], "re-chained leads again")


func test_next_cycles_through_party() -> void:
	var g := _group()
	assert_eq(g.next_id(), "ratnik")
	g.select("volkhv")
	assert_eq(g.next_id(), "lovchiy")
	assert_eq(PartyGroup.new().next_id(), "")


func test_box_select_group_is_led_by_list_order() -> void:
	var g := _group()
	g.select("volkhv")
	g.set_group(["volkhv", "ratnik"] as Array[String])
	assert_eq(g.selected, "ratnik", "first in the party list leads (ADR-0058)")
	assert_true(g.is_chained("ratnik"))
	assert_true(g.is_chained("volkhv"))
	assert_false(g.is_chained("lovchiy"), "heroes outside the box are unchained")
	assert_eq(g.movers(), ["ratnik", "volkhv"] as Array[String])


func test_empty_box_changes_nothing() -> void:
	var g := _group()
	g.set_group([] as Array[String])
	assert_eq(g.selected, "lovchiy")
	assert_eq(g.followers(), ["ratnik", "volkhv"] as Array[String])


func test_solo_selects_him_and_switches_the_rest_off() -> void:
	var g := _group()
	g.solo("volkhv")
	assert_eq(g.selected, "volkhv")
	assert_true(g.is_chained("volkhv"), "включён — приказы идут ему (ADR-0061)")
	assert_false(g.is_chained("ratnik"), "остальные выключены")
	assert_false(g.is_chained("lovchiy"))
	assert_eq(g.followers(), [] as Array[String], "за ним никто не идёт")
	g.solo("nobody")
	assert_eq(g.selected, "volkhv", "неизвестный id игнорируется")
