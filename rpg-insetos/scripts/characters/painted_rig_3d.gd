@tool
class_name PaintedRig3D
extends Node3D
## Personagem 2.5D montado a partir de partes pintadas (rig.json gerado por tools/art).
## Cada parte é um quad com shader de inseto; ossos aninhados permitem animação esquelética 2D
## dentro do espaço 3D, recebendo luz dinâmica, sombras e a adaptação cromática da região.

signal anim_event(event_name: String)
signal anim_finished(anim_name: String)

const OPAQUE_SHADER := preload("res://assets/shaders/insect_part.gdshader")
const TRANSLUCENT_SHADER := preload("res://assets/shaders/insect_part_translucent.gdshader")
const DEPTH_STEP := 0.0016

static var _material_cache: Dictionary = {}
static var _json_cache: Dictionary = {}
static var _noise_tex: Texture2D

@export_dir var rig_dir: String = "":
	set(v):
		rig_dir = v
		if is_inside_tree():
			build()
@export var family: String = ""
@export var scale_mult: float = 1.0:
	set(v):
		scale_mult = v
		if _flip:
			_flip.scale = Vector3(_facing * scale_mult, scale_mult, scale_mult)
@export var billboard: bool = true
@export var blob_shadow: bool = true
@export var cast_shadows: bool = true
@export var idle_anim: String = "idle"
@export var procedural: bool = true

var data: Dictionary = {}
var bones: Dictionary = {}       # nome -> Node3D animado
var wiggles: Dictionary = {}     # nome -> Node3D procedural
var meshes: Dictionary = {}      # nome -> MeshInstance3D
var rest: Dictionary = {}        # nome -> {pos: Vector3, rot: float, scale: Vector2}
var bone_paths: Dictionary = {}  # nome -> NodePath relativo ao Body
var variant: String = ""
var anim_player: AnimationPlayer
var proc_params: Dictionary = {}

var _billboard_node: Node3D
var _flip: Node3D
var _body: Node3D
var _shadow: MeshInstance3D
var _facing: int = 1
var _time: float = 0.0
var _flash_tween: Tween
var _current_anim: String = ""
var _pending_once: String = ""
var _speed_scale_proc: float = 1.0


func _ready() -> void:
	if rig_dir != "":
		build()


func build() -> void:
	for c in get_children():
		if c.has_meta("_rig_generated"):
			c.queue_free()
	bones.clear(); wiggles.clear(); meshes.clear(); rest.clear(); bone_paths.clear()
	data = _load_json(rig_dir.path_join("rig.json"))
	if data.is_empty():
		push_warning("Rig sem dados: %s" % rig_dir)
		return
	var ppu: float = float(data.get("ppu", 500.0))
	var origin := Vector2(data["origin"][0], data["origin"][1])

	_billboard_node = Node3D.new()
	_billboard_node.name = "Billboard"
	_billboard_node.set_meta("_rig_generated", true)
	add_child(_billboard_node)
	_flip = Node3D.new()
	_flip.name = "Flip"
	_billboard_node.add_child(_flip)
	_flip.scale = Vector3(_facing * scale_mult, scale_mult, scale_mult)
	_body = Node3D.new()
	_body.name = "Body"
	_flip.add_child(_body)

	var parts_by_name: Dictionary = {}
	for p in data["parts"]:
		parts_by_name[p["name"]] = p

	# 1) cria ossos, nós procedurais e quads
	for p in data["parts"]:
		var bname: String = p["name"]
		var bone := Node3D.new()
		bone.name = bname
		var wig := Node3D.new()
		wig.name = "W"
		bone.add_child(wig)
		var rect: Array = p["rect"]
		var pivot := Vector2(p["pivot"][0], p["pivot"][1])
		var mi := MeshInstance3D.new()
		mi.name = "Q"
		var quad := QuadMesh.new()
		quad.size = Vector2(rect[2], rect[3]) / ppu
		mi.mesh = quad
		var center := Vector2(rect[0] + rect[2] * 0.5, rect[1] + rect[3] * 0.5)
		mi.position = Vector3((center.x - pivot.x) / ppu, -(center.y - pivot.y) / ppu, 0.0)
		mi.material_override = _material_for(p, "")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (cast_shadows and not p.get("translucent", false)) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if p.get("hidden", false):
			bone.visible = false
		wig.add_child(mi)
		bones[bname] = bone
		wiggles[bname] = wig
		meshes[bname] = mi

	# 2) hierarquia e posições de repouso
	for p in data["parts"]:
		var bname: String = p["name"]
		var bone: Node3D = bones[bname]
		var parent_name = p.get("parent")
		var parent_pivot := origin
		var parent_z := 0.0
		if parent_name != null and bones.has(parent_name):
			var pp: Dictionary = parts_by_name[parent_name]
			parent_pivot = Vector2(pp["pivot"][0], pp["pivot"][1])
			parent_z = float(pp["z"])
			wiggles[parent_name].add_child(bone)
		else:
			_body.add_child(bone)
		var pivot := Vector2(p["pivot"][0], p["pivot"][1])
		bone.position = Vector3((pivot.x - parent_pivot.x) / ppu, -(pivot.y - parent_pivot.y) / ppu,
			(float(p["z"]) - parent_z) * DEPTH_STEP)
		rest[bname] = {"pos": bone.position, "rot": 0.0, "scale": Vector2.ONE, "visible": bone.visible}
	rest["root"] = {"pos": Vector3.ZERO, "rot": 0.0, "scale": Vector2.ONE, "visible": true}
	for bname in bones:
		bone_paths[bname] = _body.get_path_to(bones[bname])
	bone_paths["root"] = NodePath(".")

	if blob_shadow:
		_make_blob_shadow(ppu)
	proc_params = RigAnims.procedural_params(family)
	_build_animations()
	if variant != "":
		set_variant(variant)
	if idle_anim != "" and anim_player.has_animation(idle_anim):
		anim_player.play(idle_anim)
		_current_anim = idle_anim


