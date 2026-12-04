extends Node
## Configurações persistentes (user://configuracoes.cfg), mapa de controles, perfis gráficos e acessibilidade.

const PATH := "user://configuracoes.cfg"
const PROFILE_NAMES := ["Baixo", "Médio", "Alto"]

var volume_master: float = 0.9
var volume_music: float = 0.75
var volume_sfx: float = 0.9
var volume_ambience: float = 0.7
var graphics_profile: int = 2
var fullscreen: bool = false
var vsync: bool = true
## Multiplicador das janelas de reação (esquiva/aparar). 1 = padrão; 2 = muito amplo.
var reaction_window: float = 1.0
## Reação assistida: o jogo esquiva automaticamente (sem bônus de contra-ataque).
var assisted_reactions: bool = false
var camera_shake: float = 1.0
var reduce_flashes: bool = false
var text_speed: float = 1.0
var touch_controls: int = 0  # 0 automático, 1 sempre, 2 nunca
var language: String = "pt_BR"
var show_damage_numbers: bool = true

var input_mode: StringName = &"teclado"  # teclado, controle, toque


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("mobile"):
		graphics_profile = 1
	_setup_input_map()
	load_settings()
	apply()


func _setup_input_map() -> void:
	var map := {
		"mover_cima": [KEY_W, KEY_UP, ["axis", JOY_AXIS_LEFT_Y, -1.0], ["btn", JOY_BUTTON_DPAD_UP]],
		"mover_baixo": [KEY_S, KEY_DOWN, ["axis", JOY_AXIS_LEFT_Y, 1.0], ["btn", JOY_BUTTON_DPAD_DOWN]],
		"mover_esquerda": [KEY_A, KEY_LEFT, ["axis", JOY_AXIS_LEFT_X, -1.0], ["btn", JOY_BUTTON_DPAD_LEFT]],
		"mover_direita": [KEY_D, KEY_RIGHT, ["axis", JOY_AXIS_LEFT_X, 1.0], ["btn", JOY_BUTTON_DPAD_RIGHT]],
		"interagir": [KEY_E, KEY_ENTER, ["btn", JOY_BUTTON_A]],
		"correr": [KEY_SHIFT, ["btn", JOY_BUTTON_X]],
		"habilidade_campo": [KEY_F, ["btn", JOY_BUTTON_Y]],
		"trocar_lider": [KEY_TAB, ["btn", JOY_BUTTON_RIGHT_SHOULDER]],
		"menu": [KEY_ESCAPE, KEY_I, ["btn", JOY_BUTTON_START]],
		"confirmar": [KEY_ENTER, KEY_SPACE, KEY_E, ["btn", JOY_BUTTON_A]],
		"cancelar": [KEY_ESCAPE, KEY_BACKSPACE, KEY_Q, ["btn", JOY_BUTTON_B], ["mouse", MOUSE_BUTTON_RIGHT]],
		"esquivar": [KEY_SPACE, KEY_SHIFT, ["btn", JOY_BUTTON_B], ["btn", JOY_BUTTON_LEFT_SHOULDER]],
		"aparar": [KEY_E, KEY_F, ["btn", JOY_BUTTON_RIGHT_SHOULDER], ["btn", JOY_BUTTON_X]],
		"camera_esquerda": [KEY_Z, ["axis", JOY_AXIS_RIGHT_X, -1.0]],
		"camera_direita": [KEY_C, ["axis", JOY_AXIS_RIGHT_X, 1.0]],
	}
	for action in map:
		if InputMap.has_action(action):
			InputMap.erase_action(action)
		InputMap.add_action(action, 0.25)
		for ev_def in map[action]:
			var ev: InputEvent
			if ev_def is int:
				ev = InputEventKey.new()
				ev.physical_keycode = ev_def
			elif ev_def[0] == "axis":
				ev = InputEventJoypadMotion.new()
				ev.axis = ev_def[1]
				ev.axis_value = ev_def[2]
			elif ev_def[0] == "btn":
				ev = InputEventJoypadButton.new()
				ev.button_index = ev_def[1]
			elif ev_def[0] == "mouse":
				ev = InputEventMouseButton.new()
				ev.button_index = ev_def[1]
			InputMap.action_add_event(action, ev)


