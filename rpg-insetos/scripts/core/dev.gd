extends Node
## Utilidades de desenvolvimento ativadas só por argumentos de linha de comando (não afetam o jogo normal):
##   --capturar=<pasta>[,intervalo_s]   salva quadros do jogo periodicamente (capturas reais para documentação)
##   --capturar-em=<s1;s2;...>          salva quadros em instantes específicos
##   --sair-apos=<s>                    fecha o jogo depois de s segundos
##   --perfil=<0|1|2>                   força o perfil gráfico
##   Outros --chave=valor ficam em `args` (ex.: --tour, --flags, --etapa, --sem-intro nas regiões).

var capture_dir := ""
var interval := 0.0
var moments: Array = []
var quit_after := -1.0
var _t := 0.0
var _next := 0.0
var _n := 0
var args: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1] if kv.size() > 1 else "1"
		if a.begins_with("--capturar="):
			var parts := a.substr(11).split(",")
			capture_dir = parts[0]
			interval = float(parts[1]) if parts.size() > 1 else 2.0
			_next = interval
		elif a.begins_with("--capturar-em="):
			for m in a.substr(14).split(";"):
				moments.append(float(m))
			moments.sort()
		elif a.begins_with("--sair-apos="):
			quit_after = float(a.substr(12))
		elif a.begins_with("--perfil="):
			Settings.graphics_profile = int(a.substr(9))
	# com instantes definidos, a captura periódica só vale se o intervalo for explícito
	if not moments.is_empty() and not String(args.get("capturar", "")).contains(","):
		interval = 0.0
	if capture_dir != "":
		DirAccess.make_dir_recursive_absolute(capture_dir)
	set_process(capture_dir != "" or quit_after > 0.0)


func _process(delta: float) -> void:
	# usa o tempo real (não afetado por hitstop / câmera lenta)
	_t += delta / maxf(Engine.time_scale, 0.01)
	if capture_dir != "":
		if interval > 0.0 and moments.is_empty() and _t >= _next:
			_next += interval
			capture()
		while not moments.is_empty() and _t >= moments[0]:
			moments.pop_front()
			capture()
	if quit_after > 0.0 and _t >= quit_after:
		get_tree().quit()


func arg(key: String, default: String = "") -> String:
	return String(args.get(key, default))


func capture(label: String = "") -> String:
	if capture_dir == "":
		return ""
	var img := get_viewport().get_texture().get_image()
	_n += 1
	var path := capture_dir.path_join("%03d%s.png" % [_n, ("_" + label) if label != "" else ""])
	img.save_png(path)
	print("[captura] ", path)
	return path
