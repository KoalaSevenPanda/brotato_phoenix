extends "res://mods-unpacked/lrueckert-DmgMeter/extensions/ui/hud/dmg_meter.gd"

# Phoenix mod extension for DmgMeter
# Adds the Phoenix character to the damage meter if the player is playing as Phoenix,
# so that fire aura damage is tracked and displayed correctly alongside turrets, etc.

const PHOENIX_CHAR_ID := "character_phoenix"
const PHOENIX_CHAR_ID_HASH := -1  # will be resolved at runtime via Keys.generate_hash


func _ready() -> void:
	._ready()
	_phoenix_add_character_elements()


func _phoenix_add_character_elements() -> void:
	var player_count = RunData.get_player_count()
	for i in player_count:
		var character = RunData.get_player_character(i)
		if character == null:
			continue
		if character.my_id != PHOENIX_CHAR_ID:
			continue
		# Only add if not already tracked and has DAMAGE_DEALT tracking
		if character.tracking_text != "DAMAGE_DEALT":
			continue
		if dmg_meter_containers[i].items.has(character.my_id):
			continue
		dmg_meter_containers[i].add_element(character, i)