func _make_blob_shadow(ppu: float) -> void:
	_shadow = MeshInstance3D.new()
	_shadow.name = "BlobShadow"
	_shadow.set_meta("_rig_generated", true)
	var q := QuadMesh.new()
	var w: float = float(data["size"][0]) / ppu * 0.62 * scale_mult
	q.size = Vector2(w, w * 0.45)
	q.orientation = PlaneMesh.FACE_Y
	_shadow.mesh = q
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.05, 0.03, 0.04, 0.55)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 64
	gt.height = 64
	mat.albedo_texture = gt
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_shadow.material_override = mat
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow.position = Vector3(0, 0.012, 0)
	add_child(_shadow)


func _material_for(p: Dictionary, var_name: String) -> ShaderMaterial:
	var file: String = p["name"]
	if var_name != "" and data.get("variants", {}).has(var_name) and data["variants"][var_name].has(p["name"]):
		file = data["variants"][var_name][p["name"]]["file"]
	var key := rig_dir.path_join(file)
	if _material_cache.has(key):
		return _material_cache[key]
	var translucent: bool = p.get("translucent", false)
	var mat := ShaderMaterial.new()
	mat.shader = TRANSLUCENT_SHADER if translucent else OPAQUE_SHADER
	mat.set_shader_parameter("albedo_tex", _tex(rig_dir.path_join(file + ".png")))
	mat.set_shader_parameter("normal_tex", _tex(rig_dir.path_join(file + "_n.png")))
	mat.set_shader_parameter("material_tex", _tex(rig_dir.path_join(file + "_m.png")))
	mat.set_shader_parameter("dissolve_noise", _get_noise())
	mat.set_shader_parameter("sheen", float(p.get("sheen", 0.5)))
	mat.set_shader_parameter("iridescence", float(p.get("iridescence", 0.0)))
	mat.set_shader_parameter("translucency", float(p.get("translucency", 0.35 if translucent else 0.0)))
	mat.set_shader_parameter("emission_strength", float(p.get("emission", 0.0)))
	if p.has("emission_color"):
		var ec: Array = p["emission_color"]
		mat.set_shader_parameter("emission_color", Color(ec[0], ec[1], ec[2]))
	if translucent:
		mat.set_shader_parameter("base_opacity", float(p.get("opacity", 0.7)))
	_material_cache[key] = mat
	return mat


