class_name Marquee
extends Control
## Рамка выбора героев (ADR-0058): зажатая ЛКМ тянется золотым прямоугольником;
## вышла за порог движения — активна, на отпускании сцена выбирает героев внутри.
## Пустая или не вышедшая за порог рамка ничего не выбирает.

const THRESHOLD := 12.0

var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _held := false
var _active := false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func begin(at: Vector2) -> void:
	_held = true
	_active = false
	_from = at
	_to = at


func drag(at: Vector2) -> void:
	if not _held:
		return
	_to = at
	_active = _from.distance_to(_to) > THRESHOLD
	visible = _active
	queue_redraw()


## Прямоугольник рамки; deactivate.
func end() -> Rect2:
	var box := rect()
	_held = false
	_active = false
	visible = false
	queue_redraw()
	return box


func holding() -> bool:
	return _held


func active() -> bool:
	return _active


func dragging() -> bool:
	return _held and _active


func rect() -> Rect2:
	var to := Vector2(maxf(_from.x, _to.x), maxf(_from.y, _to.y))
	var from := Vector2(minf(_from.x, _to.x), minf(_from.y, _to.y))
	return Rect2(from, to - from)


func _draw() -> void:
	if not _active:
		return
	var box := rect()
	draw_rect(box, Color(0.78, 0.65, 0.38, 0.08))
	draw_rect(box, UiStyle.CHRON_GOLD, false, 1.5)
