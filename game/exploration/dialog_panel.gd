class_name DialogPanel
extends PanelContainer
## Окно разговора внизу экрана: имя собеседника, реплика, ответы (кнопки или 1–9).
## Ответ с проверкой помечен «[Проверка Харизмы, СЛ 15]»; бросок показывает DiceRoll.

signal finished
## После ответа сменилась стадия квестов [param quests].
signal quests_changed(quests: Array[String])
## Нажата кнопка «Торг»: сцена открывает экран торга с купцом [param merchant].
signal trade_pressed(merchant: String)

var _runner: DialogRunner
var _dice: DiceRoll
var _rng: Rng
var _speaker: Abilities
var _speaker_name := ""
var _busy := false
var _name := Label.new()
var _text := Label.new()
var _options := VBoxContainer.new()
## Кто из купцов перед нами; пусто — кнопка «Торг» не показывается (ADR-0049).
var _merchant := ""
var _trade_button := Button.new()


func _init() -> void:
	add_theme_stylebox_override(
		"panel", UiStyle.box(Color(0.1, 0.1, 0.12, 0.95), UiStyle.ACTIVE.darkened(0.3), 1, 8)
	)
	mouse_filter = Control.MOUSE_FILTER_STOP
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = -380
	offset_right = 380
	# Над полосой вне-боевых способностей (ADR-0058), не поверх неё.
	offset_top = -94
	offset_bottom = -94
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	box.add_child(header)
	_name.add_theme_font_size_override("font_size", 18)
	_name.add_theme_color_override("font_color", UiStyle.CHRON_GOLD)
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_name)
	_trade_button.text = tr("UI_TRADE")
	_trade_button.focus_mode = Control.FOCUS_NONE
	_trade_button.visible = false
	_trade_button.pressed.connect(
		func() -> void:
			if not _busy:
				trade_pressed.emit(_merchant)
	)
	header.add_child(_trade_button)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override("font_size", 16)
	box.add_child(_text)
	box.add_child(HSeparator.new())
	_options.add_theme_constant_override("separation", 4)
	box.add_child(_options)
	visible = false


## [param dice] — общий виджет броска; [param rng] и [param abilities] — для проверок
## героя [param hero_name], который говорит.
func setup(dice: DiceRoll, rng: Rng) -> void:
	_dice = dice
	_rng = rng


## [param merchant_id] — купец: покажет кнопку «Торг» (ADR-0049).
func open(
	npc_name: String,
	runner: DialogRunner,
	hero_name: String,
	abilities: Abilities,
	merchant_id: String = ""
) -> void:
	_runner = runner
	_speaker = abilities
	_speaker_name = hero_name
	_name.text = npc_name
	_merchant = merchant_id
	_trade_button.visible = merchant_id != ""
	visible = true
	_show()


func is_open() -> bool:
	return visible


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not visible or _busy or key == null or not key.pressed:
		return
	var n := key.keycode - KEY_1
	if n >= 0 and n < _options.get_child_count():
		_choose(n)
		get_viewport().set_input_as_handled()


func _show() -> void:
	if _runner.ended():
		visible = false
		finished.emit()
		return
	_text.text = tr(_runner.text_key())
	for child in _options.get_children():
		_options.remove_child(child)
		child.queue_free()
	var options := _runner.options()
	if options.is_empty():
		_add_option(0, tr("UI_DIALOG_LEAVE"))
	for i in options.size():
		var text := tr(JsonRead.get_str(options[i], "text"))
		var check := JsonRead.get_dict(options[i], "check")
		if not check.is_empty():
			text = "%s %s" % [_check_label(check), text]
		_add_option(i, text)


func _check_label(check: Dictionary) -> String:
	return (
		tr("UI_CHECK_OPTION")
		. format(
			{
				"ability": _ability_name(JsonRead.get_str(check, "ability")),
				"dc": JsonRead.get_int(check, "dc"),
			}
		)
	)


func _ability_name(ability: String) -> String:
	return tr("ABIL_" + ability.to_upper())


func _add_option(index: int, text: String) -> void:
	var b := Button.new()
	b.text = "%d. %s" % [index + 1, text]
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.flat = true
	b.add_theme_font_size_override("font_size", 15)
	b.pressed.connect(_choose.bind(index))
	_options.add_child(b)


func _choose(index: int) -> void:
	if _busy:
		return
	var options := _runner.options()
	var check := JsonRead.get_dict(options[index], "check") if index < options.size() else {}
	_runner.choose(index, _rng, _speaker)
	if not _runner.quests_changed.is_empty():
		quests_changed.emit(_runner.quests_changed.duplicate())
	var result := _runner.last_check
	if result != null and _dice != null:
		_busy = true
		_options.modulate.a = 0.4
		var title := tr("UI_DICE_CHECK").format(
			{"name": _speaker_name, "ability": _ability_name(JsonRead.get_str(check, "ability"))}
		)
		_dice.play(title, result.rolls, result.natural, DiceText.vs_dc(result), result.success)
		await _dice.finished
		_options.modulate.a = 1.0
		_busy = false
	_show()
