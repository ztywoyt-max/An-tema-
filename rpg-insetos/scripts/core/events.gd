extends Node
## Barramento de sinais globais (desacopla sistemas).

signal dialogue_started(npc_id: StringName)
signal dialogue_finished(npc_id: StringName)
signal quest_updated(quest_id: StringName, stage: int)
signal quest_completed(quest_id: StringName)
signal item_gained(item_id: StringName, amount: int)
signal seiva_changed(total: int)
signal party_changed
signal level_up(member_index: int, new_level: int)
signal notify(text: String, kind: StringName)
signal battle_started(encounter_id: StringName)
signal battle_ended(result: Dictionary)
signal atmosphere_changed(profile_id: StringName)
signal input_mode_changed(mode: StringName)
signal settings_changed
signal game_saved(slot: int)
signal flag_changed(flag: StringName, value: Variant)
signal pause_requested
signal field_ability_used(ability: StringName)
