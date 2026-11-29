extends GutTest
## Купцы в редакторе (ADR-0025, ADR-0050): галочка «торговец» заводит запись
## merchants.json, запись правится как в панели «Жители», сохранённый модуль
## грузится загрузчиком игры без ошибок.


func before_each() -> void:
	ModuleFixture.remove_all()


func after_all() -> void:
	ModuleFixture.remove_all()


func _new_doc() -> ModuleDoc:
	var errors: Array[String] = []
	var base: Array[String] = ["vseslav.base"]
	var doc := ModuleDoc.create(ModuleFixture.fresh_root_keep(), "t.story", "Сюжет", base, errors)
	assert_eq(errors, [] as Array[String])
	return doc


## Область с жителем-торговцем, как во вкладке «Жители»: галочка «торговец»
## заводит запись купца одним шагом (одна отмена убирает и галочку, и запись).
func _merchant_area(doc: ModuleDoc, undo: UndoStack) -> void:
	var area := {
		"title_key": "AREA_TORG", "map": ["...", ".#.", "..."], "spawns": {"start": [0, 0]}
	}
	undo.push(doc, NpcOps.copy_area(doc, "torg", area))
	var title := DocEdit.new("area title")
	title.set_text(doc, "AREA_TORG", "ru", "Торжище")
	undo.push(doc, title)
	var cell := NpcOps.free_cell(doc, "torg", Vector2i(0, 0))
	undo.push(doc, NpcOps.add_npc(doc, "torg", "gost", "Гость", cell))
	var npc: Dictionary = NpcOps.npcs_of(doc, "torg")[0]
	npc["merchant"] = true
	var toggle := NpcOps.set_npc(doc, "torg", 0, npc)
	toggle.merge(MerchantOps.ensure_merchant(doc, "gost", JsonRead.get_str(npc, "name_key")))
	undo.push(doc, toggle)


func _own_errors(content: ModuleContent) -> Array[String]:
	var mine: Array[String] = []
	for e in content.errors:
		if e.contains("t.story"):
			mine.append(e)
	return mine


func test_toggle_creates_the_record_and_the_module_loads() -> void:
	var doc := _new_doc()
	var undo := UndoStack.new()
	_merchant_area(doc, undo)
	var record := MerchantOps.merchant_of(doc, "gost")
	assert_eq(JsonRead.get_str(record, "name_key"), "NPC_GOST")
	assert_eq(JsonRead.get_int(record, "markup"), 100)
	assert_eq(JsonRead.get_int(record, "buyback"), 50)
	assert_eq(JsonRead.get_int(record, "purse"), 0)
	var errors: Array[String] = []
	doc.save(errors)
	assert_eq(errors, [] as Array[String])
	var content := ModuleLoader.load_all(["res://modules", ModuleFixture.fresh_root_keep()])
	assert_eq(_own_errors(content), [] as Array[String], str(content.errors))
	assert_true(content.merchants.has("gost"))
	# Одна отмена возвращает и галочку, и запись купца.
	undo.undo(doc)
	assert_true(MerchantOps.merchant_of(doc, "gost").is_empty())
	var after_undo: Dictionary = NpcOps.npcs_of(doc, "torg")[0]
	assert_false(JsonRead.get_bool(after_undo, "merchant"))
	undo.redo(doc)
	var after_redo: Dictionary = NpcOps.npcs_of(doc, "torg")[0]
	assert_true(JsonRead.get_bool(after_redo, "merchant"))
	assert_eq(JsonRead.get_int(MerchantOps.merchant_of(doc, "gost"), "markup"), 100)


func test_untoggled_flag_keeps_the_record_and_the_module_loads() -> void:
	var doc := _new_doc()
	var undo := UndoStack.new()
	_merchant_area(doc, undo)
	var npc: Dictionary = NpcOps.npcs_of(doc, "torg")[0]
	npc.erase("merchant")
	undo.push(doc, NpcOps.set_npc(doc, "torg", 0, npc))
	assert_false(MerchantOps.merchant_of(doc, "gost").is_empty(), "запись остаётся")
	var errors: Array[String] = []
	doc.save(errors)
	assert_eq(errors, [] as Array[String])
	var content := ModuleLoader.load_all(["res://modules", ModuleFixture.fresh_root_keep()])
	assert_eq(_own_errors(content), [] as Array[String], str(content.errors))


