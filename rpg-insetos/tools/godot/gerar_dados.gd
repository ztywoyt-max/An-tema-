extends SceneTree
## Gera os dados do jogo (Resources .tres) em res://resources/data.
## Uso:  godot --headless --path . -s tools/godot/gerar_dados.gd
## Os .tres gerados podem ser editados no editor (Oficina) — rode de novo só para recriar do zero.

const ROOT := "res://resources/data"

var S := {}   # status por id
var A := {}   # habilidades por id
var E := {}   # inimigos por id
var count := 0


func _init() -> void:
	for cat in ["species", "abilities", "statuses", "enemies", "items", "encounters", "atmospheres", "synergies",
			"quests"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT.path_join(cat)))
	statuses()
	abilities()
	species()
	items()
	enemies()
	encounters()
	atmospheres()
	synergies()
	quests()
	print("[dados] %d recursos gerados." % count)
	quit()


# ------------------------------------------------------------------ utilidades
func save(res: Resource, cat: String) -> Resource:
	var path := ROOT.path_join(cat).path_join(String(res.id) + ".tres")
	var err := ResourceSaver.save(res, path)
	if err != OK:
		push_error("falha ao salvar %s (%d)" % [path, err])
	res.take_over_path(path)
	count += 1
	return res


func fill(res: Resource, props: Dictionary) -> Resource:
	for k in props:
		var v = props[k]
		if v is Array and res.get(k) is Array:
			var arr: Array = res.get(k)
			arr.clear()
			for x in v:
				arr.append(x)
		else:
			res.set(k, v)
	return res


func sb(d: Dictionary) -> StatBlock:
	return StatBlock.make(d)


func fx(kind: EffectData.Kind, value: float = 0.0, extra: Dictionary = {}) -> EffectData:
	return EffectData.make(kind, value, extra)


func st(id: String, dur: int = 0, chance: float = 1.0, extra: Dictionary = {}) -> EffectData:
	var e := fx(EffectData.Kind.APPLY_STATUS, 0.0, extra)
	e.status = S[id]
	e.duration = dur if dur > 0 else S[id].duracao_padrao
	e.chance = chance
	return e


# ------------------------------------------------------------------ condições
func statuses() -> void:
	var defs := [
		["veneno", "Veneno", "Perde vitalidade a cada turno. Acumula até 3 vezes.", "8fd16a", false, 3,
			{"max_acumulos": 3, "dano_por_turno": 0.05, "tag": &"veneno"}],
		["seda", "Enredado em seda", "Fios pegajosos reduzem a agilidade.", "e8e4d8", false, 2,
			{"modificadores": {"agilidade": 0.6}, "tag": &"seda"}],
		["cegueira", "Ofuscado", "Escamas e luz nos olhos: 35% de chance de errar.", "fff0a8", false, 2,
			{"chance_erro": 0.35, "tag": &"cegueira"}],
		["atordoado", "Atordoado", "Perde o próximo turno.", "f0c040", false, 1,
			{"impede_acao": true, "tag": &"atordoado"}],
		["marcado", "Marcado", "Recebe 25% a mais de dano.", "e06060", false, 3,
			{"dano_recebido": 1.25, "tag": &"marcado"}],
		["provocando", "Provocando", "Atrai os ataques inimigos.", "d0a060", true, 2, {"tag": &"provocando"}],
		["guarda", "Em guarda", "Recebe metade do dano até o próximo turno.", "a0c0e0", true, 1,
			{"dano_recebido": 0.5, "tag": &"guarda"}],
		["regeneracao", "Regeneração", "Recupera 7% da vitalidade por turno.", "9ae07a", true, 3,
			{"cura_por_turno": 0.07, "tag": &"regeneracao"}],
		["velado", "Velado", "Envolto em escamas cintilantes: ataques inimigos erram 20% das vezes.", "c8d8f0",
			true, 2, {"modificadores": {"agilidade": 1.25}, "tag": &"velado"}],
		["ilusao", "Iludido", "Vê miragens: 30% de chance de errar.", "d8a0e8", false, 2,
			{"chance_erro": 0.3, "tag": &"ilusao"}],
		["fortalecido", "Fortalecido", "Causa 25% a mais de dano.", "ff9a50", true, 3,
			{"dano_causado": 1.25, "tag": &"fortalecido"}],
		["enjoo", "Enjoado", "O cheiro químico reduz dano e precisão.", "a8b060", false, 2,
			{"dano_causado": 0.8, "modificadores": {"precisao": 0.85}, "tag": &"enjoo"}],
		["quebrado", "Postura quebrada", "Cambaleia: perde o turno e recebe 30% a mais de dano.", "ffd080", false,
			1, {"dano_recebido": 1.3, "impede_acao": true, "tag": &"quebrado"}],
		["capturado", "Capturado", "Preso nas garras. Não pode agir até ser libertado.", "c04040", false, 99,
			{"impede_acao": true, "tag": &"capturado"}],
		["espreita", "Espreitando", "O próximo ataque é crítico garantido.", "b8e0a0", true, 2,
			{"tag": &"espreita"}],
		["chamuscado", "Chamuscado", "Escamas em brasa queimam a cada turno.", "ff7040", false, 2,
			{"dano_por_turno": 0.04, "max_acumulos": 2, "tag": &"chamuscado"}],
		["desequilibrado", "Desequilibrado", "Rajadas de vento reduzem a agilidade.", "c0e0e8", false, 2,
			{"modificadores": {"agilidade": 0.75}, "tag": &"desequilibrado"}],
		["no_ar", "No ar", "Fora do alcance de golpes de solo.", "a0d0ff", true, 99, {"tag": &"no_ar"}],
	]
	for d in defs:
		var s := StatusData.new()
		s.id = StringName(d[0])
		s.nome = d[1]
		s.descricao = d[2]
		s.cor = Color(d[3])
		s.positivo = d[4]
		s.duracao_padrao = d[5]
		s.icone = d[0]
		fill(s, d[6])
		S[d[0]] = save(s, "statuses")


# ------------------------------------------------------------------ habilidades
func ab(id: String, nome: String, desc: String, props: Dictionary) -> AbilityData:
	var a := AbilityData.new()
	a.id = StringName(id)
	a.nome = nome
	a.descricao = desc
	a.icon = id
	fill(a, props)
	A[id] = save(a, "abilities")
	return A[id]


