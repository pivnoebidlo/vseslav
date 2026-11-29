class_name NpcPanel
extends HBoxContainer
## Жители области в редакторе (ADR-0039): имя, клетка, облик, диалог, торговец.
## У торговца — параметры купца (ADR-0025): наценка, выкуп, кошелёк, типы скупки
## и товары; запись merchants.json с тем же id создаётся с галочкой (ADR-0050).
## Слева — карта области символами: жители — буквы, выбранный — подсвечен.

signal edited(edit: DocEdit)
signal add_requested

const MAP_FONT := 12
## Моноширинный системный шрифт: столбцы карты должны совпадать.
const MONO_FONTS: PackedStringArray = [
	"Menlo", "Consolas", "DejaVu Sans Mono", "Liberation Mono", "Courier New", "monospace"
]

var _doc: ModuleDoc
var _area := ""
var _text_of: Callable
var _looks: Array[String] = []
var _dialogs: Array[String] = []
var _editable := true
var _selected := 0
var _catalog: EditorCatalog
var _map := RichTextLabel.new()
var _list := VBoxContainer.new()


func _init() -> void:
	add_theme_constant_override("separation", 10)
	var map_scroll := ScrollContainer.new()
	map_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_scroll.size_flags_stretch_ratio = 1.4
	_map.bbcode_enabled = true
	_map.fit_content = true
	_map.autowrap_mode = TextServer.AUTOWRAP_OFF
	var mono := SystemFont.new()
	mono.font_names = MONO_FONTS
	_map.add_theme_font_override("mono_font", mono)
	_map.add_theme_font_override("normal_font", mono)
	_map.add_theme_font_override("bold_font", mono)
	_map.add_theme_font_size_override("mono_font_size", MAP_FONT)
	_map.add_theme_font_size_override("normal_font_size", MAP_FONT)
	_map.add_theme_font_size_override("bold_font_size", MAP_FONT)
	map_scroll.add_child(_map)
	add_child(map_scroll)
	var list_scroll := ScrollContainer.new()
	list_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	list_scroll.add_child(_list)
	add_child(list_scroll)


func show_area(
	doc: ModuleDoc,
	area_id: String,
	text_of: Callable,
	looks: Array[String],
	dialogs: Array[String],
	editable: bool,
	catalog: EditorCatalog = null
) -> void:
	_catalog = catalog
	_doc = doc
	_area = area_id
	_text_of = text_of
	_looks = looks
	_dialogs = dialogs
	_editable = editable
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	if doc == null or area_id == "":
		return
	var title := Label.new()
	title.text = tr("UI_ED_AREA") + " " + area_id
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", UiStyle.ACTIVE)
	_list.add_child(title)
	var npcs := NpcOps.npcs_of(doc, area_id)
	_selected = clampi(_selected, 0, maxi(npcs.size() - 1, 0))
	for i in npcs.size():
		var npc: Dictionary = npcs[i]
		_list.add_child(_npc_panel(i, npc))
	if editable:
		var add := Button.new()
		add.text = tr("UI_ED_ADD_NPC")
		add.pressed.connect(func() -> void: add_requested.emit())
		_list.add_child(add)
	_draw_map(npcs)


