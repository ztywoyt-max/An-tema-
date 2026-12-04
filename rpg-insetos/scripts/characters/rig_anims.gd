class_name RigAnims
extends RefCounted
## Biblioteca de animações por família anatômica (dados -> AnimationLibrary).
## Formato de trilha: [osso, "rot"|"pos"|"scale"|"vis", [[tempo, valor, (transição)], ...]]
##   rot   = graus somados ao repouso;  pos = Vector2 (x direita, y cima) em unidades somado ao repouso
##   scale = Vector2 multiplicando o repouso;  vis = bool.  Osso "root" = corpo inteiro.
## Eventos: [tempo, "nome"] -> sinal anim_event do rig (impactos, VFX, SFX).



static func procedural_params(family: String) -> Dictionary:
	match family:
		"besouro":
			return {"sway": [["antenna_l", 7.0, 2.3, 0.0], ["antenna_r", 7.0, 2.1, 1.3]],
				"breath": [["thorax", 0.010, 1.5]],
				"flutter": [["wing_l", 0.55, 30.0, 0.0, 6.0], ["wing_r", 0.55, 30.0, 0.4, -6.0]]}
		"borboleta":
			return {"sway": [["antenna_l", 6.0, 1.7, 0.0], ["antenna_r", 6.0, 1.9, 0.9]],
				"flutter": [["forewing_l", 0.42, 3.2, 0.0, 4.0], ["forewing_r", 0.42, 3.2, 0.0, -4.0],
					["hindwing_l", 0.36, 3.2, 0.25, 3.0], ["hindwing_r", 0.36, 3.2, 0.25, -3.0]],
				"hover": [0.05, 3.2]}
		"louva":
			return {"sway": [["thorax", 2.2, 1.05, 0.0], ["antenna_l", 9.0, 2.6, 0.0], ["antenna_r", 9.0, 2.4, 1.1],
					["head", 2.5, 0.8, 0.6]],
				"breath": [["abdomen", 0.014, 1.4]]}
		"tesourinha":
			return {"sway": [["antenna_l", 10.0, 3.1, 0.0], ["antenna_r", 10.0, 2.8, 1.0], ["forceps", 3.0, 1.9, 0.4]],
				"breath": [["abdomen", 0.016, 1.8]]}
		"mosca":
			return {"sway": [["antenna_l", 4.0, 3.0, 0.0], ["antenna_r", 4.0, 3.3, 0.7]],
				"flutter": [["wing_l", 0.7, 34.0, 0.0, 10.0], ["wing_r", 0.7, 34.0, 0.5, -10.0]],
				"hover": [0.07, 4.1]}
		"percevejo":
			return {"sway": [["antenna_l", 8.0, 1.6, 0.0], ["antenna_r", 8.0, 1.5, 1.2]],
				"breath": [["thorax", 0.009, 1.2]]}
		"passaro":
			return {"sway": [["tail", 3.0, 1.3, 0.0], ["head", 1.8, 0.9, 0.5]],
				"breath": [["body", 0.012, 1.0]]}
		"formiga", "abelha", "joaninha", "npc":
			return {"sway": [["antenna_l", 8.0, 2.4, 0.0], ["antenna_r", 8.0, 2.2, 1.1]],
				"breath": [["thorax", 0.012, 1.6]]}
	return {}