func abilities() -> void:
	var T := AbilityData.Target
	var D := AbilityData.DamageType
	var K := AbilityData.Kind
	var P := AbilityData.Stat
	var EK := EffectData.Kind

	# ---------------- Besouro (Carapaça)
	ab("besouro_basico", "Golpe de Chifre", "Cabeçada firme com o chifre. Gera 15 de Carapaça.",
		{"kind": K.BASIC, "damage_type": D.IMPACTO, "power": 100, "posture_power": 16, "resource_gain": 15,
		"reaches_air": true, "animation": &"attack", "camera": &"attack", "vfx": &"impacto", "sfx": &"golpe_chifre"})
	ab("investida_chifre", "Investida do Chifre",
		"Agacha e explode para a frente. Grande dano de postura. Não alcança alvos no ar. Aperte no momento certo para bônus.",
		{"damage_type": D.IMPACTO, "power": 175, "posture_power": 42, "energy_cost": 12, "only_ground": true,
		"timed_bonus": true, "resource_gain": 10, "animation": &"skill", "vfx": &"impacto_terra",
		"sfx": &"investida"})
	ab("muralha_quitina", "Muralha de Quitina",
		"Fecha a carapaça e provoca os inimigos. O grupo recebe um escudo que cresce com a Defesa de Tarumã.",
		{"target": T.ALL_ALLIES, "damage_type": D.NENHUM, "power": 0, "energy_cost": 14, "melee": false,
		"resource_gain": 25, "animation": &"defend", "camera": &"self", "vfx": &"escudo", "sfx": &"muralha",
		"effects": [fx(EK.SHIELD, 14), st("provocando", 2, 1.0, {"on_self": true})]})
	ab("contragolpe_carapaca", "Contragolpe Blindado",
		"Descarrega toda a Carapaça acumulada num golpe. +1,6 de poder por ponto consumido (mínimo 40).",
		{"damage_type": D.IMPACTO, "power": 90, "posture_power": 30, "energy_cost": 8, "resource_cost": 40,
		"consumes_all_resource": true, "per_resource_power": 1.6, "reaches_air": true, "animation": &"fury",
		"vfx": &"impacto", "sfx": &"contragolpe"})
	ab("estalo_elitros", "Estalo dos Élitros",
		"Bate os élitros com violência: onda de vibração que atrasa todos os inimigos.",
		{"target": T.ALL_ENEMIES, "damage_type": D.VIBRACAO, "stat": P.POTENCIA, "power": 70, "posture_power": 24,
		"energy_cost": 16, "melee": false, "reaches_air": true, "animation": &"fury", "vfx": &"onda", "sfx": &"estalo",
		"effects": [fx(EK.TURN_DELAY, 0.18)]})
	ab("terremoto_rinoceronte", "Terremoto do Rinoceronte",
		"SUPREMA. Tarumã ergue o mundo com o chifre e o devolve ao chão. Atinge todos os inimigos em solo e os atrasa.",
		{"kind": K.SUPREME, "target": T.ALL_ENEMIES, "damage_type": D.IMPACTO, "power": 230, "posture_power": 85,
		"only_ground": true, "animation": &"fury", "camera": &"supreme", "vfx": &"terremoto", "sfx": &"terremoto",
		"effects": [fx(EK.TURN_DELAY, 0.3)]})
	ab("ariete_coroado", "Aríete Coroado",
		"(Evolução) O chifre coroado golpeia com dentes de quitina: pode atordoar.",
		{"damage_type": D.IMPACTO, "power": 240, "posture_power": 70, "energy_cost": 22, "resource_gain": 10,
		"animation": &"skill", "vfx": &"impacto_terra", "sfx": &"investida", "effects": [st("atordoado", 1, 0.35)]})

	# ---------------- Borboleta (Cromatismo)
	ab("borboleta_basico", "Rajada de Escamas", "Bate as asas e lança escamas afiadas. Gera 20 de Pigmento.",
		{"kind": K.BASIC, "damage_type": D.VENTO, "stat": P.POTENCIA, "power": 95, "posture_power": 10,
		"resource_gain": 20, "reaches_air": true, "melee": false, "animation": &"attack", "camera": &"attack",
		"vfx": &"escamas", "sfx": &"asas"})
	ab("trocar_padrao", "Muda de Padrão",
		"CROMATISMO. Reorganiza as escamas das asas. Não encerra o turno (uma vez por turno, 10 de Pigmento).",
		{"kind": K.RACIAL, "target": T.SELF, "damage_type": D.NENHUM, "power": 0, "resource_cost": 10,
		"melee": false, "animation": &"cast", "camera": &"self", "vfx": &"padrao", "sfx": &"padrao"})
	ab("po_escamas", "Pó de Escamas", "Nuvem de escamas nos olhos do alvo: ofusca (80%).",
		{"damage_type": D.VENTO, "stat": P.POTENCIA, "power": 60, "posture_power": 8, "energy_cost": 10,
		"reaches_air": true, "melee": false, "resource_gain": 10, "animation": &"cast", "vfx": &"po", "sfx": &"po",
		"effects": [st("cegueira", 2, 0.8)]})
	ab("lampejo_prismatico", "Lampejo Prismático", "A luz atravessa as escamas e se parte em mil cores contra todos os inimigos.",
		{"target": T.ALL_ENEMIES, "damage_type": D.LUZ, "stat": P.POTENCIA, "power": 105, "posture_power": 12,
		"energy_cost": 16, "reaches_air": true, "melee": false, "animation": &"cast", "vfx": &"prisma",
		"sfx": &"luz"})
	ab("brisa_aurora", "Brisa da Aurora", "(Padrão Aurora) Cura 22% da vitalidade do grupo e concede Regeneração.",
		{"target": T.ALL_ALLIES, "damage_type": D.NENHUM, "power": 0, "energy_cost": 18, "melee": false,
		"require_pattern": &"aurora", "animation": &"cast", "camera": &"party", "vfx": &"cura", "sfx": &"cura",
		"effects": [fx(EK.HEAL_PERCENT, 0.22), st("regeneracao", 2)]})
	ab("chama_escarlate", "Chama Escarlate", "(Padrão Brasa) Escamas incandescentes: grande dano de luz e Chamuscado.",
		{"damage_type": D.LUZ, "stat": P.POTENCIA, "power": 200, "posture_power": 20, "energy_cost": 16,
		"reaches_air": true, "melee": false, "require_pattern": &"brasa", "animation": &"cast", "vfx": &"brasa",
		"sfx": &"fogo", "effects": [st("chamuscado", 2, 1.0)]})
	ab("cortina_velada", "Cortina Velada", "(Padrão Véu) O grupo fica Velado e ganha um escudo leve.",
		{"target": T.ALL_ALLIES, "damage_type": D.NENHUM, "power": 0, "energy_cost": 14, "melee": false,
		"require_pattern": &"veu", "animation": &"cast", "camera": &"party", "vfx": &"veu", "sfx": &"veu",
		"effects": [st("velado", 2), fx(EK.SHIELD, 10)]})
	ab("danca_miragem", "Dança das Miragens", "(Padrão Miragem) Ilusões cercam os inimigos: podem ficar Iludidos (75%).",
		{"target": T.ALL_ENEMIES, "damage_type": D.LUZ, "stat": P.POTENCIA, "power": 60, "posture_power": 10,
		"energy_cost": 14, "reaches_air": true, "melee": false, "require_pattern": &"miragem",
		"animation": &"cast", "vfx": &"miragem", "sfx": &"miragem", "effects": [st("ilusao", 2, 0.75)]})
	ab("eclipse_mil_cores", "Eclipse de Mil Cores",
		"SUPREMA. As asas cobrem o céu. Dano de luz em todos e um efeito do padrão atual (Aurora cura, Brasa queima, Véu protege, Miragem ilude).",
		{"kind": K.SUPREME, "target": T.ALL_ENEMIES, "damage_type": D.LUZ, "stat": P.POTENCIA, "power": 210,
		"posture_power": 40, "reaches_air": true, "melee": false, "animation": &"cast", "camera": &"supreme",
		"vfx": &"eclipse", "sfx": &"eclipse"})
	ab("vendaval_escamas", "Vendaval de Escamas", "(Evolução) As caudas das asas cortam o ar: três rajadas em todos os inimigos.",
		{"target": T.ALL_ENEMIES, "damage_type": D.VENTO, "stat": P.POTENCIA, "power": 52, "hits": 3,
		"posture_power": 10, "energy_cost": 20, "reaches_air": true, "melee": false, "animation": &"cast",
		"vfx": &"escamas", "sfx": &"vendaval", "effects": [st("desequilibrado", 2, 0.5)]})

	# ---------------- Louva-a-deus (Postura de Caça)
	ab("louva_basico", "Corte Raptorial", "Dois cortes rápidos com as patas raptoriais. Gera 15 de Foco.",
		{"kind": K.BASIC, "damage_type": D.CORTE, "power": 55, "hits": 2, "posture_power": 9, "crit_bonus": 0.1,
		"resource_gain": 15, "reaches_air": true, "animation": &"attack", "camera": &"attack", "vfx": &"corte",
		"sfx": &"lamina"})
	ab("espreitar", "Postura de Caça",
		"Imobilidade absoluta. +40 de Foco, o próximo ataque é crítico garantido e Quina age mais cedo.",
		{"kind": K.RACIAL, "target": T.SELF, "damage_type": D.NENHUM, "power": 0, "energy_cost": 6,
		"resource_gain": 40, "melee": false, "animation": &"defend", "camera": &"self", "vfx": &"foco",
		"sfx": &"foco", "effects": [st("espreita", 2, 1.0, {"on_self": true}), fx(EK.TURN_ADVANCE, 0.35, {"on_self": true})]})
	ab("golpe_relampago", "Golpe Relâmpago",
		"Consome todo o Foco: +1,2 de poder por ponto. Mais forte contra alvos com postura quebrada ou feridos.",
		{"damage_type": D.CORTE, "power": 150, "posture_power": 22, "crit_bonus": 0.25, "execute_bonus": 0.5,
		"energy_cost": 12, "consumes_all_resource": true, "per_resource_power": 1.2, "reaches_air": true,
		"timed_bonus": true, "animation": &"skill", "vfx": &"corte_forte", "sfx": &"relampago"})
	ab("laminas_cruzadas", "Lâminas Cruzadas", "Três cortes cruzados que destroem a postura do alvo.",
		{"damage_type": D.CORTE, "power": 48, "hits": 3, "posture_power": 20, "energy_cost": 14, "reaches_air": true,
		"resource_gain": 10, "animation": &"skill", "vfx": &"corte", "sfx": &"lamina"})
	ab("marca_cacador", "Marca do Caçador", "Fere um ponto vital e Marca o alvo (+25% de dano recebido).",
		{"damage_type": D.PERFURACAO, "power": 40, "posture_power": 8, "energy_cost": 8, "reaches_air": true,
		"resource_gain": 10, "animation": &"attack", "vfx": &"marca", "sfx": &"lamina",
		"effects": [st("marcado", 3, 1.0)]})
	ab("bote_absoluto", "Bote Absoluto",
		"SUPREMA. Um único bote, rápido demais para ser visto. Crítico garantido; devastador contra alvos feridos.",
		{"kind": K.SUPREME, "damage_type": D.PERFURACAO, "power": 330, "posture_power": 80, "crit_bonus": 1.0,
		"execute_bonus": 1.0, "reaches_air": true, "animation": &"skill", "camera": &"supreme", "vfx": &"bote",
		"sfx": &"bote"})
	ab("florada_mortal", "Florada Mortal", "(Evolução) Pétalas-lâmina em todos os inimigos: Marca quem for atingido.",
		{"target": T.ALL_ENEMIES, "damage_type": D.CORTE, "power": 120, "posture_power": 18, "energy_cost": 20,
		"reaches_air": true, "animation": &"skill", "vfx": &"petalas", "sfx": &"lamina",
		"effects": [st("marcado", 2, 1.0)]})

	# ---------------- Sinergias (habilidades combinadas)
	ab("combo_bigorna_lamina", "Bigorna e Lâmina",
		"Tarumã prende o alvo com o chifre e Quina corta o ponto exposto. Dano de postura enorme e Marca.",
		{"kind": K.COMBO, "damage_type": D.CORTE, "power": 260, "posture_power": 95, "only_ground": false,
		"reaches_air": false, "animation": &"skill", "camera": &"combo", "vfx": &"combo_bigorna", "sfx": &"combo",
		"effects": [st("marcado", 3, 1.0)]})
	ab("combo_carapaca_prismatica", "Carapaça Prismática",
		"As escamas de Aurélia cobrem a carapaça de Tarumã e refletem luz sobre o grupo: escudo forte e Véu.",
		{"kind": K.COMBO, "target": T.ALL_ALLIES, "damage_type": D.NENHUM, "power": 0, "melee": false,
		"animation": &"cast", "camera": &"combo", "vfx": &"combo_prisma", "sfx": &"combo",
		"effects": [fx(EK.SHIELD, 30), st("velado", 2)]})
	ab("combo_laminas_ilusorias", "Dança das Lâminas Ilusórias",
		"Aurélia multiplica a imagem de Quina: quatro cortes em todos os inimigos, que podem ficar Iludidos.",
		{"kind": K.COMBO, "target": T.ALL_ENEMIES, "damage_type": D.CORTE, "power": 46, "hits": 4, "posture_power": 12,
		"reaches_air": true, "animation": &"skill", "camera": &"combo", "vfx": &"combo_ilusao", "sfx": &"combo",
		"effects": [st("ilusao", 2, 0.6)]})

	# ---------------- previstas (espécies ainda não jogáveis; usadas como referência de design)
	ab("combo_casulo_venenoso", "Casulo Venenoso", "(Prevista: Lagarta + Vespa) Seda envolve o alvo e o ferrão injeta veneno.",
		{"kind": K.COMBO, "damage_type": D.QUIMICA, "stat": P.POTENCIA, "power": 160,
		"effects": [st("seda", 2), st("veneno", 3)]})
	ab("combo_falange_quitina", "Falange de Quitina", "(Prevista: Formiga + Besouro) Muralha em formação: escudo e contra-ataque.",
		{"kind": K.COMBO, "target": T.ALL_ALLIES, "damage_type": D.NENHUM, "power": 0, "effects": [fx(EK.SHIELD, 35)]})
	ab("combo_farol_noturno", "Farol Noturno", "(Prevista: Vaga-lume + Mariposa) Luz atrai e cega todos os inimigos.",
		{"kind": K.COMBO, "target": T.ALL_ENEMIES, "damage_type": D.LUZ, "stat": P.POTENCIA, "power": 150,
		"effects": [st("cegueira", 2, 0.9)]})
	ab("combo_polinizacao_radiante", "Polinização Radiante", "(Prevista: Borboleta + Abelha) Pólen dourado cura e fortalece.",
		{"kind": K.COMBO, "target": T.ALL_ALLIES, "damage_type": D.NENHUM, "power": 0,
		"effects": [fx(EK.HEAL_PERCENT, 0.3), st("fortalecido", 2)]})
	ab("combo_caca_aerea", "Caça Aérea", "(Prevista: Libélula + Louva-a-deus) Agarra o alvo no ar e o entrega às lâminas.",
		{"kind": K.COMBO, "damage_type": D.CORTE, "power": 280, "reaches_air": true})
	ab("combo_tambor_guerra", "Tambor de Guerra", "(Prevista: Cigarra + Besouro) Ressonância na carapaça atordoa todos.",
		{"kind": K.COMBO, "target": T.ALL_ENEMIES, "damage_type": D.VIBRACAO, "stat": P.POTENCIA, "power": 140,
		"effects": [st("atordoado", 1, 0.4)]})


