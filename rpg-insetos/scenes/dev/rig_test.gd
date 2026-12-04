extends Node3D
## Cena de desenvolvimento: renderiza um rig sob um perfil de luz e salva captura.

@export var rig_dir := "res://assets/art/characters/besouro/costas"
@export var family := "besouro"
var frames := 0
var shot_path := ""

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--rig="): rig_dir = a.substr(6)
		if a.begins_with("--family="): family = a.substr(9)
		if a.begins_with("--shot="): shot_path = a.substr(7)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.42, 0.25)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.58, 0.42)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 140, 0)
	sun.light_color = Color(1.0, 0.86, 0.62)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(12, 12)
	ground.mesh = pm
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.45, 0.33, 0.2)
	ground.material_override = gm
	add_child(ground)
	var rig := PaintedRig3D.new()
	rig.family = family
	rig.rig_dir = rig_dir
	add_child(rig)
	var cam := Camera3D.new()
	add_child(cam)
	var h := rig.height_units()
	cam.position = Vector3(0, h * 0.95, h * 1.9)
	cam.look_at(Vector3(0, h * 0.45, 0))
	cam.fov = 40

func _process(_d: float) -> void:
	frames += 1
	if frames == 20 and shot_path != "":
		get_viewport().get_texture().get_image().save_png(shot_path)
		get_tree().quit()
