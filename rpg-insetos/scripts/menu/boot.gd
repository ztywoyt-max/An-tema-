extends Control
## Tela de abertura: aplica configurações, mostra a marca e segue para o menu principal.
## Argumento de desenvolvimento: --cena=<caminho> abre direto outra cena (testes e capturas).

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.05, 0.035)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(v)
	var t := UIKit.label("Sob a Relva", 72, "title", UIKit.AMBER_LIGHT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var s := UIKit.label("o mundo visto de seis patas", 24, "italic", UIKit.INK_DIM)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)
	v.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(v, "modulate:a", 1.0, 0.9)
	tw.tween_interval(1.1)
	tw.tween_property(v, "modulate:a", 0.0, 0.6)
	await tw.finished
	var target := Dev.arg("cena", "res://scenes/menu/main_menu.tscn")
	get_tree().change_scene_to_file(target)