# ------------------------------------------------------------------ espécies
func node(id: String, nome: String, desc: String, custo: int, req: Array, pos: Vector2, extra: Dictionary) -> SkillNodeData:
	var n := SkillNodeData.new()
	n.id = StringName(id)
	n.nome = nome
	n.descricao = desc
	n.custo = custo
	for r in req:
		n.requisitos.append(StringName(r))
	n.posicao = pos
	fill(n, extra)
	return n


func evo(id: String, nome: String, desc: String, nivel: int, bonus: Dictionary, habs: Array, variante: String,
		mudanca: String) -> EvolutionData:
	var e := EvolutionData.new()
	e.id = StringName(id)
	e.nome = nome
	e.descricao = desc
	e.nivel_req = nivel
	e.bonus = sb(bonus)
	for h in habs:
		e.habilidades_novas.append(A[h])
	e.variante_visual = variante
	e.mudanca_fisica = mudanca
	return e


func lin(id: String, nome: String, desc: String, bonus: Dictionary, implementada: bool, evos: Array = []) -> LineageData:
	var l := LineageData.new()
	l.id = StringName(id)
	l.nome = nome
	l.descricao = desc
	l.bonus = sb(bonus)
	l.implementada = implementada
	for e in evos:
		l.evolucoes.append(e)
	return l


func sp(props: Dictionary) -> SpeciesData:
	var s := SpeciesData.new()
	fill(s, props)
	return save(s, "species")


func aff(d: Dictionary) -> Dictionary:
	var D := AbilityData.DamageType
	var out := {}
	for k in d:
		out[int(D[k])] = float(d[k])
	return out


