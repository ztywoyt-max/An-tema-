class_name Scenery
extends RefCounted
## Construtores de cenário compartilhados por batalha e exploração: ambiente (céu, névoa, sol), chão
## pintado com mapa de pintura gerado por caminhos, fundo panorâmico, raios de luz, vida no ar
## (pólen, esporos), gotas de orvalho e espalhamento de props com semente fixa.

const SKY_SHADER := preload("res://assets/shaders/sky_painted.gdshader")
const GROUND_SHADER := preload("res://assets/shaders/ground_painted.gdshader")
const BACKDROP_SHADER := preload("res://assets/shaders/backdrop.gdshader")
const SHAFT_SHADER := preload("res://assets/shaders/light_shaft.gdshader")
const DEW_SHADER := preload("res://assets/shaders/dew_drop.gdshader")
const TERRAIN_DIR := "res://assets/art/environment/terreno/"
const ENV_DIR := "res://assets/art/environment/"

static var _noise_cache: Dictionary = {}


static func noise_texture(freq: float = 0.02, size: int = 256, seed_v: int = 7) -> NoiseTexture2D:
	var key := "%f_%d_%d" % [freq, size, seed_v]
	if _noise_cache.has(key):
		return _noise_cache[key]
	var n := FastNoiseLite.new()
	n.seed = seed_v
	n.frequency = freq
	n.fractal_octaves = 4
	var t := NoiseTexture2D.new()
	t.noise = n
	t.width = size
	t.height = size
	t.seamless = true
	t.generate_mipmaps = true
	_noise_cache[key] = t
	return t


# ------------------------------------------------------------------ ambiente
## Cria WorldEnvironment + sol e liga ao autoload Atmosphere. Devolve {env, sun, sky}.
static func make_environment(parent: Node, atmosphere_id: StringName, shadow_distance: float = 45.0) -> Dictionary:
	var we := WorldEnvironment.new()
	we.name = "Ambiente"
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = SKY_SHADER
	sky_mat.set_shader_parameter("clouds", noise_texture(0.012, 256, 3))
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_sky_affect = 0.25
	env.fog_aerial_perspective = 0.35
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.set_glow_level(1, 0.6)
	env.set_glow_level(3, 1.0)
	env.set_glow_level(5, 0.6)
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.6
	env.volumetric_fog_density = 0.008
	env.volumetric_fog_length = 40.0
	env.volumetric_fog_anisotropy = 0.6
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	env.adjustment_contrast = 1.12
	Settings.configure_environment(env)
	we.environment = env
	parent.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "Sol"
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5 if Settings.profile()["soft_shadows"] else 0.5
	sun.directional_shadow_max_distance = shadow_distance
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.light_angular_distance = 1.5
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	parent.add_child(sun)
	Atmosphere.bind(env, sun, sky_mat)
	Atmosphere.set_profile(atmosphere_id, 0.0)
	return {"env": env, "sun": sun, "sky": sky_mat, "world": we}