func _npc_panel(index: int, npc: Dictionary) -> PanelContainer:
	var panel := PanelContainer.new()
	var border := UiStyle.ACTIVE if index == _selected else Color(0.3, 0.3, 0.34)
	panel.add_theme_stylebox_override("panel", UiStyle.box(Color(0.14, 0.14, 0.16), border, 1, 6))
	panel.gui_input.connect(
		func(event: InputEvent) -> void:
			var click := event as InputEventMouseButton
			if click != null and click.pressed:
				_selected = index
				_draw_map(NpcOps.npcs_of(_doc, _area))
	)
	var box := VBoxContainer.new()
	panel.add_child(box)
	var head := HBoxContainer.new()
	var name := Label.new()
	name.text = "%s  %s" % [_letter(index), JsonRead.get_str(npc, "id")]
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name)
	if _editable:
		var remove := Button.new()
		remove.text = "✕"
		remove.pressed.connect(func() -> void: edited.emit(NpcOps.remove_npc(_doc, _area, index)))
		head.add_child(remove)
	box.add_child(head)
	var key := JsonRead.get_str(npc, "name_key")
	for lang in ModuleDoc.LANGS:
		box.add_child(_name_line(key, lang))
	var at := JsonRead.to_vec2i(npc.get("at", [0, 0]))
	var cell := HBoxContainer.new()
	var cell_label := Label.new()
	cell_label.text = tr("UI_ED_CELL")
	cell.add_child(cell_label)
	var x := _spin(at.x)
	var z := _spin(at.y)
	cell.add_child(x)
	cell.add_child(z)
	box.add_child(cell)
	var commit_cell := func(_v: float) -> void:
		var changed := npc.duplicate(true)
		changed["at"] = [int(x.value), int(z.value)]
		edited.emit(NpcOps.set_npc(_doc, _area, index, changed))
	x.value_changed.connect(commit_cell)
	z.value_changed.connect(commit_cell)
	box.add_child(_picker(tr("UI_ED_LOOK"), _looks, index, npc, "look"))
	box.add_child(_picker(tr("UI_ED_DIALOG"), _dialogs, index, npc, "dialog"))
	var trade := CheckBox.new()
	trade.text = tr("UI_ED_NPC_MERCHANT")
	trade.button_pressed = JsonRead.get_bool(npc, "merchant")
	trade.disabled = not _editable
	trade.toggled.connect(
		func(on: bool) -> void:
			var changed := npc.duplicate(true)
			if on:
				changed["merchant"] = true
			else:
				changed.erase("merchant")
			var edit := NpcOps.set_npc(_doc, _area, index, changed)
			# Галочка тут же заводит запись купца (ADR-0050): без неё модуль не загрузится.
			if on:
				edit.merge(
					MerchantOps.ensure_merchant(
						_doc, JsonRead.get_str(changed, "id"), JsonRead.get_str(changed, "name_key")
					)
				)
			edited.emit(edit)
	)
	box.add_child(trade)
	if JsonRead.get_bool(npc, "merchant"):
		box.add_child(_merchant_box(npc))
	var caption := Label.new()
	caption.text = tr("UI_ED_NPC_IF")
	caption.add_theme_font_size_override("font_size", 12)
	box.add_child(caption)
	var cond := RulesRows.new()
	cond.setup(RulesRows.MODE_CONDITIONS, JsonRead.get_array(npc, "if"), _catalog, _editable)
	cond.changed.connect(
		func(list: Array) -> void:
			var changed := npc.duplicate(true)
			if list.is_empty():
				changed.erase("if")
			else:
				changed["if"] = list
			edited.emit(NpcOps.set_npc(_doc, _area, index, changed))
	)
	box.add_child(cond)
	return panel


func _picker(
	caption: String, values: Array[String], index: int, npc: Dictionary, field: String
) -> HBoxContainer:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = caption
	row.add_child(label)
	var pick := OptionButton.new()
	pick.add_item("—")
	var current := JsonRead.get_str(npc, field)
	for v in values:
		pick.add_item(v)
		if v == current:
			pick.select(pick.item_count - 1)
	pick.disabled = not _editable
	pick.item_selected.connect(
		func(i: int) -> void:
			var changed := npc.duplicate(true)
			changed[field] = "" if i == 0 else values[i - 1]
			edited.emit(NpcOps.set_npc(_doc, _area, index, changed))
	)
	row.add_child(pick)
	return row


# --- Купец --------------------------------------------------------------------------


