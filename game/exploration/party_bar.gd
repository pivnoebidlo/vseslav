class_name PartyBar
extends VBoxContainer
## Портреты партии столбцом у правого края (ADR-0030, облик — ADR-0058): рама BG —
## портрет, имя поверх низа, полоса хитов на раме; клик — выбрать, двойной клик —
## вещи героя (ADR-0057), глиф цепи — отцепить/прицепить. В бою глифа нет, выбор
## ведёт бой.

signal hero_selected(id: String)
## Двойной клик по портрету — окно «Вещи» этого героя (ADR-0057).
signal hero_double_clicked(id: String)
signal chain_toggled(id: String)

const CARD := Vector2(104, 128)


## Карточка героя с живыми ссылками для обновления на месте (ADR-0059):
## панель не пересоздаётся при выборе — отпускание клика остаётся у карточки.
class Card:
	extends RefCounted
	var panel: PanelContainer
	var hp_bar: ProgressBar
	var chain: Button


var _cards: Dictionary[String, Card] = {}
var _combat_mode := false


func _init() -> void:
	add_theme_constant_override("separation", 6)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_left = 1.0
	anchor_right = 1.0
	offset_left = -CARD.x - 12
	offset_right = -12
	offset_top = 12
	grow_horizontal = Control.GROW_DIRECTION_BEGIN


## Перестраивает карточки. [param hp] — id → (хиты, максимум); [param combat] — без
## глифа сцепки, [param active] — чей ход в бою.
func refresh(
	group: PartyGroup,
	names: Dictionary[String, String],
	hp: Dictionary[String, Vector2i],
	portraits: PortraitCatalog,
	combat: bool = false,
	active: String = ""
) -> void:
	var same := combat == _combat_mode and _cards.keys().size() == group.ids.size()
	if same:
		for id in group.ids:
			same = same and _cards.has(id)
	if same:
		# Тот же состав и режим: обновляем на месте, карточки живы (ADR-0059).
		for id in group.ids:
			var lit := id == active if combat else id == group.selected
			var display: String = names.get(id, id)
			_update_card(id, _cards[id], lit, hp, combat, group.is_chained(id), display)
		return
	_combat_mode = combat
	_cards.clear()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	for id in group.ids:
		var lit := id == active if combat else id == group.selected
		var display: String = names.get(id, id)
		var points: Vector2i = hp.get(id, Vector2i.ZERO)
		var card := _card(
			id, display, lit, points, portraits.portrait(id), not combat, group.is_chained(id)
		)
		add_child(card)


## Обновление без пересоздания: рамка, хиты, глиф сцепки, подсказка.
func _update_card(
	id: String,
	card: Card,
	lit: bool,
	hp: Dictionary[String, Vector2i],
	combat: bool,
	chained: bool,
	display_name: String
) -> void:
	var border := UiStyle.CHRON_GOLD if lit else UiStyle.CHRON_FRAME
	card.panel.add_theme_stylebox_override(
		"panel", UiStyle.box(Color(0.09, 0.075, 0.06), border, 2 if lit else 1, 2)
	)
	var points: Vector2i = hp.get(id, Vector2i.ZERO)
	card.panel.tooltip_text = "%s — %d/%d" % [display_name, maxi(points.x, 0), points.y]
	if card.hp_bar != null:
		card.hp_bar.max_value = maxi(points.y, 1)
		card.hp_bar.value = clampi(points.x, 0, points.y)
		var fill := UiStyle.box(UiStyle.hp_color(points.x, points.y), Color.TRANSPARENT, 0, 0)
		fill.content_margin_top = 0
		fill.content_margin_bottom = 0
		card.hp_bar.add_theme_stylebox_override("fill", fill)
		card.hp_bar.visible = points.y > 0
	if card.chain != null:
		card.chain.visible = not combat
		_style_chain(card.chain, chained)


func _card(
	id: String,
	display_name: String,
	lit: bool,
	hp: Vector2i,
	face: ImageTexture,
	with_chain: bool,
	chained: bool
) -> PanelContainer:
	var card := PanelContainer.new()
	var record := Card.new()
	_cards[id] = record
	record.panel = card
	card.custom_minimum_size = CARD
	var border := UiStyle.CHRON_GOLD if lit else UiStyle.CHRON_FRAME
	var style := UiStyle.box(Color(0.09, 0.075, 0.06), border, 2 if lit else 1, 2)
	card.add_theme_stylebox_override("panel", style)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.tooltip_text = "%s — %d/%d" % [display_name, maxi(hp.x, 0), hp.y]
	card.gui_input.connect(
		func(event: InputEvent) -> void:
			var click := event as InputEventMouseButton
			if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
				hero_selected.emit(id)
				if click.double_click:
					hero_double_clicked.emit(id)
	)
	if face != null:
		var picture := TextureRect.new()
		picture.texture = face
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.set_anchors_preset(Control.PRESET_FULL_RECT)
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(picture)
	else:
		var letter := Label.new()
		letter.text = display_name.left(1)
		letter.add_theme_font_size_override("font_size", 44)
		letter.add_theme_color_override("font_color", UiStyle.CHRON_GOLD)
		letter.set_anchors_preset(Control.PRESET_FULL_RECT)
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(letter)
	var name := Label.new()
	name.text = display_name
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.add_theme_font_size_override("font_size", 12)
	name.add_theme_color_override("font_color", UiStyle.CHRON_PARCHMENT)
	name.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	name.add_theme_constant_override("outline_size", 3)
	name.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	name.offset_top = -30
	name.offset_bottom = -16
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(name)
	var bar: ProgressBar = null
	if hp.y > 0:
		bar = ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = hp.y
		bar.value = clampi(hp.x, 0, hp.y)
		bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		bar.offset_left = 3
		bar.offset_right = -3
		bar.offset_top = -9
		bar.offset_bottom = -3
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fill := UiStyle.box(UiStyle.hp_color(hp.x, hp.y), Color.TRANSPARENT, 0, 0)
		fill.content_margin_top = 0
		fill.content_margin_bottom = 0
		bar.add_theme_stylebox_override("fill", fill)
		bar.add_theme_stylebox_override(
			"background", UiStyle.box(Color(0, 0, 0, 0.6), Color(0.2, 0.18, 0.14), 1, 0)
		)
		card.add_child(bar)
	record.hp_bar = bar
	var chain: Button = null
	if with_chain:
		chain = _chain_button(id, chained)
		card.add_child(chain)
	record.chain = chain
	return card


## Глиф сцепки — маленький уголок у рамы, вне лица портрета (ADR-0059):
## клик в лицо выбирает героя, глиф — только осознанное переключение сцепки.
func _chain_button(id: String, chained: bool) -> Button:
	var chain := Button.new()
	_style_chain(chain, chained)
	chain.tooltip_text = tr("UI_PARTY_CHAIN_HINT")
	chain.focus_mode = Control.FOCUS_NONE
	chain.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	chain.offset_left = -20
	chain.offset_top = 2
	chain.offset_right = -2
	chain.offset_bottom = 16
	chain.pressed.connect(func() -> void: chain_toggled.emit(id))
	return chain


func _style_chain(chain: Button, chained: bool) -> void:
	chain.text = "⛓" if chained else "·"
	chain.add_theme_font_size_override("font_size", 11)
	chain.add_theme_color_override(
		"font_color", UiStyle.CHRON_GOLD if chained else Color(0.55, 0.55, 0.55)
	)
	chain.add_theme_color_override("font_disabled_color", Color(0.55, 0.55, 0.55))
	UiStyle.style_chron_button(chain, chained)
