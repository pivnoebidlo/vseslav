class_name PortraitCatalog
extends RefCounted
## Портреты персонажей из модулей (ADR-0055): PNG по полю portrait персонажа, путь
## от корня модуля. Модуль — недоверенные данные: только PNG, размер файла и стороны
## ограничены (портреты не тайлятся — степень двойки не нужна). Не загрузился —
## портрета нет, лист героя показывает заглушку-букву.

const MAX_BYTES := 8 * 1024 * 1024
const MAX_SIDE := 2048

var _characters: Dictionary[String, Dictionary] = {}
var _dirs: Dictionary[String, String] = {}
var _loaded: Dictionary[String, ImageTexture] = {}


static func from_content(content: ModuleContent) -> PortraitCatalog:
	var c := PortraitCatalog.new()
	c._characters = content.rules.characters
	c._dirs = content.character_dirs
	return c


## Портрет персонажа [param id]; null — поля нет или не загрузился.
## (Не «get»: имя занято встроенным методом Object.)
func portrait(id: String) -> ImageTexture:
	if _loaded.has(id):
		return _loaded[id]
	var portrait: ImageTexture = null
	if _characters.has(id) and _dirs.has(id):
		var file := JsonRead.get_str(_characters[id], "portrait")
		if file != "":
			portrait = load_png(_dirs[id].path_join(file))
	_loaded[id] = portrait
	return portrait


## PNG из модуля; null — не PNG, слишком большой или битый.
static func load_png(path: String) -> ImageTexture:
	if path.get_extension().to_lower() != "png" or not FileAccess.file_exists(path):
		return null
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty() or bytes.size() > MAX_BYTES:
		return null
	var img := Image.new()
	if img.load_png_from_buffer(bytes) != OK:
		return null
	if img.get_width() > MAX_SIDE or img.get_height() > MAX_SIDE:
		return null
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
