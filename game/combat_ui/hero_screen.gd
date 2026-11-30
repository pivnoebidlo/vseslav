class_name HeroScreen
extends PanelContainer
## Лист героя (ADR-0043, вид — ADR-0053): летописный стиль в духе старых Baldur's
## Gate — тёмный камень, бронзовые рамки, золотые заголовки, пергаментный текст.
## Вверху имя и кто такой, ниже опыт; слева портрет и биография, справа характеристики,
## боевые числа, спасброски и умения; внизу повышение уровня. Числа считает сборщик
## бойца, опыт и уровень — Party. Макет — docs/mockups/hero_sheet.html.

signal closed(changed: bool)

const DIM := UiStyle.CHRON_DIM
const PORTRAIT := Vector2(240, 190)

var _db: RulesDb
var _party: Party
var _heroes: Array[String] = []
var _current := ""
## Идёт бой — лист показывает живых бойцов из [member _live], не заготовку партии.
var _live: CombatState = null
## Портреты персонажей (ADR-0055); null — буква-заглушка.
var _portraits: PortraitCatalog = null
var _changed := false
## Идёт выбор для следующего уровня (вместо листа — панель выбора).
var _choosing := false

var _tabs := HBoxContainer.new()
var _body := VBoxContainer.new()


func _init() -> void:
	add_theme_stylebox_override(
		"panel", UiStyle.chron_box(UiStyle.CHRON_STONE, UiStyle.CHRON_FRAME)
	)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	add_child(box)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	box.add_child(header)
	header.add_child(_tabs)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var close := Button.new()
	close.text = TranslationServer.translate("UI_EQ_CLOSE")
	close.focus_mode = Control.FOCUS_NONE
	UiStyle.style_chron_button(close)
	close.pressed.connect(_on_close)
	header.add_child(close)
	_body.add_theme_constant_override("separation", 10)
	box.add_child(_body)
	visible = false


## [param current] — герой, у которого открыть лист (двойной клик); пусто — прежний.
## [param live] — идущий бой: лист строится из живых бойцов (ADR-0054), уровень
## между боями не повышается.
func open(
	db: RulesDb,
	party: Party,
	heroes: Array[String],
	current: String = "",
	live: CombatState = null,
	portraits: PortraitCatalog = null
) -> void:
	_db = db
	_party = party
	_live = live
	_portraits = portraits
	_heroes = heroes
	if current != "" and _heroes.has(current):
		_current = current
	if not _heroes.has(_current):
		_current = _heroes[0] if not _heroes.is_empty() else ""
	_changed = false
	visible = true
	_rebuild()


## Tab — следующий герой.
func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not visible or key == null or not key.pressed or _heroes.is_empty():
		return
	if key.physical_keycode == KEY_TAB:
		_current = _heroes[(_heroes.find(_current) + 1) % _heroes.size()]
		_choosing = false
		_rebuild()
		get_viewport().set_input_as_handled()
	elif key.physical_keycode == KEY_ESCAPE or key.physical_keycode == KEY_C:
		_on_close()
		get_viewport().set_input_as_handled()


func _rebuild() -> void:
	for child in _tabs.get_children():
		_tabs.remove_child(child)
		child.queue_free()
	for id in _heroes:
		var tab := Button.new()
		tab.text = TranslationServer.translate(_name_key(id))
		tab.focus_mode = Control.FOCUS_NONE
		if _party.can_level_up(_db, id):
			tab.text += " ▲"
		UiStyle.style_chron_button(tab, id == _current)
		tab.pressed.connect(_on_tab.bind(id))
		_tabs.add_child(tab)
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	if _current == "":
		return
	var hero := _hero_of(_current)
	if hero == null:
		return
	_body.add_child(_head(hero))
	_body.add_child(_xp_row(hero))
	if _choosing:
		var panel := LevelChoicePanel.new()
		panel.setup(_db, _party.character_data(_db, _current), hero.abilities, hero.level + 1)
		panel.chosen.connect(_on_choice)
		panel.cancelled.connect(
			func() -> void:
				_choosing = false
				_rebuild()
		)
		_body.add_child(panel)
		_recenter.call_deferred()
		return
	var grid := HBoxContainer.new()
	grid.add_theme_constant_override("separation", 16)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 12)
	left.custom_minimum_size = Vector2(PORTRAIT.x, 0)
	left.add_child(_portrait_frame(hero))
	var bio := _bio_box()
	if bio != null:
		left.add_child(bio)
	grid.add_child(left)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 12)
	right.add_child(_abilities(hero))
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 12)
	pair.add_child(_combat(hero))
	pair.add_child(_saves(hero))
	right.add_child(pair)
	right.add_child(_features(hero))
	grid.add_child(right)
	_body.add_child(grid)
	_body.add_child(_footer(hero))
	_recenter.call_deferred()


