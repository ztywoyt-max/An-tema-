class_name SpeciesData
extends Resource
## Espécie jogável (ou prevista). Atributos, recurso exclusivo, linhagens, cultura e exploração.

@export var id: StringName
@export var nome: String
@export var nome_personagem: String
@export_multiline var descricao: String
@export_multiline var cultura: String
@export var papel: String
@export var jogavel: bool = false
@export var base: StatBlock
@export var crescimento: StatBlock
@export_group("Recurso exclusivo")
@export var recurso_id: StringName
@export var recurso_nome: String
@export_multiline var recurso_descricao: String
@export var recurso_max: int = 100
@export_group("Habilidades")
@export var ataque_basico: AbilityData
@export var habilidades_iniciais: Array[AbilityData] = []
@export var suprema: AbilityData
@export var arvore: Array[SkillNodeData] = []
@export var linhagens: Array[LineageData] = []
@export_group("Anatomia e equipamento")
@export var slots_equipamento: Array[StringName] = []
@export var anatomia_tags: Array[StringName] = []
@export var tags: Array[StringName] = []
@export_multiline var limitacoes: String
## Multiplicadores de dano recebido por tipo (AbilityData.DamageType -> float).
@export var afinidades: Dictionary = {}
@export_group("Exploração")
@export var exploracao_habilidade: StringName
@export var exploracao_nome: String
@export_multiline var exploracao_descricao: String
@export_group("Visual")
@export var rig_costas: String
@export var rig_frente: String
@export var familia_anim: String
@export var escala: float = 1.0
@export var cor_tema: Color = Color.WHITE
@export var retrato: String


func stats_at(level: int) -> StatBlock:
	return base.added(crescimento, float(level - 1))
