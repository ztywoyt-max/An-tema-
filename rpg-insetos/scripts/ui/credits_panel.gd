class_name CreditsPanel
extends ModalPanel
## Créditos e avisos sobre o estado da fatia vertical.


func _init() -> void:
	panel_size = Vector2(820, 560)


func _build() -> void:
	set_title("Créditos")
	var t := RichTextLabel.new()
	t.bbcode_enabled = true
	t.size_flags_vertical = Control.SIZE_EXPAND_FILL
	t.add_theme_font_override("normal_font", UIKit.font(UIKit.FONT_SERIF))
	t.add_theme_font_override("italics_font", UIKit.font(UIKit.FONT_ITALIC))
	t.add_theme_font_override("bold_font", UIKit.font(UIKit.FONT_TEXT_BOLD))
	t.add_theme_font_size_override("normal_font_size", 22)
	t.add_theme_font_size_override("bold_font_size", 22)
	t.add_theme_font_size_override("italics_font_size", 22)
	t.add_theme_color_override("default_color", UIKit.INK)
	t.text = """[b]Sob a Relva[/b] [i](título provisório)[/i] — fatia vertical do Bosque Âmbar.

[b]Direção, design, programação, arte procedural, áudio procedural e texto[/b]
Desenvolvido com Claude Code a partir do documento de visão do projeto.

[b]Motor[/b]  Godot Engine 4 (licença MIT).
[b]Fontes[/b]  Alegreya, Alegreya Sans e Alegreya SC (SIL Open Font License).

[b]Arte[/b]  Toda a arte desta versão é pintura procedural gerada pelas ferramentas em [i]tools/art[/i]
e deve ser tratada como [b]provisória[/b]: serve para validar escala, leitura, luz e animação
até a chegada da arte final ilustrada.

[b]Áudio[/b]  Efeitos, ambiências e músicas sintetizados por [i]tools/audio[/i] — também provisórios.

[i]Nome final, narrativa principal e antagonista continuam em aberto.[/i]"""
	body.add_child(t)
