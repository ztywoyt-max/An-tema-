extends Node
## Direção de áudio: música com transições entre estados, ambiências regionais e efeitos (2D e espaciais).

const MUSIC_DIR := "res://assets/audio/music/"
const SFX_DIR := "res://assets/audio/sfx/"
const AMB_DIR := "res://assets/audio/ambience/"

## Faixas que tocam uma vez (as demais e todas as ambiências repetem em laço).
const ONE_SHOT_TRACKS := [&"vitoria", &"derrota"]

## Estado -> faixa. Estados: menu, vila, exploracao, perigo, combate, chefe, vitoria, derrota.
var state_tracks := {
	&"menu": &"menu", &"vila": &"vila", &"exploracao": &"exploracao", &"perigo": &"perigo",
	&"combate": &"combate", &"chefe": &"chefe", &"vitoria": &"vitoria", &"derrota": &"derrota",
}

var _music: Array[AudioStreamPlayer] = []
var _active := 0
var _current_track: StringName
var _ambience: AudioStreamPlayer
var _current_amb: StringName
var _pool: Array[AudioStreamPlayer] = []
var _pool3d: Array[AudioStreamPlayer3D] = []
var _cache: Dictionary = {}
var _variants: Dictionary = {}
var _music_tween: Tween
var _state: StringName


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Musica"
		p.volume_db = -80.0
		add_child(p)
		_music.append(p)
	_ambience = AudioStreamPlayer.new()
	_ambience.bus = "Ambiente"
	add_child(_ambience)
	for i in 14:
		var s := AudioStreamPlayer.new()
		s.bus = "Efeitos"
		add_child(s)
		_pool.append(s)
	for i in 8:
		var s3 := AudioStreamPlayer3D.new()
		s3.bus = "Efeitos"
		s3.unit_size = 6.0
		s3.max_distance = 60.0
		s3.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		add_child(s3)
		_pool3d.append(s3)


func _notification(what: int) -> void:
	# Ao fechar o jogo, para tudo antes do servidor de áudio desligar (evita reprodução órfã).
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE:
		stop_all()


func stop_all() -> void:
	if _music_tween and _music_tween.is_valid():
		_music_tween.kill()
	for p in _music:
		p.stop()
		p.stream = null
	if _ambience:
		_ambience.stop()
		_ambience.stream = null
	for s in _pool:
		s.stop()
	for s3 in _pool3d:
		s3.stop()
	_current_track = &""
	_current_amb = &""


func _load(path: String) -> AudioStream:
	if _cache.has(path):
		return _cache[path]
	var s: AudioStream = null
	if ResourceLoader.exists(path):
		s = load(path)
	_cache[path] = s
	return s


func _set_loop(st: AudioStream, on: bool) -> void:
	if st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = on
	elif st is AudioStreamWAV:
		(st as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD if on else AudioStreamWAV.LOOP_DISABLED


func _sfx_stream(sfx_name: StringName) -> AudioStream:
	# variações: nome_1.ogg, nome_2.ogg ... ou nome.ogg
	if not _variants.has(sfx_name):
		var list: Array = []
		var base := SFX_DIR + String(sfx_name)
		if ResourceLoader.exists(base + ".ogg"):
			list.append(base + ".ogg")
		for i in range(1, 6):
			if ResourceLoader.exists("%s_%d.ogg" % [base, i]):
				list.append("%s_%d.ogg" % [base, i])
		_variants[sfx_name] = list
	var l: Array = _variants[sfx_name]
	if l.is_empty():
		return null
	return _load(l[randi() % l.size()])


func play_sfx(sfx_name: StringName, volume_db: float = 0.0, pitch_var: float = 0.06, pitch: float = 1.0) -> void:
	if sfx_name == &"":
		return
	var st := _sfx_stream(sfx_name)
	if st == null:
		return
	var p: AudioStreamPlayer = _pool[0]
	for c in _pool:
		if not c.playing:
			p = c
			break
	p.stream = st
	p.volume_db = volume_db
	p.pitch_scale = pitch * randf_range(1.0 - pitch_var, 1.0 + pitch_var)
	p.play()


func play_sfx_3d(sfx_name: StringName, pos: Vector3, volume_db: float = 0.0, pitch_var: float = 0.06) -> void:
	var st := _sfx_stream(sfx_name)
	if st == null:
		return
	var p: AudioStreamPlayer3D = _pool3d[0]
	for c in _pool3d:
		if not c.playing:
			p = c
			break
	p.stream = st
	p.volume_db = volume_db
	p.pitch_scale = randf_range(1.0 - pitch_var, 1.0 + pitch_var)
	p.global_position = pos
	p.play()


func set_state(state: StringName, fade: float = 1.6) -> void:
	_state = state
	play_music(state_tracks.get(state, state), fade)


func get_state() -> StringName:
	return _state


func play_music(track: StringName, fade: float = 1.6) -> void:
	if track == _current_track and _music[_active].playing:
		return
	var st := _load(MUSIC_DIR + String(track) + ".ogg")
	_set_loop(st, not (track in ONE_SHOT_TRACKS))
	_current_track = track
	var old := _music[_active]
	_active = 1 - _active
	var nw := _music[_active]
	if _music_tween:
		_music_tween.kill()
	_music_tween = create_tween().set_parallel(true)
	if st:
		nw.stream = st
		nw.volume_db = -40.0
		nw.play()
		_music_tween.tween_property(nw, "volume_db", 0.0, fade).set_trans(Tween.TRANS_SINE)
	if old.playing:
		_music_tween.tween_property(old, "volume_db", -60.0, fade).set_trans(Tween.TRANS_SINE)
		_music_tween.chain().tween_callback(old.stop)
	if not st and not old.playing:
		_music_tween.kill()


func stop_music(fade: float = 1.0) -> void:
	_current_track = &""
	var tw := create_tween().set_parallel(true)
	for p in _music:
		if p.playing:
			tw.tween_property(p, "volume_db", -60.0, fade)
	tw.chain().tween_callback(func():
		for p in _music:
			p.stop())


func play_ambience(amb: StringName, fade: float = 2.0) -> void:
	if amb == _current_amb:
		return
	_current_amb = amb
	var st := _load(AMB_DIR + String(amb) + ".ogg")
	_set_loop(st, true)
	var tw := create_tween()
	tw.tween_property(_ambience, "volume_db", -40.0, fade * 0.5)
	tw.tween_callback(func():
		_ambience.stream = st
		if st:
			_ambience.play())
	tw.tween_property(_ambience, "volume_db", -6.0, fade * 0.5)


func duck(db: float = -10.0, time: float = 0.6) -> void:
	var tw := create_tween()
	tw.tween_property(_music[_active], "volume_db", db, 0.15)
	tw.tween_interval(time)
	tw.tween_property(_music[_active], "volume_db", 0.0, 0.6)
