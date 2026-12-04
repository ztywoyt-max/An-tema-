extends Node
## Registro dos dados do jogo (Resources em res://resources/data). Indexado por id.

const ROOT := "res://resources/data"
const CATEGORIES := ["species", "abilities", "statuses", "enemies", "items", "encounters", "atmospheres",
	"synergies", "quests"]

var species: Dictionary = {}
var abilities: Dictionary = {}
var statuses: Dictionary = {}
var enemies: Dictionary = {}
var items: Dictionary = {}
var encounters: Dictionary = {}
var atmospheres: Dictionary = {}
var synergies: Dictionary = {}
var quests: Dictionary = {}
var dialogues: Dictionary = {}


func _ready() -> void:
	reload()


func reload() -> void:
	for cat in CATEGORIES:
		var dict: Dictionary = get(cat)
		dict.clear()
		for path in list_resources(ROOT.path_join(cat)):
			var res = load(path)
			if res and "id" in res and res.id != &"":
				dict[res.id] = res
	dialogues.clear()
	for path in _list_files("res://resources/dialogues", ".json"):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			dialogues[StringName(path.get_file().get_basename())] = parsed


static func list_resources(dir_path: String) -> PackedStringArray:
	return _list_files(dir_path, ".tres")


static func _list_files(dir_path: String, ext: String) -> PackedStringArray:
	var out: PackedStringArray = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return out
	dir.list_dir_begin()
	var f := dir.get_next()
	while f != "":
		if dir.current_is_dir():
			if not f.begins_with("."):
				out.append_array(_list_files(dir_path.path_join(f), ext))
		else:
			# Em builds exportados os recursos podem aparecer como .remap.
			var clean := f.trim_suffix(".remap")
			if clean.ends_with(ext) and not out.has(dir_path.path_join(clean)):
				out.append(dir_path.path_join(clean))
		f = dir.get_next()
	dir.list_dir_end()
	out.sort()
	return out


func ability(id: StringName) -> AbilityData:
	return abilities.get(id)


func item(id: StringName) -> ItemData:
	return items.get(id)


func enemy(id: StringName) -> EnemyData:
	return enemies.get(id)


func status(id: StringName) -> StatusData:
	return statuses.get(id)


func playable_species() -> Array:
	var out := []
	for s in species.values():
		if s.jogavel:
			out.append(s)
	return out
