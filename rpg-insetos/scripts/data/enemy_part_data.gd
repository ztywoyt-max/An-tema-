class_name EnemyPartData
extends Resource
## Parte atacável (ponto fraco) de um inimigo ou chefe.

@export var id: StringName
@export var nome: String
@export var vida: float = 100.0
@export var afinidades: Dictionary = {}
## Osso do rig onde a mira e os números aparecem.
@export var osso: String = ""
## Regra aplicada ao quebrar: "derrubar" (tira do ar), "cegar", "soltar" (liberta capturado), "desarmar".
@export var efeito_quebra: StringName
@export_multiline var descricao_quebra: String
## Dano repassado ao corpo principal (fração).
@export var repasse: float = 0.5
@export var so_no_ar: bool = false
@export var so_em_solo: bool = false
