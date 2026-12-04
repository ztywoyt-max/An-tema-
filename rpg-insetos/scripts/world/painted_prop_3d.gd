@tool
class_name PaintedProp3D
extends Node3D
## Elemento de cenário pintado (capim, cogumelo, casa de bolota, baú...). Lê o rig.json de uma parte
## gerado por tools/art/environment.py e monta um cartão com o mesmo shader dos insetos (luz, normal,
## adaptação atmosférica) e vento. Pode ficar em pé (virado para a câmera) ou deitado no chão.

const SHADER := preload("res://assets/shaders/painted_prop.gdshader")
const BASE_DIR := "res://assets/art/environment/"

static var _mat_cache: Dictionary = {}

@export var prop: String = "":
	set(v):
		prop = v
		if is_inside_tree():
			build()
@export var scale_mult: float = 1.0:
	set(v):
		scale_mult = v
		if _pivot:
			_apply_scale()
@export var billboard: bool = true
@export var lying: bool = false
@export_range(0.0, 1.0) var sway: float = 0.0
@export var flip: bool = false
@export var cast_shadows: bool = true
@export var variation: Color = Color(1, 1, 1, 0)
@export var collision_radius: float = 0.0

var data: Dictionary = {}
var mesh: MeshInstance3D
var _pivot: Node3D
var _size := Vector2.ONE


func _ready() -> void:
	if prop != "" and _pivot == null:
		build()


func build() -> void:
	for c in get_children():
		if c.has_meta("_prop_generated"):
			c.queue_free()
	_pivot = null
	var dir := BASE_DIR.path_join(prop)
	data = PaintedRig3D._load_json(dir.path_join("rig.json"))
	if data.is_empty():
		push_warning("Prop sem dados: %s" % prop)
		return
	var p: Dictionary = data["parts"][0]
	var ppu: float = float(data.get("ppu", 200.0))
	var origin := Vector2(data["origin"][0], data["origin"][1])
	var rect: Array = p["rect"]
	_size = Vector2(rect[2], rect[3]) / ppu
	_pivot = Node3D.new()
	_pivot.name = "Pivot"
	_pivot.set_meta("_prop_generated", true)
	add_child(_pivot)
	mesh = MeshInstance3D.new()
	mesh.name = "Card"
	var q := QuadMesh.new()
	q.size = _size
	var center := Vector2(rect[0] + rect[2] * 0.5, rect[1] + rect[3] * 0.5)
	if lying:
		q.orientation = PlaneMesh.FACE_Y
		mesh.position = Vector3((center.x - origin.x) / ppu, 0.0, (center.y - origin.y) / ppu)
	else:
		mesh.position = Vector3((center.x - origin.x) / ppu, -(center.y - origin.y) / ppu, 0.0)
	mesh.mesh = q
	mesh.material_override = _material(dir, p)
	var shadow_ok := cast_shadows and not lying
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow_ok else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if variation.a > 0.0:
		mesh.set_instance_shader_parameter("status_tint", variation)
	_pivot.add_child(mesh)
	if sway > 0.0:
		_apply_sway()
	_apply_scale()
	if collision_radius > 0.0 and not Engine.is_editor_hint():
		var body := StaticBody3D.new()
		body.set_meta("_prop_generated", true)
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = collision_radius * scale_mult
		sh.height = 2.0
		cs.shape = sh
		cs.position.y = 1.0
		body.add_child(cs)
		add_child(body)
	set_process(billboard and not lying)


func _apply_scale() -> void:
	_pivot.scale = Vector3(-scale_mult if flip else scale_mult, scale_mult, scale_mult)


func height_units() -> float:
	return _size.y * scale_mult


func width_units() -> float:
	return _size.x * scale_mult


func set_glow(v: float) -> void:
	if mesh:
		mesh.set_instance_shader_parameter("glow_boost", v)


func flash(color: Color, dur: float = 0.3) -> void:
	if mesh == null:
		return
	mesh.set_instance_shader_parameter("flash_color", Color(color.r, color.g, color.b, 0.8))
	var tw := create_tween()
	tw.tween_method(func(a: float) -> void:
		mesh.set_instance_shader_parameter("flash_color", Color(color.r, color.g, color.b, a)), 0.8, 0.0, dur)


func dissolve_out(dur: float = 0.8) -> void:
	if mesh == null:
		return
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: mesh.set_instance_shader_parameter("dissolve", v), 0.0, 1.05, dur)
	await tw.finished


static func _material(dir: String, p: Dictionary) -> ShaderMaterial:
	var key := dir
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := ShaderMaterial.new()
	m.shader = SHADER
	var file: String = p["name"]
	m.set_shader_parameter("albedo_tex", PaintedRig3D._tex(dir.path_join(file + ".png")))
	m.set_shader_parameter("normal_tex", PaintedRig3D._tex(dir.path_join(file + "_n.png")))
	m.set_shader_parameter("material_tex", PaintedRig3D._tex(dir.path_join(file + "_m.png")))
	m.set_shader_parameter("dissolve_noise", PaintedRig3D._get_noise())
	m.set_shader_parameter("sheen", float(p.get("sheen", 0.3)))
	m.set_shader_parameter("iridescence", float(p.get("iridescence", 0.0)))
	m.set_shader_parameter("translucency", float(p.get("translucency", 0.0)))
	m.set_shader_parameter("emission_strength", float(p.get("emission", 0.0)))
	if p.has("emission_color"):
		var ec: Array = p["emission_color"]
		m.set_shader_parameter("emission_color", Color(ec[0], ec[1], ec[2]))
	m.set_shader_parameter("sway", 0.0)
	_mat_cache[key] = m
	return m


## Material com vento: cópia separada por intensidade (o vento é uniforme por material).
func _apply_sway() -> void:
	var key := BASE_DIR.path_join(prop) + "#sway%.2f" % sway
	var m: ShaderMaterial = _mat_cache.get(key)
	if m == null:
		m = (mesh.material_override as ShaderMaterial).duplicate()
		m.set_shader_parameter("sway", sway)
		_mat_cache[key] = m
	mesh.material_override = m


func _process(_delta: float) -> void:
	if _pivot == null:
		return
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp else null
	if cam == null:
		return
	var to_cam := cam.global_position - global_position
	to_cam.y = 0.0
	if to_cam.length_squared() > 0.0001:
		_pivot.global_rotation = Vector3(0.0, atan2(to_cam.x, to_cam.z), 0.0)