func species() -> void:
	# ---------------- BESOURO
	sp({
		"id": &"besouro", "nome": "Besouro", "nome_personagem": "Tarumã", "jogavel": true, "papel": "Guardião / quebra-postura",
		"descricao": "Besouro-rinoceronte de carapaça esmeralda. Lento para começar, impossível de parar. Protege o grupo e quebra a postura de criaturas muito maiores.",
		"cultura": "Os besouros vivem em casas escavadas sob raízes antigas. Medem a honra pelas marcas na carapaça: cada arranhão é uma história contada nas noites de chuva. Falam pouco e cumprem tudo.",
		"base": sb({"vitalidade": 118, "energia": 40, "forca": 15, "defesa": 16, "agilidade": 8, "precisao": 10,
			"resistencia": 11, "potencia": 7, "postura": 70}),
		"crescimento": sb({"vitalidade": 12, "energia": 2.5, "forca": 1.6, "defesa": 1.6, "agilidade": 0.6,
			"precisao": 0.8, "resistencia": 1.1, "potencia": 0.6, "postura": 4}),
		"recurso_id": &"carapaca", "recurso_nome": "Carapaça",
		"recurso_descricao": "Acumula ao golpear, defender, aparar e ao ser atingido. Acima de 60, Tarumã recebe 15% menos dano. Alimenta o Contragolpe Blindado.",
		"recurso_max": 100,
		"ataque_basico": A["besouro_basico"],
		"habilidades_iniciais": [A["investida_chifre"], A["muralha_quitina"]],
		"suprema": A["terremoto_rinoceronte"],
		"arvore": [
			node("b_quitina_densa", "Quitina Densa", "Defesa +3.", 1, [], Vector2(0, 0), {"bonus": sb({"defesa": 3})}),
			node("b_contragolpe", "Contragolpe Blindado", "Aprende Contragolpe Blindado.", 1, ["b_quitina_densa"], Vector2(-1, 1),
				{"habilidade": A["contragolpe_carapaca"]}),
			node("b_carapaca_viva", "Carapaça Viva", "Ganha 10 de Carapaça no início de cada turno.", 1, ["b_quitina_densa"],
				Vector2(1, 1), {"passiva": &"carapaca_viva"}),
			node("b_chifre_afiado", "Chifre Afiado", "Força +3.", 1, [], Vector2(2, 0), {"bonus": sb({"forca": 3})}),
			node("b_peso_rinoceronte", "Peso do Rinoceronte", "+25% de dano de postura.", 2, ["b_chifre_afiado"], Vector2(2, 1),
				{"passiva": &"postura_pesada"}),
			node("b_raizes_firmes", "Raízes Firmes", "Vitalidade +25 e Postura +20.", 2, ["b_carapaca_viva"], Vector2(1, 2),
				{"bonus": sb({"vitalidade": 25, "postura": 20})}),
			node("b_estalo", "Estalo dos Élitros", "Aprende Estalo dos Élitros.", 2, ["b_contragolpe"], Vector2(-1, 2),
				{"habilidade": A["estalo_elitros"]}),
		],
		"linhagens": [
			lin("rinoceronte", "Besouro-rinoceronte", "Chifre torácico longo, força bruta e quebra de postura.",
				{"forca": 2, "postura": 10}, true, [
				evo("chifre_coroado", "Chifre Coroado", "O chifre cresce e ganha dentes de quitina.", 6,
					{"forca": 5, "defesa": 3, "postura": 25}, ["ariete_coroado"], "evo",
					"Chifre torácico 28% maior, com três dentes serrilhados; pronto para o Aríete Coroado.")]),
			lin("veado", "Besouro-veado", "Mandíbulas em pinça: agarra e imobiliza. (Prevista)", {"precisao": 3}, false),
			lin("bombardeiro", "Besouro-bombardeiro", "Jato químico fervente pelo abdômen. (Prevista)", {"potencia": 4}, false),
			lin("joia", "Besouro-joia", "Élitros metálicos que refletem luz e magia. (Prevista)", {"resistencia": 4}, false),
			lin("rolador", "Besouro-rolador", "Rola esferas maiores que si: terreno e defesa. (Prevista)", {"vitalidade": 20}, false),
		],
		"slots_equipamento": [&"cabeca", &"dorso", &"membros", &"amuleto"],
		"anatomia_tags": [&"chifre", &"elitros", &"antenas", &"tarsos_robustos", &"mandibulas"],
		"tags": [&"solo", &"blindado"],
		"limitacoes": "Lento: age menos vezes. Habilidades de solo não alcançam inimigos no ar. Pouca Potência especial.",
		"afinidades": aff({"IMPACTO": 0.8, "CORTE": 0.85, "QUIMICA": 1.15, "VIBRACAO": 1.2}),
		"exploracao_habilidade": &"quebrar", "exploracao_nome": "Investida",
		"exploracao_descricao": "Derruba cascas, gravetos e paredes de terra que bloqueiam passagens.",
		"rig_costas": "res://assets/art/characters/besouro/costas", "familia_anim": "besouro", "escala": 1.0,
		"cor_tema": Color("5fbf6a"), "retrato": "besouro",
	})
	# ---------------- BORBOLETA
	sp({
		"id": &"borboleta", "nome": "Borboleta", "nome_personagem": "Aurélia", "jogavel": true, "papel": "Suporte / dano de luz",
		"descricao": "Borboleta de asas que mudam de padrão como quem muda de humor. Cura, protege, ilude e queima — conforme as cores que escolhe vestir.",
		"cultura": "As borboletas guardam a memória do povo em padrões de escamas: cada família tem um desenho, e cada desenho é uma canção. Passaram a infância como lagartas e não esquecem quem as protegeu.",
		"base": sb({"vitalidade": 82, "energia": 60, "forca": 7, "defesa": 8, "agilidade": 14, "precisao": 13,
			"resistencia": 14, "potencia": 16, "postura": 45}),
		"crescimento": sb({"vitalidade": 8, "energia": 3.5, "forca": 0.6, "defesa": 0.7, "agilidade": 1.2,
			"precisao": 1.0, "resistencia": 1.3, "potencia": 1.7, "postura": 2.5}),
		"recurso_id": &"pigmento", "recurso_nome": "Pigmento",
		"recurso_descricao": "Gerado ao atacar. Paga a Muda de Padrão. Cada padrão muda as habilidades e dá um efeito passivo: Aurora (cura o grupo), Brasa (+20% de dano e queimaduras), Véu (protege o grupo), Miragem (ilude os inimigos).",
		"recurso_max": 100,
		"ataque_basico": A["borboleta_basico"],
		"habilidades_iniciais": [A["trocar_padrao"], A["po_escamas"], A["lampejo_prismatico"], A["brisa_aurora"],
			A["chama_escarlate"]],
		"suprema": A["eclipse_mil_cores"],
		"arvore": [
			node("br_escamas_refinadas", "Escamas Refinadas", "Potência especial +3.", 1, [], Vector2(0, 0),
				{"bonus": sb({"potencia": 3})}),
			node("br_padrao_veu", "Padrão: Véu", "Desbloqueia o padrão Véu e a Cortina Velada.", 1, ["br_escamas_refinadas"],
				Vector2(-1, 1), {"passiva": &"padrao_veu", "habilidade": A["cortina_velada"]}),
			node("br_padrao_miragem", "Padrão: Miragem", "Desbloqueia o padrão Miragem e a Dança das Miragens.", 2,
				["br_padrao_veu"], Vector2(-1, 2), {"passiva": &"padrao_miragem", "habilidade": A["danca_miragem"]}),
			node("br_pigmento", "Pigmento Abundante", "+50% de Pigmento gerado.", 1, ["br_escamas_refinadas"], Vector2(1, 1),
				{"passiva": &"pigmento_extra"}),
			node("br_voo_leve", "Voo Leve", "Agilidade +3.", 1, [], Vector2(2, 0), {"bonus": sb({"agilidade": 3})}),
			node("br_nectar_interior", "Néctar Interior", "Energia +15.", 1, ["br_voo_leve"], Vector2(2, 1),
				{"bonus": sb({"energia": 15})}),
			node("br_polinizacao", "Polinização", "A cura passiva da Aurora sobe de 4% para 7%.", 2, ["br_pigmento"],
				Vector2(1, 2), {"passiva": &"aurora_forte"}),
		],
		"linhagens": [
			lin("heliconia", "Linhagem Helicônia", "Asas longas, voo paciente e escamas de pigmento denso.",
				{"potencia": 2, "energia": 5}, true, [
				evo("rabo_andorinha", "Asas de Rabo-de-Andorinha", "As asas posteriores ganham caudas longas.", 6,
					{"agilidade": 4, "potencia": 4}, ["vendaval_escamas"], "evo",
					"Asas posteriores com caudas de andorinha e bordas recortadas; voo mais rápido e cortante.")]),
			lin("morpho", "Linhagem Morpho", "Azul estrutural que desvia luz. (Prevista)", {"resistencia": 4}, false),
			lin("coruja", "Linhagem Olho-de-coruja", "Ocelos gigantes que assustam predadores. (Prevista)", {"defesa": 3}, false),
		],
		"slots_equipamento": [&"cabeca", &"dorso", &"amuleto"],
		"anatomia_tags": [&"asas_escamadas", &"antenas", &"proboscide"],
		"tags": [&"voadora", &"luz"],
		"limitacoes": "Frágil: pouca Defesa e Vitalidade. Patas delicadas não usam equipamentos de membros. Os padrões avançados exigem treino (árvore).",
		"afinidades": aff({"VENTO": 1.25, "QUIMICA": 1.1, "LUZ": 0.75}),
		"exploracao_habilidade": &"planar", "exploracao_nome": "Planar",
		"exploracao_descricao": "Atravessa vãos planando e alcança flores e galhos altos.",
		"rig_costas": "res://assets/art/characters/borboleta/costas", "familia_anim": "borboleta", "escala": 1.0,
		"cor_tema": Color("f0a040"), "retrato": "borboleta",
	})
	# ---------------- LOUVA-A-DEUS
	sp({
		"id": &"louva_deus", "nome": "Louva-a-deus", "nome_personagem": "Quina", "jogavel": true, "papel": "Caçadora / dano crítico",
		"descricao": "Louva-a-deus cor de marfim e celadon, com acentos rosados. Espera, mede, e então corta. Ninguém a vê se mover — só depois.",
		"cultura": "Os louva-a-deus vivem sozinhos e se encontram uma vez por estação para trocar histórias de caça em silêncio. Para eles, paciência é a forma mais alta de coragem.",
		"base": sb({"vitalidade": 92, "energia": 48, "forca": 16, "defesa": 10, "agilidade": 15, "precisao": 16,
			"resistencia": 9, "potencia": 9, "postura": 55}),
		"crescimento": sb({"vitalidade": 9, "energia": 2.8, "forca": 1.7, "defesa": 0.9, "agilidade": 1.3,
			"precisao": 1.4, "resistencia": 0.9, "potencia": 0.8, "postura": 3}),
		"recurso_id": &"foco", "recurso_nome": "Foco de Caça",
		"recurso_descricao": "Sobe ao atacar, ao Espreitar e ao aparar golpes. O Golpe Relâmpago consome todo o Foco para um golpe proporcional.",
		"recurso_max": 100,
		"ataque_basico": A["louva_basico"],
		"habilidades_iniciais": [A["espreitar"], A["golpe_relampago"], A["laminas_cruzadas"]],
		"suprema": A["bote_absoluto"],
		"arvore": [
			node("l_fio_raptorial", "Fio Raptorial", "Força +3.", 1, [], Vector2(0, 0), {"bonus": sb({"forca": 3})}),
			node("l_contra_ataque", "Contra-ataque", "Aparar perfeitamente com 40+ de Foco desfere um contra-ataque.", 1,
				["l_fio_raptorial"], Vector2(-1, 1), {"passiva": &"contra_ataque_louva"}),
			node("l_marca", "Marca do Caçador", "Aprende Marca do Caçador.", 1, ["l_fio_raptorial"], Vector2(1, 1),
				{"habilidade": A["marca_cacador"]}),
			node("l_olhos_compostos", "Olhos Compostos", "Precisão +4 e +10% de crítico.", 1, [], Vector2(2, 0),
				{"bonus": sb({"precisao": 4}), "passiva": &"critico_extra"}),
			node("l_paciencia", "Paciência", "+15 de Foco no início de cada turno.", 2, ["l_contra_ataque"], Vector2(-1, 2),
				{"passiva": &"foco_paciencia"}),
			node("l_exoesqueleto_leve", "Exoesqueleto Leve", "Agilidade +3 e Vitalidade +12.", 1, ["l_olhos_compostos"],
				Vector2(2, 1), {"bonus": sb({"agilidade": 3, "vitalidade": 12})}),
			node("l_misericordia", "Golpe de Misericórdia", "+25% de dano contra alvos abaixo de 30% de vida.", 2,
				["l_marca"], Vector2(1, 2), {"passiva": &"execucao"}),
		],
		"linhagens": [
			lin("mantis", "Louva-a-deus comum", "Equilíbrio entre lâmina e paciência.", {"precisao": 2, "agilidade": 1}, true, [
				evo("louva_orquidea", "Louva-orquídea", "O corpo floresce em lobos de pétala.", 6,
					{"forca": 4, "agilidade": 3, "resistencia": 2}, ["florada_mortal"], "evo",
					"Tégminas com lobos ornamentais de pétala e tíbias raptoriais mais largas, com 11 dentes.")]),
			lin("folha_seca", "Louva-folha-seca", "Camuflagem perfeita: começa combates escondida. (Prevista)", {"agilidade": 3}, false),
			lin("espinho", "Louva-espinho", "Espinhos ao longo do corpo: devolve dano corpo a corpo. (Prevista)", {"defesa": 3}, false),
		],
		"slots_equipamento": [&"cabeca", &"dorso", &"membros", &"amuleto"],
		"anatomia_tags": [&"patas_raptoriais", &"tegminas", &"antenas", &"tarsos_robustos", &"olhos_compostos"],
		"tags": [&"solo", &"cacadora"],
		"limitacoes": "Defesa baixa e pouca Resistência. Precisa de Foco para atingir o potencial máximo.",
		"afinidades": aff({"QUIMICA": 1.2, "IMPACTO": 1.1, "CORTE": 0.9}),
		"exploracao_habilidade": &"cortar", "exploracao_nome": "Lâmina",
		"exploracao_descricao": "Corta capins, teias e cipós que fecham caminhos.",
		"rig_costas": "res://assets/art/characters/louva_deus/costas", "familia_anim": "louva", "escala": 1.0,
		"cor_tema": Color("c8e0a8"), "retrato": "louva_deus",
	})

	# ---------------- espécies previstas (arquitetura pronta, ainda não jogáveis)
	var previstas := [
		["formiga", "Formiga", "Feromônios", "Marca alvos e aliados com trilhas químicas que coordenam o grupo.",
			"Coordenação / controle", "Colônias imensas com castas; cada formiga fala pelo cheiro antes de falar pela boca.",
			"Sozinha é fraca: os feromônios dependem de aliados em campo.", "trilha", "Trilha de Feromônio",
			{"vitalidade": 90, "energia": 45, "forca": 13, "defesa": 13, "agilidade": 12, "precisao": 12, "resistencia": 10, "potencia": 10, "postura": 55},
			["Formiga-cortadeira", "Formiga-de-fogo", "Formiga-tecelã"]],
		["lagarta", "Lagarta", "Metamorfose", "Acumula Seda e, ao completar o casulo, pode se transformar em outra espécie.",
			"Resistência / transformação", "Nômades vagarosas que tecem pontes de seda entre galhos; respeitadas como 'as que ainda vão ser'.",
			"Lenta e de alcance curto antes da metamorfose.", "fiar", "Ponte de Seda",
			{"vitalidade": 110, "energia": 40, "forca": 9, "defesa": 12, "agilidade": 6, "precisao": 10, "resistencia": 13, "potencia": 11, "postura": 60},
			["Lagarta-de-fogo", "Mandarová", "Lagarta-mede-palmos"]],
		["abelha", "Abelha", "Néctar", "Converte Néctar em curas, bênçãos e ferroadas de sacrifício.",
			"Cura / sustento", "Comerciantes e curandeiras; as colmeias são cidades de cera com leis de mel.",
			"A ferroada máxima custa vitalidade própria.", "polinizar", "Polinizar",
			{"vitalidade": 85, "energia": 58, "forca": 10, "defesa": 10, "agilidade": 13, "precisao": 13, "resistencia": 13, "potencia": 14, "postura": 45},
			["Jataí", "Mamangava", "Uruçu"]],
		["mariposa", "Mariposa", "Fototropismo", "Fica mais forte perto de fontes de luz; drena luz dos inimigos.",
			"Controle / dano noturno", "Povo noturno e místico, guardião de lanternas e segredos.",
			"Enfraquece em locais muito escuros sem fontes de luz.", "atrair", "Atração",
			{"vitalidade": 80, "energia": 60, "forca": 7, "defesa": 9, "agilidade": 13, "precisao": 12, "resistencia": 15, "potencia": 16, "postura": 45},
			["Mariposa-atlas", "Mariposa-lua", "Esfinge"]],
		["libelula", "Libélula", "Impulso", "Acumula Impulso para agir várias vezes seguidas.",
			"Velocidade / caça aérea", "Patrulheiras dos lagos; vivem pouco no ar e muito na água, quando ninfas.",
			"Frágil e dependente de Impulso; perde força em ambientes fechados.", "voo_rasante", "Voo Rasante",
			{"vitalidade": 78, "energia": 48, "forca": 14, "defesa": 8, "agilidade": 20, "precisao": 16, "resistencia": 8, "potencia": 9, "postura": 40},
			["Libélula-imperador", "Donzelinha", "Libélula-rubi"]],
		["gafanhoto", "Gafanhoto", "Tensão", "Carrega Tensão nas patas traseiras para saltos devastadores.",
			"Mobilidade / dano explosivo", "Clãs migratórios, música de estridulação e uma memória coletiva de nuvens famintas.",
			"Ataques mais fortes exigem turnos de carga.", "saltar", "Salto",
			{"vitalidade": 95, "energia": 42, "forca": 16, "defesa": 11, "agilidade": 14, "precisao": 11, "resistencia": 9, "potencia": 8, "postura": 55},
			["Gafanhoto-migratório", "Esperança", "Gafanhoto-pintado"]],
		["vaga_lume", "Vaga-lume", "Luminescência", "Armazena Luz para curar, cegar e iluminar fraquezas.",
			"Suporte / revelação", "Pequenas comunidades que conversam em pulsos de luz; temem a noite sem estrelas.",
			"Luz forte revela também o próprio vaga-lume.", "iluminar", "Iluminar",
			{"vitalidade": 80, "energia": 55, "forca": 8, "defesa": 9, "agilidade": 12, "precisao": 13, "resistencia": 13, "potencia": 15, "postura": 42},
			["Photinus", "Pyrophorus (tec-tec)", "Lampyris"]],
		["vespa", "Vespa", "Toxicidade", "Acumula toxinas e as detona em alvos envenenados.",
			"Dano contínuo / execução", "Sociedades militares de papel mastigado; reputação temida, honra rígida.",
			"Pouca defesa; precisa preparar o veneno antes de detonar.", "ferroar", "Ferrão",
			{"vitalidade": 86, "energia": 48, "forca": 15, "defesa": 10, "agilidade": 15, "precisao": 14, "resistencia": 9, "potencia": 12, "postura": 48},
			["Marimbondo", "Vespa-caçadora", "Vespa-oleira"]],
		["cigarra", "Cigarra", "Ressonância", "Constrói Ressonância cantando; ondas que atordoam e fortalecem.",
			"Controle sonoro / bardo", "Passam anos sob a terra e cantam um verão inteiro; cada canção é um testamento.",
			"Ressonância cai se a cigarra for interrompida.", "cantar", "Canto",
			{"vitalidade": 92, "energia": 52, "forca": 10, "defesa": 12, "agilidade": 10, "precisao": 12, "resistencia": 12, "potencia": 14, "postura": 52},
			["Cigarra-do-cerrado", "Cigarra-verde", "Cigarra-periódica"]],
	]
	for d in previstas:
		var lins := []
		for i in d[10].size():
			lins.append(lin(d[0] + "_l%d" % i, d[10][i], "(Prevista)", {}, false))
		sp({"id": StringName(d[0]), "nome": d[1], "nome_personagem": "", "jogavel": false, "papel": d[4],
			"descricao": d[3], "cultura": d[5], "limitacoes": d[6], "recurso_id": StringName(d[2].to_lower()),
			"recurso_nome": d[2], "recurso_descricao": d[3], "base": sb(d[9]),
			"crescimento": sb({"vitalidade": 9, "energia": 3, "forca": 1.2, "defesa": 1.1, "agilidade": 1.0,
				"precisao": 1.0, "resistencia": 1.0, "potencia": 1.2, "postura": 3}),
			"exploracao_habilidade": StringName(d[7]), "exploracao_nome": d[8], "linhagens": lins})


