class_name ExplorerPlayer
extends Node3D
## Grupo na exploração: o líder é controlado (teclado, controle ou analógico virtual) em relação à
## câmera; os outros dois seguem a trilha de passos do líder. Arte de costas, voltada para a câmera.

signal moved(pos: Vector3)

const WALK_SPEED := 3.3
const RUN_SPEED := 5.6
const FOLLOW_GAP := 1.25

var region: Node            # WorldRegion
var camera: ChaseCamera
var walk: WalkArea
var touch_vector: Vector2 = Vector2.ZERO   # escrito pelos controles de toque
var control_enabled: bool = true
var facing: Vector3 = Vector3(0, 0, -1)
var velocity: Vector3 = Vector3.ZERO
var moving: bool = false

var _rigs: Array[PaintedRig3D] = []      # [líder, seguidor 1, seguidor 2]
var _trail: PackedVector3Array = PackedVector3Array()
var _follower_pos: Array[Vector3] = []
var _step_t: float = 0.0
var _scripted: bool = false


func _ready() -> void:
	Events.party_changed.connect(rebuild)
	rebuild()


func rebuild() -> void:
	for r in _rigs:
		r.queue_free()
	_rigs.clear()
	var party := GameState.active_party()
	var order: Array = []
	if party.is_empty():
		return
	var li := clampi(GameState.leader_index, 0, party.size() - 1)
	order.append(party[li])
	for i in party.size():
		if i != li:
			order.append(party[i])
	for i in order.size():
		var m: PartyMember = order[i]
		var sp := m.species()
		var r := PaintedRig3D.new()
		r.family = sp.familia_anim
		r.scale_mult = sp.escala * 0.92
		r.cast_shadows = Settings.profile().get("cast_char_shadows", true)
		r.variant = m.visual_variant()
		r.rig_dir = sp.rig_costas
		add_child(r)
		if i > 0:
			r.top_level = true
		_rigs.append(r)
	_reset_followers()


func _reset_followers() -> void:
	_follower_pos.clear()
	_trail.clear()
	if not is_inside_tree():
		return
	var back := -facing
	var side := Vector3(-facing.z, 0, facing.x)
	for i in range(1, _rigs.size()):
		var p := global_position + back * FOLLOW_GAP * 0.8 * i + side * _side_offset(i)
		_follower_pos.append(p)
		_rigs[i].global_position = p


func leader_rig() -> PaintedRig3D:
	return _rigs[0] if not _rigs.is_empty() else null


func place(pos: Vector3, dir: Vector3 = Vector3(0, 0, -1)) -> void:
	global_position = pos
	facing = dir.normalized()
	_reset_followers()


func input_vector() -> Vector2:
	var v := Input.get_vector("mover_esquerda", "mover_direita", "mover_cima", "mover_baixo")
	if touch_vector.length() > v.length():
		v = touch_vector
	return v


func _physics_process(delta: float) -> void:
	if _scripted:
		_update_followers(delta)
		return
	var iv := input_vector() if control_enabled else Vector2.ZERO
	var dir := Vector3.ZERO
	if camera and iv.length() > 0.05:
		dir = camera.flat_right() * iv.x + camera.flat_forward() * (-iv.y)
		if dir.length() > 1.0:
			dir = dir.normalized()
	var running := Input.is_action_pressed("correr") or iv.length() > 0.92 and Settings.input_mode == &"toque"
	var speed := RUN_SPEED if running else WALK_SPEED
	var goal_v := dir * speed
	velocity = velocity.lerp(goal_v, 1.0 - exp(-12.0 * delta))
	var was_moving := moving
	moving = velocity.length() > 0.25
	if moving:
		var from := Vector2(global_position.x, global_position.z)
		var to := from + Vector2(velocity.x, velocity.z) * delta
		var res := walk.constrain(from, to) if walk else to
		var np := Vector3(res.x, global_position.y, res.y)
		var real_v := (np - global_position) / maxf(delta, 0.0001)
		global_position = np
		if dir.length() > 0.1:
			facing = facing.slerp(dir.normalized(), 1.0 - exp(-10.0 * delta)).normalized()
		if camera:
			camera.notify_movement(dir, delta)
		_record_trail()
		moved.emit(global_position)
		_step_t -= delta * (real_v.length() / WALK_SPEED)
		if _step_t <= 0.0:
			_step_t = 0.36
			AudioDirector.play_sfx(&"passo", -16.0, 0.12)
	var leader := leader_rig()
	if leader:
		if moving != was_moving:
			leader.play("walk" if moving else "idle", 0.12)
		if moving:
			leader.anim_player.speed_scale = clampf(velocity.length() / WALK_SPEED, 0.6, 1.8)
		else:
			leader.anim_player.speed_scale = 1.0
		_face_rig(leader, dir)
	_update_followers(delta)


