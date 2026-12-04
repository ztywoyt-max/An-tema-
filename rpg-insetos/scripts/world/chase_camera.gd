class_name ChaseCamera
extends Camera3D
## Câmera de exploração em terceira pessoa, atrás do líder (ver docs/DECISOES.md: os heróis têm arte de costas).
## Segue com atraso suave, gira com Z/C, analógico direito, arrasto do mouse ou do toque, e se realinha
## sozinha atrás do movimento. Também faz enquadramentos cinematográficos (diálogos, eventos).

@export var distance: float = 6.4
@export var pitch_deg: float = -19.0
@export var look_height: float = 1.15
@export var follow_speed: float = 6.0
@export var yaw_speed: float = 2.2
@export var auto_align: float = 0.9

var target: Node3D
var yaw: float = 0.0              # 0 = olhando para -Z
var _manual_cooldown: float = 0.0
var _focus_active: bool = false
var _focus_from: Transform3D
var _focus_to: Transform3D
var _focus_t: float = 1.0
var _focus_dur: float = 1.0
var _shake: float = 0.0
var _shake_t: float = 0.0
var _pos: Vector3
var _look: Vector3
var _dragging: bool = false
var _drag_index: int = -1
var _zoom: float = 1.0


func _ready() -> void:
	fov = 50.0
	near = 0.08
	far = 400.0
	if target:
		snap()


func snap() -> void:
	_look = target.global_position + Vector3.UP * look_height
	_pos = _desired_position(_look)
	global_position = _pos
	look_at(_look, Vector3.UP)


func _desired_position(look: Vector3) -> Vector3:
	var p := deg_to_rad(pitch_deg)
	var back := Vector3(sin(yaw), 0.0, cos(yaw))
	var d := distance * _zoom
	return look + back * cos(p) * d + Vector3.UP * (-sin(p) * d)


## Direção "para frente" da câmera no plano (para o movimento relativo à câmera).
func flat_forward() -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw))


func flat_right() -> Vector3:
	return Vector3(cos(yaw), 0.0, -sin(yaw))


func shake(amount: float = 0.15, duration: float = 0.35) -> void:
	_shake = maxf(_shake, amount * Settings.camera_shake)
	_shake_t = maxf(_shake_t, duration)


## Enquadramento cinematográfico até `release()`.
func focus(cam_pos: Vector3, look: Vector3, duration: float = 0.9) -> void:
	_focus_active = true
	_focus_from = global_transform
	_focus_to = Transform3D(Basis(), cam_pos).looking_at(look, Vector3.UP)
	_focus_t = 0.0
	_focus_dur = maxf(0.01, duration)


func release(duration: float = 0.7) -> void:
	if not _focus_active:
		return
	_focus_active = false
	_focus_from = global_transform
	_focus_t = 0.0
	_focus_dur = maxf(0.01, duration)


func notify_movement(dir: Vector3, delta: float) -> void:
	# realinha suavemente atrás do movimento (não gira quando o líder vem em direção à câmera)
	if _manual_cooldown > 0.0 or dir.length_squared() < 0.01:
		return
	var heading := atan2(-dir.x, -dir.z)
	var diff := wrapf(heading - yaw, -PI, PI)
	if absf(diff) > deg_to_rad(115.0):
		return
	yaw += diff * clampf(auto_align * delta * dir.length(), 0.0, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if _focus_active:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT or event.button_index == MOUSE_BUTTON_MIDDLE:
			_dragging = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom = clampf(_zoom - 0.08, 0.6, 1.4)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = clampf(_zoom + 0.08, 0.6, 1.4)
	elif event is InputEventMouseMotion and _dragging:
		yaw -= event.relative.x * 0.006
		_manual_cooldown = 2.0
	elif event is InputEventScreenTouch:
		# arrasto na metade direita da tela gira a câmera (a esquerda é do analógico virtual)
		var half := get_viewport().get_visible_rect().size.x * 0.5
		if event.pressed and event.position.x > half and _drag_index < 0:
			_drag_index = event.index
		elif not event.pressed and event.index == _drag_index:
			_drag_index = -1
	elif event is InputEventScreenDrag and event.index == _drag_index:
		yaw -= event.relative.x * 0.008
		_manual_cooldown = 2.0


func _process(delta: float) -> void:
	if target == null:
		return
	var turn := Input.get_axis("camera_esquerda", "camera_direita")
	if absf(turn) > 0.1 and not _focus_active:
		yaw -= turn * yaw_speed * delta
		_manual_cooldown = 1.6
	_manual_cooldown = maxf(0.0, _manual_cooldown - delta)

	var look_goal := target.global_position + Vector3.UP * look_height
	var k := 1.0 - exp(-follow_speed * delta)
	_look = _look.lerp(look_goal, k)
	_pos = _pos.lerp(_desired_position(_look), 1.0 - exp(-follow_speed * 1.6 * delta))
	var follow_xf := Transform3D(Basis(), _pos).looking_at(_look, Vector3.UP)

	var xf := follow_xf
	if _focus_active or _focus_t < 1.0:
		_focus_t = minf(1.0, _focus_t + delta / _focus_dur)
		var e := ease(_focus_t, -2.0)
		var goal := _focus_to if _focus_active else follow_xf
		xf = _focus_from.interpolate_with(goal, e)
		if _focus_active and _focus_t >= 1.0:
			xf = _focus_to

	if _shake_t > 0.0:
		_shake_t -= delta
		var s := _shake * clampf(_shake_t / 0.35, 0.0, 1.0)
		xf.origin += Vector3(randf_range(-s, s), randf_range(-s, s), randf_range(-s, s) * 0.5)
	global_transform = xf
