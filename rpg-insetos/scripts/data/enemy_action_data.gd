class_name EnemyActionData
extends Resource
## Ação inimiga com telegrafia justa e janelas de reação (esquiva/aparar).

enum Target { SINGLE, ALL, RANDOM, CAPTURED, SELF }

@export var id: StringName
@export var nome: String
@export_multiline var descricao: String
@export var power: float = 100.0
@export var damage_type: AbilityData.DamageType = AbilityData.DamageType.IMPACTO
@export var stat: AbilityData.Stat = AbilityData.Stat.FORCA
@export var target: Target = Target.SINGLE
## Momentos dos impactos (s) a partir do início do golpe; cada um pede uma reação.
@export var hit_times: Array[float] = [0.6]
## Duração da antecipação visual/sonora antes do primeiro impacto.
@export var telegraph: float = 0.8
@export var parryable: bool = true
@export var dodgeable: bool = true
@export var posture_power: float = 10.0
@export var effects: Array[EffectData] = []
@export var phase_min: int = 1
@export var phase_max: int = 9
@export var weight: float = 1.0
@export var cooldown: int = 0
## Condição: "", "no_ar", "em_solo", "vida_baixa", "sem_captura", "com_captura", "aliados_feridos".
@export var condition: StringName
## Especial: "capturar", "devorar", "decolar", "pousar", "defender", "fortalecer".
@export var special: StringName
@export var animation: StringName = &"attack"
@export var vfx: StringName
@export var sfx: StringName
@export var cue_color: Color = Color(1.0, 0.85, 0.4)
@export var source_part: StringName
