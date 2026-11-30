extends GutTest
## Выбор героя кликом по портрету (ADR-0059): только выбор, группа не строится —
## сцепленные идут за героем, когда он сам пойдёт, а не когда его выбрали.


func _scene() -> Exploration:
	SaveStore.disabled = true
	SaveStore.pending = null
	SaveStore.new_game = true
	var scene: PackedScene = load("res://game/exploration/exploration.tscn")
	var x: Exploration = scene.instantiate()
	add_child(x)
	await get_tree().process_frame
	await get_tree().process_frame
	return x


func test_selecting_a_far_hero_moves_nobody() -> void:
	var x := await _scene()
	assert_false(x._heroes.is_empty())
	var ids: Array[String] = x._group.ids
	var anchor := x._heroes[ids[0]].view.position
	# Второй герой стоит далеко; кликаем его портрет в панели.
	x._heroes[ids[1]].view.position = anchor + Vector3(20.0, 0.0, 6.0)
	# Клик по портрету делает ровно это (party_bar → hero_selected → _select).
	x._select(ids[1])
	assert_eq(x._group.selected, ids[1], "портрет выбирает героя")
	# Полсекунды: сцепленные не должны стянуться к новому ведущему.
	for i in 30:
		await get_tree().process_frame
	var moved := false
	for id in ids:
		if id == x._group.selected:
			continue
		var at_pos := x._heroes[id].view.position
		moved = moved or at_pos.distance_to(anchor) > 8.0
	assert_false(moved, "выбор героя не должен строить группу")
	x.queue_free()


func test_hud_guard_covers_the_party_bar() -> void:
	var x := await _scene()
	var card: Control = x._party_bar.get_child(0)
	var at := card.get_global_rect().get_center()
	assert_true(ExplorationUi.over_hud(x, at), "клик по портрету не должен попадать в мир")
	assert_false(ExplorationUi.over_hud(x, Vector2(400, 300)), "середина карты — мир, не интерфейс")
	x.queue_free()


func test_selection_keeps_the_same_cards_alive() -> void:
	var x := await _scene()
	var ids: Array[String] = x._group.ids
	var before: Control = x._party_bar.get_child(0)
	x._select(ids[1])
	await get_tree().process_frame
	var after: Control = x._party_bar.get_child(0)
	assert_same(
		after, before, "выбор не пересоздаёт карточки (ADR-0059): отпускание остаётся у карточки"
	)
	x.queue_free()


func test_portrait_click_solos_the_hero() -> void:
	var x := await _scene()
	var ids: Array[String] = x._group.ids
	# Клик по портрету Ловчего (сигнал панели, ADR-0061): его включить, остальных выключить.
	x._party_bar.hero_selected.emit(ids[1])
	assert_eq(x._group.selected, ids[1])
	assert_true(x._group.is_chained(ids[1]), "включён — приказы идут ему")
	assert_false(x._group.is_chained(ids[0]), "остальные выключены")
	assert_false(x._group.is_chained(ids[2]))
	x.queue_free()
