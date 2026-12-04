class_name AbilityData
extends Resource
## Habilidade configurável: custo, alvo, efeitos, recarga, animação, VFX, SFX, câmera e requisitos.

enum Target { ENEMY, ALL_ENEMIES, ALLY, ALL_ALLIES, SELF, RANDOM_ENEMIES, ALLY_DEAD }
enum DamageType { IMPACTO, CORTE, PERFURACAO, QUIMICA, LUZ, VIBRACAO, VENTO, NENHUM }
enum Stat { FORCA, POTENCIA }
enum Kind { BASIC, SKILL, RACIAL, SUPREME, COMBO, ITEM }

const TYPE_NAMES := ["Impacto", "Corte", "Perfuração", "Química", "Luz", "Vibração", "Vento", "—"]
const TYPE_COLORS := [Color("e0a35a"), Color("e8e0d0"), Color("c9b4e8"), Color("8fd16a"), Color("ffe58a"),
	Color("9ad1e8"), Color("bfe8d6"), Color("aaaaaa")]

@export var id: StringName
@export var nome: String
@export_multiline var descricao: String
@export var kind: Kind = Kind.SKILL
@export var target: Target = Target.ENEMY
@export var damage_type: DamageType = DamageType.IMPACTO
@export var stat: Stat = Stat.FORCA
## Poder (100 = dano igual ao atributo quando ataque e defesa se equivalem).
@export var power: float = 100.0
@export var hits: int = 1
@export var posture_power: float = 10.0
@export var accuracy: float = 1.0
@export var crit_bonus: float = 0.0
@export var energy_cost: int = 0
@export var resource_cost: int = 0
## Recurso exclusivo gerado ao usar (ex.: ataques básicos geram carga/pigmento).
@export var resource_gain: int = 0
@export var cooldown: int = 0
@export var effects: Array[EffectData] = []
## Atinge inimigos voando (golpes de solo não alcançam um chefe no ar).
@export var reaches_air: bool = false
@export var only_ground: bool = false
## Execução precisa: anel de tempo para bônus de dano.
@export var timed_bonus: bool = false
## Requisitos: padrão cromático ("aurora", "brasa", "veu", "miragem"), acúmulos mínimos, etc.
@export var require_pattern: StringName
@export var require_stacks: int = 0
@export var consumes_all_resource: bool = false
## Escala extra por unidade de recurso consumida (ex.: Contragolpe da carapaça).
@export var per_resource_power: float = 0.0
## Bônus contra alvos com postura quebrada ou vida baixa.
@export var execute_bonus: float = 0.0
@export var animation: StringName = &"attack"
@export var vfx: StringName
@export var sfx: StringName
@export var camera: StringName = &"skill"
## Se a ação aproxima o personagem do alvo (corpo a corpo).
@export var melee: bool = true
@export var icon: String = ""


func type_name() -> String:
	return TYPE_NAMES[damage_type]


func targets_enemies() -> bool:
	return target in [Target.ENEMY, Target.ALL_ENEMIES, Target.RANDOM_ENEMIES]


func is_area() -> bool:
	return target in [Target.ALL_ENEMIES, Target.ALL_ALLIES]
