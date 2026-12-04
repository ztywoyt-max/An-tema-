class_name BattleVFX
extends RefCounted
## Efeitos visuais procedurais (partículas, cortes, ondas, clarões de luz) usados no combate e na
## exploração. Cada espécie tem seu vocabulário visual: escamas e luz (borboleta), poeira e
## estilhaços de quitina (besouro), lâminas e pétalas (louva-a-deus).

const SLASH_SHADER := preload("res://assets/shaders/vfx_slash.gdshader")
const RING_SHADER := preload("res://assets/shaders/vfx_ring.gdshader")

static var _tex_cache: Dictionary = {}


static func particle_scale() -> float:
	return Settings.profile().get("particles", 1.0)


# ------------------------------------------------------------------ texturas procedurais
static func tex(kind: String) -> Texture2D:
	if _tex_cache.has(kind):
		return _tex_cache[kind]
	var t: Texture2D
	match kind:
		"glow":
			var g := GradientTexture2D.new()
			g.fill = GradientTexture2D.FILL_RADIAL
			g.fill_from = Vector2(0.5, 0.5)
			g.fill_to = Vector2(1.0, 0.5)
			var gr := Gradient.new()
			gr.set_color(0, Color(1, 1, 1, 1))
			gr.set_color(1, Color(1, 1, 1, 0))
			gr.add_point(0.35, Color(1, 1, 1, 0.55))
			g.gradient = gr
			g.width = 64
			g.height = 64
			t = g
		"smoke":
			t = _image_tex(64, func(x: float, y: float) -> float:
				var d := Vector2(x - 0.5, y - 0.5).length() * 2.0
				var n := 0.75 + 0.25 * sin(x * 19.0 + y * 7.0) * cos(y * 13.0 - x * 5.0)
				return clampf((1.0 - d) * 1.6 * n, 0.0, 1.0) * 0.8)
		"flake":
			t = _image_tex(48, func(x: float, y: float) -> float:
				var u := absf(x - 0.5) * 2.0
				var v := absf(y - 0.5) * 2.0
				return clampf((1.0 - (u * 1.8 + v)) * 3.0, 0.0, 1.0))
		"petal":
			t = _image_tex(48, func(x: float, y: float) -> float:
				var u := (x - 0.5) * 2.0
				var v := y
				var w := sin(v * PI) * 0.6
				return clampf((w - absf(u)) * 6.0, 0.0, 1.0))
		"spark":
			t = _image_tex(64, func(x: float, y: float) -> float:
				var u := absf(x - 0.5) * 2.0
				var v := absf(y - 0.5) * 2.0
				return clampf(1.0 - v * 7.0 - u * u, 0.0, 1.0))
		"rock":
			t = _image_tex(48, func(x: float, y: float) -> float:
				var a := atan2(y - 0.5, x - 0.5)
				var r := 0.36 + 0.08 * sin(a * 3.0) + 0.05 * cos(a * 5.0 + 1.0)
				return 1.0 if Vector2(x - 0.5, y - 0.5).length() < r else 0.0)
		_:
			t = tex("glow")
	_tex_cache[kind] = t
	return t


static func _image_tex(size: int, fn: Callable) -> Texture2D:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var a: float = fn.call((x + 0.5) / size, (y + 0.5) / size)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _material(texture: Texture2D, additive: bool, billboard: int = BaseMaterial3D.BILLBOARD_PARTICLES) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	m.albedo_texture = texture
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = billboard
	m.billboard_keep_scale = true
	m.particles_anim_h_frames = 1
	m.particles_anim_v_frames = 1
	m.disable_receive_shadows = true
	m.no_depth_test = false
	return m