## Чей лист показываем: в бою — живой боец (хиты и числа как в бою), вне боя —
## заготовка партии.
func _hero_of(id: String) -> Combatant:
	if _live != null:
		for c in _live.combatants:
			if c.template == id:
				return c
	return _party.build_hero(_db, id)


func _recenter() -> void:
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)


# --- Голова листа: имя, кто такой, опыт --------------------------------------------


func _head(hero: Combatant) -> Control:
	var name_label := Label.new()
	name_label.text = TranslationServer.translate(hero.name_key)
	name_label.add_theme_font_size_override("font_size", 26)
	name_label.add_theme_color_override("font_color", UiStyle.CHRON_GOLD)
	var line := _dim(_identity_line(hero), 14)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.add_child(name_label)
	box.add_child(line)
	return box


func _xp_row(hero: Combatant) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var caption := _gold_dim(TranslationServer.translate("UI_HERO_XP_CAPTION"), 12)
	row.add_child(caption)
	var xp := _party.state_of(_current).xp
	var next_xp := Progression.xp_for(_db, hero.level + 1)
	var at_cap := hero.level >= Progression.max_level(_db)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(360, 10)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var from_xp := Progression.xp_for(_db, hero.level)
	bar.max_value = maxi(next_xp - from_xp, 1)
	bar.value = bar.max_value if at_cap else clampi(xp - from_xp, 0, next_xp - from_xp)
	bar.add_theme_stylebox_override(
		"background", UiStyle.box(Color(0.05, 0.04, 0.03), UiStyle.CHRON_FRAME.darkened(0.4), 1, 0)
	)
	bar.add_theme_stylebox_override(
		"fill", UiStyle.box(UiStyle.CHRON_GOLD.darkened(0.2), Color.TRANSPARENT, 0, 0)
	)
	row.add_child(bar)
	var xp_text := (
		_fmt("UI_HERO_XP_MAX", {"xp": xp})
		if at_cap
		else _fmt("UI_HERO_XP", {"xp": xp, "next": next_xp, "level": hero.level + 1})
	)
	row.add_child(_dim(xp_text, 12))
	return row


func _footer(hero: Combatant) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var up := Button.new()
	up.text = TranslationServer.translate("UI_HERO_LEVEL_UP")
	up.focus_mode = Control.FOCUS_NONE
	up.custom_minimum_size = Vector2(200, 0)
	up.disabled = _live != null or not _party.can_level_up(_db, _current)
	UiStyle.style_chron_button(up)
	up.pressed.connect(_on_level_up)
	row.add_child(up)
	if hero.level < Progression.max_level(_db):
		var gain := _dim(_gain_text(hero), 12)
		gain.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		gain.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(gain)
	return row


