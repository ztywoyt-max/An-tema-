class_name SaveSlotsPanel
extends ModalPanel
## Escolha de espaço para salvar ou carregar. Espaço 0 é o salvamento automático (só carregar).

enum Mode { SALVAR, CARREGAR }

signal loaded(slot: int)

var mode: Mode = Mode.SALVAR
var _list: VBoxContainer


func _build() -> void:
	set_title("Salvar jogo" if mode == Mode.SALVAR else "Carregar jogo")
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	body.add_child(_list)
	_refresh()


func _refresh() -> void:
	ModalPanel.clear(_list)
	var first: Button = null
	for slot in SaveSystem.SLOTS:
		if slot == 0 and mode == Mode.SALVAR:
			continue
		var info := SaveSystem.slot_info(slot)
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		UIKit.style_button(b, 21)
		b.custom_minimum_size = Vector2(0, 74)
		var nome := "Automático" if slot == 0 else "Espaço %d" % slot
		if info.is_empty():
			b.text = "%s   —   vazio" % nome
			b.disabled = mode == Mode.CARREGAR
		else:
			b.text = "%s   ·   %s   ·   nível %d   ·   %s\n%s" % [nome, _zone_name(String(info.get("zone", ""))),
				int(info.get("level", 1)), _time(float(info.get("playtime", 0.0))), _date(int(info.get("saved_at", 0)))]
		b.pressed.connect(_pick.bind(slot))
		_list.add_child(b)
		if first == null and not b.disabled:
			first = b
	if first:
		first.grab_focus()


static func _zone_name(z: String) -> String:
	return {"vila": "Vila do Toco", "trilha": "Trilha das Raízes", "sombra": "Raízes Sombrias",
		"clareira": "Clareira do Sabiá", "bolsao": "Recanto escondido"}.get(z, "Bosque Âmbar")


static func _time(t: float) -> String:
	var m := int(t / 60.0)
	return "%dh%02d" % [m / 60, m % 60]


static func _date(unix: int) -> String:
	if unix <= 0:
		return ""
	var d := Time.get_datetime_dict_from_unix_time(unix)
	return "%02d/%02d/%04d %02d:%02d" % [d["day"], d["month"], d["year"], d["hour"], d["minute"]]


func _pick(slot: int) -> void:
	if mode == Mode.SALVAR:
		if SaveSystem.save_game(slot):
			AudioDirector.play_sfx(&"salvar", -3.0)
			Events.notify.emit("Jogo salvo no espaço %d." % slot, &"save")
		_refresh()
		close()
	else:
		if SaveSystem.load_game(slot):
			loaded.emit(slot)
			close()
