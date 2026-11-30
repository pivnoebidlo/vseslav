class_name SideMenu
extends VBoxContainer
## Колонка окон у левого края (ADR-0035): каменные кнопки-иконки с клавишей-бейджем
## (ADR-0058). Подпись — в тултипе, не на экране: подсказок на экране нет.

signal chosen(id: String)

const BUTTON := Vector2(60, 60)
const ICONS := "res://game/ui/icons/"

var _buttons: Dictionary[String, Button] = {}


func _init() -> void:
	add_theme_constant_override("separation", 7)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Добавляет кнопку: [param icon] — файл в game/ui/icons (без .svg),
## [param label_key] — тултип, [param key] — клавиша-бейдж.
func add_item(id: String, key: String, icon: String, label_key: String) -> void:
	var b := Button.new()
	b.custom_minimum_size = BUTTON
	b.focus_mode = Control.FOCUS_NONE
	UiStyle.style_chron_button(b)
	var face := TextureRect.new()
	face.texture = load(ICONS + icon + ".svg")
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	face.offset_left = 10
	face.offset_right = -10
	face.offset_top = 8
	face.offset_bottom = -10
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(face)
	var badge := Label.new()
	badge.text = key
	badge.add_theme_font_size_override("font_size", 9)
	badge.add_theme_color_override("font_color", UiStyle.CHRON_GOLD)
	badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	badge.offset_left = -24
	badge.offset_top = 2
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(badge)
	b.tooltip_text = "%s (%s)" % [tr(label_key), key]
	b.pressed.connect(func() -> void: chosen.emit(id))
	_buttons[id] = b
	add_child(b)


## Кнопки, которые недоступны в бою или разговоре, гаснут.
func set_item_enabled(id: String, on: bool) -> void:
	if _buttons.has(id):
		_buttons[id].disabled = not on