# ------------------------------------------------------------------ primitivas
## Explosão de partículas. opts: amount, lifetime, speed, spread, gravity, size, size_end, texture, additive,
## color_end, direction, emission_radius, damping, spin, stretch, delay
static func burst(parent: Node, pos: Vector3, color: Color, opts: Dictionary = {}) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	parent.add_child(p)
	p.global_position = pos
	p.emitting = false
	p.one_shot = true
	p.explosiveness = opts.get("explosiveness", 0.92)
	p.amount = maxi(2, int(opts.get("amount", 24) * particle_scale()))
	p.lifetime = opts.get("lifetime", 0.7)
	var q := QuadMesh.new()
	var sz: float = opts.get("size", 0.12)
	q.size = Vector2(sz, sz * opts.get("stretch", 1.0))
	var additive: bool = opts.get("additive", true)
	q.material = _material(tex(opts.get("texture", "glow")), additive,
		BaseMaterial3D.BILLBOARD_PARTICLES if not opts.get("stretch_velocity", false) else BaseMaterial3D.BILLBOARD_DISABLED)
	p.mesh = q
	p.direction = opts.get("direction", Vector3.UP)
	p.spread = opts.get("spread", 180.0)
	p.initial_velocity_min = opts.get("speed", 3.0) * 0.5
	p.initial_velocity_max = opts.get("speed", 3.0)
	p.gravity = opts.get("gravity", Vector3(0, -4.0, 0))
	p.damping_min = opts.get("damping", 1.5)
	p.damping_max = opts.get("damping", 1.5) * 1.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = opts.get("emission_radius", 0.1)
	p.angular_velocity_min = -opts.get("spin", 180.0)
	p.angular_velocity_max = opts.get("spin", 180.0)
	p.angle_min = -180.0
	p.angle_max = 180.0
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, opts.get("size_start", 1.0)))
	curve.add_point(Vector2(0.25, 1.0))
	curve.add_point(Vector2(1.0, opts.get("size_end", 0.0)))
	p.scale_amount_curve = curve
	var grad := Gradient.new()
	grad.set_color(0, color)
	var ce: Color = opts.get("color_end", Color(color.r, color.g, color.b, 0.0))
	grad.set_color(1, ce)
	p.color_ramp = grad
	if opts.has("hue_variation"):
		p.hue_variation_min = -opts["hue_variation"]
		p.hue_variation_max = opts["hue_variation"]
	var delay: float = opts.get("delay", 0.0)
	if delay > 0.0:
		parent.get_tree().create_timer(delay).timeout.connect(Callable(p, "set").bind("emitting", true))
	else:
		p.emitting = true
	parent.get_tree().create_timer(p.lifetime + delay + 0.6).timeout.connect(p.queue_free)
	return p


## Clarão de luz dinâmica (a cena inteira reage ao golpe).
static func light_flash(parent: Node, pos: Vector3, color: Color, energy: float = 4.0, rng: float = 4.0, dur: float = 0.35) -> void:
	if Settings.reduce_flashes:
		energy *= 0.4
	var l := OmniLight3D.new()
	parent.add_child(l)
	l.global_position = pos
	l.light_color = color
	l.omni_range = rng
	l.light_energy = energy
	l.shadow_enabled = false
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(l.queue_free)


## Arco de corte (lâmina) que se desenha e some.
static func slash(parent: Node, pos: Vector3, color: Color, size: float = 1.4, angle: float = -30.0, dur: float = 0.28) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = SLASH_SHADER
	m.set_shader_parameter("tint", color)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = pos
	var cam := parent.get_viewport().get_camera_3d()
	if cam:
		mi.look_at(mi.global_position + (mi.global_position - cam.global_position), Vector3.UP)
	mi.rotate_object_local(Vector3.FORWARD, deg_to_rad(angle))
	var tw := mi.create_tween()
	tw.tween_method(func(v: float): m.set_shader_parameter("progress", v), 0.0, 1.0, dur)
	tw.tween_callback(mi.queue_free)


## Onda de choque (anel). horizontal = no chão; senão, virada para a câmera.
static func ring(parent: Node, pos: Vector3, color: Color, radius: float = 1.5, dur: float = 0.45, horizontal: bool = true, width: float = 0.12) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 2.0)
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = RING_SHADER
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("width", width)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = pos
	if horizontal:
		mi.rotation = Vector3(-PI / 2.0, 0, 0)
	else:
		var cam := parent.get_viewport().get_camera_3d()
		if cam:
			mi.look_at(mi.global_position + (mi.global_position - cam.global_position), Vector3.UP)
	mi.scale = Vector3.ONE * 0.1
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * radius, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float): m.set_shader_parameter("fade", v), 1.0, 0.0, dur)
	tw.chain().tween_callback(mi.queue_free)


