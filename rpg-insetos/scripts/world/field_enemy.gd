class_name FieldEnemy
extends Node3D
## Inimigo visível no mapa. Patrulha, percebe o líder dentro do raio de visão (cone à frente + perto),
## mostra o alerta e persegue. Encostar inicia o combate; golpear antes de ser visto dá VANTAGEM;
## ser alcançado pelas costas causa EMBOSCADA. Derrotado, fica registrado numa bandeira da partida.

signal engaged(enemy: FieldEnemy, context: Dictionary)

enum State { PATROL, ALERT, CHASE, RETURN, STUNNED }

@export var field_id: StringName              # identificador único na região (bandeira derrotado_<id>)
@export var enemy_id: StringName              # visual e comportamento (EnemyData)
@export var encounter_id: StringName
@export var patrol: PackedVector3Array = PackedVector3Array()
@export var leash: float = 9.0                # distância máxima do ponto de origem
@export var ambush: bool = false              # escondido: só aparece quando o líder chega perto

var data: EnemyData
var rig: PaintedRig3D
var state: State = State.PATROL
var player: ExplorerPlayer
var walk: WalkArea
var home: Vector3
var _patrol_i: int = 0
var _wait: float = 0.0
var _alert_t: float = 0.0
var _stun_t: float = 0.0
var _mark: Label3D
var _hidden: bool = false
var _active: bool = true


func defeated_flag() -> StringName:
	return StringName("derrotado_" + String(field_id))


func _ready() -> void:
	add_to_group(&"inimigos_campo")
	data = DB.enemy(enemy_id)
	home = global_position
	if GameState.get_flag(defeated_flag(), false):
		_active = false
		queue_free()
		return
	rig = PaintedRig3D.new()
	if data:
		rig.family = data.familia_anim
		rig.scale_mult = data.escala * 0.95
		rig.rig_dir = data.rig
	rig.cast_shadows = Settings.profile().get("cast_char_shadows", true)
	add_child(rig)
	_mark = Label3D.new()
	_mark.text = "!"
	_mark.font = UIKit.font(UIKit.FONT_TITLE)
	_mark.font_size = 96
	_mark.outline_size = 18
	_mark.modulate = Color("ff8a4a")
	_mark.outline_modulate = Color(0.15, 0.04, 0.02, 0.95)
	_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_mark.pixel_size = 0.004
	_mark.position = Vector3(0, rig.height_units() + 0.5, 0)
	_mark.visible = false
	add_child(_mark)
	if data:
		GameState.register_seen(enemy_id)
	if ambush:
		_hidden = true
		rig.visible = false


func speed() -> float:
	return data.velocidade_campo if data else 2.0


func vision() -> float:
	return data.raio_visao if data else 5.0


func is_unaware() -> bool:
	return state == State.PATROL or state == State.RETURN or state == State.STUNNED


## Atordoa por alguns segundos (depois de uma fuga do combate).
func stun(seconds: float = 4.0) -> void:
	state = State.STUNNED
	_stun_t = seconds
	if rig:
		rig.set_opacity(0.55)


func _physics_process(delta: float) -> void:
	if not _active or player == null or rig == null:
		return
	var to_p := player.global_position - global_position
	to_p.y = 0.0
	var dist := to_p.length()

	if _hidden:
		if dist < 3.2:
			_hidden = false
			rig.visible = true
			rig.play_once("enter" if rig.has_anim("enter") else "idle", 0.05)
			AudioDirector.play_sfx_3d(&"emboscada", global_position)
			_engage({"emboscada": true})
		return

	match state:
		State.STUNNED:
			_stun_t -= delta
			if _stun_t <= 0.0:
				state = State.RETURN
				rig.set_opacity(1.0)
			return
		State.PATROL:
			_do_patrol(delta)
			if _sees(to_p, dist):
				state = State.ALERT
				_alert_t = 0.55
				_mark.visible = true
				rig.play_once("hurt" if rig.has_anim("hurt") else "idle", 0.05)
				AudioDirector.play_sfx_3d(&"alerta", global_position, -2.0)
		State.ALERT:
			_alert_t -= delta
			_face(to_p)
			if _alert_t <= 0.0:
				state = State.CHASE
		State.CHASE:
			var spd := speed() * 1.25
			_move_toward(player.global_position, spd, delta)
			if global_position.distance_to(home) > leash or dist > vision() * 2.2:
				state = State.RETURN
				_mark.visible = false
		State.RETURN:
			_move_toward(home, speed(), delta)
			if global_position.distance_to(home) < 0.3:
				state = State.PATROL
				_mark.visible = false

	if dist < 1.05 and player.control_enabled:
		var ctx := {}
		if state == State.CHASE or state == State.ALERT:
			# alcançou pelas costas do líder: emboscada
			if player.facing.dot(-to_p.normalized()) < -0.3:
				ctx["emboscada"] = true
		_engage(ctx)


func _sees(to_p: Vector3, dist: float) -> bool:
	if dist > vision():
		return false
	if dist < vision() * 0.45:
		return true
	# cone de visão de ~120° voltado para a direção da patrulha/olhar
	var look := _look_dir()
	return look.dot(to_p.normalized()) > 0.5


func _look_dir() -> Vector3:
	if patrol.size() >= 2:
		var d := patrol[_patrol_i] - global_position
		d.y = 0.0
		if d.length() > 0.05:
			return d.normalized()
	return Vector3(0, 0, 1)


func _do_patrol(delta: float) -> void:
	if patrol.size() < 2:
		if rig._current_anim != "idle":
			rig.play("idle", 0.2)
		return
	if _wait > 0.0:
		_wait -= delta
		return
	var goal := patrol[_patrol_i]
	if global_position.distance_to(goal) < 0.15:
		_patrol_i = (_patrol_i + 1) % patrol.size()
		_wait = randf_range(0.8, 2.2)
		rig.play("idle", 0.2)
		return
	_move_toward(goal, speed() * 0.6, delta)


func _move_toward(goal: Vector3, spd: float, delta: float) -> void:
	var d := goal - global_position
	d.y = 0.0
	if d.length() < 0.01:
		return
	var step := d.normalized() * minf(spd * delta, d.length())
	var np := global_position + step
	if walk:
		var r := walk.constrain(Vector2(global_position.x, global_position.z), Vector2(np.x, np.z))
		np = Vector3(r.x, global_position.y, r.y)
	global_position = np
	if rig._current_anim != "walk" and rig.has_anim("walk"):
		rig.play("walk", 0.12)
	_face(d)


func _face(d: Vector3) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var right := cam.global_transform.basis.x
	var lateral := d.normalized().dot(right)
	if absf(lateral) > 0.3:
		rig.set_facing(-1 if lateral > 0.0 else 1)


func _engage(ctx: Dictionary) -> void:
	if not _active:
		return
	_active = false
	engaged.emit(self, ctx)


## Golpe de vantagem do jogador (antes de ser visto).
func struck_first() -> void:
	if not _active:
		return
	rig.flash(Color(1, 0.9, 0.7), 0.2, 1.0)
	rig.play_once("hurt", 0.05)
	_engage({"vantagem": true})


func reactivate() -> void:
	_active = true
