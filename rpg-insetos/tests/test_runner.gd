extends Node
## Executor de testes automatizados (sem dependências externas).
## Uso: godot --headless --path . res://tests/test_runner.tscn
## Cada suíte é um script com funções test_*; asserções via t.check(cond, msg).

const SUITES := [
	"res://tests/test_combat_rules.gd",
	"res://tests/test_data.gd",
	"res://tests/test_progression.gd",
	"res://tests/test_save.gd",
	"res://tests/test_balance.gd",
	"res://tests/test_world.gd",
]

var passed := 0
var failed := 0
var _current := ""
var _failures: Array = []
var log_lines: PackedStringArray = []


func _ready() -> void:
	await get_tree().process_frame
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--suite="):
			only = a.substr(8)
	for path in SUITES:
		if only != "" and not path.contains(only):
			continue
		_out("== %s" % path.get_file())
		var script = load(path)
		if script == null or not (script is GDScript) or not script.can_instantiate():
			failed += 1
			_failures.append("%s: script não compila" % path.get_file())
			_out("  FALHOU (script não compila)")
			continue
		var suite = script.new()
		for m in suite.get_method_list():
			var n: String = m["name"]
			if not n.begins_with("test_"):
				continue
			_current = n
			var before := failed
			suite.call(n, self)
			if failed == before:
				passed += 1
				_out("  ok   %s" % n)
			else:
				_out("  FALHOU %s" % n)
	_out("")
	_out("Testes: %d ok, %d falharam" % [passed, failed])
	for f in _failures:
		_out("  - " + f)
	var fa := FileAccess.open("user://ultimo_teste.log", FileAccess.WRITE)
	if fa:
		fa.store_string("\n".join(log_lines))
	get_tree().quit(1 if failed > 0 else 0)


func check(cond: bool, msg: String) -> bool:
	if not cond:
		failed += 1
		_failures.append("%s: %s" % [_current, msg])
		_out("      ✗ " + msg)
	return cond


func near(a: float, b: float, eps: float, msg: String) -> bool:
	return check(absf(a - b) <= eps, "%s (obtido %.3f, esperado %.3f ±%.3f)" % [msg, a, b, eps])


func _out(s: String) -> void:
	print(s)
	log_lines.append(s)
