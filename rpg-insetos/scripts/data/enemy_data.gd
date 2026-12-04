class_name EnemyData
extends Resource
## Inimigo/criatura: anatomia (rig), comportamento, IA, partes, fases e espólios.

@export var id: StringName
@export var nome: String
@export_multiline var descricao: String
@export var categoria: StringName  # neutra, territorial, doméstica, predatória, parasitária, aquática, noturna
@export var classificacao: String  # ex.: "Inseto (Dermaptera)" / "Aracnídeo" — nunca classificar errado
@export var nivel: int = 1
@export var stats: StatBlock
@export var afinidades: Dictionary = {}
@export var postura_max: float = 100.0
@export var partes: Array[EnemyPartData] = []
@export var acoes: Array[EnemyActionData] = []
@export var xp: int = 20
@export var seiva: int = 10
@export var drops: Array[DropData] = []
@export var voa: bool = false
@export var chefe: bool = false
## Limiares de vida (fração) que iniciam novas fases: ex. [0.6, 0.25] -> fases 2 e 3.
@export var fases: Array[float] = []
@export_group("Visual")
@export var rig: String
@export var familia_anim: String
@export var escala: float = 1.0
@export_group("Exploração")
@export var comportamento: StringName = &"patrulha"
@export var velocidade_campo: float = 2.0
@export var raio_visao: float = 6.0
@export_multiline var dica_bestiario: String
