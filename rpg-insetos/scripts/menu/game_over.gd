extends Control
## Derrota: o grupo cai. Oferece recomeçar do último salvamento (automático ou manual) ou voltar ao menu.

func _ready() -> void:
	get_tree().paused = false
	AudioDirector.set_state(&"derrota", 1.0)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.02, 0.02)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	add_child(v)
	var t := UIKit.label("O grupo caiu", 64, "title", Color("d9573f"))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var s := UIKit.label("Mas a relva guarda quem tenta de novo.", 26, "italic", UIKit.INK_DIM)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 30)
	v.add_child(sp)
	var first: Button = null
	if SaveSystem.any_save():
		first = _button(v, "Tentar de novo", _retry)
	var b := _button(v, "Menu principal", func(): SceneRouter.goto("res://scenes/menu/main_menu.tscn"))
	if first == null:
		first = b
	first.grab_focus()
	v.modulate.a = 0.0
	create_tween().tween_property(v, "modulate:a", 1.0, 1.4)


func _button(parent: Control, text: String, fn: Callable) -> Button:
	var b := Button.new()
	b.text = text
	UIKit.style_button(b, 26)
	b.custom_minimum_size = Vector2(320, 56)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(fn)
	parent.add_child(b)
	return b


func _retry() -> void:
	var slot := SaveSystem.latest_slot()
	if slot >= 0 and SaveSystem.load_game(slot):
		GameState.rest_party()
		SceneRouter.goto(GameState.location.get("scene", "res://scenes/world/bosque_ambar.tscn"))
