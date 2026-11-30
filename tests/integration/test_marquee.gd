extends GutTest
## Рамка выбора (ADR-0058): зажатие, порог, прямоугольник, отпускание.


func test_marquee_activates_only_past_threshold() -> void:
	var m := Marquee.new()
	m.begin(Vector2(100, 100))
	assert_true(m.holding())
	assert_false(m.dragging(), "below threshold: not yet a marquee")
	m.drag(Vector2(104, 102))
	assert_false(m.active(), "a small slip is still a click")
	m.drag(Vector2(180, 140))
	assert_true(m.active())
	assert_true(m.dragging())
	assert_eq(m.rect(), Rect2(Vector2(100, 100), Vector2(80, 40)))
	var box := m.end()
	assert_eq(box, Rect2(Vector2(100, 100), Vector2(80, 40)))
	assert_false(m.holding())
	assert_false(m.active(), "released: ready for the next drag")


func test_marquee_rect_holds_any_direction() -> void:
	var m := Marquee.new()
	m.begin(Vector2(200, 300))
	m.drag(Vector2(120, 240))
	assert_eq(m.rect(), Rect2(Vector2(120, 240), Vector2(80, 60)))
	m.end()


func test_exploration_releases_the_marquee_even_over_ui() -> void:
	SaveStore.disabled = true
	SaveStore.pending = null
	SaveStore.new_game = true
	var scene: PackedScene = load("res://game/exploration/exploration.tscn")
	var x: Exploration = scene.instantiate()
	add_child(x)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_false(x._heroes.is_empty(), "партия на карте")
	var press := InputEventMouseButton.new()
	press.pressed = true
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = Vector2(300, 300)
	x._unhandled_input(press)
	assert_true(x._marquee.holding())
	var move := InputEventMouseMotion.new()
	move.position = Vector2(520, 430)
	x._input(move)
	assert_true(x._marquee.active())
	var release := InputEventMouseButton.new()
	release.pressed = false
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = Vector2(520, 430)
	x._input(release)
	assert_false(x._marquee.holding(), "release seen in _input: the UI cannot eat it")
	assert_false(x._marquee.active())
	x._unhandled_input(release)
	assert_true(x._box_picked == false, "the follow-up unhandled click is not a walk")
	x.queue_free()
