extends Node
## Perfis atmosféricos: aplica luz, névoa, céu e a adaptação cromática (globals de shader), com transições suaves.

var current: AtmosphereProfile
var _from: Dictionary = {}
var _to: Dictionary = {}
var _t: float = 1.0
var _duration: float = 1.0
var _env: Environment
var _sun: DirectionalLight3D
var _sky_mat: ShaderMaterial
var _values: Dictionary = {}


func bind(env: Environment, sun: DirectionalLight3D, sky_material: ShaderMaterial = null) -> void:
	_env = env
	_sun = sun
	_sky_mat = sky_material
	if not _values.is_empty():
		_apply(_values)


func unbind() -> void:
	_env = null
	_sun = null
	_sky_mat = null


func set_profile(id: StringName, duration: float = 1.5) -> void:
	var p: AtmosphereProfile = DB.atmospheres.get(id)
	if p == null:
		push_warning("Perfil atmosférico inexistente: %s" % id)
		return
	if current == p and _t >= 1.0:
		return
	current = p
	_to = _profile_values(p)
	if _values.is_empty() or duration <= 0.0:
		_values = _to.duplicate()
		_t = 1.0
		_apply(_values)
	else:
		_from = _values.duplicate()
		_t = 0.0
		_duration = duration
	Events.atmosphere_changed.emit(id)


func _process(delta: float) -> void:
	if _t < 1.0:
		_t = minf(1.0, _t + delta / _duration)
		var k := smoothstep(0.0, 1.0, _t)
		for key in _to:
			var a = _from.get(key, _to[key])
			var b = _to[key]
			if a is float or a is int:
				_values[key] = lerpf(a, b, k)
			else:
				_values[key] = a.lerp(b, k)
		_apply(_values)


func _profile_values(p: AtmosphereProfile) -> Dictionary:
	return {
		"sun_color": p.sol_cor, "sun_energy": p.sol_energia, "sun_rot": p.sol_rotacao,
		"amb_color": p.ambiente_cor, "amb_energy": p.ambiente_energia, "exposure": p.exposicao,
		"sky_top": p.ceu_topo, "sky_horizon": p.ceu_horizonte, "fog_color": p.nevoa_cor,
		"fog_density": p.nevoa_densidade, "glow": p.glow_intensidade,
		"tint": p.tom, "reflect": p.reflexo, "shadow": p.sombra, "rim": p.recorte,
		"saturation": p.saturacao, "contrast": p.contraste, "wetness": p.umidade,
		"temperature": p.temperatura, "light_influence": p.influencia_luz, "wind": p.vento,
	}


func _apply(v: Dictionary) -> void:
	var rs := RenderingServer
	rs.global_shader_parameter_set("atmo_tint", v["tint"])
	rs.global_shader_parameter_set("atmo_reflect", v["reflect"])
	rs.global_shader_parameter_set("atmo_shadow", v["shadow"])
	rs.global_shader_parameter_set("atmo_rim", v["rim"])
	rs.global_shader_parameter_set("atmo_saturation", v["saturation"])
	rs.global_shader_parameter_set("atmo_contrast", v["contrast"])
	rs.global_shader_parameter_set("atmo_wetness", v["wetness"])
	rs.global_shader_parameter_set("atmo_temperature", v["temperature"])
	rs.global_shader_parameter_set("atmo_light_influence", v["light_influence"])
	rs.global_shader_parameter_set("atmo_fog", v["fog_color"])
	rs.global_shader_parameter_set("atmo_glow", v["sky_horizon"])
	rs.global_shader_parameter_set("atmo_wind", v["wind"])
	if is_instance_valid(_sun):
		_sun.light_color = v["sun_color"]
		_sun.light_energy = v["sun_energy"]
		_sun.rotation_degrees = v["sun_rot"]
	if _env:
		_env.ambient_light_color = v["amb_color"]
		_env.ambient_light_energy = v["amb_energy"]
		_env.fog_light_color = v["fog_color"]
		_env.fog_density = v["fog_density"]
		_env.tonemap_exposure = v["exposure"]
		_env.glow_intensity = v["glow"]
		if _env.volumetric_fog_enabled:
			_env.volumetric_fog_albedo = v["fog_color"]
	if _sky_mat:
		_sky_mat.set_shader_parameter("top_color", v["sky_top"])
		_sky_mat.set_shader_parameter("horizon_color", v["sky_horizon"])
		_sky_mat.set_shader_parameter("sun_color", v["sun_color"])