## Projétil luminoso de A até B. Retorna o tempo de viagem.
static func projectile(parent: Node, from: Vector3, to: Vector3, color: Color, dur: float = 0.35, texture: String = "glow", size: float = 0.35) -> float:
	var orb := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = _material(tex(texture), true, BaseMaterial3D.BILLBOARD_ENABLED)
	(q.material as StandardMaterial3D).albedo_color = color
	orb.mesh = q
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(orb)
	orb.global_position = from
	var trail := burst(orb, from, color, {"amount": 30, "lifetime": 0.35, "speed": 0.3, "size": size * 0.6,
		"explosiveness": 0.0, "gravity": Vector3.ZERO, "texture": texture})
	trail.local_coords = false
	var tw := orb.create_tween()
	var mid := from.lerp(to, 0.5) + Vector3.UP * from.distance_to(to) * 0.12
	tw.tween_method(func(t: float):
		var a := from.lerp(mid, t)
		var b := mid.lerp(to, t)
		orb.global_position = a.lerp(b, t), 0.0, 1.0, dur)
	tw.tween_callback(orb.hide)
	tw.tween_interval(0.5)
	tw.tween_callback(orb.queue_free)
	return dur


# ------------------------------------------------------------------ vocabulário por habilidade
## Efeito "no alvo" de uma habilidade/ação pelo nome do VFX.
static func impact(parent: Node, vfx: StringName, pos: Vector3, color: Color = Color(1, 0.85, 0.5), scale: float = 1.0) -> void:
	match String(vfx):
		"impacto", "":
			burst(parent, pos, Color(0.75, 0.6, 0.42, 0.8), {"amount": 18, "texture": "smoke", "size": 0.45 * scale,
				"speed": 2.2 * scale, "gravity": Vector3(0, 0.5, 0), "additive": false, "lifetime": 0.8, "size_start": 0.6})
			burst(parent, pos, Color(1.0, 0.86, 0.5), {"amount": 16, "texture": "spark", "size": 0.16 * scale,
				"speed": 5.0 * scale, "lifetime": 0.35, "stretch": 3.0})
			ring(parent, pos, Color(1.0, 0.85, 0.6, 0.8), 1.2 * scale, 0.35, false, 0.08)
			light_flash(parent, pos + Vector3(0, 0.4, 0.5), Color(1.0, 0.8, 0.5), 3.0 * scale, 4.0)
		"impacto_terra", "terremoto":
			var big := 1.7 if vfx == &"terremoto" else 1.0
			burst(parent, pos, Color(0.62, 0.48, 0.32, 0.9), {"amount": 34, "texture": "smoke", "size": 0.8 * scale * big,
				"speed": 3.0 * scale * big, "direction": Vector3.UP, "spread": 70.0, "gravity": Vector3(0, -1.0, 0),
				"additive": false, "lifetime": 1.1, "size_start": 0.5})
			burst(parent, pos, Color(0.32, 0.24, 0.16), {"amount": 22, "texture": "rock", "size": 0.14 * scale * big,
				"speed": 6.0 * scale, "direction": Vector3.UP, "spread": 45.0, "gravity": Vector3(0, -14.0, 0),
				"additive": false, "lifetime": 0.9, "size_end": 0.8})
			ring(parent, Vector3(pos.x, 0.05, pos.z), Color(1.0, 0.82, 0.5, 0.9), 2.6 * scale * big, 0.5, true, 0.15)
			light_flash(parent, pos + Vector3(0, 0.6, 0.6), Color(1.0, 0.75, 0.42), 5.0 * scale, 6.0, 0.5)
		"escamas", "vendaval":
			burst(parent, pos, color, {"amount": 30, "texture": "flake", "size": 0.12 * scale, "speed": 3.5,
				"gravity": Vector3(0, -1.5, 0), "lifetime": 0.9, "hue_variation": 0.08, "spin": 540.0, "size_end": 0.3})
			burst(parent, pos, Color(1, 1, 1), {"amount": 10, "texture": "spark", "size": 0.1, "speed": 4.0,
				"lifetime": 0.3, "stretch": 2.5})
		"po":
			burst(parent, pos + Vector3(0, 0.3, 0), Color(1.0, 0.88, 0.45, 0.9), {"amount": 46, "texture": "glow",
				"size": 0.09, "speed": 1.2, "gravity": Vector3(0, -0.3, 0), "lifetime": 1.4, "emission_radius": 0.5,
				"explosiveness": 0.6, "hue_variation": 0.05})
		"prisma", "eclipse":
			var e := 1.8 if vfx == &"eclipse" else 1.0
			for i in 6:
				var c := Color.from_hsv(float(i) / 6.0, 0.55, 1.0)
				burst(parent, pos, c, {"amount": 8, "texture": "spark", "size": 0.16 * e, "speed": 6.0 * e,
					"lifetime": 0.5, "stretch": 4.0, "gravity": Vector3.ZERO})
			burst(parent, pos, Color(1, 1, 1), {"amount": 24, "texture": "flake", "size": 0.1 * e, "speed": 3.0,
				"lifetime": 1.0, "hue_variation": 0.5, "spin": 400.0})
			ring(parent, pos, Color(1, 0.95, 0.8, 0.9), 2.0 * e, 0.5, false, 0.06)
			light_flash(parent, pos + Vector3(0, 0.3, 0.6), Color(1.0, 0.95, 0.85), 6.0 * e, 6.0, 0.4)
		"cura", "regenera":
			burst(parent, pos + Vector3(0, -0.4, 0), Color(0.75, 1.0, 0.55, 0.9), {"amount": 28, "texture": "glow",
				"size": 0.12, "speed": 1.4, "direction": Vector3.UP, "spread": 25.0, "gravity": Vector3(0, 1.2, 0),
				"lifetime": 1.2, "emission_radius": 0.45, "explosiveness": 0.3})
			burst(parent, pos, Color(1.0, 0.92, 0.6, 0.8), {"amount": 10, "texture": "flake", "size": 0.08, "speed": 0.8,
				"gravity": Vector3(0, 0.8, 0), "lifetime": 1.3, "emission_radius": 0.4})
			light_flash(parent, pos, Color(0.7, 1.0, 0.6), 1.5, 3.0, 0.8)
		"brasa":
			burst(parent, pos, Color(1.0, 0.55, 0.2), {"amount": 36, "texture": "glow", "size": 0.1, "speed": 3.0,
				"gravity": Vector3(0, 2.0, 0), "lifetime": 1.0, "color_end": Color(0.6, 0.1, 0.05, 0.0)})
			burst(parent, pos, Color(1.0, 0.8, 0.4), {"amount": 14, "texture": "flake", "size": 0.12, "speed": 4.0,
				"lifetime": 0.8, "spin": 600.0})
			light_flash(parent, pos + Vector3(0, 0.3, 0.5), Color(1.0, 0.5, 0.2), 5.0, 5.0, 0.6)
		"veu", "escudo":
			var c := Color(0.75, 0.88, 1.0, 0.8) if vfx == &"veu" else Color(0.6, 1.0, 0.55, 0.8)
			burst(parent, pos, c, {"amount": 26, "texture": "flake", "size": 0.1, "speed": 0.8, "gravity": Vector3(0, 0.4, 0),
				"lifetime": 1.2, "emission_radius": 0.6, "explosiveness": 0.4, "spin": 200.0})
			ring(parent, pos, Color(c.r, c.g, c.b, 0.7), 1.3, 0.6, false, 0.05)
		"miragem", "combo_ilusao":
			burst(parent, pos, Color(0.85, 0.6, 1.0, 0.7), {"amount": 22, "texture": "smoke", "size": 0.5, "speed": 1.0,
				"gravity": Vector3(0, 0.5, 0), "lifetime": 1.3, "additive": true, "emission_radius": 0.5, "hue_variation": 0.1})
			burst(parent, pos, Color(1, 0.9, 1.0), {"amount": 14, "texture": "flake", "size": 0.1, "speed": 2.5,
				"lifetime": 0.8, "hue_variation": 0.3})
		"corte", "corte_forte", "bote", "petalas", "marca", "combo_bigorna":
			var strong := vfx in [&"corte_forte", &"bote", &"combo_bigorna"]
			var c2 := Color(1.0, 0.95, 0.9) if vfx != &"marca" else Color(1.0, 0.35, 0.3)
			slash(parent, pos + Vector3(0, 0.2, 0.2), c2, (2.2 if strong else 1.4) * scale, randf_range(-50.0, -15.0))
			if strong:
				slash(parent, pos + Vector3(0, 0.25, 0.25), Color(0.85, 1.0, 0.8), 2.6 * scale, randf_range(10.0, 40.0), 0.34)
			burst(parent, pos, Color(1.0, 0.95, 0.8), {"amount": 14, "texture": "spark", "size": 0.13, "speed": 5.0,
				"lifetime": 0.3, "stretch": 3.5, "gravity": Vector3.ZERO})
			if vfx == &"petalas":
				burst(parent, pos, Color(1.0, 0.72, 0.8), {"amount": 26, "texture": "petal", "size": 0.16, "speed": 3.0,
					"lifetime": 1.2, "gravity": Vector3(0, -1.0, 0), "additive": false, "spin": 300.0, "size_end": 0.6})
			light_flash(parent, pos + Vector3(0, 0.3, 0.6), c2, 4.0 if strong else 2.4, 4.0, 0.25)
		"onda":
			ring(parent, pos, Color(0.7, 0.95, 1.0, 0.8), 2.2 * scale, 0.5, false, 0.05)
			ring(parent, pos, Color(0.7, 0.95, 1.0, 0.5), 3.0 * scale, 0.7, false, 0.04)
		"vento":
			burst(parent, pos, Color(0.85, 0.95, 1.0, 0.6), {"amount": 30, "texture": "spark", "size": 0.3, "stretch": 6.0,
				"speed": 9.0, "direction": Vector3(0, 0, 1), "spread": 25.0, "gravity": Vector3.ZERO, "lifetime": 0.5,
				"emission_radius": 1.5, "explosiveness": 0.4})
			burst(parent, pos, Color(0.6, 0.5, 0.3, 0.8), {"amount": 14, "texture": "flake", "size": 0.12, "speed": 6.0,
				"direction": Vector3(0, 0.3, 1), "spread": 30.0, "gravity": Vector3(0, -2, 0), "lifetime": 0.9,
				"additive": false, "emission_radius": 1.5})
		"veneno", "nuvem":
			burst(parent, pos, Color(0.6, 0.85, 0.3, 0.6), {"amount": 24 if vfx == &"nuvem" else 12, "texture": "smoke",
				"size": 0.9 if vfx == &"nuvem" else 0.4, "speed": 0.9, "gravity": Vector3(0, 0.3, 0), "lifetime": 1.6,
				"additive": false, "emission_radius": 0.8 if vfx == &"nuvem" else 0.2, "explosiveness": 0.5})
			burst(parent, pos, Color(0.7, 1.0, 0.4, 0.9), {"amount": 10, "texture": "glow", "size": 0.08, "speed": 1.2,
				"gravity": Vector3(0, 1.0, 0), "lifetime": 1.0})
		"perfurar":
			burst(parent, pos, Color(1.0, 0.9, 0.7), {"amount": 18, "texture": "spark", "size": 0.14, "speed": 6.0,
				"lifetime": 0.3, "stretch": 4.0, "gravity": Vector3.ZERO})
			ring(parent, pos, Color(1, 0.9, 0.7, 0.9), 0.9, 0.25, false, 0.1)
			light_flash(parent, pos, Color(1.0, 0.85, 0.6), 2.5, 3.0, 0.2)
		"foco":
			burst(parent, pos, Color(0.75, 1.0, 0.65, 0.8), {"amount": 22, "texture": "spark", "size": 0.1, "stretch": 3.0,
				"speed": -2.5, "emission_radius": 1.2, "gravity": Vector3.ZERO, "lifetime": 0.6, "explosiveness": 0.7})
			ring(parent, pos, Color(0.75, 1.0, 0.65, 0.6), 1.0, 0.6, false, 0.04)
		"padrao":
			burst(parent, pos, color, {"amount": 34, "texture": "flake", "size": 0.11, "speed": 1.6, "gravity": Vector3(0, 0.6, 0),
				"lifetime": 1.0, "emission_radius": 0.5, "hue_variation": 0.06, "spin": 400.0})
			light_flash(parent, pos, color, 2.0, 3.0, 0.5)
		"combo_prisma":
			impact(parent, &"escudo", pos, color, scale)
			impact(parent, &"prisma", pos, color, scale * 0.8)
		_:
			impact(parent, &"impacto", pos, color, scale)
