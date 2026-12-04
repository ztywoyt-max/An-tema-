class_name StatusData
extends Resource
## Condição temporária (veneno, seda, feromônio, guarda...).

@export var id: StringName
@export var nome: String
@export_multiline var descricao: String
@export var cor: Color = Color.WHITE
@export var positivo: bool = false
@export var duracao_padrao: int = 2
@export var max_acumulos: int = 1
## Dano por turno como fração da vitalidade máxima (por acúmulo).
@export var dano_por_turno: float = 0.0
## Cura por turno como fração da vitalidade máxima.
@export var cura_por_turno: float = 0.0
## Multiplicadores de atributos (ex.: {"agilidade": 0.7}).
@export var modificadores: Dictionary = {}
## Multiplicador de dano recebido (1 = neutro).
@export var dano_recebido: float = 1.0
## Multiplicador de dano causado.
@export var dano_causado: float = 1.0
@export var impede_acao: bool = false
@export_range(0.0, 1.0) var chance_erro: float = 0.0
@export var icone: String = ""
## Tag usada por sinergias e regras especiais ("seda", "veneno", "marcado", "provocando"...).
@export var tag: StringName