# ------------------------------------------------------------------ definições
static func _common() -> Dictionary:
	return {
		"idle": {"len": 2.4, "loop": true, "tracks": [
			["root", "scale", [[0.0, Vector2(1, 1)], [1.2, Vector2(1.008, 0.992)], [2.4, Vector2(1, 1)]]]]},
		"hurt": {"len": 0.5, "tracks": [
			["root", "pos", [[0.0, Vector2(0, 0)], [0.05, Vector2(0.0, 0.03)], [0.2, Vector2(0, -0.015)], [0.5, Vector2(0, 0)]]],
			["root", "rot", [[0.0, 0.0], [0.05, -7.0], [0.22, 3.0], [0.5, 0.0]]],
			["root", "scale", [[0.0, Vector2(1, 1)], [0.05, Vector2(1.1, 0.88)], [0.2, Vector2(0.96, 1.04)], [0.5, Vector2(1, 1)]]]]},
		"dodge": {"len": 0.55, "tracks": [
			["root", "pos", [[0.0, Vector2(0, 0)], [0.09, Vector2(-0.38, 0.14), 0.5], [0.3, Vector2(-0.36, 0.0)], [0.55, Vector2(0, 0), 2.0]]],
			["root", "rot", [[0.0, 0.0], [0.09, 12.0], [0.3, 4.0], [0.55, 0.0]]],
			["root", "scale", [[0.0, Vector2(1, 1)], [0.05, Vector2(0.9, 1.1)], [0.3, Vector2(1.05, 0.95)], [0.55, Vector2(1, 1)]]]],
			"events": [[0.04, "dodge"]]},
		"parry": {"len": 0.42, "tracks": [
			["root", "pos", [[0.0, Vector2(0, 0)], [0.06, Vector2(0.0, 0.05)], [0.42, Vector2(0, 0)]]],
			["root", "scale", [[0.0, Vector2(1, 1)], [0.06, Vector2(1.08, 0.94)], [0.16, Vector2(0.97, 1.05)], [0.42, Vector2(1, 1)]]]],
			"events": [[0.05, "parry"]]},
		"defend": {"len": 0.6, "loop": true, "tracks": [
			["root", "scale", [[0.0, Vector2(1.06, 0.9)], [0.3, Vector2(1.07, 0.89)], [0.6, Vector2(1.06, 0.9)]]],
			["root", "pos", [[0.0, Vector2(0, -0.02)], [0.6, Vector2(0, -0.02)]]]]},
		"victory": {"len": 1.2, "tracks": [
			["root", "pos", [[0.0, Vector2(0, 0)], [0.18, Vector2(0, 0.22), 0.5], [0.36, Vector2(0, 0), 2.0], [0.52, Vector2(0, 0.12), 0.5],
				[0.7, Vector2(0, 0), 2.0], [1.2, Vector2(0, 0)]]],
			["root", "scale", [[0.0, Vector2(1, 1)], [0.05, Vector2(1.08, 0.9)], [0.18, Vector2(0.95, 1.07)], [0.36, Vector2(1.06, 0.92)],
				[0.52, Vector2(0.98, 1.03)], [0.7, Vector2(1.04, 0.95)], [1.2, Vector2(1, 1)]]]]},
		"defeat": {"len": 1.0, "tracks": [
			["root", "rot", [[0.0, 0.0], [0.15, 8.0], [0.6, -24.0, 2.0], [1.0, -26.0]]],
			["root", "pos", [[0.0, Vector2(0, 0)], [0.6, Vector2(0.05, -0.08)], [1.0, Vector2(0.06, -0.1)]]],
			["root", "scale", [[0.0, Vector2(1, 1)], [0.6, Vector2(1.08, 0.8)], [1.0, Vector2(1.1, 0.78)]]]],
			"events": [[0.55, "thud"]]},
		"cast": {"len": 1.0, "tracks": [
			["root", "pos", [[0.0, Vector2(0, 0)], [0.35, Vector2(0, 0.09), 0.5], [0.7, Vector2(0, 0.07)], [1.0, Vector2(0, 0)]]],
			["root", "scale", [[0.0, Vector2(1, 1)], [0.3, Vector2(0.95, 1.06)], [0.5, Vector2(1.05, 0.96)], [1.0, Vector2(1, 1)]]]],
			"events": [[0.45, "cast"], [0.5, "hit"]]},
		"attack": {"len": 0.7, "tracks": [
			["root", "pos", [[0.0, Vector2(0, 0)], [0.22, Vector2(0, -0.04)], [0.32, Vector2(0, 0.12), 0.4], [0.45, Vector2(0, 0.04)], [0.7, Vector2(0, 0)]]],
			["root", "scale", [[0.0, Vector2(1, 1)], [0.22, Vector2(1.08, 0.9)], [0.32, Vector2(0.92, 1.08)], [0.45, Vector2(1.03, 0.98)], [0.7, Vector2(1, 1)]]]],
			"events": [[0.33, "hit"]]},
		"walk": {"len": 0.6, "loop": true, "tracks": [
			["root", "pos", [[0.0, Vector2(0, 0)], [0.15, Vector2(0, 0.02)], [0.3, Vector2(0, 0)], [0.45, Vector2(0, 0.02)], [0.6, Vector2(0, 0)]]]]},
		"enter": {"len": 0.5, "tracks": [
			["root", "scale", [[0.0, Vector2(0.6, 1.3)], [0.2, Vector2(1.1, 0.9)], [0.35, Vector2(0.97, 1.03)], [0.5, Vector2(1, 1)]]]]},
	}