# ------------------------------------------------------------------ itens
func item(props: Dictionary) -> ItemData:
	var it := ItemData.new()
	fill(it, props)
	if it.icone == "":
		it.icone = String(it.id)
	return save(it, "items")


func items() -> void:
	var EK := EffectData.Kind
	var T := AbilityData.Target
	var C := ItemData.Kind.CONSUMIVEL
	var Q := ItemData.Kind.EQUIPAMENTO
	var M := ItemData.Kind.MATERIAL
	var K := ItemData.Kind.CHAVE
	item({"id": &"gota_nectar", "nome": "Gota de Néctar", "descricao": "Recupera 60 de vitalidade.", "kind": C,
		"preco": 12, "cor": Color("f2c14e"), "uso_em_campo": true, "efeitos": [fx(EK.HEAL, 60)]})
	item({"id": &"seiva_concentrada", "nome": "Seiva Concentrada", "descricao": "Recupera 30 de energia.", "kind": C,
		"preco": 18, "cor": Color("c07a2a"), "uso_em_campo": true, "efeitos": [fx(EK.ENERGY, 30)]})
	item({"id": &"ambar_quente", "nome": "Âmbar Quente", "descricao": "Reanima um aliado caído com 40% da vitalidade.",
		"kind": C, "preco": 60, "cor": Color("e09030"), "alvo": T.ALLY_DEAD, "uso_em_campo": true,
		"efeitos": [fx(EK.REVIVE, 0.4)]})
	item({"id": &"polen_dourado", "nome": "Pólen Dourado", "descricao": "Remove condições negativas e concede Regeneração.",
		"kind": C, "preco": 26, "cor": Color("ffe070"), "uso_em_campo": false,
		"efeitos": [fx(EK.CLEANSE), st("regeneracao", 3)]})
	item({"id": &"orvalho_puro", "nome": "Orvalho Puro", "descricao": "Cura 30% da vitalidade de todo o grupo.",
		"kind": C, "preco": 40, "cor": Color("a8e0f0"), "alvo": T.ALL_ALLIES, "uso_em_campo": true,
		"efeitos": [fx(EK.HEAL_PERCENT, 0.3)]})
	# equipamentos adaptados à anatomia
	item({"id": &"capa_chifre_resina", "nome": "Capa de Resina para Chifre", "kind": Q, "slot": &"cabeca", "preco": 40,
		"descricao": "Resina endurecida moldada ao chifre torácico.", "anatomia_req": [&"chifre"],
		"bonus": sb({"forca": 3, "postura": 10}), "cor": Color("d08a3a")})
	item({"id": &"chifre_de_espinho", "nome": "Ponteira de Espinho", "kind": Q, "slot": &"cabeca", "preco": 140,
		"descricao": "Espinho de roseira encaixado na ponta do chifre. Aparar perfeitamente fere o atacante.",
		"anatomia_req": [&"chifre"], "bonus": sb({"forca": 6, "postura": 15}), "passiva": &"espinho",
		"passiva_descricao": "Aparar perfeito causa dano ao atacante.", "cor": Color("a85a3a")})
	item({"id": &"verniz_elitros", "nome": "Verniz de Élitros", "kind": Q, "slot": &"dorso", "preco": 40,
		"descricao": "Camada de cera de abelha que endurece os élitros.", "anatomia_req": [&"elitros"],
		"bonus": sb({"defesa": 3, "resistencia": 2}), "cor": Color("7ab070")})
	item({"id": &"elitros_de_ambar", "nome": "Élitros de Âmbar", "kind": Q, "slot": &"dorso", "preco": 160,
		"descricao": "Revestimento de âmbar fóssil. Pesado, quase indestrutível.", "anatomia_req": [&"elitros"],
		"bonus": sb({"defesa": 7, "vitalidade": 15, "agilidade": -1}), "cor": Color("e0a040")})
	item({"id": &"po_escamas_douradas", "nome": "Pó de Escamas Douradas", "kind": Q, "slot": &"dorso", "preco": 40,
		"descricao": "Escamas trocadas com borboletas mais velhas. Brilham ao sol.", "anatomia_req": [&"asas_escamadas"],
		"bonus": sb({"potencia": 3, "agilidade": 1}), "cor": Color("f0d070")})
	item({"id": &"escamas_de_brasa", "nome": "Escamas de Brasa", "kind": Q, "slot": &"dorso", "preco": 130,
		"descricao": "Escamas vermelhas que guardam calor. Reforçam o padrão Brasa.", "anatomia_req": [&"asas_escamadas"],
		"bonus": sb({"potencia": 6}), "passiva": &"brasa_viva", "passiva_descricao": "Padrão Brasa: +10% de dano adicional.",
		"cor": Color("e05a30")})
	item({"id": &"fio_lamina_quartzo", "nome": "Fio de Quartzo", "kind": Q, "slot": &"membros", "preco": 40,
		"descricao": "Lascas de quartzo coladas com seda nas tíbias raptoriais.", "anatomia_req": [&"patas_raptoriais"],
		"bonus": sb({"forca": 2, "precisao": 3}), "cor": Color("d8e8f0")})
	item({"id": &"lamina_de_obsidiana", "nome": "Lâminas de Obsidiana", "kind": Q, "slot": &"membros", "preco": 150,
		"descricao": "Obsidiana lascada, afiada a ponto de cortar luz.", "anatomia_req": [&"patas_raptoriais"],
		"bonus": sb({"forca": 6, "precisao": 2}), "passiva": &"critico_extra", "passiva_descricao": "+10% de chance de crítico.",
		"cor": Color("3a3040")})
	item({"id": &"tarsos_de_cera", "nome": "Tarsos de Cera", "kind": Q, "slot": &"membros", "preco": 60,
		"descricao": "Almofadas de cera para os tarsos: passos leves e firmes.", "anatomia_req": [&"tarsos_robustos"],
		"bonus": sb({"agilidade": 3, "postura": 8}), "cor": Color("f0e0a0")})
	item({"id": &"anel_seda_antenas", "nome": "Anéis de Seda", "kind": Q, "slot": &"cabeca", "preco": 70,
		"descricao": "Anéis de seda trançada nas antenas: sentidos mais aguçados.", "anatomia_req": [&"antenas"],
		"bonus": sb({"precisao": 3, "energia": 8}), "cor": Color("f4f0e0")})
	item({"id": &"amuleto_orvalho", "nome": "Amuleto de Orvalho", "kind": Q, "slot": &"amuleto", "preco": 90,
		"descricao": "Uma gota que nunca evapora. Recupera 3% de vitalidade no início de cada turno.",
		"bonus": sb({"resistencia": 3}), "passiva": &"orvalho", "passiva_descricao": "+3% de vitalidade por turno.",
		"cor": Color("a0d8e8")})
	item({"id": &"pingente_pena", "nome": "Pingente de Pena", "kind": Q, "slot": &"amuleto", "preco": 0,
		"descricao": "Feito com uma pena do Devorador. Quem o usa não teme o céu.",
		"bonus": sb({"vitalidade": 20, "agilidade": 2, "resistencia": 2}), "cor": Color("8a6a4a")})
	# materiais e itens-chave
	item({"id": &"quitina_partida", "nome": "Quitina Partida", "kind": M, "preco": 6, "cor": Color("806050"),
		"descricao": "Lasca de exoesqueleto. Ferreiros da vila pagam bem."})
	item({"id": &"seda_crua", "nome": "Seda Crua", "kind": M, "preco": 8, "cor": Color("f0ece0"),
		"descricao": "Fio de seda ainda pegajoso."})
	item({"id": &"glandula_fetida", "nome": "Glândula Fétida", "kind": M, "preco": 10, "cor": Color("90a050"),
		"descricao": "Cheiro insuportável. Usada em repelentes."})
	item({"id": &"gota_resina", "nome": "Gota de Resina", "kind": K, "preco": 0, "cor": Color("e8a030"),
		"descricao": "Resina fresca escorrida da casca. Melina precisa de três."})
	item({"id": &"pena_caida", "nome": "Pena Caída", "kind": K, "preco": 0, "cor": Color("8a6a4a"),
		"descricao": "Uma pena maior que uma casa. Ainda quente."})
	item({"id": &"pena_do_devorador", "nome": "Pena do Devorador", "kind": M, "preco": 0, "cor": Color("c06a30"),
		"descricao": "Arrancada em combate. A Anciã saberá o que fazer com ela."})


