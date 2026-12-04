class_name BattleCamera
extends Camera3D
## Diretor de câmera do combate: planos (geral, personagem ativo, seleção de alvo, habilidade,
## ataque inimigo, revelação de chefe, vitória), zoom, tremor e "hitstop".

var _tween: Tween
var _shake: float = 0.0
var _shake_t: float = 0.0
var _base_pos: Vector3
var _base_look: Vector3
var _look: Vector3
var _fov_base: float = 50.0
var _noise := FastNoiseLite.new()
var _sway_t: float = 0.0
## Respiração sutil da câmera (sensação de câmera na mão).
var sway: float = 0.012


func _ready() -> void:
	_noise.frequency = 1.6
	_fov_base = fov


func _process(delta: float) -> void:
	_sway_t += delta
	var off := Vector3(sin(_sway_t * 0.7) * sway, sin(_sway_t * 0.53 + 1.0) * sway * 0.6, 0.0)
	if _shake > 0.001:
		_shake_t += delta * 40.0
		var amt := _shake * Settings.camera_shake
		off += Vector3(_noise.get_noise_2d(_shake_t, 0.0), _noise.get_noise_2d(0.0, _shake_t), 0.0) * amt
		_shake = maxf(0.0, _shake - delta * (1.5 + _shake * 3.0))
	h_offset = off.x
	v_offset = off.y


func shot(pos: Vector3, look: Vector3, duration: float = 0.6, fov_v: float = -1.0, trans := Tween.TRANS_SINE) -> Tween:
	if _tween and _tween.is_valid():
		_tween.kill()
	var target_fov := fov_v if fov_v > 0.0 else _fov_base
	if duration <= 0.0:
		global_position = pos
		_look = look
		look_at(look, Vector3.UP)
		fov = target_fov
		return null
	_tween = create_tween().set_parallel(true).set_trans(trans).set_ease(Tween.EASE_IN_OUT)
	var from_look := _look if _look != Vector3.ZERO else global_position + -global_transform.basis.z * 10.0
	_tween.tween_property(self, "global_position", pos, duration)
	_tween.tween_method(func(l: Vector3): _look = l; look_at(l, Vector3.UP), from_look, look, duration)
	_tween.tween_property(self, "fov", target_fov, duration)
	return _tween


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func punch(amount: float = 4.0, time: float = 0.18) -> void:
	var tw := create_tween()
	var f := fov
	tw.tween_property(self, "fov", f - amount, time * 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "fov", f, time * 0.7).set_trans(Tween.TRANS_SINE)


## Congela brevemente o tempo para dar peso ao impacto.
func hitstop(duration: float = 0.06, scale: float = 0.05) -> void:
	if Engine.time_scale < 0.99:
		return
	Engine.time_scale = scale
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0


# ------------------------------------------------------------------ planos prontos
## As posições são relativas à arena: grupo perto de z=0, inimigos em z negativo.
func overview(d: float = 0.9) -> Tween:
	return shot(Vector3(0.0, 2.2, 4.4), Vector3(0.0, 1.25, -5.0), d, 48.0)


func active_hero(h: Combatant, d: float = 0.55) -> Tween:
	var p := h.home
	return shot(p + Vector3(-p.x * 0.35 + 0.8, 1.45, 2.7), Vector3(p.x * 0.3, 1.05, -5.0), d, 46.0)


func target_view(t: Combatant, from_hero: Combatant, d: float = 0.45) -> Tween:
	var tp := t.view.global_position if t.view else t.home
	var hp := from_hero.home if from_hero else Vector3.ZERO
	var mid := hp.lerp(tp, 0.25)
	var h := 2.4 if not t.is_boss() else 3.2
	return shot(Vector3(mid.x * 0.6 + 0.6, h, hp.z + 3.4), tp + Vector3(0, 0.9 if not t.is_boss() else 3.0, 0), d, 42.0)


func skill_view(actor: Combatant, d: float = 0.5) -> Tween:
	var p := actor.view.global_position if actor.view else actor.home
	var side := 1.0 if p.x <= 0.0 else -1.0
	return shot(p + Vector3(side * 2.4, 1.2, 1.6), p + Vector3(0, 0.8, -1.5), d, 40.0)


func supreme_view(actor: Combatant, d: float = 0.8) -> Tween:
	var p := actor.view.global_position if actor.view else actor.home
	return shot(p + Vector3(0.0, 0.5, 2.2), p + Vector3(0, 1.0, -3.0), d, 34.0, Tween.TRANS_CUBIC)


func enemy_attack(e: Combatant, target: Combatant, d: float = 0.6) -> Tween:
	var ep := e.view.global_position if e.view else e.home
	var tp := target.home if target else Vector3.ZERO
	if e.is_boss():
		return shot(Vector3(tp.x * 0.5 + 1.2, 1.4, tp.z + 4.2), ep + Vector3(0, 3.5, 0), d, 54.0)
	var mid := ep.lerp(tp, 0.5)
	return shot(Vector3(mid.x + 3.2, 1.8, mid.z + 3.6), mid + Vector3(0, 0.7, 0), d, 44.0)


func boss_reveal(boss: Combatant) -> void:
	var bp := boss.view.global_position if boss.view else boss.home
	shot(bp + Vector3(0.0, 0.8, 7.0), bp + Vector3(0, 1.5, 0), 0.0, 60.0)
	await shot(bp + Vector3(0.0, 2.0, 11.0), bp + Vector3(0, 4.2, 0), 2.6, 58.0, Tween.TRANS_CUBIC).finished


func victory_view(heroes: Array, d: float = 1.2) -> Tween:
	var c := Vector3.ZERO
	for h in heroes:
		c += h.home
	c /= maxf(1.0, heroes.size())
	return shot(c + Vector3(0.6, 1.0, 3.6), c + Vector3(0, 1.1, -3.0), d, 44.0)