static func _tripod(len_s: float, up_deg: float, lo_deg: float) -> Array:
	## Marcha em tripé alternado (anatomicamente correta para insetos).
	var tracks: Array = []
	var group_a := ["leg_f_l", "leg_m_r", "leg_h_l"]
	var group_b := ["leg_f_r", "leg_m_l", "leg_h_r"]
	for g in [group_a, group_b]:
		var sgn := 1.0 if g == group_a else -1.0
		for l in g:
			var side := -1.0 if l.ends_with("_l") else 1.0
			tracks.append([l + "_upper", "rot", [[0.0, up_deg * sgn * side], [len_s * 0.5, -up_deg * sgn * side], [len_s, up_deg * sgn * side]]])
			tracks.append([l + "_lower", "rot", [[0.0, -lo_deg * sgn * side], [len_s * 0.25, lo_deg * sgn * side * 0.6],
				[len_s * 0.5, lo_deg * sgn * side], [len_s, -lo_deg * sgn * side]]])
	return tracks


static func definitions(family: String) -> Dictionary:
	var d := _common()
	match family:
		"besouro":
			d["walk"]["tracks"] += _tripod(0.6, 9.0, 7.0)
			d["idle"]["tracks"] += [
				["elytron_l", "rot", [[0.0, 0.0], [1.2, -0.8], [2.4, 0.0]]],
				["elytron_r", "rot", [[0.0, 0.0], [1.2, 0.8], [2.4, 0.0]]],
				["horn", "rot", [[0.0, 0.0], [1.2, 1.2], [2.4, 0.0]]]]
			# cabeçada: empina o chifre e golpeia
			d["attack"] = {"len": 0.75, "tracks": [
				["root", "pos", [[0.0, Vector2(0, 0)], [0.25, Vector2(0, -0.05)], [0.36, Vector2(0, 0.16), 0.4], [0.5, Vector2(0, 0.05)], [0.75, Vector2(0, 0)]]],
				["root", "scale", [[0.0, Vector2(1, 1)], [0.25, Vector2(1.1, 0.88)], [0.36, Vector2(0.9, 1.12)], [0.5, Vector2(1.04, 0.97)], [0.75, Vector2(1, 1)]]],
				["horn", "rot", [[0.0, 0.0], [0.25, 14.0], [0.36, -18.0, 0.5], [0.55, -4.0], [0.75, 0.0]]],
				["thorax", "rot", [[0.0, 0.0], [0.25, -4.0], [0.36, 5.0], [0.75, 0.0]]]],
				"events": [[0.36, "hit"]]}
			# investida de chifre: agacha e explode para frente
			d["skill"] = {"len": 1.0, "tracks": [
				["root", "pos", [[0.0, Vector2(0, 0)], [0.35, Vector2(0, -0.07)], [0.5, Vector2(0, 0.2), 0.35], [0.7, Vector2(0, 0.06)], [1.0, Vector2(0, 0)]]],
				["root", "scale", [[0.0, Vector2(1, 1)], [0.35, Vector2(1.14, 0.84)], [0.5, Vector2(0.86, 1.16)], [0.7, Vector2(1.05, 0.96)], [1.0, Vector2(1, 1)]]],
				["horn", "rot", [[0.0, 0.0], [0.35, 20.0], [0.5, -24.0, 0.4], [0.75, -5.0], [1.0, 0.0]]],
				["elytron_l", "rot", [[0.0, 0.0], [0.35, -5.0], [0.55, 0.0]]],
				["elytron_r", "rot", [[0.0, 0.0], [0.35, 5.0], [0.55, 0.0]]]],
				"events": [[0.5, "hit"], [0.5, "shake"]]}
			# fúria: élitros se abrem, asas vibram
			d["fury"] = {"len": 1.6, "tracks": [
				["elytron_l", "rot", [[0.0, 0.0], [0.3, 38.0, 0.5], [1.2, 36.0], [1.6, 0.0]]],
				["elytron_r", "rot", [[0.0, 0.0], [0.3, -38.0, 0.5], [1.2, -36.0], [1.6, 0.0]]],
				["elytron_l", "pos", [[0.0, Vector2(0, 0)], [0.3, Vector2(-0.06, 0.05)], [1.2, Vector2(-0.06, 0.05)], [1.6, Vector2(0, 0)]]],
				["elytron_r", "pos", [[0.0, Vector2(0, 0)], [0.3, Vector2(0.06, 0.05)], [1.2, Vector2(0.06, 0.05)], [1.6, Vector2(0, 0)]]],
				["wing_l", "vis", [[0.0, false], [0.2, true], [1.4, false]]],
				["wing_r", "vis", [[0.0, false], [0.2, true], [1.4, false]]],
				["root", "pos", [[0.0, Vector2(0, 0)], [0.4, Vector2(0, 0.25), 0.5], [1.1, Vector2(0, 0.28)], [1.4, Vector2(0, -0.03), 2.0], [1.6, Vector2(0, 0)]]],
				["root", "scale", [[0.0, Vector2(1, 1)], [1.3, Vector2(1, 1)], [1.4, Vector2(1.15, 0.82)], [1.6, Vector2(1, 1)]]]],
				"events": [[0.25, "wings"], [1.4, "hit"], [1.4, "shake"]]}
			d["defend"]["tracks"] += [["horn", "rot", [[0.0, 10.0], [0.6, 10.0]]]]
		"borboleta":
			d["attack"] = {"len": 0.8, "tracks": [
				["root", "pos", [[0.0, Vector2(0, 0)], [0.3, Vector2(0, 0.08)], [0.42, Vector2(0, 0.02)], [0.8, Vector2(0, 0)]]],
				["forewing_l", "scale", [[0.0, Vector2(1, 1)], [0.3, Vector2(0.35, 1.0)], [0.42, Vector2(1.1, 1.0)], [0.8, Vector2(1, 1)]]],
				["forewing_r", "scale", [[0.0, Vector2(1, 1)], [0.3, Vector2(0.35, 1.0)], [0.42, Vector2(1.1, 1.0)], [0.8, Vector2(1, 1)]]],
				["hindwing_l", "scale", [[0.0, Vector2(1, 1)], [0.32, Vector2(0.4, 1.0)], [0.44, Vector2(1.08, 1.0)], [0.8, Vector2(1, 1)]]],
				["hindwing_r", "scale", [[0.0, Vector2(1, 1)], [0.32, Vector2(0.4, 1.0)], [0.44, Vector2(1.08, 1.0)], [0.8, Vector2(1, 1)]]]],
				"events": [[0.42, "hit"]]}
			d["cast"] = {"len": 1.2, "tracks": [
				["root", "pos", [[0.0, Vector2(0, 0)], [0.4, Vector2(0, 0.2), 0.5], [0.9, Vector2(0, 0.18)], [1.2, Vector2(0, 0)]]],
				["forewing_l", "rot", [[0.0, 0.0], [0.4, 10.0], [0.9, 8.0], [1.2, 0.0]]],
				["forewing_r", "rot", [[0.0, 0.0], [0.4, -10.0], [0.9, -8.0], [1.2, 0.0]]],
				["forewing_l", "scale", [[0.0, Vector2(1, 1)], [0.4, Vector2(1.12, 1.05)], [1.2, Vector2(1, 1)]]],
				["forewing_r", "scale", [[0.0, Vector2(1, 1)], [0.4, Vector2(1.12, 1.05)], [1.2, Vector2(1, 1)]]]],
				"events": [[0.45, "cast"], [0.6, "hit"]]}
			d["skill"] = d["cast"].duplicate(true)
			d["dodge"]["tracks"] = [
				["root", "pos", [[0.0, Vector2(0, 0)], [0.12, Vector2(-0.3, 0.3), 0.5], [0.32, Vector2(-0.28, 0.25)], [0.55, Vector2(0, 0), 2.0]]],
				["root", "rot", [[0.0, 0.0], [0.12, 14.0], [0.55, 0.0]]]]
			d["walk"] = {"len": 0.8, "loop": true, "tracks": [
				["root", "pos", [[0.0, Vector2(0, 0.05)], [0.4, Vector2(0, 0.1)], [0.8, Vector2(0, 0.05)]]]]}
		"louva":
			d["walk"]["tracks"] += _tripod(0.7, 6.0, 5.0)
			d["idle"]["tracks"] += [
				["raptor_l_lower", "rot", [[0.0, 0.0], [1.2, -3.0], [2.4, 0.0]]],
				["raptor_r_lower", "rot", [[0.0, 0.0], [1.2, 3.0], [2.4, 0.0]]]]
			d["attack"] = {"len": 0.6, "tracks": [
				["raptor_r_upper", "rot", [[0.0, 0.0], [0.18, 28.0], [0.26, -42.0, 0.3], [0.4, -20.0], [0.6, 0.0]]],
				["raptor_r_lower", "rot", [[0.0, 0.0], [0.18, 30.0], [0.26, -55.0, 0.3], [0.4, -20.0], [0.6, 0.0]]],
				["raptor_l_upper", "rot", [[0.0, 0.0], [0.3, -26.0], [0.38, 40.0, 0.3], [0.5, 15.0], [0.6, 0.0]]],
				["raptor_l_lower", "rot", [[0.0, 0.0], [0.3, -28.0], [0.38, 52.0, 0.3], [0.5, 15.0], [0.6, 0.0]]],
				["root", "pos", [[0.0, Vector2(0, 0)], [0.18, Vector2(0, -0.03)], [0.26, Vector2(0, 0.1), 0.4], [0.6, Vector2(0, 0)]]]],
				"events": [[0.26, "hit"], [0.38, "hit"]]}
			d["skill"] = {"len": 0.9, "tracks": [
				["root", "pos", [[0.0, Vector2(0, 0)], [0.3, Vector2(0, -0.06)], [0.42, Vector2(0, 0.28), 0.3], [0.6, Vector2(0, 0.2)], [0.9, Vector2(0, 0)]]],
				["raptor_r_upper", "rot", [[0.0, 0.0], [0.3, 40.0], [0.42, -60.0, 0.3], [0.9, 0.0]]],
				["raptor_l_upper", "rot", [[0.0, 0.0], [0.3, -40.0], [0.42, 60.0, 0.3], [0.9, 0.0]]],
				["raptor_r_lower", "rot", [[0.0, 0.0], [0.3, 40.0], [0.42, -60.0, 0.3], [0.9, 0.0]]],
				["raptor_l_lower", "rot", [[0.0, 0.0], [0.3, -40.0], [0.42, 60.0, 0.3], [0.9, 0.0]]],
				["thorax", "rot", [[0.0, 0.0], [0.3, 6.0], [0.42, -8.0], [0.9, 0.0]]]],
				"events": [[0.42, "hit"]]}
			d["parry"]["tracks"] += [
				["raptor_r_upper", "rot", [[0.0, 0.0], [0.06, -30.0], [0.42, 0.0]]],
				["raptor_l_upper", "rot", [[0.0, 0.0], [0.06, 30.0], [0.42, 0.0]]]]
			d["defend"]["tracks"] += [
				["raptor_r_upper", "rot", [[0.0, -22.0], [0.6, -22.0]]],
				["raptor_l_upper", "rot", [[0.0, 22.0], [0.6, 22.0]]]]
		"tesourinha":
			d["walk"]["tracks"] += _tripod(0.45, 10.0, 8.0)
			d["attack"] = {"len": 0.8, "tracks": [
				["forceps", "rot", [[0.0, 0.0], [0.3, -10.0], [0.42, 16.0, 0.4], [0.8, 0.0]]],
				["abdomen", "rot", [[0.0, 0.0], [0.3, -6.0], [0.42, 8.0, 0.4], [0.8, 0.0]]],
				["abdomen", "pos", [[0.0, Vector2(0, 0)], [0.3, Vector2(0, 0.05)], [0.42, Vector2(0, -0.06)], [0.8, Vector2(0, 0)]]],
				["root", "pos", [[0.0, Vector2(0, 0)], [0.3, Vector2(0, 0.02)], [0.42, Vector2(0, -0.08), 0.4], [0.8, Vector2(0, 0)]]],
				["root", "scale", [[0.0, Vector2(1, 1)], [0.3, Vector2(0.94, 1.06)], [0.42, Vector2(1.15, 1.18)], [0.8, Vector2(1, 1)]]]],
				"events": [[0.42, "hit"]]}
			d["skill"] = d["attack"].duplicate(true)
			d["skill"]["len"] = 1.1
		"mosca":
			d["attack"] = {"len": 0.6, "tracks": [
				["root", "pos", [[0.0, Vector2(0, 0)], [0.2, Vector2(0, 0.12)], [0.3, Vector2(0, -0.1), 0.35], [0.6, Vector2(0, 0)]]],
				["root", "scale", [[0.0, Vector2(1, 1)], [0.2, Vector2(0.92, 0.95)], [0.3, Vector2(1.3, 1.3)], [0.6, Vector2(1, 1)]]]],
				"events": [[0.3, "hit"]]}
			d["skill"] = d["attack"].duplicate(true)
		"percevejo":
			d["walk"]["tracks"] += _tripod(0.7, 7.0, 5.0)
			d["attack"] = {"len": 0.8, "tracks": [
				["root", "pos", [[0.0, Vector2(0, 0)], [0.32, Vector2(0, 0.04)], [0.44, Vector2(0, -0.07), 0.4], [0.8, Vector2(0, 0)]]],
				["root", "scale", [[0.0, Vector2(1, 1)], [0.32, Vector2(0.95, 1.05)], [0.44, Vector2(1.18, 1.16)], [0.8, Vector2(1, 1)]]]],
				"events": [[0.44, "hit"]]}
			d["cast"]["events"] = [[0.45, "cloud"], [0.5, "hit"]]
		"passaro":
			d["idle"]["tracks"] = [
				["body", "rot", [[0.0, 0.0], [1.6, 1.2], [3.2, 0.0]]],
				["head", "rot", [[0.0, 0.0], [0.4, 0.0], [0.5, 8.0, 0.5], [1.6, 8.0], [1.7, -4.0, 0.5], [2.6, -4.0], [2.7, 0.0], [3.2, 0.0]]]]
			d["idle"]["len"] = 3.2
			d["attack"] = {"len": 1.1, "tracks": [
				["head", "rot", [[0.0, 0.0], [0.45, -16.0], [0.58, 24.0, 0.3], [0.8, 18.0], [1.1, 0.0]]],
				["head", "pos", [[0.0, Vector2(0, 0)], [0.45, Vector2(0, 0.12)], [0.58, Vector2(0.0, -0.55), 0.3], [0.8, Vector2(0, -0.45)], [1.1, Vector2(0, 0)]]],
				["head", "scale", [[0.0, Vector2(1, 1)], [0.58, Vector2(1.25, 1.25)], [0.8, Vector2(1.2, 1.2)], [1.1, Vector2(1, 1)]]],
				["beak_lower", "rot", [[0.0, 0.0], [0.45, -16.0], [0.56, 0.0], [1.1, 0.0]]],
				["body", "rot", [[0.0, 0.0], [0.45, -3.0], [0.58, 4.0], [1.1, 0.0]]]],
				"events": [[0.58, "hit"], [0.58, "shake"]]}
			d["wing_gust"] = {"len": 1.4, "tracks": [
				["wing_l", "rot", [[0.0, 0.0], [0.4, 26.0, 0.5], [0.62, -18.0, 0.4], [0.9, 14.0], [1.1, -10.0], [1.4, 0.0]]],
				["wing_r", "rot", [[0.0, 0.0], [0.4, -26.0, 0.5], [0.62, 18.0, 0.4], [0.9, -14.0], [1.1, 10.0], [1.4, 0.0]]],
				["wing_l", "scale", [[0.0, Vector2(1, 1)], [0.4, Vector2(1.18, 1.1)], [0.62, Vector2(0.9, 1.0)], [1.4, Vector2(1, 1)]]],
				["wing_r", "scale", [[0.0, Vector2(1, 1)], [0.4, Vector2(1.18, 1.1)], [0.62, Vector2(0.9, 1.0)], [1.4, Vector2(1, 1)]]],
				["root", "pos", [[0.0, Vector2(0, 0)], [0.4, Vector2(0, 0.14)], [0.62, Vector2(0, 0.05)], [1.4, Vector2(0, 0)]]]],
				"events": [[0.62, "hit"], [0.62, "gust"], [0.62, "shake"]]}
			d["talon"] = {"len": 1.2, "tracks": [
				["leg_r", "rot", [[0.0, 0.0], [0.45, -22.0], [0.6, 30.0, 0.3], [0.9, 24.0], [1.2, 0.0]]],
				["leg_r", "pos", [[0.0, Vector2(0, 0)], [0.45, Vector2(0.0, 0.18)], [0.6, Vector2(-0.1, -0.35), 0.3], [0.9, Vector2(-0.1, -0.3)], [1.2, Vector2(0, 0)]]],
				["body", "rot", [[0.0, 0.0], [0.45, 4.0], [0.6, -5.0], [1.2, 0.0]]]],
				"events": [[0.6, "hit"]]}
			d["takeoff"] = {"len": 1.6, "tracks": [
				["wing_l", "rot", [[0.0, 0.0], [0.3, 30.0], [0.55, -20.0], [0.8, 28.0], [1.05, -18.0], [1.3, 24.0], [1.6, 0.0]]],
				["wing_r", "rot", [[0.0, 0.0], [0.3, -30.0], [0.55, 20.0], [0.8, -28.0], [1.05, 18.0], [1.3, -24.0], [1.6, 0.0]]],
				["root", "pos", [[0.0, Vector2(0, 0)], [0.3, Vector2(0, -0.1)], [1.6, Vector2(0, 1.4), 0.6]]]],
				"events": [[0.55, "gust"], [1.05, "gust"]]}
			d["airborne"] = {"len": 0.9, "loop": true, "tracks": [
				["wing_l", "rot", [[0.0, 22.0], [0.45, -16.0], [0.9, 22.0]]],
				["wing_r", "rot", [[0.0, -22.0], [0.45, 16.0], [0.9, -22.0]]],
				["root", "pos", [[0.0, Vector2(0, 1.4)], [0.45, Vector2(0, 1.5)], [0.9, Vector2(0, 1.4)]]]]}
			d["dive"] = {"len": 1.3, "tracks": [
				["root", "pos", [[0.0, Vector2(0, 1.4)], [0.5, Vector2(0, 1.7)], [0.75, Vector2(0, -0.2), 0.3], [1.0, Vector2(0, 0.0)], [1.3, Vector2(0, 1.4), 0.6]]],
				["root", "scale", [[0.0, Vector2(1, 1)], [0.75, Vector2(1.35, 1.35)], [1.0, Vector2(1.2, 1.2)], [1.3, Vector2(1, 1)]]],
				["wing_l", "rot", [[0.0, 22.0], [0.5, 34.0], [0.75, -30.0], [1.3, 22.0]]],
				["wing_r", "rot", [[0.0, -22.0], [0.5, -34.0], [0.75, 30.0], [1.3, -22.0]]]],
				"events": [[0.75, "hit"], [0.75, "shake"]]}
			d["land"] = {"len": 1.0, "tracks": [
				["root", "pos", [[0.0, Vector2(0, 1.4)], [0.8, Vector2(0, -0.05), 0.5], [1.0, Vector2(0, 0)]]],
				["wing_l", "rot", [[0.0, 22.0], [0.4, -20.0], [0.8, 10.0], [1.0, 0.0]]],
				["wing_r", "rot", [[0.0, -22.0], [0.4, 20.0], [0.8, -10.0], [1.0, 0.0]]]],
				"events": [[0.8, "shake"]]}
			d["roar"] = {"len": 1.4, "tracks": [
				["head", "rot", [[0.0, 0.0], [0.3, -12.0], [1.1, -14.0], [1.4, 0.0]]],
				["beak_lower", "rot", [[0.0, 0.0], [0.3, -22.0], [1.1, -22.0], [1.4, 0.0]]],
				["wing_l", "rot", [[0.0, 0.0], [0.4, 16.0], [1.1, 18.0], [1.4, 0.0]]],
				["wing_r", "rot", [[0.0, 0.0], [0.4, -16.0], [1.1, -18.0], [1.4, 0.0]]]],
				"events": [[0.35, "roar"], [0.35, "shake"]]}
			d["hurt"]["tracks"] += [["head", "rot", [[0.0, 0.0], [0.08, -10.0], [0.5, 0.0]]]]
			d["defeat"] = {"len": 2.0, "tracks": [
				["wing_l", "rot", [[0.0, 0.0], [0.3, 30.0], [0.6, -20.0], [0.9, 30.0], [1.2, -20.0], [2.0, 10.0]]],
				["wing_r", "rot", [[0.0, 0.0], [0.3, -30.0], [0.6, 20.0], [0.9, -30.0], [1.2, 20.0], [2.0, -10.0]]],
				["root", "pos", [[0.0, Vector2(0, 0)], [0.3, Vector2(0, -0.1)], [2.0, Vector2(1.5, 4.0), 0.5]]],
				["root", "scale", [[0.0, Vector2(1, 1)], [2.0, Vector2(0.5, 0.5)]]]],
				"events": [[0.3, "gust"], [0.9, "gust"]]}
		"formiga", "abelha", "joaninha", "npc":
			d["walk"]["tracks"] += _tripod(0.55, 8.0, 6.0)
			d["talk"] = {"len": 0.8, "tracks": [
				["head", "rot", [[0.0, 0.0], [0.2, 4.0], [0.4, -2.0], [0.6, 3.0], [0.8, 0.0]]],
				["root", "scale", [[0.0, Vector2(1, 1)], [0.2, Vector2(1.02, 0.98)], [0.8, Vector2(1, 1)]]]]}
	return d


