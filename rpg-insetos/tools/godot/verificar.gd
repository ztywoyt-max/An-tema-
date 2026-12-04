extends Node
## Carrega todos os scripts do projeto (com autoloads ativos) e acusa erros de análise.
## Uso: godot --headless --path . res://tools/godot/verificar.tscn

func _ready() -> void:
	var bad := 0
	var total := 0
	for dir in ["res://scripts", "res://scenes", "res://addons", "res://tests", "res://tools/godot"]:
		for path in _list(dir):
			if not path.ends_with(".gd") or path.get_file().begins_with("verificar"):
				continue
			total += 1
			var s = load(path)
			if s == null or (s is GDScript and not (s as GDScript).can_instantiate()):
				bad += 1
				print("FALHA: ", path)
	print("Scripts verificados: %d, com erro: %d" % [total, bad])
	get_tree().quit(1 if bad > 0 else 0)


func _list(dir: String) -> Array:
	var out: Array = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	d.list_dir_begin()
	var f := d.get_next()
	while f != "":
		if d.current_is_dir():
			if not f.begins_with("."):
				out.append_array(_list(dir.path_join(f)))
		else:
			out.append(dir.path_join(f))
		f = d.get_next()
	return out
