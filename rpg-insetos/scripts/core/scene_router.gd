extends Node
## Troca de cenas com transições estilizadas; leva e traz o grupo entre exploração e combate.

const BATTLE_SCENE := "res://scenes/battle/battle.tscn"
const TRANSITION_SHADER := preload("res://assets/shaders/transition.gdshader")

var params: Dictionary = {}
var busy: bool = false
var _layer: CanvasLayer
var _rect: ColorRect
var _mat: ShaderMaterial


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.layer = 120
	add_child(_layer)
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = TRANSITION_SHADER
	_mat.set_shader_parameter("progress", 0.0)
	_rect.material = _mat
	_layer.add_child(_rect)


func _set_progress(v: float) -> void:
	_mat.set_shader_parameter("progress", v)


func cover(duration: float = 0.5, style: int = 0) -> void:
	_mat.set_shader_parameter("style", style)
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_method(_set_progress, 0.0, 1.0, duration).set_trans(Tween.TRANS_SINE)
	await tw.finished


func reveal(duration: float = 0.6) -> void:
	var tw := create_tween()
	tw.tween_method(_set_progress, 1.0, 0.0, duration).set_trans(Tween.TRANS_SINE)
	await tw.finished
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE


func goto(scene_path: String, p: Dictionary = {}, style: int = 0, duration: float = 0.55) -> void:
	if busy:
		return
	busy = true
	params = p
	await cover(duration, style)
	get_tree().paused = false
	var err := get_tree().change_scene_to_file(scene_path)
	if err != OK:
		push_error("Falha ao abrir cena %s (%d)" % [scene_path, err])
	await get_tree().process_frame
	await get_tree().process_frame
	busy = false
	await reveal(duration)


## Inicia um combate a partir da exploração.
func start_battle(encounter_id: StringName, context: Dictionary = {}) -> void:
	if busy:
		return
	GameState.pending_battle = context.duplicate()
	GameState.pending_battle["encounter"] = encounter_id
	var cur := get_tree().current_scene
	GameState.pending_battle["return_scene"] = cur.scene_file_path if cur else GameState.location.get("scene", "")
	Events.battle_started.emit(encounter_id)
	AudioDirector.play_sfx(&"transicao_batalha")
	goto(BATTLE_SCENE, {"encounter": encounter_id}, 1, 0.7)


func end_battle(result: Dictionary) -> void:
	GameState.last_battle_result = result
	Events.battle_ended.emit(result)
	var back: String = GameState.pending_battle.get("return_scene", "")
	if result.get("result", "") == "derrota":
		back = "res://scenes/menu/game_over.tscn"
	if back == "":
		back = "res://scenes/menu/main_menu.tscn"
	goto(back, {"from_battle": true}, 0, 0.6)