# ------------------------------------------------------------------ construção
static func build_library(family: String, rig) -> AnimationLibrary:
	var defs := definitions(family)
	var lib := AnimationLibrary.new()
	# todas as (osso, propriedade) usadas em qualquer animação recebem chaves de repouso nas outras,
	# para que trocar de animação nunca deixe partes "presas".
	var used: Dictionary = {}
	for anim_name in defs:
		for tr in defs[anim_name]["tracks"]:
			if tr[0] == "root" or rig.bones.has(tr[0]):
				used[tr[0] + "|" + tr[1]] = true
	var rig_path: NodePath = rig._body.get_path_to(rig)
	for anim_name in defs:
		var def: Dictionary = defs[anim_name]
		var anim := Animation.new()
		var length: float = def.get("len", 1.0)
		anim.length = length
		anim.loop_mode = Animation.LOOP_LINEAR if def.get("loop", false) else Animation.LOOP_NONE
		var present: Dictionary = {}
		for tr in def["tracks"]:
			var bone: String = tr[0]
			if bone != "root" and not rig.bones.has(bone):
				continue
			present[bone + "|" + tr[1]] = true
			_add_track(anim, rig, bone, tr[1], tr[2])
		for key in used:
			if present.has(key):
				continue
			var parts: PackedStringArray = key.split("|")
			var neutral: Variant = 0.0
			match parts[1]:
				"pos": neutral = Vector2.ZERO
				"scale": neutral = Vector2.ONE
				"vis": neutral = rig.rest.get(parts[0], {}).get("visible", true)
			_add_track(anim, rig, parts[0], parts[1], [[0.0, neutral], [length, neutral]])
		var events: Array = def.get("events", [])
		if not events.is_empty():
			var ti := anim.add_track(Animation.TYPE_METHOD)
			anim.track_set_path(ti, rig_path)
			for ev in events:
				anim.track_insert_key(ti, ev[0], {"method": "_anim_event", "args": [ev[1]]})
		lib.add_animation(anim_name, anim)
	return lib


