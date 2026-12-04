extends SceneTree
## Gera resources/ui/theme_bosque.tres a partir do UIKit (uso: godot --headless -s tools/godot/gerar_tema.gd).

func _init() -> void:
	var th: Theme = UIKit.build_theme()
	var err := ResourceSaver.save(th, "res://resources/ui/theme_bosque.tres")
	print("Tema salvo: ", err == OK)
	quit()
