class_name ExplorationUi
extends RefCounted
## Интерфейс сцены исследования (ADR-0035, ADR-0042): колонка окон, портреты, меню,
## окна партии, диалог, события. Вынесено из Exploration, чтобы сцена не разрасталась;
## работает с её полями напрямую.


## Окна из колонки слева и по клавишам: вещи, отдых — только вне боя
## и разговора; журнал — всегда, кроме разговора; меню — всегда.
## Торг — не здесь: он открывается у купца из разговора (ADR-0049).
static func open_window(x: Exploration, id: String) -> void:
	if id == "menu":
		toggle_menu(x)
		return
	if x._dialog.is_open() or x._screens.is_open():
		return
	if id == "journal":
		x._journal.toggle(x._content.quests, Exploration.flags)
		return
	if id == "hero":
		# Лист героя работает и в бою — по живым числам (ADR-0054).
		open_hero(x, x._group.selected)
		return
	if x._in_combat():
		return
	x._path_preview.clear()
	match id:
		"items":
			x._screens.open_equipment_for(x._group.ids)
		"map":
			_open_map(x)
		"rest":
			x._screens.open_rest_for(x._group.ids)


## Кнопка «Торг» в разговоре (ADR-0049): экран торга с этим купцом; разговор
## прячется до конца торга.
static func trade_with(x: Exploration, merchant_id: String) -> void:
	x._dialog.visible = false
	x._screens.open_trade_for(x._group.ids, "", merchant_id)


## Экран торга закрыли — вернуть спрятанный разговор, если он не кончился.
static func on_trade_closed(x: Exploration) -> void:
	if x._runner != null and not x._runner.ended():
		x._dialog.visible = true


static func escape(x: Exploration) -> void:
	# Esc закрывает верхнее открытое, а не открывает меню поверх него: сначала меню,
	# потом окна партии; разговор Esc не закрывает — он кончается ответом.
	if x._menu.is_open():
		toggle_menu(x)
	elif x._screens.is_open():
		x._screens.close_top()
	elif not x._dialog.is_open():
		toggle_menu(x)


## Двойной клик по портрету или фигуре героя — окно «Вещи» этого героя (ADR-0057);
## вне боя и вне разговора.
static func open_inventory(x: Exploration, id: String) -> void:
	if x._dialog.is_open() or x._screens.is_open() or x._in_combat():
		return
	x._path_preview.clear()
	x._screens.open_equipment_for(x._group.ids, "", id)


## Лист героя по клавише C и кнопке «Герой»: у выбранного героя; работает и в бою —
## тогда из живых бойцов (ADR-0054). В разговоре — нет.
static func open_hero(x: Exploration, id: String) -> void:
	if x._dialog.is_open() or x._screens.is_open():
		return
	x._path_preview.clear()
	var live := x._session.state if x._in_combat() else null
	x._screens.open_hero_for(x._group.ids, id, live)


static func toggle_menu(x: Exploration) -> void:
	if x._menu.is_open():
		x._menu.close()
		return
	var can_save := not x._in_combat() or x._session.can_save()
	x._menu.open(can_save and x._area != null, SaveStore.has_any())


static func apply_options(x: Exploration) -> void:
	x._session.set_log_visible(GameSettings.show_combat_log)
	if not x._in_combat() and x._area != null:
		x._area_view.set_grid_visible(GameSettings.show_grid)


## Глобальная карта (ADR-0051): окно со схемой; без карты в модуле — пояснение.
static func _open_map(x: Exploration) -> void:
	var errors: Array[String] = []
	var map := x._content.world_map(errors)
	if map == null:
		x._notify(x.tr("UI_MAP_NONE"))
		return
	x._screens.open_map(map, city_here(x), TravelState.day)


## Город карты, где стоит отряд; пусто — отряд вне городов карты.
static func city_here(x: Exploration) -> String:
	var errors: Array[String] = []
	var map := x._content.world_map(errors)
	if map == null or x._area == null:
		return ""
	return map.city_in_area(x._area.id)


## Путь в город [param city_id]: дни идут, отряд переходит к воротам города.
static func travel(x: Exploration, city_id: String) -> void:
	var errors: Array[String] = []
	var map := x._content.world_map(errors)
	var here := city_here(x)
	if map == null or here == "":
		return
	var days := map.days_between(here, city_id)
	if days < 1:
		return
	TravelState.day += days
	var target := map.city(city_id)
	x._teleport(target.area, target.spawn)
	(
		x
		. _notify(
			(
				CombatLogFormat
				. tr_fmt(
					"LOG_TRAVEL",
					{
						"city": TranslationServer.translate(target.name_key),
						"days": days,
						"day": TravelState.day,
					}
				)
			)
		)
	)


