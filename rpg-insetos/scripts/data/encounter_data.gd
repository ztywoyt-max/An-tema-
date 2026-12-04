class_name EncounterData
extends Resource
## Encontro de combate: inimigos, arena, música e condição de vitória.

enum Victory { DEFEAT_ALL, REPEL, SURVIVE, PROTECT, RESCUE }

@export var id: StringName
@export var nome: String
@export var inimigos: Array[EnemyData] = []
@export var arena: StringName = &"trilha"
@export var musica: StringName = &"combate"
@export var vitoria: Victory = Victory.DEFEAT_ALL
@export var turnos_sobreviver: int = 0
@export var pode_fugir: bool = true
@export var intro: StringName
@export var chefe: bool = false
@export_multiline var objetivo: String