# ------------------------------------------------------------------ chão
## rect: área (x, z, largura, profundidade). paths: [{points: PackedVector2Array (x,z), width}],
## patches: [{center: Vector2, radius, channel: 0 musgo / 1 trilha / 2 umidade, strength}].
static func ground(parent: Node, rect: Rect2, paths: Array = [], patches: Array = [], opts: Dictionary = {}) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Chao"
	var pm := PlaneMesh.new()
	pm.size = rect.size
	pm.subdivide_width = 8
	pm.subdivide_depth = 8
	mi.mesh = pm
	mi.position = Vector3(rect.position.x + rect.size.x * 0.5, 0.0, rect.position.y + rect.size.y * 0.5)
	var m := ShaderMaterial.new()
	m.shader = GROUND_SHADER
	var base_name: String = opts.get("base", "serapilheira")
	m.set_shader_parameter("tex_base", PaintedRig3D._tex(TERRAIN_DIR + base_name + ".png"))
	m.set_shader_parameter("tex_base_n", PaintedRig3D._tex(TERRAIN_DIR + base_name + "_n.png"))
	m.set_shader_parameter("tex_moss", PaintedRig3D._tex(TERRAIN_DIR + "musgo.png"))
	m.set_shader_parameter("tex_moss_n", PaintedRig3D._tex(TERRAIN_DIR + "musgo_n.png"))
	m.set_shader_parameter("tex_path", PaintedRig3D._tex(TERRAIN_DIR + "trilha.png"))
	m.set_shader_parameter("tex_path_n", PaintedRig3D._tex(TERRAIN_DIR + "trilha_n.png"))
	m.set_shader_parameter("variation", noise_texture(0.03, 256, int(opts.get("seed", 5))))
	m.set_shader_parameter("splat", cached_splat(String(opts.get("splat_cache", "")), rect, paths, patches,
		int(opts.get("seed", 5)), opts.get("moss", 0.35), int(opts.get("splat_res", 160))))
	m.set_shader_parameter("splat_rect", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))
	m.set_shader_parameter("tile", float(opts.get("tile", 0.16)))
	m.set_shader_parameter("tint", opts.get("tint", Color(1, 1, 1)))
	if opts.has("edge_radius"):
		m.set_shader_parameter("edge_fade", 1.0)
		m.set_shader_parameter("edge_radius", float(opts["edge_radius"]))
		m.set_shader_parameter("edge_center", opts.get("edge_center", Vector2(0, -6)))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	if opts.get("collision", false):
		var body := StaticBody3D.new()
		body.name = "ChaoColisao"
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(rect.size.x, 0.2, rect.size.y)
		cs.shape = bs
		cs.position = mi.position + Vector3(0, -0.1, 0)
		body.add_child(cs)
		parent.add_child(body)
	return mi


## Mapa de pintura com cache: regiões grandes gravam o PNG em assets/art/environment/terreno/splat_<nome>.png
## na primeira execução pelo editor/projeto (o arquivo vai junto no repositório e nas exportações).
static func cached_splat(cache_name: String, rect: Rect2, paths: Array, patches: Array, seed_v: int,
		moss_amount: float, res: int) -> Texture2D:
	if cache_name == "":
		return make_splat(rect, paths, patches, seed_v, moss_amount, res)
	var path := TERRAIN_DIR + "splat_" + cache_name + ".png"
	if ResourceLoader.exists(path):
		return load(path)
	var tex := make_splat(rect, paths, patches, seed_v, moss_amount, res)
	if OS.has_feature("editor") or not OS.has_feature("template"):
		tex.get_image().save_png(ProjectSettings.globalize_path(path))
	return tex


## Gera o mapa de pintura do chão (R musgo, G trilha, B umidade) a partir de caminhos e manchas.
static func make_splat(rect: Rect2, paths: Array, patches: Array, seed_v: int, moss_amount: float = 0.35, res: int = 160) -> ImageTexture:
	var img := Image.create(res, res, false, Image.FORMAT_RGBA8)
	var n := FastNoiseLite.new()
	n.seed = seed_v
	n.frequency = 0.09
	n.fractal_octaves = 3
	var nw := FastNoiseLite.new()
	nw.seed = seed_v + 11
	nw.frequency = 0.05
	# segmentos dos caminhos
	var segs: Array = []
	for p in paths:
		var pts: PackedVector2Array = p["points"]
		for i in range(pts.size() - 1):
			segs.append([pts[i], pts[i + 1], float(p.get("width", 3.0)) * 0.5])
	for y in res:
		for x in res:
			var wp := Vector2(rect.position.x + (x + 0.5) / res * rect.size.x,
				rect.position.y + (y + 0.5) / res * rect.size.y)
			var moss := clampf(0.5 + n.get_noise_2dv(wp) * 1.4 - (1.0 - moss_amount) * 0.6, 0.0, 1.0)
			var path := 0.0
			for s in segs:
				var q := Geometry2D.get_closest_point_to_segment(wp, s[0], s[1])
				var d := wp.distance_to(q)
				var w: float = s[2] * (1.0 + 0.3 * nw.get_noise_2dv(wp))
				path = maxf(path, clampf(1.0 - (d - w * 0.6) / (w * 0.8), 0.0, 1.0))
			var wet := 0.0
			for pa in patches:
				var dd: float = wp.distance_to(pa["center"]) / float(pa["radius"])
				var v := clampf(1.0 - dd, 0.0, 1.0) * float(pa.get("strength", 1.0))
				match int(pa.get("channel", 0)):
					0: moss = maxf(moss, v)
					1: path = maxf(path, v)
					2: wet = maxf(wet, v)
			moss *= 1.0 - path * 0.85
			img.set_pixel(x, y, Color(moss, path, wet, 1.0))
	return ImageTexture.create_from_image(img)


