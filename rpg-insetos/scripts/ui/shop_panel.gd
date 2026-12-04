class_name ShopPanel
extends ModalPanel
## Loja de vila: compra com seiva cristalizada. O estoque vem da região (WorldRegion.shops).

var stock: Array = []
var _list: VBoxContainer
var _desc: Label
var _wallet: Label


func _build() -> void:
	set_title("Banca de Melina")
	_wallet = UIKit.label("", 22, "bold", UIKit.AMBER_LIGHT)
	body.add_child(_wallet)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)
	_desc = UIKit.label("", 20, "italic", UIKit.INK_DIM)
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size = Vector2(0, 60)
	body.add_child(_desc)
	_refresh()


func _refresh() -> void:
	_wallet.text = "Seiva: %d" % GameState.seiva
	ModalPanel.clear(_list)
	var first: Button = null
	for id in stock:
		var it := DB.item(StringName(id))
		if it == null:
			continue
		var b := Button.new()
		b.text = "%s   ·   %d seiva   (tem %d)" % [it.nome, it.preco, GameState.count_item(it.id)]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		UIKit.style_button(b, 22)
		b.disabled = GameState.seiva < it.preco
		b.pressed.connect(_buy.bind(it))
		b.focus_entered.connect(func(): _desc.text = it.descricao)
		b.mouse_entered.connect(func(): _desc.text = it.descricao)
		_list.add_child(b)
		if first == null and not b.disabled:
			first = b
	if first:
		first.grab_focus()


func _buy(it: ItemData) -> void:
	if GameState.seiva < it.preco:
		return
	GameState.add_seiva(-it.preco)
	GameState.add_item(it.id, 1)
	AudioDirector.play_sfx(&"compra", -3.0)
	_refresh()
