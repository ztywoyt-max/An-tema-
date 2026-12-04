extends Node
## Salvamento manual e automático com versionamento e migração de formato.
## Slot 0 = automático; 1..3 = manuais. Arquivos JSON em user://saves/.

const CURRENT_VERSION := 2
const DIR := "user://saves"
const SLOTS := 4

var autosave_enabled: bool = true
var _last_autosave_ms: int = -100000


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)


func slot_path(slot: int) -> String:
	return DIR.path_join("slot_%d.json" % slot)


func has_save(slot: int) -> bool:
	return FileAccess.file_exists(slot_path(slot))


func any_save() -> bool:
	for i in SLOTS:
		if has_save(i):
			return true
	return false


func latest_slot() -> int:
	var best := -1
	var best_t := -1.0
	for i in SLOTS:
		var info := slot_info(i)
		if not info.is_empty() and float(info.get("saved_at", 0)) > best_t:
			best_t = float(info["saved_at"])
			best = i
	return best


func save_game(slot: int) -> bool:
	var data := {
		"version": CURRENT_VERSION,
		"saved_at": Time.get_unix_time_from_system(),
		"summary": _summary(),
		"game": GameState.to_dict(),
		"settings": {"reaction_window": Settings.reaction_window, "assisted_reactions": Settings.assisted_reactions,
			"text_speed": Settings.text_speed},
	}
	var tmp := slot_path(slot) + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("Não foi possível salvar em %s" % tmp)
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	# troca atômica: evita corromper o arquivo se o jogo fechar no meio da gravação
	if FileAccess.file_exists(slot_path(slot)):
		DirAccess.remove_absolute(slot_path(slot))
	DirAccess.rename_absolute(tmp, slot_path(slot))
	Events.game_saved.emit(slot)
	return true


func autosave(reason: String = "") -> void:
	if not autosave_enabled or not GameState.started:
		return
	var now := Time.get_ticks_msec()
	if now - _last_autosave_ms < 4000:
		return
	_last_autosave_ms = now
	if save_game(0):
		Events.notify.emit("Jogo salvo automaticamente" + (" (%s)" % reason if reason != "" else ""), &"save")


func load_game(slot: int) -> bool:
	var d := read_slot(slot)
	if d.is_empty():
		return false
	d = migrate(d)
	GameState.from_dict(d["game"])
	var st: Dictionary = d.get("settings", {})
	if st.has("reaction_window"):
		Settings.reaction_window = float(st["reaction_window"])
	return true


func read_slot(slot: int) -> Dictionary:
	if not has_save(slot):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(slot_path(slot)))
	return parsed if parsed is Dictionary else {}


func slot_info(slot: int) -> Dictionary:
	var d := read_slot(slot)
	if d.is_empty():
		return {}
	var s: Dictionary = d.get("summary", {})
	s["saved_at"] = d.get("saved_at", 0)
	s["version"] = d.get("version", 1)
	return s


func delete_slot(slot: int) -> void:
	if has_save(slot):
		DirAccess.remove_absolute(slot_path(slot))


func _summary() -> Dictionary:
	var lead := GameState.leader()
	var q := ""
	for qid in GameState.quests:
		if not GameState.quests[qid]["done"]:
			var qd: QuestData = DB.quests.get(qid)
			if qd:
				q = qd.nome
				break
	return {
		"zone": GameState.location.get("zone", ""),
		"level": lead.level if lead else 1,
		"playtime": GameState.playtime,
		"quest": q,
		"party": GameState.party.map(func(m): return String(m.species_id)),
	}


## Migrações de formato: cada passo leva da versão N para N+1.
func migrate(d: Dictionary) -> Dictionary:
	var v := int(d.get("version", 1))
	while v < CURRENT_VERSION:
		match v:
			1:
				# v1 não guardava padrão cromático nem pontos de muda separados.
				for m in d["game"].get("party", []):
					if not m.has("pattern"):
						m["pattern"] = "aurora"
					if not m.has("points"):
						m["points"] = maxi(0, int(m.get("level", 1)) - 1)
				if not d["game"].has("map"):
					d["game"]["map"] = []
		v += 1
	d["version"] = CURRENT_VERSION
	return d