static func _tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path)
	# Fallback (ex.: arquivo recém-gerado ainda não importado): carrega a imagem direto.
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null:
		return null
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _get_noise() -> Texture2D:
	if _noise_tex == null:
		var n := FastNoiseLite.new()
		n.frequency = 0.03
		var nt := NoiseTexture2D.new()
		nt.noise = n
		nt.width = 256
		nt.height = 256
		nt.seamless = true
		_noise_tex = nt
	return _noise_tex


static func _load_json(path: String) -> Dictionary:
	if _json_cache.has(path):
		return _json_cache[path]
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	var d: Dictionary = parsed if parsed is Dictionary else {}
	_json_cache[path] = d
	return d


# ------------------------------------------------------------------ animação
func _build_animations() -> void:
	if anim_player:
		anim_player.queue_free()
	anim_player = AnimationPlayer.new()
	anim_player.name = "Anim"
	_body.add_child(anim_player)
	anim_player.root_node = NodePath("..")
	var lib := RigAnims.build_library(family, self)
	anim_player.add_animation_library("", lib)
	anim_player.animation_finished.connect(_on_anim_finished)


func has_anim(anim_name: String) -> bool:
	return anim_player != null and anim_player.has_animation(anim_name)


func play(anim_name: String, blend: float = 0.15, speed: float = 1.0) -> void:
	if not has_anim(anim_name):
		return
	_current_anim = anim_name
	anim_player.play(anim_name, blend, speed)


## Toca uma animação e volta para o repouso ao terminar. Use `await rig.anim_finished`.
func play_once(anim_name: String, blend: float = 0.08, speed: float = 1.0, return_to: String = "") -> void:
	if not has_anim(anim_name):
		anim_finished.emit.call_deferred(anim_name)
		return
	_pending_once = return_to if return_to != "" else idle_anim
	_current_anim = anim_name
	anim_player.play(anim_name, blend, speed)


func anim_length(anim_name: String) -> float:
	if not has_anim(anim_name):
		return 0.0
	return anim_player.get_animation(anim_name).length


func _on_anim_finished(anim_name: StringName) -> void:
	anim_finished.emit(String(anim_name))
	if _pending_once != "" and String(anim_name) == _current_anim:
		var nxt := _pending_once
		_pending_once = ""
		play(nxt, 0.2)


## Chamado pelas trilhas de método das animações.
func _anim_event(event_name: String) -> void:
	anim_event.emit(event_name)


# ------------------------------------------------------------------ aparência
## Aplica variantes visuais. Aceita várias separadas por "+" (ex.: "brasa+brasa_evo"): a última que
## contiver uma parte vence. Partes sem variante voltam à textura e ao retângulo originais.
func set_variant(var_name: String) -> void:
	variant = var_name
	var names: PackedStringArray = []
	for v in var_name.split("+", false):
		if data.get("variants", {}).has(v):
			names.append(v)
	var ppu: float = float(data.get("ppu", 500.0))
	for p in data.get("parts", []):
		var mi: MeshInstance3D = meshes.get(p["name"])
		if mi == null:
			continue
		var chosen := ""
		for v in names:
			if data["variants"][v].has(p["name"]):
				chosen = v
		mi.material_override = _material_for(p, chosen)
		var rect: Array = p["rect"] if chosen == "" else data["variants"][chosen][p["name"]]["rect"]
		(mi.mesh as QuadMesh).size = Vector2(rect[2], rect[3]) / ppu
		var pivot := Vector2(p["pivot"][0], p["pivot"][1])
		var center := Vector2(rect[0] + rect[2] * 0.5, rect[1] + rect[3] * 0.5)
		mi.position = Vector3((center.x - pivot.x) / ppu, -(center.y - pivot.y) / ppu, mi.position.z)


func set_facing(dir: int, animate: bool = true) -> void:
	dir = 1 if dir >= 0 else -1
	if dir == _facing:
		return
	_facing = dir
	if not animate or not is_inside_tree():
		_flip.scale.x = _facing * scale_mult
		return
	# "virada de papel": achata e reabre
	var tw := create_tween()
	tw.tween_property(_flip, "scale:x", 0.0, 0.07)
	tw.tween_property(_flip, "scale:x", _facing * scale_mult, 0.09)


