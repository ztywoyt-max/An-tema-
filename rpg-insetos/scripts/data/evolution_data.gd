class_name EvolutionData
extends Resource
## Evolução biológica: muda atributos, habilidades e o corpo (variante visual do rig).

@export var id: StringName
@export var nome: String
@export_multiline var descricao: String
@export var nivel_req: int = 8
@export var item_req: StringName
@export var bonus: StatBlock
@export var habilidades_novas: Array[AbilityData] = []
## Nome da variante no rig.json (texturas trocadas: chifre maior, asas com caudas...).
@export var variante_visual: String = ""
## Metamorfose: a lagarta pode virar outra espécie.
@export var resultado_especie: StringName
@export_multiline var mudanca_fisica: String
