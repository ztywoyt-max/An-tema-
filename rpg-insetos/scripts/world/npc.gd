class_name NPC
extends Node3D
## Habitante da região: rig pintado de frente, diálogo em JSON, marcador de missão e rotina simples
## (parado, ou caminhando entre pontos). Visibilidade pode depender do estado da partida.

@export var npc_id: StringName
@export var display_name: String = ""
@export var rig_dir: String = ""
@export var family: String = "npc"
@export var rig_scale: float = 1.0
@export var dialogue: StringName
@export var visible_cond: String = ""      # condição DialogueLogic para existir na cena
@export var marker_cond: String = ""       # condição para mostrar o marcador de missão
@export var route: PackedVector3Array = PackedVector3Array()   # pontos de caminhada (opcional)
@export var walk_speed: float = 1.1

var rig: PaintedRig3D
var interact: Interactable
var talking: bool = false
var _marker: Label3D
var _route_i: int = 0
var _wait: float = 0.0
var _t: float = 0.0


func _ready() -> void:
	rig = PaintedRig3D.new()
	rig.family = family
	rig.scale_mult = rig_scale
	rig.cast_shadows = Settings.profile().get("cast_char_shadows", true)
	rig.rig_dir = rig_dir
	add_child(rig)
	interact = Interactable.new()
	interact.kind = &"falar"
	interact.label_text = display_name
	interact.radius = 2.2
	interact.height = rig.height_units() + 0.4
	interact.data = {"npc": self}
	add_child(interact)
	_marker = Label3D.new()
	_marker.text = "◆"
	_marker.font = UIKit.font(UIKit.FONT_TITLE)
	_marker.font_size = 72
	_marker.outline_size = 14
	_marker.modulate = UIKit.AMBER_LIGHT
	_marker.outline_modulate = Color(0.2, 0.1, 0.03, 0.9)
	_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_marker.no_depth_test = false
	_marker.pixel_size = 0.004
	_marker.position = Vector3(0, rig.height_units() + 0.55, 0)
	add_child(_marker)
	Events.quest_updated.connect(func(_q, _s): refresh())
	Events.quest_completed.connect(func(_q): refresh())
	Events.flag_changed.connect(func(_f, _v): refresh())
	Events.item_gained.connect(func(_i, _n): refresh())
	refresh()


func refresh() -> void:
	var exists := DialogueLogic.check(visible_cond)
	visible = exists
	interact.enabled = exists
	_marker.visible = exists and marker_cond != "" and DialogueLogic.check(marker_cond)


func begin_talk(toward: Vector3) -> void:
	talking = true
	var dx := toward.x - global_position.x
	if absf(dx) > 0.2:
		rig.set_facing(1 if dx > 0.0 else -1)
	if rig.has_anim("talk"):
		rig.play("talk", 0.1)


func end_talk() -> void:
	talking = false
	rig.play("idle", 0.2)


func _process(delta: float) -> void:
	_t += delta
	if _marker.visible:
		_marker.position.y = rig.height_units() + 0.55 + sin(_t * 2.4) * 0.08
	if talking or route.size() < 2 or not visible:
		return
	if _wait > 0.0:
		_wait -= delta
		return
	var goal := route[_route_i]
	var to := goal - global_position
	to.y = 0.0
	if to.length() < 0.1:
		_route_i = (_route_i + 1) % route.size()
		_wait = randf_range(1.5, 3.5)
		rig.play("idle", 0.2)
		return
	if rig._current_anim != "walk":
		rig.play("walk", 0.15)
	global_position += to.normalized() * minf(walk_speed * delta, to.length())
	if absf(to.x) > 0.05:
		rig.set_facing(1 if to.x > 0.0 else -1)