func test_ensure_keeps_an_existing_record() -> void:
	var doc := _new_doc()
	var undo := UndoStack.new()
	undo.push(doc, MerchantOps.ensure_merchant(doc, "gost", "NPC_GOST"))
	var custom := {
		"id": "gost",
		"name_key": "NPC_GOST",
		"markup": 130,
		"buyback": 40,
		"goods": ["kisten", {"item": "topor", "count": 2}],
	}
	undo.push(doc, MerchantOps.set_merchant(doc, custom))
	undo.push(doc, MerchantOps.ensure_merchant(doc, "gost", "NPC_GOST"))
	assert_eq(JsonRead.get_int(MerchantOps.merchant_of(doc, "gost"), "markup"), 130)
	assert_eq(undo.can_redo(), false, "вторая правка пуста и не помнится")


func test_set_merchant_replaces_by_id_and_edits_fields() -> void:
	var doc := _new_doc()
	var undo := UndoStack.new()
	undo.push(doc, MerchantOps.ensure_merchant(doc, "gost", "NPC_GOST"))
	undo.push(doc, MerchantOps.set_merchant(doc, MerchantOps.default_record("gost", "NPC_GOST")))
	var record := MerchantOps.merchant_of(doc, "gost")
	assert_eq(MerchantOps.merchants_of(doc).size(), 1, "запись заменена, а не удвоена")
	# Панель правит поле поверх записи: взять свежую, поменять, записать целиком.
	record["markup"] = 150
	record["goods"] = [MerchantOps.stack_of("nozh"), MerchantOps.stack_of({"item": "fakel"})]
	undo.push(doc, MerchantOps.set_merchant(doc, record))
	var fresh := MerchantOps.merchant_of(doc, "gost")
	assert_eq(JsonRead.get_int(fresh, "markup"), 150)
	var goods: Array = JsonRead.get_array(fresh, "goods")
	assert_eq(goods, [{"item": "nozh", "count": 1}, {"item": "fakel", "count": 1}] as Array)
	undo.undo(doc)
	assert_eq(JsonRead.get_int(MerchantOps.merchant_of(doc, "gost"), "markup"), 100)


func test_spike_merchants_round_trip_unchanged() -> void:
	var errors: Array[String] = []
	var spike := ModuleDoc.open("res://modules/spike", errors)
	assert_eq(errors, [] as Array[String])
	assert_eq(
		JsonRead.get_int(MerchantOps.merchant_of(spike, "kuznets"), "markup"),
		100,
		"корневой merchants.json читается при открытии"
	)
	var original := FileAccess.get_file_as_string("res://modules/spike/merchants.json")
	var copy := _new_doc()
	var edit := DocEdit.new("copy merchants")
	edit.set_value(
		copy,
		ModuleDoc.KIND_MERCHANTS,
		ModuleDoc.MERCHANTS_ID,
		[],
		spike.entry(ModuleDoc.KIND_MERCHANTS, ModuleDoc.MERCHANTS_ID)
	)
	edit.apply(copy)
	copy.save(errors)
	assert_eq(errors, [] as Array[String])
	var written := FileAccess.get_file_as_string(copy.dir.path_join("merchants.json"))
	# Редактор всегда дописывает перевод строки в конце файла; в остальном — как было.
	assert_eq(written, original + "\n", "редактор сохраняет файл как есть")


func test_stack_forms() -> void:
	assert_eq(MerchantOps.stack_of("kisten"), {"item": "kisten", "count": 1})
	assert_eq(MerchantOps.stack_of({"item": "topor"}), {"item": "topor", "count": 1})
	assert_eq(MerchantOps.stack_of({"item": "nozh", "count": 3}), {"item": "nozh", "count": 3})
