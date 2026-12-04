class_name SynergyData
extends Resource
## Ataque combinado entre duas espécies presentes no grupo ativo.

@export var id: StringName
@export var nome: String
@export_multiline var descricao: String
@export var especie_a: StringName
@export var especie_b: StringName
@export var habilidade: AbilityData
## Custo de energia de cada participante.
@export var custo_cada: int = 15
## Fração do próximo turno do parceiro consumida.
@export var atraso_parceiro: float = 0.5
@export var implementada: bool = true