## «Ратник · путь Дружинника · 3 уровень · варяг».
func _identity_line(hero: Combatant) -> String:
	var data: Dictionary = _db.characters[_current]
	var cls: Dictionary = _db.classes.get(JsonRead.get_str(data, "class"), {})
	var origin: Dictionary = _db.origins.get(JsonRead.get_str(data, "origin"), {})
	var values := {
		"class": TranslationServer.translate(JsonRead.get_str(cls, "name_key")),
		"level": hero.level,
		"origin": TranslationServer.translate(JsonRead.get_str(origin, "name_key")),
	}
	var path := _path(cls, JsonRead.get_str(data, "path"))
	if path.is_empty() or hero.level < JsonRead.get_int(path, "level", 3):
		return _fmt("UI_HERO_LINE", values)
	values["path"] = TranslationServer.translate(JsonRead.get_str(path, "name_key"))
	return _fmt("UI_HERO_LINE_PATH", values)


## Что даст следующий уровень: хиты и новые умения из данных класса и пути.
func _gain_text(hero: Combatant) -> String:
	var next := hero.level + 1
	var data := _party.character_data(_db, _current)
	data["level"] = next
	var errors: Array[String] = []
	var after := CombatantBuilder.from_character(_db, data, errors)
	var hp := after.max_hp - hero.max_hp if after != null else 0
	var names: Array[String] = []
	var cls: Dictionary = _db.classes.get(JsonRead.get_str(data, "class"), {})
	_feature_names(JsonRead.get_dict(JsonRead.get_dict(cls, "levels"), str(next)), names)
	var path := _path(cls, JsonRead.get_str(data, "path"))
	if JsonRead.get_int(path, "level", 3) == next:
		_feature_names(path, names)
	var counts := LevelChoice.spells_to_pick(_db, _party.character_data(_db, _current), next)
	if counts.x + counts.y > 0:
		names.append(_fmt("UI_HERO_GAIN_SPELLS", {"n": counts.x + counts.y}))
	if after != null and after.proficiency > hero.proficiency:
		names.append(_fmt("UI_HERO_GAIN_PROF", {"bonus": "+%d" % after.proficiency}))
	var text := _fmt("UI_HERO_GAIN", {"level": next, "hp": hp})
	if not names.is_empty():
		text += "\n" + ", ".join(names)
	return text


func _feature_names(source: Dictionary, into: Array[String]) -> void:
	for id in JsonRead.get_str_array(source, "actions"):
		if _db.actions.has(id):
			into.append(
				TranslationServer.translate(JsonRead.get_str(_db.actions[id], "name_key", id))
			)
	for raw: Variant in JsonRead.get_array(source, "traits"):
		if typeof(raw) == TYPE_DICTIONARY:
			var t: Dictionary = raw
			if JsonRead.get_str(t, "name_key") != "":
				into.append(TranslationServer.translate(JsonRead.get_str(t, "name_key")))


# --- Левая колонка: портрет и биография --------------------------------------------


func _portrait_frame(hero: Combatant) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = PORTRAIT
	var style := UiStyle.box(Color(0.09, 0.075, 0.06), UiStyle.CHRON_FRAME, 2, 2)
	frame.add_theme_stylebox_override("panel", style)
	var inner := PanelContainer.new()
	inner.add_theme_stylebox_override(
		"panel", UiStyle.box(Color(0.13, 0.11, 0.09), UiStyle.CHRON_GOLD.darkened(0.45), 1, 0)
	)
	frame.add_child(inner)
	var face := _portraits.portrait(hero.template) if _portraits != null else null
	if face != null:
		var picture := TextureRect.new()
		picture.texture = face
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
		inner.add_child(picture)
	else:
		var letter := Label.new()
		letter.text = TranslationServer.translate(hero.name_key).left(1)
		letter.add_theme_font_size_override("font_size", 72)
		letter.add_theme_color_override("font_color", UiStyle.CHRON_GOLD)
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		letter.size_flags_vertical = Control.SIZE_EXPAND_FILL
		inner.add_child(letter)
	return frame


## Биография из rules/characters.json (ADR-0053); null — у героя нет поля bio_key.
func _bio_box() -> PanelContainer:
	var data: Dictionary = _db.characters.get(_current, {})
	var key := JsonRead.get_str(data, "bio_key")
	if key == "":
		return null
	var card := _framed()
	var box := _section(card, "UI_HERO_BIO")
	var text := Label.new()
	text.text = TranslationServer.translate(key)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override("font_size", 13)
	text.add_theme_color_override("font_color", UiStyle.CHRON_PARCHMENT)
	box.add_child(text)
	return card