## Параметры купца (ADR-0025): правки записи merchants.json с id жителя.
func _merchant_box(npc: Dictionary) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var id := JsonRead.get_str(npc, "id")
	var record := MerchantOps.merchant_of(_doc, id)
	if record.is_empty():
		record = MerchantOps.default_record(id, JsonRead.get_str(npc, "name_key"))
		var hint := Label.new()
		hint.text = tr("UI_ED_MERCHANT_MISSING")
		hint.add_theme_font_size_override("font_size", 12)
		hint.modulate = Color(1, 0.75, 0.4)
		box.add_child(hint)
	var write := func(field: String, value: Variant) -> void:
		var fresh := _fresh_record(id, npc)
		fresh[field] = value
		edited.emit(MerchantOps.set_merchant(_doc, fresh))
	box.add_child(
		_spin_row(
			tr("UI_ED_MARKUP"), JsonRead.get_int(record, "markup"), 100, 1000, write, "markup"
		)
	)
	box.add_child(
		_spin_row(
			tr("UI_ED_BUYBACK"), JsonRead.get_int(record, "buyback"), 0, 100, write, "buyback"
		)
	)
	box.add_child(
		_spin_row(tr("UI_ED_PURSE"), JsonRead.get_int(record, "purse"), 0, 999999, write, "purse")
	)
	box.add_child(_buys_box(record, write))
	box.add_child(_goods_box(id, npc, record))
	return box


## Запись для правки: как в модуле; для купца без записи — параметры по умолчанию.
func _fresh_record(id: String, npc: Dictionary) -> Dictionary:
	var record := MerchantOps.merchant_of(_doc, id)
	if record.is_empty():
		return MerchantOps.default_record(id, JsonRead.get_str(npc, "name_key"))
	return record


## Строка «подпись + число»; поле [param field] записи купца.
func _spin_row(
	caption: String, value: int, lo: int, hi: int, write: Callable, field: String
) -> HBoxContainer:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = caption
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var spin := SpinBox.new()
	spin.min_value = lo
	spin.max_value = hi
	spin.value = value
	spin.editable = _editable
	spin.value_changed.connect(func(v: float) -> void: write.call(field, int(v)))
	row.add_child(spin)
	return row


## Какие типы вещей купец берёт у героя (ADR-0025); пусто — берёт всё.
func _buys_box(record: Dictionary, write: Callable) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	var caption := Label.new()
	caption.text = tr("UI_ED_BUYS")
	box.add_child(caption)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	box.add_child(flow)
	var types: Array = JsonRead.get_array(record, "buys").duplicate(true)
	for type: String in MerchantOps.BUY_TYPES:
		var buy := type
		var check := CheckBox.new()
		check.text = tr("UI_TYPE_" + buy.to_upper())
		check.focus_mode = Control.FOCUS_NONE
		check.button_pressed = types.has(buy)
		check.disabled = not _editable
		check.toggled.connect(
			func(on: bool) -> void:
				var fresh: Array = types.duplicate(true)
				if on and not fresh.has(buy):
					fresh.append(buy)
				elif not on:
					fresh.erase(buy)
				write.call("buys", fresh)
		)
		flow.add_child(check)
	if types.is_empty():
		var any := Label.new()
		any.text = tr("UI_ED_BUYS_ANY")
		any.modulate = Color(1, 1, 1, 0.6)
		flow.add_child(any)
	return box


## Товары купца: предмет и число; записи нормализуются в {item, count}.
func _goods_box(id: String, npc: Dictionary, record: Dictionary) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	var caption := Label.new()
	caption.text = tr("UI_ED_GOODS")
	box.add_child(caption)
	var goods: Array = []
	for raw: Variant in JsonRead.get_array(record, "goods"):
		goods.append(MerchantOps.stack_of(raw))
	var commit := func(list: Array) -> void:
		var fresh := _fresh_record(id, npc)
		fresh["goods"] = list
		edited.emit(MerchantOps.set_merchant(_doc, fresh))
	for i in goods.size():
		var stack: Dictionary = goods[i]
		box.add_child(_good_row(i, stack, goods, commit))
	if _editable:
		var add := Button.new()
		add.text = tr("UI_ED_ADD_GOOD")
		add.focus_mode = Control.FOCUS_NONE
		add.pressed.connect(
			func() -> void:
				var list: Array = goods.duplicate(true)
				var items := _catalog_items()
				list.append({"item": items[0] if not items.is_empty() else "", "count": 1})
				commit.call(list)
		)
		box.add_child(add)
	return box


