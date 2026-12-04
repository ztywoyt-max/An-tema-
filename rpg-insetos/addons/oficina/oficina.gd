@tool
extends EditorPlugin
## Oficina: painel lateral com as ferramentas internas do projeto.

var _dock: Control


func _enter_tree() -> void:
	_dock = preload("res://addons/oficina/oficina_dock.gd").new()
	_dock.name = "Oficina"
	add_control_to_dock(DOCK_SLOT_RIGHT_UL, _dock)


func _exit_tree() -> void:
	if _dock:
		remove_control_from_docks(_dock)
		_dock.queue_free()
		_dock = null