# --- Правая колонка: числа героя ---------------------------------------------------


func _abilities(hero: Combatant) -> PanelContainer:
	var card := _framed()
	var box := _section(card, "UI_HERO_ABILITIES")
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	var cls: Dictionary = _db.classes.get(_class_id(), {})
	var main := JsonRead.get_str(cls, "spell_ability")
	for id in Abilities.ALL:
		var cell := PanelContainer.new()
		cell.custom_minimum_size = Vector2(86, 0)
		var border := (
			UiStyle.CHRON_GOLD.darkened(0.35) if id == main else UiStyle.CHRON_FRAME.darkened(0.25)
		)
		cell.add_theme_stylebox_override(
			"panel", UiStyle.box(Color(0.09, 0.075, 0.06), border, 1, 2)
		)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		cell.add_child(col)
		var short := _dim(TranslationServer.translate("UI_AB_" + id.to_upper()), 11)
		short.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(short)
		var mod := Label.new()
		mod.text = _signed(hero.ability_mod(id))
		mod.add_theme_font_size_override("font_size", 22)
		mod.add_theme_color_override("font_color", UiStyle.CHRON_PARCHMENT)
		mod.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(mod)
		var score := _dim(str(hero.abilities.score(id)), 12)
		score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(score)
		grid.add_child(cell)
	return card


func _saves(hero: Combatant) -> PanelContainer:
	var card := _framed()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := _section(card, "UI_HERO_SAVES")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	box.add_child(grid)
	for id in Abilities.ALL:
		var mark := "●" if hero.save_proficiencies.has(id) else "○"
		var name_text := TranslationServer.translate("UI_ABN_" + id.to_upper())
		var line := _row("%s %s" % [mark, name_text], _signed(hero.save_modifier(id)), 150)
		if not hero.save_proficiencies.has(id):
			line.modulate = Color(1, 1, 1, 0.65)
		grid.add_child(line)
	return card


func _combat(hero: Combatant) -> PanelContainer:
	var card := _framed()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := _section(card, "UI_HERO_COMBAT")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	box.add_child(grid)
	var dice := Rest.hit_dice_left(_db, _party, _current)
	var die := Rest.hit_die_size(_db, _current)
	var pairs: Array[Array] = [
		["UI_HERO_AC", str(hero.armor_class)],
		["UI_HERO_HP", "%d / %d" % [hero.hp, hero.max_hp]],
		["UI_HERO_SPEED", _fmt("UI_HERO_SPEED_VALUE", {"n": hero.speed})],
		["UI_HERO_INIT", _signed(hero.initiative_bonus)],
		["UI_HERO_PROF", _signed(hero.proficiency)],
		[
			"UI_HERO_HIT_DICE",
			_fmt("UI_HERO_HIT_DICE_VALUE", {"left": dice, "n": hero.level, "die": die})
		],
	]
	for pair in pairs:
		grid.add_child(_row(TranslationServer.translate(str(pair[0])), str(pair[1]), 150))
	return card


# --- Умения ----------------------------------------------------------------------