## Строка товара: выбор предмета, число и удаление.
func _good_row(index: int, stack: Dictionary, goods: Array, commit: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	var items := _catalog_items()
	var pick := OptionButton.new()
	pick.disabled = not _editable
	var current := JsonRead.get_str(stack, "item")
	for v: String in items:
		pick.add_item(v)
		if v == current:
			pick.select(pick.item_count - 1)
	if current != "" and not items.has(current):
		pick.add_item(current + " ?")
		pick.select(pick.item_count - 1)
	pick.item_selected.connect(
		func(i: int) -> void:
			var list: Array = goods.duplicate(true)
			var s: Dictionary = list[index]
			s["item"] = items[i]
			commit.call(list)
	)
	row.add_child(pick)
	var count := SpinBox.new()
	count.min_value = 1
	count.max_value = 999
	count.value = JsonRead.get_int(stack, "count", 1)
	count.editable = _editable
	count.value_changed.connect(
		func(v: float) -> void:
			var list: Array = goods.duplicate(true)
			var s: Dictionary = list[index]
			s["count"] = int(v)
			commit.call(list)
	)
	row.add_child(count)
	if _editable:
		var drop := Button.new()
		drop.text = "✕"
		drop.focus_mode = Control.FOCUS_NONE
		drop.pressed.connect(
			func() -> void:
				var list: Array = goods.duplicate(true)
				list.remove_at(index)
				commit.call(list)
		)
		row.add_child(drop)
	return row


## Предметы всех модулей для выбора в товарах.
func _catalog_items() -> Array[String]:
	if _catalog == null:
		return []
	return _catalog.items


func _name_line(key: String, lang: String) -> LineEdit:
	var line := LineEdit.new()
	line.text = str(_text_of.call(key, lang))
	line.placeholder_text = tr("UI_ED_NAME_" + lang.to_upper())
	line.editable = _editable
	var commit := func(text: String) -> void:
		if text == str(_text_of.call(key, lang)):
			return
		var edit := DocEdit.new("npc name")
		edit.set_text(_doc, key, lang, text)
		edited.emit(edit)
	line.text_submitted.connect(commit)
	line.focus_exited.connect(func() -> void: commit.call(line.text))
	return line


func _spin(value: int) -> SpinBox:
	var s := SpinBox.new()
	s.min_value = 0
	s.max_value = 999
	s.value = value
	s.editable = _editable
	return s


## Карта символами: # дом, T дерево, , дорога…; жители — буквы, выбранный — жёлтый.
func _draw_map(npcs: Array) -> void:
	var data := _doc.entry(ModuleDoc.KIND_AREA, _area)
	var rows := JsonRead.get_str_array(data, "map")
	var marks: Dictionary[Vector2i, int] = {}
	for i in npcs.size():
		var npc: Dictionary = npcs[i]
		marks[JsonRead.to_vec2i(npc.get("at", [0, 0]))] = i
	var area := AreaMap.from_dict(_area, data)
	var text := "[code]"
	for z in rows.size():
		var line := ""
		for x in rows[z].length():
			var c := Vector2i(x, z)
			if marks.has(c):
				var i := marks[c]
				var color := "#ffd84a" if i == _selected else "#7fd0ff"
				if not area.grid.is_walkable(c):
					color = "#ff5a50"
				line += "[b][color=%s]%s[/color][/b]" % [color, _letter(i)]
			else:
				line += _escape(rows[z][x])
		text += line + "\n"
	_map.text = text + "[/code]"


static func _letter(index: int) -> String:
	return char(65 + index % 26)


static func _escape(ch: String) -> String:
	return "[lb]" if ch == "[" else ch
