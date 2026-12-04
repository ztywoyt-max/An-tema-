class_name QuestData
extends Resource
## Missão com etapas sequenciais.

@export var id: StringName
@export var nome: String
@export_multiline var descricao: String
@export var etapas: PackedStringArray = []
@export var recompensa_xp: int = 0
@export var recompensa_seiva: int = 0
@export var recompensa_itens: Dictionary = {}
@export var principal: bool = true
