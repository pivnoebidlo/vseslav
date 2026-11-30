class_name AbilityBar
extends HBoxContainer
## Полоса вне-боевых способностей выбранного героя (ADR-0058): мини-портрет и слоты
## действий с outside=true из данных. Пока показывает и рассказывает (тултип);
## исполнение вне боя — следующее решение о стоимости и целях.

const ICONS := "res://game/ui/icons/"
const FACE := 46
const SLOT := 46

var _db: RulesDb
var _party: Party
var _portraits: PortraitCatalog
var _face := TextureRect.new()
var _letter := Label.new()
var _slots := HBoxContainer.new()


func _init() -> void:
	add_theme_constant_override("separation", 5)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override(
		"panel", UiStyle.chron_box(UiStyle.CHRON_STONE, UiStyle.CHRON_FRAME)
	)
	_face.custom_minimum_size = Vector2(FACE, FACE)
	_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_face.add_theme_stylebox_override(
		"panel", UiStyle.box(Color(0.09, 0.075, 0.06), UiStyle.CHRON_FRAME, 1, 0)
	)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letter.add_theme_font_size_override("font_size", 20)
	_letter.add_theme_color_override("font_color", UiStyle.CHRON_GOLD)
	_letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.add_child(_letter)
	add_child(_face)
	_slots.add_theme_constant_override("separation", 5)
	add_child(_slots)


func setup(db: RulesDb, party: Party, portraits: PortraitCatalog) -> void:
	_db = db
	_party = party
	_portraits = portraits


## Слоты вне-боевых способностей героя [param id]; нет таких — полоса скрыта.
func refresh(id: String) -> void:
	for child in _slots.get_children():
		_slots.remove_child(child)
		child.queue_free()
	var face := _portraits.portrait(id)
	_face.texture = face
	_face.visible = face != null
	_letter.text = _name_of(id).left(1)
	_letter.visible = face == null
	var actions := _outside_actions(id)
	for action in actions:
		var slot := Button.new()
		slot.custom_minimum_size = Vector2(SLOT, SLOT)
		slot.focus_mode = Control.FOCUS_NONE
		UiStyle.style_chron_button(slot)
		if action.icon != "":
			var icon := TextureRect.new()
			icon.texture = load(ICONS + action.icon + ".svg")
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.set_anchors_preset(Control.PRESET_FULL_RECT)
			icon.offset_left = 8
			icon.offset_right = -8
			icon.offset_top = 6
			icon.offset_bottom = -8
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slot.add_child(icon)
		else:
			slot.text = TranslationServer.translate(action.name_key).left(6)
		slot.tooltip_text = (
			"%s\n%s" % [TranslationServer.translate(action.name_key), tr("UI_ABILITY_LATER")]
		)
		_slots.add_child(slot)
	# Бар строится по содержимому: размер — по минимальному, якорь — низ по центру.
	visible = not actions.is_empty()
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE)
	offset_top -= 14
	offset_bottom -= 14


func _outside_actions(id: String) -> Array[ActionDef]:
	var result: Array[ActionDef] = []
	var hero := _party.build_hero(_db, id)
	if hero == null:
		return result
	var data: Dictionary = _party.character_data(_db, id)
	var cls: Dictionary = _db.classes.get(JsonRead.get_str(data, "class"), {})
	var seen: Array[String] = []
	for lvl in range(1, hero.level + 1):
		_gather(
			JsonRead.get_str_array(
				JsonRead.get_dict(JsonRead.get_dict(cls, "levels"), str(lvl)), "actions"
			),
			seen,
			hero,
			result
		)
	var path := _path_of(cls, JsonRead.get_str(data, "path"))
	if not path.is_empty() and hero.level >= JsonRead.get_int(path, "level", 3):
		_gather(JsonRead.get_str_array(path, "actions"), seen, hero, result)
	_gather(JsonRead.get_str_array(data, "spells"), seen, hero, result)
	return result


func _gather(
	from: Array[String], seen: Array[String], hero: Combatant, result: Array[ActionDef]
) -> void:
	for id in from:
		if seen.has(id):
			continue
		seen.append(id)
		var action := hero.get_action(id)
		if action != null and action.outside:
			result.append(action)


func _path_of(cls: Dictionary, path_id: String) -> Dictionary:
	for raw: Variant in JsonRead.get_array(cls, "paths"):
		var p: Dictionary = raw
		if JsonRead.get_str(p, "id") == path_id:
			return p
	return {}


func _name_of(id: String) -> String:
	var data: Dictionary = _db.characters.get(id, {})
	return TranslationServer.translate(JsonRead.get_str(data, "name_key", id))