## Путь под курсором (ADR-0030): к жителю, сундуку, выходу или по земле.
static func on_hover(x: Exploration, screen_pos: Vector2) -> void:
	var id := unit_under(x, screen_pos)
	x._set_hovered(id)
	x._map_points.set_hovered(id.trim_prefix("@") if id.begins_with("@") else "")
	if id.begins_with("@"):
		x._preview(x._point_path(id.trim_prefix("@")))
	elif x._npcs.has(id):
		x._preview(x._area.approach(x._leader_cell(), id, x._foe_cells()))
	elif id != "":
		x._path_preview.clear()
	else:
		var ground := cell_under(x, screen_pos)
		x._preview(x._area.path(x._leader_cell(), ground, x._foe_cells()))


## Фигура или точка под курсором: id юнита, "@<точка>" или пусто.
static func unit_under(x: Exploration, screen_pos: Vector2) -> String:
	var from := x._camera.project_ray_origin(screen_pos)
	var to := from + x._camera.project_ray_normal(screen_pos) * 200.0
	var hit := x.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(from, to)
	)
	if hit.is_empty():
		return ""
	var collider: Object = hit["collider"]
	if collider.has_meta("point"):
		return "@" + str(collider.get_meta("point"))
	return str(collider.get_meta("unit_id", ""))


## Клетка земли под курсором: луч по рельефу (слой земли), мимо — плоскость y = 0.
static func cell_under(x: Exploration, screen_pos: Vector2) -> Vector2i:
	var origin := x._camera.project_ray_origin(screen_pos)
	var dir := x._camera.project_ray_normal(screen_pos)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * 300.0)
	query.collision_mask = AreaView.TERRAIN_LAYER
	var hit := x.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var at: Vector3 = hit["position"]
		return x._cell_of(at)
	if absf(dir.y) < 0.001:
		return Vector2i(-1, -1)
	return x._cell_of(origin + dir * (-origin.y / dir.y))


## Клик над интерфейсом не должен попадать в мир (ADR-0059): проверка по рамкам
## видимых контролов слоя интерфейса; IGNORE — прозрачен для кликов.
static func over_hud(x: Exploration, pos: Vector2) -> bool:
	if x._hud == null:
		return false
	for child in x._hud.get_children():
		if _over_control(child, pos):
			return true
	return false


static func _over_control(node: Node, pos: Vector2) -> bool:
	var control := node as Control
	if control == null or not control.visible:
		return false
	if (
		control.mouse_filter != Control.MOUSE_FILTER_IGNORE
		and control.get_global_rect().has_point(pos)
	):
		return true
	for child in control.get_children():
		if _over_control(child, pos):
			return true
	return false


## Рамка выбора (ADR-0058): герои внутри прямоугольника — marching group,
## ведёт первый по списку (PartyGroup.set_group).
static func select_boxed(x: Exploration, box: Rect2) -> void:
	var boxed: Array[String] = []
	for id in x._group.ids:
		var view: UnitView = x._heroes[id].view
		var at := x._camera.unproject_position(view.position + Vector3(0.0, 1.2, 0.0))
		if box.has_point(at):
			boxed.append(id)
	x._group.set_group(boxed)
	x._refresh_bar()


## Клавиши карты: G — сетка, Tab — герой, C/I/J/M/R — окна (ADR-0035, ADR-0051).
static func on_key(x: Exploration, keycode: Key) -> void:
	match keycode:
		KEY_G:
			x._set_grid(not x._area_view.is_grid_visible())
		KEY_TAB:
			x._select(x._group.next_id())
		KEY_C:
			open_window(x, "hero")
		KEY_I:
			open_window(x, "items")
		KEY_J:
			open_window(x, "journal")
		KEY_M:
			open_window(x, "map")
		KEY_R:
			open_window(x, "rest")


## Бой: окна партии гаснут, портреты показывают хиты бойцов.
static func set_combat_ui(x: Exploration, on: bool) -> void:
	for id: String in ["items", "map", "rest"]:
		x._side.set_item_enabled(id, not on)
	x._refresh_bar()