# ------------------------------------------------------------------ inimigos
func action(props: Dictionary) -> EnemyActionData:
	var a := EnemyActionData.new()
	fill(a, props)
	return a


func part(props: Dictionary) -> EnemyPartData:
	var p := EnemyPartData.new()
	fill(p, props)
	return p


func drop(id: String, chance: float, qtd: int = 1) -> DropData:
	var d := DropData.new()
	d.item = StringName(id)
	d.chance = chance
	d.quantidade = qtd
	return d


func enemy(props: Dictionary) -> EnemyData:
	var e := EnemyData.new()
	fill(e, props)
	E[String(e.id)] = save(e, "enemies")
	return e


func enemies() -> void:
	var D := AbilityData.DamageType
	var P := AbilityData.Stat
	var T := EnemyActionData.Target
	enemy({"id": &"tesourinha", "nome": "Tesourinha-do-tronco", "categoria": &"territorial",
		"classificacao": "Inseto (Dermaptera)", "nivel": 3,
		"descricao": "Guarda frestas de casca como se fossem castelos. Ergue as pinças do abdômen para intimidar — e não está blefando.",
		"stats": sb({"vitalidade": 190, "forca": 19, "defesa": 13, "agilidade": 11, "precisao": 11, "resistencia": 9,
			"potencia": 6, "postura": 60}),
		"afinidades": aff({"IMPACTO": 1.3, "CORTE": 0.8}), "postura_max": 60,
		"partes": [part({"id": &"forceps", "nome": "Fórceps", "vida": 45, "osso": "forceps", "efeito_quebra": &"desarmar",
			"descricao_quebra": "Sem as pinças, não pode usar a Pinça Dupla.", "repasse": 0.6})],
		"acoes": [
			action({"id": &"pinca_dupla", "nome": "Pinça Dupla", "descricao": "Duas pinçadas rápidas.", "power": 70,
				"damage_type": D.CORTE, "hit_times": [0.55, 0.95], "telegraph": 0.7, "posture_power": 12,
				"weight": 2.0, "animation": &"attack", "sfx": &"pinca", "vfx": &"corte", "source_part": &"forceps",
				"cue_color": Color(1, 0.8, 0.4)}),
			action({"id": &"investida_rasteira", "nome": "Investida Rasteira", "descricao": "Corre rente ao chão e colide.",
				"power": 105, "damage_type": D.IMPACTO, "hit_times": [0.7], "telegraph": 0.9, "posture_power": 18,
				"weight": 1.5, "animation": &"attack", "sfx": &"impacto", "vfx": &"impacto"}),
			action({"id": &"erguer_forceps", "nome": "Erguer Fórceps", "descricao": "Assume postura defensiva.",
				"target": T.SELF, "power": 0, "special": &"defender", "weight": 0.8, "cooldown": 2,
				"animation": &"defend", "sfx": &"guarda"}),
		],
		"xp": 26, "seiva": 9, "drops": [drop("quitina_partida", 0.6), drop("gota_nectar", 0.2)],
		"rig": "res://assets/art/enemies/tesourinha", "familia_anim": "tesourinha", "escala": 0.9,
		"comportamento": &"guarda", "velocidade_campo": 2.4, "raio_visao": 5.0,
		"dica_bestiario": "Fraca contra Impacto. Quebre o Fórceps para desarmá-la."})
	enemy({"id": &"mosca_ladra", "nome": "Mosca-ladra", "categoria": &"predatoria",
		"classificacao": "Inseto (Diptera, Asilidae)", "nivel": 4, "voa": true,
		"descricao": "Caçadora aérea de olhos enormes e barba eriçada. Agarra presas em pleno voo e injeta saliva que dissolve por dentro.",
		"stats": sb({"vitalidade": 170, "forca": 18, "defesa": 8, "agilidade": 19, "precisao": 16, "resistencia": 8,
			"potencia": 9, "postura": 40}),
		"afinidades": aff({"LUZ": 1.3, "VENTO": 1.25, "IMPACTO": 0.9}), "postura_max": 40,
		"acoes": [
			action({"id": &"mergulho_predador", "nome": "Mergulho Predador", "descricao": "Mergulha sobre a presa num piscar.",
				"power": 110, "damage_type": D.PERFURACAO, "hit_times": [0.45], "telegraph": 0.55, "posture_power": 14,
				"weight": 2.0, "animation": &"attack", "sfx": &"zumbido", "vfx": &"perfurar", "cue_color": Color(1, 0.6, 0.4)}),
			action({"id": &"proboscide", "nome": "Probóscide Ácida", "descricao": "Perfura e injeta saliva corrosiva.",
				"power": 70, "damage_type": D.QUIMICA, "stat": P.POTENCIA, "hit_times": [0.6], "telegraph": 0.8,
				"posture_power": 6, "weight": 1.4, "animation": &"skill", "sfx": &"acido", "vfx": &"veneno",
				"effects": [st("veneno", 3, 0.7)], "cue_color": Color(0.6, 1, 0.4)}),
			action({"id": &"zumbido_aturdidor", "nome": "Zumbido Aturdidor", "descricao": "Vibra as asas perto dos ouvidos de todos.",
				"target": T.ALL, "power": 40, "damage_type": D.VIBRACAO, "stat": P.POTENCIA, "hit_times": [0.7],
				"telegraph": 0.9, "parryable": false, "posture_power": 10, "weight": 0.8, "cooldown": 2,
				"animation": &"skill", "sfx": &"zumbido", "vfx": &"onda"}),
		],
		"xp": 30, "seiva": 11, "drops": [drop("seda_crua", 0.3), drop("seiva_concentrada", 0.2)],
		"rig": "res://assets/art/enemies/mosca_ladra", "familia_anim": "mosca", "escala": 0.85,
		"comportamento": &"cacador", "velocidade_campo": 3.6, "raio_visao": 7.5,
		"dica_bestiario": "Voa: golpes de solo não a alcançam. Fraca contra Luz e Vento."})
	enemy({"id": &"percevejo", "nome": "Percevejo-escudo", "categoria": &"defensiva",
		"classificacao": "Inseto (Hemiptera, Pentatomidae)", "nivel": 4,
		"descricao": "Um escudo vivo que anda devagar e espalha uma nuvem química capaz de derrubar quem respira perto.",
		"stats": sb({"vitalidade": 250, "forca": 16, "defesa": 19, "agilidade": 6, "precisao": 10, "resistencia": 12,
			"potencia": 14, "postura": 90}),
		"afinidades": aff({"CORTE": 1.3, "PERFURACAO": 1.2, "IMPACTO": 0.75, "QUIMICA": 0.5}), "postura_max": 90,
		"partes": [part({"id": &"glandula", "nome": "Glândula odorífera", "vida": 50, "osso": "thorax",
			"efeito_quebra": &"desarmar", "descricao_quebra": "Sem a glândula, não solta a Nuvem Fétida.", "repasse": 0.5})],
		"acoes": [
			action({"id": &"nuvem_fetida", "nome": "Nuvem Fétida", "descricao": "Uma nuvem química envolve todo o grupo.",
				"target": T.ALL, "power": 55, "damage_type": D.QUIMICA, "stat": P.POTENCIA, "hit_times": [0.8],
				"telegraph": 1.0, "parryable": false, "posture_power": 6, "weight": 1.6, "cooldown": 1,
				"animation": &"skill", "sfx": &"nuvem", "vfx": &"nuvem", "source_part": &"glandula",
				"effects": [st("enjoo", 2, 0.6)], "cue_color": Color(0.7, 0.9, 0.3)}),
			action({"id": &"investida_escudo", "nome": "Investida do Escudo", "descricao": "Avança com o escutelo à frente.",
				"power": 100, "damage_type": D.IMPACTO, "hit_times": [0.75], "telegraph": 1.0, "posture_power": 22,
				"weight": 1.5, "animation": &"attack", "sfx": &"impacto", "vfx": &"impacto"}),
			action({"id": &"escudo_blindado", "nome": "Escudo Blindado", "descricao": "Recolhe patas e antenas sob o escudo.",
				"target": T.SELF, "power": 0, "special": &"defender", "weight": 1.0, "cooldown": 2, "condition": &"vida_baixa",
				"animation": &"defend", "sfx": &"guarda"}),
		],
		"xp": 34, "seiva": 14, "drops": [drop("glandula_fetida", 0.5), drop("polen_dourado", 0.15)],
		"rig": "res://assets/art/enemies/percevejo", "familia_anim": "percevejo", "escala": 0.95,
		"comportamento": &"patrulha", "velocidade_campo": 1.4, "raio_visao": 4.5,
		"dica_bestiario": "Resistente a Impacto e Química. Use cortes e perfurações. Quebre a glândula."})
	# ---------------- CHEFE
	enemy({"id": &"devorador_do_ceu", "nome": "O Devorador do Céu", "categoria": &"predatoria",
		"classificacao": "Ave (Passeriformes, Turdidae) — inspirada no sabiá-laranjeira", "nivel": 7, "chefe": true,
		"descricao": "Para um inseto, um sabiá não é um pássaro: é o céu que desce com fome. Fez da clareira o seu território e da vila a sua despensa.",
		"stats": sb({"vitalidade": 1250, "forca": 22, "defesa": 15, "agilidade": 12, "precisao": 15, "resistencia": 13,
			"potencia": 18, "postura": 260}),
		"afinidades": aff({"PERFURACAO": 1.15, "LUZ": 1.1, "IMPACTO": 0.9}), "postura_max": 260, "fases": [0.6, 0.25],
		"partes": [
			part({"id": &"olho", "nome": "Olho", "vida": 150, "osso": "eye", "efeito_quebra": &"cegar",
				"descricao_quebra": "Ferido no olho: fica Ofuscado e erra mais.", "repasse": 0.8,
				"afinidades": aff({"PERFURACAO": 1.5, "LUZ": 1.4})}),
			part({"id": &"asas", "nome": "Asas", "vida": 220, "osso": "wing_r", "efeito_quebra": &"derrubar",
				"descricao_quebra": "Asas feridas: despenca do céu e fica atordoado.", "repasse": 0.5, "so_no_ar": true,
				"afinidades": aff({"CORTE": 1.4, "VENTO": 1.2})}),
			part({"id": &"garras", "nome": "Garras", "vida": 180, "osso": "leg_r", "efeito_quebra": &"soltar",
				"descricao_quebra": "Garras feridas: solta quem estiver capturado.", "repasse": 0.5,
				"afinidades": aff({"IMPACTO": 1.3})}),
		],
		"acoes": [
			action({"id": &"bicada_fulminante", "nome": "Bicada Fulminante", "descricao": "O bico desce como uma lança.",
				"power": 160, "damage_type": D.PERFURACAO, "hit_times": [0.58], "telegraph": 1.1, "posture_power": 30,
				"weight": 2.0, "phase_max": 2, "condition": &"em_solo", "animation": &"attack", "sfx": &"bicada",
				"vfx": &"perfurar", "source_part": &"olho", "cue_color": Color(1.0, 0.85, 0.3)}),
			action({"id": &"rajada_asas", "nome": "Rajada das Asas", "descricao": "Duas batidas de asa varrem o grupo.",
				"target": T.ALL, "power": 70, "damage_type": D.VENTO, "stat": P.POTENCIA, "hit_times": [0.62, 1.1],
				"telegraph": 1.0, "parryable": false, "posture_power": 14, "weight": 1.4, "cooldown": 1,
				"condition": &"em_solo", "animation": &"wing_gust", "sfx": &"rajada", "vfx": &"vento",
				"effects": [st("desequilibrado", 2, 0.5)], "cue_color": Color(0.7, 0.9, 1.0)}),
			action({"id": &"garras_descendentes", "nome": "Garras Descendentes",
				"descricao": "Agarra um inseto e o prende contra o chão.", "power": 90, "damage_type": D.CORTE,
				"hit_times": [0.6], "telegraph": 1.2, "posture_power": 20, "weight": 1.6, "phase_min": 2, "cooldown": 2,
				"condition": &"sem_captura", "special": &"capturar", "animation": &"talon", "sfx": &"garra",
				"vfx": &"corte", "source_part": &"garras", "cue_color": Color(1.0, 0.4, 0.3)}),
			action({"id": &"devorar", "nome": "Devorar", "descricao": "Ergue a presa capturada para engoli-la.",
				"target": T.CAPTURED, "power": 210, "damage_type": D.PERFURACAO, "hit_times": [0.58], "telegraph": 1.4,
				"parryable": false, "dodgeable": false, "weight": 5.0, "condition": &"com_captura", "special": &"devorar",
				"animation": &"attack", "sfx": &"devorar", "vfx": &"perfurar", "cue_color": Color(1.0, 0.2, 0.2)}),
			action({"id": &"decolar", "nome": "Decolar", "descricao": "Abre as asas e sobe ao céu.", "target": T.SELF,
				"power": 0, "special": &"decolar", "weight": 3.0, "phase_min": 2, "cooldown": 3, "condition": &"em_solo",
				"animation": &"takeoff", "sfx": &"decolar"}),
			action({"id": &"mergulho_do_ceu", "nome": "Mergulho do Céu", "descricao": "Despenca do alto sobre um inseto.",
				"power": 220, "damage_type": D.IMPACTO, "hit_times": [0.75], "telegraph": 1.5, "posture_power": 40,
				"weight": 2.0, "phase_min": 2, "condition": &"no_ar", "animation": &"dive", "sfx": &"mergulho",
				"vfx": &"impacto_terra", "cue_color": Color(1.0, 0.6, 0.2)}),
			action({"id": &"pousar", "nome": "Pousar", "descricao": "Volta ao chão.", "target": T.SELF, "power": 0,
				"special": &"pousar", "weight": 1.0, "phase_min": 2, "condition": &"no_ar", "animation": &"land",
				"sfx": &"pouso"}),
			action({"id": &"grito_territorial", "nome": "Grito Territorial",
				"descricao": "Um canto ensurdecedor que atordoa e enfurece.", "target": T.ALL, "power": 45,
				"damage_type": D.VIBRACAO, "stat": P.POTENCIA, "hit_times": [0.4], "telegraph": 1.0, "parryable": false,
				"posture_power": 20, "weight": 1.2, "phase_min": 3, "cooldown": 3, "special": &"fortalecer",
				"animation": &"roar", "sfx": &"grito", "vfx": &"onda", "effects": [st("atordoado", 1, 0.3)],
				"cue_color": Color(1.0, 0.5, 0.5)}),
		],
		"xp": 260, "seiva": 120, "drops": [drop("pena_do_devorador", 1.0), drop("ambar_quente", 1.0)],
		"rig": "res://assets/art/bosses/devorador", "familia_anim": "passaro", "escala": 1.0,
		"comportamento": &"chefe", "velocidade_campo": 0.0, "raio_visao": 0.0,
		"dica_bestiario": "Mire no Olho para ofuscá-lo, nas Asas (no ar) para derrubá-lo e nas Garras para soltar um aliado capturado. Não precisa morrer: basta expulsá-lo."})


