class_name AtmosphereProfile
extends Resource
## Perfil atmosférico de uma região/zona. Controla luz, névoa, céu e a adaptação cromática dos insetos.

@export var id: StringName
@export var nome: String
@export var paleta: PackedColorArray = []
@export_group("Luz")
@export var sol_cor: Color = Color(1.0, 0.85, 0.6)
@export var sol_energia: float = 1.2
@export var sol_rotacao: Vector3 = Vector3(-38, 35, 0)
@export var ambiente_cor: Color = Color(0.6, 0.5, 0.4)
@export var ambiente_energia: float = 0.6
@export var exposicao: float = 1.0
@export_group("Céu e névoa")
@export var ceu_topo: Color = Color(0.85, 0.7, 0.45)
@export var ceu_horizonte: Color = Color(0.95, 0.82, 0.55)
@export var nevoa_cor: Color = Color(0.85, 0.66, 0.38)
@export var nevoa_densidade: float = 0.012
@export var nevoa_altura: float = 0.0
@export var glow_intensidade: float = 0.8
@export_group("Adaptação cromática dos personagens")
@export var tom: Color = Color(1, 1, 1, 0)
@export var reflexo: Color = Color(1.0, 0.85, 0.45, 0.8)
@export var sombra: Color = Color(0.4, 0.25, 0.3, 0.7)
@export var recorte: Color = Color(1.0, 0.85, 0.55, 0.5)
@export var saturacao: float = 1.0
@export var contraste: float = 1.0
@export var umidade: float = 0.0
@export var temperatura: float = 0.0
@export var influencia_luz: float = 0.6
@export_group("Vida")
@export var particulas: StringName = &"polen"
@export var ambiencia: StringName = &"bosque"
@export var vento: Vector4 = Vector4(1, 0, 0.35, 1.2)