static func setup(x: Exploration) -> void:
	var layer := CanvasLayer.new()
	x._hud = layer
	x.add_child(layer)
	# Слева сверху — название области и подсказка, под ними — колонка кнопок окон.
	var column := VBoxContainer.new()
	column.position = Vector2(12, 12)
	column.add_theme_constant_override("separation", 12)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(column)
	var panel := PanelContainer.new()
	UiStyle.panel(panel)
	column.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	x._title.add_theme_font_size_override("font_size", 17)
	x._title.add_theme_color_override("font_color", UiStyle.CHRON_GOLD)
	x._title.add_theme_stylebox_override(
		"panel", UiStyle.chron_box(UiStyle.CHRON_STONE, UiStyle.CHRON_FRAME)
	)
	box.add_child(x._title)
	x._side.add_item("hero", "C", "hero", "UI_SIDE_HERO")
	x._side.add_item("items", "I", "bag", "UI_SIDE_ITEMS")
	x._side.add_item("journal", "J", "book", "UI_SIDE_JOURNAL")
	x._side.add_item("map", "M", "map", "UI_SIDE_MAP")
	x._side.add_item("rest", "R", "fire", "UI_REST")
	x._side.add_item("menu", "Esc", "gear", "UI_SIDE_MENU")
	x._side.chosen.connect(func(id: String) -> void: open_window(x, id))
	x._side.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(x._side)
	layer.add_child(x._party_bar)
	x._party_bar.hero_selected.connect(func(id: String) -> void: x._select(id, true))
	x._party_bar.hero_double_clicked.connect(func(id: String) -> void: open_inventory(x, id))
	x._party_bar.chain_toggled.connect(x._toggle_chain)
	x._session.setup(layer, x._board, x._world)
	x._session.show_ui(false)
	x._session.status_changed.connect(x._on_combat_status)
	x._session.turn_started.connect(func(id: String) -> void: x._combat_focus = id)
	x._session.ended.connect(x._on_combat_ended)
	x._screens.setup(
		x._content.rules, x._content.merchants_data(), PortraitCatalog.from_content(x._content)
	)
	x._screens.dry_run = SaveStore.disabled
	# Вещи, отдых, уровень — портреты (хиты) пересчитываются.
	x._screens.changed.connect(x._refresh_bar)
	x._screens.xp_gained.connect(
		func(amount: int) -> void: x._notify(x.tr("LOG_COMBAT_XP").format({"amount": amount}))
	)
	layer.add_child(x._screens)
	layer.add_child(x._dialog)
	layer.add_child(x._game_over)
	x._game_over.load_pressed.connect(x._load_latest)
	x._game_over.menu_pressed.connect(
		func() -> void: x.get_tree().change_scene_to_file(MainMenu.SCENE)
	)
	layer.add_child(x._dice)
	x._journal = JournalPanel.new()
	layer.add_child(x._journal)
	x._menu.setup()
	layer.add_child(x._menu)
	x._menu.save_pressed.connect(x._quick_save)
	x._menu.load_pressed.connect(x._load_latest)
	x._menu.quit_pressed.connect(func() -> void: x.get_tree().change_scene_to_file(MainMenu.SCENE))
	x._menu.options_changed.connect(apply_options.bind(x))
	x._dialog.quests_changed.connect(x._quests_updated)
	x._dialog.setup(x._dice, Exploration.rng)
	x._dialog.finished.connect(x._on_dialog_finished)
	x._screens.travel_chosen.connect(func(c: String) -> void: travel(x, c))
	x._dialog.trade_pressed.connect(func(m: String) -> void: trade_with(x, m))
	x._screens.trade_closed.connect(func() -> void: on_trade_closed(x))
	x._events.setup()
	layer.add_child(x._marquee)
	x._ability_bar.setup(x._content.rules, x._screens.party, x._screens.portraits)
	layer.add_child(x._ability_bar)
	layer.add_child(x._events)
	x._events.notice.connect(x._notify)
	x._events.finished.connect(x._on_events_finished)
	x._events.dialog_requested.connect(
		func(dialog_id: String, speaker: String) -> void:
			x._talk(dialog_id, x.tr(speaker) if speaker != "" else speaker_of(x, dialog_id))
	)
	x._events.combat_requested.connect(
		func(id: String) -> void:
			var e := x._area.get_encounter(id)
			if e != null and not x._in_combat():
				x._start_combat(e)
	)
	x._events.teleport_requested.connect(x._teleport)
	x._events.item_name = func(id: String) -> String: return x._item_name(id)
	x._events.hero_name = func(id: String) -> String: return x._name_of(id)


## Имя говорящего для разговора из события: житель области с этим диалогом.
static func speaker_of(x: Exploration, dialog_id: String) -> String:
	for npc in x._area.npcs:
		if npc.dialog == dialog_id:
			return x.tr(npc.name_key)
	return ""
