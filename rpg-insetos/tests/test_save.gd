extends RefCounted
## Salvamento: ida e volta, versão e migração.

const SLOT := 3


func test_ida_e_volta(t) -> void:
	GameState.new_game()
	GameState.add_item(&"gota_nectar", 5, false)
	GameState.add_seiva(123)
	GameState.flags["teste_bandeira"] = true
	GameState.start_quest(&"sombra_sobre_a_vila")
	GameState.party[0].gain_xp(300)
	var lvl := GameState.party[0].level
	t.check(SaveSystem.save_game(SLOT), "salvou")
	GameState.new_game()
	t.check(SaveSystem.load_game(SLOT), "carregou")
	t.check(GameState.count_item(&"gota_nectar") >= 5, "inventário preservado")
	t.check(GameState.seiva >= 123, "seiva preservada")
	t.check(GameState.flags.get("teste_bandeira", false), "bandeiras preservadas")
	t.check(GameState.party[0].level == lvl, "nível preservado")
	t.check(GameState.quest_stage(&"sombra_sobre_a_vila") >= 0, "missão preservada")
	var info := SaveSystem.slot_info(SLOT)
	t.check(info.get("version", 0) == SaveSystem.CURRENT_VERSION, "versão gravada")
	SaveSystem.delete_slot(SLOT)
	t.check(not SaveSystem.has_save(SLOT), "slot apagado")


func test_migracao_versao_antiga(t) -> void:
	var old := {"version": 1, "game": {"party": [], "inventory": {"gota_nectar": 2}, "seiva": 5}}
	var m := SaveSystem.migrate(old)
	t.check(int(m.get("version", 0)) == SaveSystem.CURRENT_VERSION, "migra para a versão atual")
