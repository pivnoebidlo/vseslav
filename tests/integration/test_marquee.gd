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