# ------------------------------------------------------------------ encontros
func enc(props: Dictionary) -> EncounterData:
	var e := EncounterData.new()
	fill(e, props)
	return save(e, "encounters")


func encounters() -> void:
	var V := EncounterData.Victory
	enc({"id": &"enc_tesourinhas", "nome": "Guardas da Fresta", "inimigos": [E["tesourinha"], E["tesourinha"]],
		"arena": &"trilha", "objetivo": "Derrote as tesourinhas."})
	enc({"id": &"enc_mosca", "nome": "Sombra Zumbidora", "inimigos": [E["mosca_ladra"], E["tesourinha"]],
		"arena": &"trilha", "objetivo": "Derrote os inimigos."})
	enc({"id": &"enc_percevejo", "nome": "Escudo Fétido", "inimigos": [E["percevejo"], E["mosca_ladra"]],
		"arena": &"sombra", "objetivo": "Derrote os inimigos."})
	enc({"id": &"enc_emboscada", "nome": "Emboscada na Raiz",
		"inimigos": [E["tesourinha"], E["percevejo"], E["mosca_ladra"]], "arena": &"sombra",
		"objetivo": "Sobreviva à emboscada."})
	enc({"id": &"enc_devorador", "nome": "O Devorador do Céu", "inimigos": [E["devorador_do_ceu"]],
		"arena": &"clareira", "musica": &"chefe", "vitoria": V.REPEL, "pode_fugir": false, "chefe": true,
		"intro": &"devorador", "objetivo": "Expulse o Devorador da clareira. Proteja quem for capturado."})


# ------------------------------------------------------------------ atmosferas
func atmo(id: String, nome: String, pal: Array, props: Dictionary) -> void:
	var a := AtmosphereProfile.new()
	a.id = StringName(id)
	a.nome = nome
	var pc := PackedColorArray()
	for c in pal:
		pc.append(Color(c))
	a.paleta = pc
	fill(a, props)
	save(a, "atmospheres")