## Умения класса и пути (с ценой — цветом полоски), черты и заговоры.
func _features(hero: Combatant) -> PanelContainer:
	var card := _framed()
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var box := _section(card, "UI_HERO_FEATURES")
	var data := _party.character_data(_db, _current)
	var cls: Dictionary = _db.classes.get(JsonRead.get_str(data, "class"), {})
	var sources: Array[Dictionary] = []
	var levels := JsonRead.get_dict(cls, "levels")
	for lvl in range(1, hero.level + 1):
		sources.append(JsonRead.get_dict(levels, str(lvl)))
	var path := _path(cls, JsonRead.get_str(data, "path"))
	if not path.is_empty() and hero.level >= JsonRead.get_int(path, "level", 3):
		sources.append(path)
	var seen: Array[String] = []
	for source in sources:
		for id in JsonRead.get_str_array(source, "actions"):
			var action := hero.get_action(id)
			if action != null and not seen.has(id):
				seen.append(id)
				box.add_child(_feature(action.name_key, action.cost))
		for raw: Variant in JsonRead.get_array(source, "traits"):
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			var t: Dictionary = raw
			var key := JsonRead.get_str(t, "name_key")
			if key != "" and not seen.has(key):
				seen.append(key)
				box.add_child(_feature(key, ""))
	var spells := JsonRead.get_str_array(data, "spells")
	if not spells.is_empty():
		box.add_child(_gold_dim(TranslationServer.translate("UI_HERO_SPELLS"), 12))
		for id in spells:
			var action := hero.get_action(id)
			if action != null:
				box.add_child(_feature(action.name_key, action.cost))
	if box.get_child_count() == 1:
		box.add_child(_dim(TranslationServer.translate("UI_HERO_NONE"), 13))
	return card


## Строка умения: цветная полоска цены (пусто — постоянная черта) и название.
func _feature(name_key: String, cost: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var strip := ColorRect.new()
	strip.custom_minimum_size = Vector2(4, 22)
	strip.color = UiStyle.cost_color(cost) if cost != "" else UiStyle.CHRON_FRAME
	row.add_child(strip)
	var label := Label.new()
	label.text = TranslationServer.translate(name_key)
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", UiStyle.CHRON_PARCHMENT)
	row.add_child(label)
	return row


# --- Мелочи ----------------------------------------------------------------------


func _framed() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override(
		"panel", UiStyle.chron_box(Color(0.13, 0.11, 0.09), UiStyle.CHRON_FRAME)
	)
	return p


## Заголовок секции: золотая строка с тире по бокам, по центру.
func _section(card: PanelContainer, title_key: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var title := Label.new()
	title.text = "— %s —" % TranslationServer.translate(title_key)
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", UiStyle.CHRON_GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	return box


func _row(left: String, right: String, width: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(width, 0)
	var a := Label.new()
	a.text = left
	a.add_theme_font_size_override("font_size", 12)
	a.add_theme_color_override("font_color", DIM)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(a)
	var b := Label.new()
	b.text = right
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", UiStyle.CHRON_PARCHMENT)
	row.add_child(b)
	return row


func _dim(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", DIM)
	return l


func _gold_dim(text: String, size: int) -> Label:
	var l := _dim(text, size)
	l.add_theme_color_override("font_color", UiStyle.CHRON_GOLD.darkened(0.25))
	return l


func _path(cls: Dictionary, path_id: String) -> Dictionary:
	for raw: Variant in JsonRead.get_array(cls, "paths"):
		if typeof(raw) == TYPE_DICTIONARY:
			var p: Dictionary = raw
			if JsonRead.get_str(p, "id") == path_id:
				return p
	return {}


func _class_id() -> String:
	var data: Dictionary = _db.characters.get(_current, {})
	return JsonRead.get_str(data, "class")


func _name_key(id: String) -> String:
	var data: Dictionary = _db.characters.get(id, {})
	return JsonRead.get_str(data, "name_key", id)


static func _signed(n: int) -> String:
	return "+%d" % n if n >= 0 else "−%d" % absi(n)


static func _fmt(key: String, values: Dictionary) -> String:
	return TranslationServer.translate(key).format(values)


func _on_tab(id: String) -> void:
	_current = id
	_choosing = false
	_rebuild()


func _on_level_up() -> void:
	if _party.choice_needed(_db, _current):
		_choosing = true
		_rebuild()
	elif _party.level_up(_db, _current):
		_changed = true
		_rebuild()


func _on_choice(pick: Dictionary) -> void:
	if _party.level_up(_db, _current, pick):
		_changed = true
	_choosing = false
	_rebuild()


func close() -> void:
	_on_close()


func _on_close() -> void:
	visible = false
	closed.emit(_changed)