func _input(event: InputEvent) -> void:
	var mode := input_mode
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		mode = &"toque"
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.4):
		mode = &"controle"
	elif event is InputEventKey or (event is InputEventMouseButton and not event.is_echo()):
		mode = &"teclado"
	if mode != input_mode:
		input_mode = mode
		Events.input_mode_changed.emit(mode)


func wants_touch_controls() -> bool:
	match touch_controls:
		1: return true
		2: return false
	return OS.has_feature("mobile") or DisplayServer.is_touchscreen_available() and input_mode == &"toque"


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	for key in _keys():
		if cfg.has_section_key("geral", key):
			set(key, cfg.get_value("geral", key))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for key in _keys():
		cfg.set_value("geral", key, get(key))
	cfg.save(PATH)


func _keys() -> Array:
	return ["volume_master", "volume_music", "volume_sfx", "volume_ambience", "graphics_profile", "fullscreen",
		"vsync", "reaction_window", "assisted_reactions", "camera_shake", "reduce_flashes", "text_speed",
		"touch_controls", "language", "show_damage_numbers"]


func apply() -> void:
	_apply_audio()
	TranslationServer.set_locale(language)
	if not OS.has_feature("mobile") and DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want and not (want == DisplayServer.WINDOW_MODE_WINDOWED and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MAXIMIZED):
			DisplayServer.window_set_mode(want)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	apply_graphics(get_viewport())
	Events.settings_changed.emit()


func _apply_audio() -> void:
	_set_bus("Master", volume_master)
	_set_bus("Musica", volume_music)
	_set_bus("Efeitos", volume_sfx)
	_set_bus("Ambiente", volume_ambience)


func _set_bus(bus_name: String, v: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.0001)))
		AudioServer.set_bus_mute(idx, v <= 0.001)


## Perfil gráfico: valores consultados por cenas (densidade de grama, partículas) e aplicados ao viewport.
func profile() -> Dictionary:
	match graphics_profile:
		0:
			return {"scale": 0.7, "msaa": Viewport.MSAA_DISABLED, "fxaa": true, "shadows": 1024, "soft_shadows": false,
				"particles": 0.4, "grass": 0.35, "glow": false, "ssao": false, "dof": false, "volumetric": false,
				"cast_char_shadows": false}
		1:
			return {"scale": 0.85, "msaa": Viewport.MSAA_2X, "fxaa": false, "shadows": 2048, "soft_shadows": true,
				"particles": 0.7, "grass": 0.65, "glow": true, "ssao": false, "dof": true, "volumetric": false,
				"cast_char_shadows": true}
	return {"scale": 1.0, "msaa": Viewport.MSAA_4X, "fxaa": false, "shadows": 4096, "soft_shadows": true,
		"particles": 1.0, "grass": 1.0, "glow": true, "ssao": true, "dof": true, "volumetric": true,
		"cast_char_shadows": true}


func apply_graphics(vp: Viewport) -> void:
	if vp == null:
		return
	var p := profile()
	vp.scaling_3d_scale = p["scale"]
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.msaa_3d = p["msaa"]
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if p["fxaa"] else Viewport.SCREEN_SPACE_AA_DISABLED
	RenderingServer.directional_shadow_atlas_set_size(p["shadows"], true)


## Configura um Environment conforme o perfil (chamado pelas cenas 3D).
func configure_environment(env: Environment) -> void:
	if env == null:
		return
	var p := profile()
	env.glow_enabled = p["glow"]
	var is_fwd := RenderingServer.get_current_rendering_method() == "forward_plus"
	env.ssao_enabled = p["ssao"] and is_fwd
	env.volumetric_fog_enabled = p["volumetric"] and is_fwd


func reaction_multiplier() -> float:
	return reaction_window