# ------------------------------------------------------------------ fundo
## Panorama pintado num arco de cilindro. Ângulos: 0 = à frente (-Z), positivo para a direita.
static func backdrop(parent: Node, texture_path: String, center: Vector3, radius: float, height: float,
		from_deg: float = -110.0, to_deg: float = 110.0, repeats: float = 2.0, haze: float = 0.35, y0: float = -1.5) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 48
	for i in segs:
		var t0 := float(i) / segs
		var t1 := float(i + 1) / segs
		var a0 := deg_to_rad(lerpf(from_deg, to_deg, t0))
		var a1 := deg_to_rad(lerpf(from_deg, to_deg, t1))
		var p0 := center + Vector3(sin(a0), 0, -cos(a0)) * radius
		var p1 := center + Vector3(sin(a1), 0, -cos(a1)) * radius
		var v := [p0 + Vector3(0, y0 + height, 0), p1 + Vector3(0, y0 + height, 0), p1 + Vector3(0, y0, 0), p0 + Vector3(0, y0, 0)]
		var uv := [Vector2(t0, 0), Vector2(t1, 0), Vector2(t1, 1), Vector2(t0, 1)]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_uv(uv[k])
			st.set_normal((center - v[k]).normalized())
			st.add_vertex(v[k])
	var mi := MeshInstance3D.new()
	mi.name = "Fundo"
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = BACKDROP_SHADER
	m.set_shader_parameter("panorama", PaintedRig3D._tex(texture_path))
	m.set_shader_parameter("repeats", repeats)
	m.set_shader_parameter("haze", haze)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


# ------------------------------------------------------------------ luz e ar
static func light_shaft(parent: Node, pos: Vector3, height: float = 14.0, width: float = 2.4, tilt_deg: float = 24.0,
		yaw_deg: float = 0.0, intensity: float = 0.3, color: Color = Color(1.0, 0.86, 0.55)) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "RaioDeLuz"
	var q := QuadMesh.new()
	q.size = Vector2(width, height)
	q.center_offset = Vector3(0, -height * 0.5, 0)
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = SHAFT_SHADER
	m.set_shader_parameter("noise_tex", noise_texture(0.05, 128, 9))
	m.set_shader_parameter("intensity", intensity)
	m.set_shader_parameter("color", color)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.position = pos
	mi.rotation_degrees = Vector3(0, yaw_deg, -tilt_deg)
	return mi


const PARTICLE_LOOKS := {
	"polen": {"color": Color(1.0, 0.85, 0.45), "tex": "glow", "size": 0.06, "additive": true, "fall": -0.02, "drift": 0.25},
	"esporos": {"color": Color(0.8, 1.0, 0.7), "tex": "glow", "size": 0.05, "additive": true, "fall": 0.03, "drift": 0.2},
	"poeira": {"color": Color(0.95, 0.85, 0.65, 0.6), "tex": "smoke", "size": 0.08, "additive": false, "fall": 0.0, "drift": 0.3},
	"penas": {"color": Color(0.55, 0.45, 0.35), "tex": "flake", "size": 0.16, "additive": false, "fall": 0.12, "drift": 0.4},
	"cinzas": {"color": Color(0.9, 0.4, 0.3), "tex": "flake", "size": 0.06, "additive": true, "fall": 0.08, "drift": 0.3},
	"bioluminescencia": {"color": Color(0.5, 1.0, 0.9), "tex": "glow", "size": 0.07, "additive": true, "fall": -0.03, "drift": 0.2},
	"gotas": {"color": Color(0.85, 0.95, 1.0, 0.7), "tex": "spark", "size": 0.05, "additive": true, "fall": 2.5, "drift": 0.05},
}


