class_name LineageData
extends Resource
## Linhagem dentro de uma espécie (ex.: besouro-rinoceronte, besouro-veado...).

@export var id: StringName
@export var nome: String
@export_multiline var descricao: String
@export var bonus: StatBlock
@export var habilidades: Array[AbilityData] = []
@export var evolucoes: Array[EvolutionData] = []
@export var implementada: bool = false