func get_facing() -> int:
	return _facing


func _for_each_mesh(fn: Callable) -> void:
	for mi in meshes.values():
		fn.call(mi)


func set_instance_param(param: String, value) -> void:
	for mi in meshes.values():
		(mi as GeometryInstance3D).set_instance_shader_parameter(param, value)


func flash(color: Color = Color(1, 0.95, 0.85), duration: float = 0.18, strength: float = 1.0) -> void:
	if _flash_tween:
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_method(func(a: float): set_instance_param("flash_color", Color(color.r, color.g, color.b, a)),
		strength, 0.0, duration)


func set_status_tint(color: Color, amount: float) -> void:
	set_instance_param("status_tint", Color(color.r, color.g, color.b, amount))


func set_dissolve(v: float) -> void:
	set_instance_param("dissolve", v)


func set_opacity(v: float) -> void:
	set_instance_param("opacity", v)


func set_glow(v: float) -> void:
	set_instance_param("glow_boost", v)


func dissolve_out(duration: float = 1.2) -> Tween:
	var tw := create_tween()
	tw.tween_method(set_dissolve, 0.0, 1.05, duration)
	return tw


func show_part(part: String, on: bool) -> void:
	if bones.has(part):
		bones[part].visible = on


## Posição global de uma parte (para efeitos visuais, números de dano, câmera).
func part_global_position(part: String, offset_px: Vector2 = Vector2.ZERO) -> Vector3:
	if not bones.has(part):
		return global_position + Vector3.UP * height_units() * 0.5
	var mi: MeshInstance3D = meshes[part]
	var ppu: float = float(data.get("ppu", 500.0))
	return mi.global_transform * Vector3(offset_px.x / ppu, -offset_px.y / ppu, 0)


func height_units() -> float:
	if data.is_empty():
		return 1.0
	var ppu: float = float(data.get("ppu", 500.0))
	return (float(data["origin"][1]) - _top_px()) / ppu * scale_mult


func _top_px() -> float:
	var top := INF
	for p in data["parts"]:
		if p.get("hidden", false):
			continue
		top = min(top, float(p["rect"][1]))
	return top


func center_global() -> Vector3:
	return global_position + Vector3.UP * height_units() * 0.5


func width_units() -> float:
	if data.is_empty():
		return 1.0
	return float(data["size"][0]) / float(data.get("ppu", 500.0)) * scale_mult * 0.7


# ------------------------------------------------------------------ quadro a quadro
func _process(delta: float) -> void:
	if data.is_empty():
		return
	_time += delta * _speed_scale_proc
	if billboard:
		var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
		if cam:
			var to_cam := cam.global_position - global_position
			to_cam.y = 0.0
			if to_cam.length_squared() > 0.0001:
				_billboard_node.global_rotation = Vector3(0.0, atan2(to_cam.x, to_cam.z), 0.0)
	if procedural:
		_apply_procedural()


func _apply_procedural() -> void:
	var t := _time
	var hov: Array = proc_params.get("hover", [])
	if hov.size() >= 2:
		_flip.position.y = hov[0] * (0.5 + 0.5 * sin(t * hov[1]))
	for spec in proc_params.get("sway", []):
		var w: Node3D = wiggles.get(spec[0])
		if w:
			w.rotation.z = deg_to_rad(spec[1]) * sin(t * spec[2] + spec[3])
	for spec in proc_params.get("breath", []):
		var w: Node3D = wiggles.get(spec[0])
		if w:
			var s: float = 1.0 + spec[1] * sin(t * spec[2])
			w.scale = Vector3(1.0 + (s - 1.0) * 0.5, s, 1.0)
	for spec in proc_params.get("flutter", []):
		var w: Node3D = wiggles.get(spec[0])
		if w and w.get_parent().visible:
			var f: float = sin(t * spec[2] + spec[3])
			w.scale.x = 1.0 - spec[1] * (0.5 + 0.5 * f)
			w.rotation.z = deg_to_rad(spec[4]) * f


func set_procedural_speed(s: float) -> void:
	_speed_scale_proc = s
