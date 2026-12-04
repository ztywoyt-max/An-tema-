class_name ItemData
extends Resource
## Item: consumível, equipamento adaptado à anatomia, material ou item-chave.

enum Kind { CONSUMIVEL, EQUIPAMENTO, MATERIAL, CHAVE }

@export var id: StringName
@export var nome: String
@export_multiline var descricao: String
@export var kind: Kind = Kind.CONSUMIVEL
@export var preco: int = 10
@export var icone: String = ""
@export var cor: Color = Color.WHITE
@export_group("Uso")
@export var efeitos: Array[EffectData] = []
@export var alvo: AbilityData.Target = AbilityData.Target.ALLY
@export var uso_em_campo: bool = false
@export_group("Equipamento")
@export var slot: StringName
## A espécie precisa ter ao menos uma destas marcas anatômicas (vazio = qualquer).
@export var anatomia_req: Array[StringName] = []
@export var bonus: StatBlock
@export var passiva: StringName
@export_multiline var passiva_descricao: String


func fits(species: SpeciesData) -> bool:
	if kind != Kind.EQUIPAMENTO:
		return false
	if not species.slots_equipamento.has(slot):
		return false
	if anatomia_req.is_empty():
		return true
	for t in anatomia_req:
		if species.anatomia_tags.has(t):
			return true
	return false
