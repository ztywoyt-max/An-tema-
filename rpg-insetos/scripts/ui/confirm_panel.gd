class_name ConfirmPanel
extends ModalPanel
## Pergunta de sim/não. `answered` devolve true/false (fechar = não).

signal answered(yes: bool)

var question: String = ""
var yes_text: String = "Sim"
var no_text: String = "Não"
var _sent: bool = false


func _init() -> void:
	panel_size = Vector2(640, 300)


func _build() -> void:
	set_title("Confirmar")
	var l := UIKit.label(question, 22, "text", UIKit.INK)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(560, 0)
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(l)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 12)
	body.add_child(row)
	var n := Button.new()
	n.text = no_text
	UIKit.style_button(n, 22)
	n.pressed.connect(_answer.bind(false))
	row.add_child(n)
	var y := Button.new()
	y.text = yes_text
	UIKit.style_button(y, 22)
	y.pressed.connect(_answer.bind(true))
	row.add_child(y)
	n.grab_focus()


func _answer(v: bool) -> void:
	if _sent:
		return
	_sent = true
	answered.emit(v)
	close()


func close() -> void:
	if not _sent:
		_sent = true
		answered.emit(false)
	super.close()
