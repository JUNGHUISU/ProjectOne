extends RefCounted
## Variant 저장: Vector2i와 Dictionary 키를 그대로 유지. 객체 역직렬화 금지.
const PATH = "user://project_one_save.dat"
const VERSION = 1

static func save(data: Dictionary, path: String = PATH) -> bool:
	var file = FileAccess.open(path,FileAccess.WRITE)
	if file == null:
		return false
	file.store_var({"version":VERSION,"game":data},false)
	return file.get_error() == OK

static func load_game(path: String = PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file = FileAccess.open(path,FileAccess.READ)
	if file == null:
		return {}
	var data = file.get_var(false)
	if not data is Dictionary or data.get("version",0) != VERSION:
		return {}
	var game = data.get("game",{})
	if not game is Dictionary:
		return {}
	for key in ["base","player","zones","zone_index","mode"]:
		if not game.has(key):
			return {}
	return game