func _face_rig(r: PaintedRig3D, dir: Vector3) -> void:
	if camera == null or dir.length() < 0.2:
		return
	var lateral := dir.dot(camera.flat_right())
	if absf(lateral) > 0.35:
		r.set_facing(1 if lateral > 0.0 else -1)


func _side_offset(i: int) -> float:
	return 0.95 if i % 2 == 1 else -0.95


func _record_trail() -> void:
	if _trail.is_empty() or _trail[_trail.size() - 1].distance_to(global_position) > 0.12:
		_trail.append(global_position)
		if _trail.size() > 220:
			_trail.remove_at(0)


func _trail_point(dist: float) -> Vector3:
	var acc := 0.0
	var prev := global_position
	for i in range(_trail.size() - 1, -1, -1):
		var p := _trail[i]
		var seg := prev.distance_to(p)
		if acc + seg >= dist:
			return prev.lerp(p, (dist - acc) / maxf(seg, 0.0001))
		acc += seg
		prev = p
	return Vector3.INF


func _update_followers(delta: float) -> void:
	if _follower_pos.size() < _rigs.size() - 1:
		_reset_followers()   # o grupo foi remontado fora da árvore
		return
	for i in range(1, _rigs.size()):
		var r := _rigs[i]
		var goal := _trail_point(FOLLOW_GAP * i)
		if goal == Vector3.INF:
			goal = _follower_pos[i - 1]
		else:
			# desloca para o lado da trilha para não esconder o líder atrás dos seguidores
			var ahead := _trail_point(FOLLOW_GAP * i - 0.4)
			var dir := (ahead - goal) if ahead != Vector3.INF else facing
			dir.y = 0.0
			if dir.length() > 0.01:
				dir = dir.normalized()
				var side := Vector3(-dir.z, 0, dir.x)
				var g2 := goal + side * _side_offset(i)
				if walk:
					var cr := walk.constrain(Vector2(goal.x, goal.z), Vector2(g2.x, g2.z))
					g2 = Vector3(cr.x, goal.y, cr.y)
				goal = g2
		var cur: Vector3 = _follower_pos[i - 1]
		var nxt := cur.lerp(goal, 1.0 - exp(-8.0 * delta))
		var spd := (nxt - cur).length() / maxf(delta, 0.0001)
		_follower_pos[i - 1] = nxt
		r.global_position = nxt
		var mv := spd > 0.6
		var want := "walk" if mv else "idle"
		if r._current_anim != want and r.has_anim(want):
			r.play(want, 0.15)
		if mv:
			r.anim_player.speed_scale = clampf(spd / WALK_SPEED, 0.6, 1.8)
			_face_rig(r, (nxt - cur).normalized())


## Desloca o grupo por um caminho roteirizado (planar, entrar numa passagem).
func scripted_move(points: PackedVector3Array, duration: float, anim: String = "walk", height: float = 0.0) -> void:
	_scripted = true
	control_enabled = false
	var leader := leader_rig()
	if leader and leader.has_anim(anim):
		leader.play(anim, 0.1)
	var tw := create_tween()
	var start := global_position
	var pts := PackedVector3Array([start]) + points
	tw.tween_method(func(t: float):
		var f := t * (pts.size() - 1)
		var i := mini(int(f), pts.size() - 2)
		var p := pts[i].lerp(pts[i + 1], f - i)
		p.y += sin(t * PI) * height
		global_position = p
		_record_trail()
		moved.emit(p), 0.0, 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	global_position.y = 0.0
	if leader:
		leader.play("idle", 0.15)
	_scripted = false
	control_enabled = true
	moving = false
	velocity = Vector3.ZERO


## Animação de ação do líder (habilidade de campo, golpe de vantagem).
func perform(anim: String) -> float:
	var leader := leader_rig()
	if leader == null or not leader.has_anim(anim):
		return 0.3
	leader.play_once(anim, 0.06, 1.0, "idle")
	return leader.anim_length(anim)