func atmospheres() -> void:
	var ambar := ["59402E", "9B703A", "D9B856", "E6D9A1", "78834A"]
	atmo("bosque_ambar", "Bosque Âmbar", ambar, {
		"sol_cor": Color(1.0, 0.82, 0.55), "sol_energia": 1.35, "sol_rotacao": Vector3(-34, 38, 0),
		"ambiente_cor": Color(0.62, 0.5, 0.34), "ambiente_energia": 0.55, "exposicao": 1.0,
		"ceu_topo": Color(0.78, 0.62, 0.36), "ceu_horizonte": Color(0.95, 0.86, 0.6),
		"nevoa_cor": Color(0.86, 0.7, 0.42), "nevoa_densidade": 0.011, "glow_intensidade": 0.9,
		"tom": Color(1.0, 0.9, 0.7, 0.08), "reflexo": Color(1.0, 0.82, 0.36, 0.85), "sombra": Color(0.36, 0.22, 0.28, 0.7),
		"recorte": Color(1.0, 0.86, 0.5, 0.6), "saturacao": 1.05, "contraste": 1.05, "temperatura": 0.25,
		"influencia_luz": 0.65, "particulas": &"polen", "ambiencia": &"bosque"})
	atmo("bosque_ambar_vila", "Vila do Toco", ambar, {
		"sol_cor": Color(1.0, 0.8, 0.52), "sol_energia": 1.2, "sol_rotacao": Vector3(-30, 50, 0),
		"ambiente_cor": Color(0.66, 0.5, 0.36), "ambiente_energia": 0.62, "ceu_topo": Color(0.8, 0.62, 0.38),
		"ceu_horizonte": Color(0.98, 0.86, 0.62), "nevoa_cor": Color(0.9, 0.72, 0.46), "nevoa_densidade": 0.012,
		"glow_intensidade": 1.0, "tom": Color(1.0, 0.86, 0.62, 0.1), "reflexo": Color(1.0, 0.78, 0.4, 0.8),
		"sombra": Color(0.4, 0.24, 0.26, 0.65), "recorte": Color(1.0, 0.82, 0.5, 0.6), "temperatura": 0.35,
		"influencia_luz": 0.65, "particulas": &"polen", "ambiencia": &"vila"})
	atmo("bosque_ambar_sombra", "Raízes Sombrias", ambar, {
		"sol_cor": Color(0.86, 0.9, 0.62), "sol_energia": 0.75, "sol_rotacao": Vector3(-50, 20, 0),
		"ambiente_cor": Color(0.34, 0.38, 0.28), "ambiente_energia": 0.7, "ceu_topo": Color(0.42, 0.44, 0.3),
		"ceu_horizonte": Color(0.62, 0.62, 0.42), "nevoa_cor": Color(0.42, 0.48, 0.32), "nevoa_densidade": 0.022,
		"glow_intensidade": 1.1, "tom": Color(0.82, 0.92, 0.7, 0.12), "reflexo": Color(0.72, 0.9, 0.5, 0.6),
		"sombra": Color(0.12, 0.16, 0.14, 0.75), "recorte": Color(0.8, 1.0, 0.6, 0.45), "saturacao": 0.95,
		"umidade": 0.4, "temperatura": -0.1, "influencia_luz": 0.6, "particulas": &"esporos", "ambiencia": &"sombra"})
	atmo("clareira_devorador", "Clareira do Sabiá", ambar, {
		"sol_cor": Color(1.0, 0.68, 0.4), "sol_energia": 1.55, "sol_rotacao": Vector3(-20, 62, 0),
		"ambiente_cor": Color(0.55, 0.38, 0.3), "ambiente_energia": 0.5, "ceu_topo": Color(0.62, 0.42, 0.3),
		"ceu_horizonte": Color(1.0, 0.72, 0.42), "nevoa_cor": Color(0.9, 0.6, 0.36), "nevoa_densidade": 0.015,
		"glow_intensidade": 1.25, "tom": Color(1.0, 0.75, 0.5, 0.1), "reflexo": Color(1.0, 0.68, 0.3, 0.9),
		"sombra": Color(0.28, 0.12, 0.2, 0.8), "recorte": Color(1.0, 0.7, 0.4, 0.75), "saturacao": 1.08,
		"contraste": 1.15, "temperatura": 0.4, "influencia_luz": 0.7, "particulas": &"penas", "ambiencia": &"clareira"})
	atmo("mata_carmesim", "Mata Carmesim", ["281E26", "582334", "9F3945", "D66B52", "EBA17B"], {
		"sol_cor": Color(1.0, 0.56, 0.45), "sol_energia": 1.1, "ambiente_cor": Color(0.5, 0.2, 0.25),
		"ceu_topo": Color(0.34, 0.12, 0.18), "ceu_horizonte": Color(0.84, 0.42, 0.32), "nevoa_cor": Color(0.62, 0.22, 0.25),
		"nevoa_densidade": 0.025, "glow_intensidade": 1.1, "tom": Color(1.0, 0.5, 0.45, 0.15),
		"reflexo": Color(1.0, 0.42, 0.34, 0.85), "sombra": Color(0.25, 0.06, 0.16, 0.8), "recorte": Color(1.0, 0.55, 0.45, 0.6),
		"saturacao": 1.1, "temperatura": 0.35, "particulas": &"cinzas", "ambiencia": &"carmesim"})
	atmo("profundezas_vidro", "Profundezas de Vidro", ["13263C", "24536D", "418F96", "80D6C3", "BCF2DD"], {
		"sol_cor": Color(0.5, 0.85, 0.95), "sol_energia": 0.5, "ambiente_cor": Color(0.15, 0.32, 0.42),
		"ambiente_energia": 0.8, "exposicao": 1.1, "ceu_topo": Color(0.05, 0.12, 0.2), "ceu_horizonte": Color(0.25, 0.55, 0.6),
		"nevoa_cor": Color(0.12, 0.3, 0.38), "nevoa_densidade": 0.04, "glow_intensidade": 1.4,
		"tom": Color(0.5, 0.9, 1.0, 0.15), "reflexo": Color(0.5, 0.95, 0.9, 0.9), "sombra": Color(0.04, 0.1, 0.24, 0.8),
		"recorte": Color(0.5, 1.0, 0.85, 0.7), "umidade": 0.6, "temperatura": -0.5, "influencia_luz": 0.75,
		"particulas": &"bioluminescencia", "ambiencia": &"caverna"})
	atmo("ruinas_gigantes", "Ruínas dos Gigantes", ["383839", "655B51", "A66B47", "B2A58D", "69877E"], {
		"sol_cor": Color(0.95, 0.88, 0.78), "sol_energia": 1.0, "ambiente_cor": Color(0.42, 0.42, 0.42),
		"ceu_topo": Color(0.5, 0.52, 0.54), "ceu_horizonte": Color(0.75, 0.72, 0.66), "nevoa_cor": Color(0.55, 0.53, 0.5),
		"nevoa_densidade": 0.02, "tom": Color(0.9, 0.9, 0.95, 0.1), "reflexo": Color(0.85, 0.7, 0.55, 0.6),
		"sombra": Color(0.18, 0.2, 0.24, 0.6), "recorte": Color(0.9, 0.85, 0.75, 0.5), "saturacao": 0.85,
		"particulas": &"poeira", "ambiencia": &"ruinas"})
	atmo("mar_orvalho", "Mar de Orvalho", ["254E44", "44836E", "82B694", "BCE0CC", "D8EBE3"], {
		"sol_cor": Color(0.92, 1.0, 0.95), "sol_energia": 1.1, "ambiente_cor": Color(0.35, 0.55, 0.48),
		"ceu_topo": Color(0.45, 0.72, 0.68), "ceu_horizonte": Color(0.85, 0.95, 0.9), "nevoa_cor": Color(0.7, 0.85, 0.8),
		"nevoa_densidade": 0.03, "tom": Color(0.75, 1.0, 0.9, 0.1), "reflexo": Color(0.7, 1.0, 0.85, 0.85),
		"sombra": Color(0.08, 0.22, 0.2, 0.7), "recorte": Color(0.85, 1.0, 0.92, 0.6), "umidade": 0.9,
		"temperatura": -0.2, "particulas": &"gotas", "ambiencia": &"agua"})
	atmo("extensao_ocre", "Extensão Ocre", ["654430", "AA7144", "C99454", "E7B975", "E9D4AD"], {
		"sol_cor": Color(1.0, 0.86, 0.6), "sol_energia": 1.6, "sol_rotacao": Vector3(-55, 30, 0),
		"ambiente_cor": Color(0.6, 0.45, 0.3), "ceu_topo": Color(0.8, 0.6, 0.38), "ceu_horizonte": Color(0.96, 0.86, 0.68),
		"nevoa_cor": Color(0.82, 0.62, 0.42), "nevoa_densidade": 0.015, "tom": Color(1.0, 0.8, 0.55, 0.12),
		"reflexo": Color(1.0, 0.75, 0.45, 0.8), "sombra": Color(0.36, 0.2, 0.14, 0.6), "recorte": Color(1.0, 0.85, 0.6, 0.55),
		"saturacao": 0.95, "temperatura": 0.6, "particulas": &"poeira", "ambiencia": &"deserto"})


# ------------------------------------------------------------------ sinergias
func synergies() -> void:
	var defs := [
		["bigorna_e_lamina", "besouro", "louva_deus", "combo_bigorna_lamina", true],
		["carapaca_prismatica", "besouro", "borboleta", "combo_carapaca_prismatica", true],
		["laminas_ilusorias", "borboleta", "louva_deus", "combo_laminas_ilusorias", true],
		["casulo_venenoso", "lagarta", "vespa", "combo_casulo_venenoso", false],
		["falange_quitina", "formiga", "besouro", "combo_falange_quitina", false],
		["farol_noturno", "vaga_lume", "mariposa", "combo_farol_noturno", false],
		["polinizacao_radiante", "borboleta", "abelha", "combo_polinizacao_radiante", false],
		["caca_aerea", "libelula", "louva_deus", "combo_caca_aerea", false],
		["tambor_de_guerra", "cigarra", "besouro", "combo_tambor_guerra", false],
	]
	for d in defs:
		var s := SynergyData.new()
		s.id = StringName(d[0])
		s.habilidade = A[d[3]]
		s.nome = s.habilidade.nome
		s.descricao = s.habilidade.descricao
		s.especie_a = StringName(d[1])
		s.especie_b = StringName(d[2])
		s.custo_cada = 15
		s.atraso_parceiro = 0.5
		s.implementada = d[4]
		save(s, "synergies")


# ------------------------------------------------------------------ missões
func quest(props: Dictionary) -> void:
	var q := QuestData.new()
	fill(q, props)
	save(q, "quests")


func quests() -> void:
	quest({"id": &"sombra_sobre_a_vila", "nome": "Sombra sobre a Vila", "principal": true,
		"descricao": "Uma sombra cobre a Vila do Toco ao meio-dia. Algo enorme caça na clareira ao norte.",
		"etapas": PackedStringArray([
			"Fale com a Anciã Ébano no Salão do Toco.",
			"Procure sinais da sombra na Trilha das Raízes (penas caídas).",
			"Leve as penas à Anciã Ébano.",
			"Siga até a Clareira do Sabiá e expulse o Devorador do Céu.",
			"Conte à Anciã Ébano o que aconteceu na clareira."]),
		"recompensa_xp": 120, "recompensa_seiva": 80, "recompensa_itens": {&"pingente_pena": 1}})
	quest({"id": &"resina_para_melina", "nome": "Resina para Melina", "principal": false,
		"descricao": "Melina, a mercadora abelha, precisa de resina fresca para selar a loja antes da chuva.",
		"etapas": PackedStringArray(["Colete 3 gotas de resina na Trilha das Raízes.", "Entregue a resina a Melina."]),
		"recompensa_xp": 40, "recompensa_seiva": 40, "recompensa_itens": {&"anel_seda_antenas": 1}})
	quest({"id": &"pintinha_sumiu", "nome": "Pintinha Sumiu", "principal": false,
		"descricao": "Pintinha, a joaninha mais nova da vila, foi brincar perto das raízes e não voltou.",
		"etapas": PackedStringArray(["Procure Pintinha perto da Trilha das Raízes.",
			"Conte a Dona Sete-Pintas que Pintinha está bem."]),
		"recompensa_xp": 60, "recompensa_seiva": 25, "recompensa_itens": {&"tarsos_de_cera": 1}})
