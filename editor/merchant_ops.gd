class_name MerchantOps
extends RefCounted
## Правки купцов (merchants.json, ADR-0025): запись с id жителя обязательна, если
## он помечен торговцем (ADR-0050). В записи — наценка, доля выкупа, кошелёк, типы
## скупки и товары. Файл один, в корне модуля; правится вместе с жителями областей.

const KIND := ModuleDoc.KIND_MERCHANTS
const ID := ModuleDoc.MERCHANTS_ID
## Типы предметов для «берёт» — как в merchants.schema.json.
const BUY_TYPES: Array[String] = ["weapon", "armor", "shield", "gear", "consumable", "treasure"]
const DEFAULT_MARKUP := 100
const DEFAULT_BUYBACK := 50


## Купцы модуля (копия списка merchants.json).
static func merchants_of(doc: ModuleDoc) -> Array:
	var value: Variant = doc.get_value(KIND, ID, ["merchants"])
	if not value is Array:
		return []
	var list: Array = value
	return list.duplicate(true)


## Запись купца [param id]; пустой словарь — купца нет.
static func merchant_of(doc: ModuleDoc, id: String) -> Dictionary:
	for raw: Variant in merchants_of(doc):
		var m: Dictionary = raw
		if JsonRead.get_str(m, "id") == id:
			return m
	return {}


## Запись целиком: новая или замена записи с тем же id.
static func set_merchant(doc: ModuleDoc, record: Dictionary) -> DocEdit:
	var edit := DocEdit.new("edit merchant")
	var list := merchants_of(doc)
	var replaced := false
	for i in list.size():
		var m: Dictionary = list[i]
		if JsonRead.get_str(m, "id") == JsonRead.get_str(record, "id"):
			list[i] = record
			replaced = true
			break
	if not replaced:
		list.append(record)
	edit.set_value(doc, KIND, ID, ["merchants"], list)
	return edit


## Новая запись с параметрами по умолчанию; [param name_key] — имя жителя, его
## показывает экран торга. Пустое имя заменяется ключом NPC_<ID>.
static func default_record(id: String, name_key: String) -> Dictionary:
	var key := name_key if name_key != "" else NpcOps.name_key(id)
	return {
		"id": id,
		"name_key": key,
		"markup": DEFAULT_MARKUP,
		"buyback": DEFAULT_BUYBACK,
		"buys": [],
		"purse": 0,
		"goods": [],
	}


## Создаёт запись по умолчанию, если купца [param id] ещё нет; пустая правка — есть.
static func ensure_merchant(doc: ModuleDoc, id: String, name_key: String) -> DocEdit:
	var edit := DocEdit.new("add merchant")
	if merchant_of(doc, id).is_empty():
		edit.merge(set_merchant(doc, default_record(id, name_key)))
	return edit


## Товар записи в форме {item, count}: «kisten» и {"item": …} — одно и то же
## (common.schema.json $defs/stack).
static func stack_of(entry: Variant) -> Dictionary:
	if entry is Dictionary:
		var d: Dictionary = entry
		return {"item": JsonRead.get_str(d, "item"), "count": JsonRead.get_int(d, "count", 1)}
	return {"item": str(entry), "count": 1}
