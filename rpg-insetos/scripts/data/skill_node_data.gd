class_name SkillNodeData
extends Resource
## Nó da árvore de habilidades (comprado com Pontos de Muda).

@export var id: StringName
@export var nome: String
@export_multiline var descricao: String
@export var custo: int = 1
@export var requisitos: Array[StringName] = []
@export var bonus: StatBlock
@export var habilidade: AbilityData
## Passiva identificada por tag (tratada nas regras de combate).
@export var passiva: StringName
@export var posicao: Vector2 = Vector2.ZERO
