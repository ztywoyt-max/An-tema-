class_name Interactable
extends Node3D
## Ponto de interação da exploração (falar, abrir, pegar, quebrar, cortar, planar, descansar, examinar).
## A região encontra o mais próximo à frente do líder e mostra o aviso com o botão certo.

signal used(it: Interactable)

const VERBS := {
	&"falar": "Falar", &"abrir": "Abrir", &"pegar": "Pegar", &"quebrar": "Investida",
	&"cortar": "Cortar", &"planar": "Planar", &"descansar": "Descansar", &"examinar": "Examinar",
	&"atacar": "Golpear primeiro", &"entrar": "Entrar",
}

@export var kind: StringName = &"examinar"
@export var label_text: String = ""        # nome mostrado ("Anciã Ébano", "Baú de noz")
@export var radius: float = 2.0
@export var requires_ability: StringName = &""   # quebrar / cortar / planar
@export var enabled: bool = true
@export var once_flag: StringName = &""    # se definida e verdadeira, o ponto some
@export var height: float = 1.6            # altura do marcador

var data: Dictionary = {}                  # dados livres da região (diálogo, item, destino...)


func _ready() -> void:
	add_to_group(&"interagiveis")


func verb() -> String:
	return VERBS.get(kind, "Usar")


func available() -> bool:
	if not enabled or not visible:
		return false
	if once_flag != &"" and GameState.get_flag(once_flag, false):
		return false
	return true


## Texto do aviso; se a habilidade exigida falta no grupo, explica quem poderia ajudar.
func prompt() -> String:
	var t := verb()
	if label_text != "":
		t += " · " + label_text
	return t


func can_use() -> bool:
	return requires_ability == &"" or GameState.party_has_field_ability(requires_ability)


func missing_hint() -> String:
	match requires_ability:
		&"quebrar": return "Uma investida forte derrubaria isto (Besouro)."
		&"cortar": return "Lâminas afiadas abririam caminho (Louva-a-deus)."
		&"planar": return "Só planando para atravessar (Borboleta)."
	return "Ainda não é possível."


func use() -> void:
	used.emit(self)
