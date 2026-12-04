class_name EffectData
extends Resource
## Efeito atômico de habilidades, itens e ações inimigas.

enum Kind { DAMAGE, HEAL, HEAL_PERCENT, APPLY_STATUS, REMOVE_STATUS, SHIELD, RESOURCE, ENERGY, TURN_DELAY,
	TURN_ADVANCE, POSTURE, REVIVE, CLEANSE, TAUNT, MARK, SUPREME_CHARGE }

@export var kind: Kind = Kind.DAMAGE
## Valor base (poder do dano, % de cura, pontos de escudo, quantidade de recurso, % de atraso...).
@export var value: float = 0.0
@export var status: StatusData
@export var duration: int = 0
@export_range(0.0, 1.0) var chance: float = 1.0
## Se verdadeiro, o efeito vai para quem usa a ação (ex.: ganho de recurso), não para o alvo.
@export var on_self: bool = false
## Aplica-se a todos os aliados de quem usa (ex.: cura em grupo vinda de um alvo único).
@export var to_all_allies: bool = false


static func make(k: Kind, v: float = 0.0, extra: Dictionary = {}) -> EffectData:
	var e := EffectData.new()
	e.kind = k
	e.value = v
	for key in extra:
		e.set(key, extra[key])
	return e
