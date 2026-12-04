class_name StatBlock
extends Resource
## Bloco de atributos. Usado como base, crescimento por nível e bônus (equipamentos, evoluções).

const KEYS: Array[StringName] = [&"vitalidade", &"energia", &"forca", &"defesa", &"agilidade", &"precisao",
	&"resistencia", &"potencia", &"postura"]
const LABELS := {
	&"vitalidade": "Vitalidade", &"energia": "Energia", &"forca": "Força", &"defesa": "Defesa",
	&"agilidade": "Agilidade", &"precisao": "Precisão", &"resistencia": "Resistência",
	&"potencia": "Potência especial", &"postura": "Postura",
}

@export var vitalidade: float = 0.0
@export var energia: float = 0.0
@export var forca: float = 0.0
@export var defesa: float = 0.0
@export var agilidade: float = 0.0
@export var precisao: float = 0.0
@export var resistencia: float = 0.0
@export var potencia: float = 0.0
@export var postura: float = 0.0


static func make(values: Dictionary) -> StatBlock:
	var s := StatBlock.new()
	for k in values:
		s.set(k, float(values[k]))
	return s


func get_stat(key: StringName) -> float:
	return float(get(key))


func to_dict() -> Dictionary:
	var d := {}
	for k in KEYS:
		d[k] = get(k)
	return d


func added(other: StatBlock, mult: float = 1.0) -> StatBlock:
	var s := StatBlock.new()
	for k in KEYS:
		s.set(k, get_stat(k) + (other.get_stat(k) * mult if other else 0.0))
	return s


func is_empty() -> bool:
	for k in KEYS:
		if absf(get_stat(k)) > 0.0001:
			return false
	return true


func describe_bonus() -> String:
	var parts: PackedStringArray = []
	for k in KEYS:
		var v := get_stat(k)
		if absf(v) > 0.0001:
			parts.append("%s %s%d" % [LABELS[k], "+" if v > 0 else "", int(round(v))])
	return ", ".join(parts)