## Vida no ar (pólen, esporos...). Usa partículas na GPU; quantidade segue o perfil gráfico.
static func ambient_particles(parent: Node, kind: String, center: Vector3, extents: Vector3, density: float = 1.0) -> GPUParticles3D:
	var look: Dictionary = PARTICLE_LOOKS.get(kind, PARTICLE_LOOKS["polen"])
	var p := GPUParticles3D.new()
	p.name = "Ar_" + kind
	var amount := int(extents.x * extents.z * 0.9 * density * Settings.profile().get("particles", 1.0))
	p.amount = clampi(amount, 8, 600)
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.visibility_aabb = AABB(-extents * 1.4, extents * 2.8)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extents
	pm.direction = Vector3(1, -look["fall"], 0.2).normalized()
	pm.spread = 50.0
	pm.initial_velocity_min = 0.02
	pm.initial_velocity_max = 0.15 + look["drift"] * 0.3
	pm.gravity = Vector3(0.05, -float(look["fall"]), 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 3.0
	pm.turbulence_influence_min = 0.02
	pm.turbulence_influence_max = 0.08 + look["drift"] * 0.1
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	pm.angle_min = -180
	pm.angle_max = 180
	pm.angular_velocity_min = -40
	pm.angular_velocity_max = 40
	var col: Color = look["color"]
	var ramp := Gradient.new()
	ramp.set_color(0, Color(col.r, col.g, col.b, 0.0))
	ramp.set_color(1, Color(col.r, col.g, col.b, 0.0))
	ramp.add_point(0.2, Color(col.r, col.g, col.b, col.a))
	ramp.add_point(0.8, Color(col.r, col.g, col.b, col.a))
	var gt := GradientTexture1D.new()
	gt.gradient = ramp
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * float(look["size"])
	q.material = BattleVFX._material(BattleVFX.tex(look["tex"]), look["additive"])
	p.draw_pass_1 = q
	p.position = center
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	return p


static func dew_drop(parent: Node, pos: Vector3, radius: float = 0.35) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Orvalho"
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 1.7
	sm.radial_segments = 24
	sm.rings = 12
	mi.mesh = sm
	var m := ShaderMaterial.new()
	m.shader = DEW_SHADER
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.position = pos + Vector3(0, radius * 0.72, 0)
	return mi


# ------------------------------------------------------------------ props
static func prop(parent: Node, prop_id: String, pos: Vector3, scale_v: float = 1.0, opts: Dictionary = {}) -> PaintedProp3D:
	var p := PaintedProp3D.new()
	p.billboard = opts.get("billboard", true)
	p.lying = opts.get("lying", false)
	p.sway = float(opts.get("sway", 0.0))
	p.flip = opts.get("flip", false)
	p.cast_shadows = opts.get("shadows", true)
	p.variation = opts.get("variation", Color(1, 1, 1, 0))
	p.collision_radius = float(opts.get("collision", 0.0))
	p.scale_mult = scale_v
	p.prop = prop_id
	parent.add_child(p)
	p.position = pos
	if opts.has("yaw"):
		p.rotation_degrees.y = float(opts["yaw"])
	if not p.is_node_ready():
		p.build()
	return p


## Espalha props numa faixa retangular evitando zonas livres. kinds: [[prop_id, peso, escala_min, escala_max, opts]].
static func scatter(parent: Node, rng: RandomNumberGenerator, kinds: Array, area: Rect2, count: int,
		avoid: Array = [], min_dist: float = 1.2) -> Array:
	var placed: Array = []
	var total := 0.0
	for k in kinds:
		total += float(k[1])
	var tries := 0
	while placed.size() < count and tries < count * 30:
		tries += 1
		var pos := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		var bad := false
		for r in avoid:
			if (r as Rect2).has_point(pos):
				bad = true
				break
		if bad:
			continue
		for q in placed:
			if pos.distance_to(q) < min_dist:
				bad = true
				break
		if bad:
			continue
		var pick := rng.randf() * total
		var chosen: Array = kinds[0]
		for k in kinds:
			pick -= float(k[1])
			if pick <= 0.0:
				chosen = k
				break
		var opts: Dictionary = (chosen[4] if chosen.size() > 4 else {}).duplicate()
		opts["flip"] = rng.randf() < 0.5
		if not opts.has("variation"):
			var v := rng.randf_range(0.0, 0.18)
			opts["variation"] = Color(rng.randf_range(0.85, 1.05), rng.randf_range(0.85, 1.0), rng.randf_range(0.75, 0.95), v)
		if opts.get("lying", false):
			opts["yaw"] = rng.randf_range(0, 360)
		prop(parent, chosen[0], Vector3(pos.x, 0, pos.y), rng.randf_range(chosen[2], chosen[3]), opts)
		placed.append(pos)
	return placed