static func _add_track(anim: Animation, rig, bone: String, prop: String, keys: Array) -> void:
	var path: NodePath = rig.bone_paths[bone]
	var r: Dictionary = rig.rest[bone]
	var ti := anim.add_track(Animation.TYPE_VALUE)
	match prop:
		"rot":
			anim.track_set_path(ti, NodePath(str(path) + ":rotation:z"))
			for k in keys:
				anim.track_insert_key(ti, k[0], deg_to_rad(float(k[1])) + r["rot"], k[2] if k.size() > 2 else 1.0)
		"pos":
			anim.track_set_path(ti, NodePath(str(path) + ":position"))
			for k in keys:
				var v: Vector2 = k[1]
				anim.track_insert_key(ti, k[0], r["pos"] + Vector3(v.x, v.y, 0.0), k[2] if k.size() > 2 else 1.0)
		"scale":
			anim.track_set_path(ti, NodePath(str(path) + ":scale"))
			for k in keys:
				var s: Vector2 = k[1]
				anim.track_insert_key(ti, k[0], Vector3(s.x * r["scale"].x, s.y * r["scale"].y, 1.0), k[2] if k.size() > 2 else 1.0)
		"vis":
			anim.track_set_path(ti, NodePath(str(path) + ":visible"))
			anim.value_track_set_update_mode(ti, Animation.UPDATE_DISCRETE)
			for k in keys:
				anim.track_insert_key(ti, k[0], bool(k[1]))
	if prop != "vis":
		anim.track_set_interpolation_type(ti, Animation.INTERPOLATION_CUBIC)
