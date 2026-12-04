class_name TouchControls
extends Control
## Controles de toque para Android/telas sensíveis: analógico virtual flutuante à esquerda e
## botões à direita (interagir, habilidade, correr, trocar líder, menu). Os botões disparam as
## mesmas ações do InputMap, então todo o jogo responde igual ao teclado e ao controle.

const STICK_RADIUS := 96.0

var vector: Vector2 = Vector2.ZERO
var _stick_index: int = -1
var _stick_center: Vector2
var _stick_pos: Vector2
var _buttons: Array = []   # [{action, center, radius, label, pressed_index}]
var _interact_label: String = "Interagir"
var _run_toggle: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = Settings.wants_touch_controls()
	resized.connect(_layout)
	_layout()


func _layout() -> void:
	var s := get_viewport_rect().size if is_inside_tree() else Vector2(1280, 720)
	_buttons = [
		{"action": "interagir", "center": Vector2(s.x - 150, s.y - 170), "radius": 64.0, "label": "Interagir", "idx": -1},
		{"action": "habilidade_campo", "center": Vector2(s.x - 290, s.y - 110), "radius": 50.0, "label": "Habilidade", "idx": -1},
		{"action": "correr", "center": Vector2(s.x - 110, s.y - 330), "radius": 44.0, "label": "Correr", "idx": -1, "toggle": true},
		{"action": "trocar_lider", "center": Vector2(s.x - 260, s.y - 260), "radius": 40.0, "label": "Líder", "idx": -1},
		{"action": "menu", "center": Vector2(s.x - 70, 70), "radius": 40.0, "label": "Menu", "idx": -1},
	]
	queue_redraw()


func set_interact_label(t: String) -> void:
	_interact_label = t if t != "" else "Interagir"
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			for b in _buttons:
				if event.position.distance_to(b["center"]) <= b["radius"] * 1.15:
					b["idx"] = event.index
					_press(b, true)
					get_viewport().set_input_as_handled()
					queue_redraw()
					return
			if event.position.x < get_viewport_rect().size.x * 0.45 and _stick_index < 0:
				_stick_index = event.index
				_stick_center = event.position
				_stick_pos = event.position
				get_viewport().set_input_as_handled()
				queue_redraw()
		else:
			if event.index == _stick_index:
				_stick_index = -1
				vector = Vector2.ZERO
				queue_redraw()
			for b in _buttons:
				if b["idx"] == event.index:
					b["idx"] = -1
					_press(b, false)
					queue_redraw()
	elif event is InputEventScreenDrag and event.index == _stick_index:
		_stick_pos = event.position
		var d: Vector2 = _stick_pos - _stick_center
		if d.length() > STICK_RADIUS:
			_stick_center = _stick_pos - d.normalized() * STICK_RADIUS
			d = _stick_pos - _stick_center
		vector = d / STICK_RADIUS
		get_viewport().set_input_as_handled()
		queue_redraw()


func _press(b: Dictionary, down: bool) -> void:
	if b.get("toggle", false):
		if down:
			_run_toggle = not _run_toggle
			if _run_toggle:
				Input.action_press(b["action"])
			else:
				Input.action_release(b["action"])
		return
	var ev := InputEventAction.new()
	ev.action = b["action"]
	ev.pressed = down
	Input.parse_input_event(ev)


func _draw() -> void:
	var font := UIKit.font(UIKit.FONT_TEXT_BOLD)
	if _stick_index >= 0:
		draw_circle(_stick_center, STICK_RADIUS, Color(0.1, 0.06, 0.03, 0.35))
		draw_arc(_stick_center, STICK_RADIUS, 0, TAU, 48, Color(0.95, 0.75, 0.4, 0.55), 3.0, true)
		draw_circle(_stick_pos, 38.0, Color(0.9, 0.68, 0.3, 0.6))
	else:
		var hint := Vector2(170, get_viewport_rect().size.y - 170)
		draw_arc(hint, STICK_RADIUS * 0.8, 0, TAU, 48, Color(0.95, 0.75, 0.4, 0.22), 2.0, true)
	for b in _buttons:
		var on: bool = b["idx"] >= 0 or (b.get("toggle", false) and _run_toggle)
		var c: Vector2 = b["center"]
		var r: float = b["radius"]
		draw_circle(c, r, Color(0.16, 0.09, 0.04, 0.62) if not on else Color(0.55, 0.33, 0.1, 0.8))
		draw_arc(c, r, 0, TAU, 40, Color(0.95, 0.72, 0.36, 0.85), 3.0, true)
		var label: String = _interact_label if b["action"] == "interagir" else b["label"]
		var fs := 18 if r > 45.0 else 15
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
		draw_string(font, c + Vector2(-w * 0.5, fs * 0.35), label, HORIZONTAL_ALIGNMENT_CENTER, -1, fs, Color(1, 0.95, 0.85))
