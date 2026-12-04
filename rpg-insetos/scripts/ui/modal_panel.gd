class_name ModalPanel
extends Control
## Base para painéis sobrepostos (loja, salvar/carregar, confirmação): escurece o fundo, centraliza
## um painel de resina com título, fecha com Cancelar/Esc/B e emite `closed`.

signal closed

var title_text: String = ""
var panel_size: Vector2 = Vector2(760, 560)
var body: VBoxContainer
var _panel: PanelContainer
var _title: Label
var _closing: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.01, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UIKit.panel("resina", 24))
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = panel_size
	_panel.offset_left = -panel_size.x * 0.5
	_panel.offset_right = panel_size.x * 0.5
	_panel.offset_top = -panel_size.y * 0.5
	_panel.offset_bottom = panel_size.y * 0.5
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	_panel.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	_title = UIKit.label(title_text, 34, "title", UIKit.AMBER_LIGHT)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	var x := Button.new()
	x.text = "Fechar"
	UIKit.style_button(x, 20)
	x.pressed.connect(close)
	head.add_child(x)
	body = VBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	v.add_child(body)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.18)
	AudioDirector.play_sfx(&"ui_abrir", -6.0)
	_build()


func _build() -> void:
	pass


func set_title(t: String) -> void:
	title_text = t
	if _title:
		_title.text = t


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("cancelar") or event.is_action_pressed("menu"):
		close()
		get_viewport().set_input_as_handled()


func close() -> void:
	if _closing:
		return
	_closing = true
	AudioDirector.play_sfx(&"ui_cancelar", -6.0)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.14)
	await tw.finished
	closed.emit()
	queue_free()


static func clear(c: Node) -> void:
	for ch in c.get_children():
		ch.queue_free()
