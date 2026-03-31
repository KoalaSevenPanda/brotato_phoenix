extends Node

const MODNAME_LOG = "gooodgame:Phoenix"

const MOD_PATH            := "res://mods-unpacked/gooodgame-phoenix/"
const SHADER_BODY_PATH    := MOD_PATH + "phoenix_fire_body.shader"
const SHADER_LEGS_PATH    := MOD_PATH + "phoenix_legs.shader"
const SHADER_AURA_PATH    := MOD_PATH + "phoenix_aura.shader"
const SHADER_REBIRTH_PATH := MOD_PATH + "phoenix_tear_rebirth.shader"
const REBIRTH_SOUND_PATH  := MOD_PATH + "sounds/phoenix_rebirth.wav"
const VOICE_SOUND_PATHS   := [
	MOD_PATH + "sounds/phoenix_voice1.wav",
	MOD_PATH + "sounds/phoenix_voice2.wav",
	MOD_PATH + "sounds/phoenix_voice3.wav",
	MOD_PATH + "sounds/phoenix_voice4.wav",
]

const PHOENIX_CHAR_ID      := "character_phoenix"
const PHOENIX_TEAR_ITEM_ID := "item_phoenix_tear"
const ASHEN_SHROUD_ITEM_ID := "item_ashen_shroud"
const PHOENIX_BODY_PATH    := MOD_PATH + "items/characters/phoenix/phoenix_body.png"

const BASE_FIRE_INTERVAL   := 1.0
const MIN_FIRE_INTERVAL    := 0.35
const FIRE_AURA_RANGE_MULT := 2.0
const FIRE_AURA_MIN_RADIUS := 200.0
const FIRE_AURA_MAX_RADIUS := 500.0
const FIRE_DAMAGE_MULT         := 2.0
const FIRE_DAMAGE_RANGED_MULT  := 0.2
const FIRE_DAMAGE_MELEE_MULT   := 0.1
const FIRE_DAMAGE_PERCENT_MULT := 0.2
const BURN_DURATION        := 4
const ASHEN_SPREAD_INTERVAL := 3.0
const VOICE_INTERVAL       := 15.0
const BODY_PULSE_SPEED     := 2.2
const PHOENIX_TEAR_DAMAGE_MULT := 10.0

const AURA_RECT_SIZE   := 1200.0
const REBIRTH_RING_COUNT    := 3
const REBIRTH_RING_DELAY    := 0.15
const REBIRTH_MAX_AGE       := 1.2
const REBIRTH_HALF_SIZE     := 1400.0
const REBIRTH_FLASH_ALPHA   := 0.85

var _phoenix_char_hash: int
var _entity_spawner: EntitySpawner = null

var _player_nodes  := {}
var _aura_nodes    := {}
var _shader_mats   := {}
var _aura_radius   := {}
var _fire_acc      := {}
var _voice_acc     := {}
var _spread_acc    := {}
var _prev_burning  := {}

var _tear_ready        := {}
var _tear_burst_nodes  := {}

var _voice_player: AudioStreamPlayer
var _voice_sounds  := []
var _rebirth_sound: AudioStream


func _ready() -> void:
	load(MOD_PATH + "translations.gd").new().register()

	_phoenix_char_hash = Keys.generate_hash(PHOENIX_CHAR_ID)
	if not RunData.init_tracked_items.has(_phoenix_char_hash):
		RunData.init_tracked_items[_phoenix_char_hash] = 0

	_voice_player = AudioStreamPlayer.new()
	_voice_player.bus = "Master"
	add_child(_voice_player)

	for path in VOICE_SOUND_PATHS:
		var s = load(path)
		if s:
			_voice_sounds.append(s)

	_rebirth_sound = load(REBIRTH_SOUND_PATH)

	var content = load(MOD_PATH + "phoenix_content.tres")
	if not content:
		ModLoaderLog.error("phoenix_content.tres not found", MODNAME_LOG)
		return

	ItemService.characters.append_array(content.characters)
	for ch in content.characters:
		if ch.my_id == PHOENIX_CHAR_ID:
			_register_character(ch)

	ItemService.items.append_array(content.items)
	ModLoaderLog.info("Phoenix MOD loaded.", MODNAME_LOG)


func _register_character(character) -> void:
	if not ProgressData.characters_unlocked.has(character.my_id):
		ProgressData.characters_unlocked.append(character.my_id)

	for existing in ProgressData.difficulties_unlocked:
		if existing.character_id == character.my_id:
			for zi in existing.zones_difficulty_info:
				zi.max_selectable_difficulty = 5
			return

	var char_diff = CharacterDifficultyInfo.new(character.my_id)
	var zone_diff = ZoneDifficultyInfo.new(0)
	zone_diff.max_selectable_difficulty = 5
	char_diff.zones_difficulty_info.append(zone_diff)
	ProgressData.difficulties_unlocked.append(char_diff)


func _process(_delta: float) -> void:
	var scene = get_tree().current_scene
	if not scene or not ("_entity_spawner" in scene):
		if _entity_spawner != null:
			_reset_state()
		return

	var es = scene._entity_spawner
	if not es or not is_instance_valid(es):
		if _entity_spawner != null and not is_instance_valid(_entity_spawner):
			_reset_state()
		return

	if es != _entity_spawner:
		_reset_state()
		_entity_spawner = es
		if scene and not scene.is_connected("end_of_the_wave", self, "_on_wave_end"):
			scene.connect("end_of_the_wave", self, "_on_wave_end")
		if not es.is_connected("players_spawned", self, "_on_players_spawned"):
			es.connect("players_spawned", self, "_on_players_spawned")
		if es._players.size() > 0:
			_on_players_spawned(es._players)

	for idx in _player_nodes.keys():
		var player = _player_nodes[idx]
		if not is_instance_valid(player) or player.dead:
			continue
		if not _shader_mats.get(idx):
			var shader_res = load(SHADER_BODY_PATH)
			if shader_res:
				_apply_body_shader(player, idx, shader_res)


func _reset_state() -> void:
	_entity_spawner = null
	_player_nodes.clear()
	_aura_nodes.clear()
	_shader_mats.clear()
	_aura_radius.clear()
	_fire_acc.clear()
	_voice_acc.clear()
	_spread_acc.clear()
	_prev_burning.clear()
	_tear_ready.clear()
	_tear_burst_nodes.clear()


func _physics_process(delta: float) -> void:
	for idx in _player_nodes.keys():
		var player = _player_nodes[idx]
		if not is_instance_valid(player) or player.dead:
			_disable_aura(idx)
			continue

		var burst = _tear_burst_nodes.get(idx)
		if burst and is_instance_valid(burst):
			_update_burst_visual(burst, delta)

		if not _is_phoenix(idx):
			continue

		var radius = _get_aura_radius(idx)
		if radius != _aura_radius.get(idx, -1.0):
			_aura_radius[idx] = radius
			_update_aura(idx, radius)

		_fire_acc[idx] = _fire_acc.get(idx, 0.0) + delta
		var interval = _get_fire_interval(idx)
		if _fire_acc[idx] >= interval:
			_fire_acc[idx] -= interval
			_fire_tick(player, idx)


func _on_players_spawned(players: Array) -> void:
	for player in players:
		if not is_instance_valid(player):
			continue
		var idx: int = player.player_index
		if not RunData.get_player_character(idx):
			continue

		var existing = _player_nodes.get(idx)
		if existing != null and is_instance_valid(existing) and existing == player:
			continue

		_player_nodes[idx] = player
		_tear_ready[idx] = true

		if not player.is_connected("health_updated", self, "_on_health_updated"):
			player.connect("health_updated", self, "_on_health_updated", [idx])

		if not _is_phoenix(idx):
			continue

		_fire_acc[idx]    = 0.0
		_voice_acc[idx]   = 0.0
		_spread_acc[idx]  = 0.0
		_prev_burning[idx] = 0
		_shader_mats[idx] = null
		_aura_radius[idx] = -1.0

		if not RunData.tracked_item_effects[idx].has(_phoenix_char_hash):
			RunData.tracked_item_effects[idx][_phoenix_char_hash] = 0

		var shader_res = load(SHADER_BODY_PATH)
		if shader_res:
			_apply_body_shader(player, idx, shader_res)
		_create_aura(player, idx)


func _on_health_updated(unit: Node, current_health: int, _max_health: int, idx: int) -> void:
	if current_health > 0 or not is_instance_valid(unit) or unit.dead:
		return
	if not _tear_ready.get(idx, false):
		return
	if not _has_item(idx, PHOENIX_TEAR_ITEM_ID):
		return

	_tear_ready[idx] = false

	unit.on_healing_effect(RunData.get_player_max_health(idx))

	if _entity_spawner and is_instance_valid(_entity_spawner):
		var el_dmg = RunData.get_player_effect(Keys.stat_elemental_damage_hash, idx)
		var burst_damage = max(1, int(el_dmg * PHOENIX_TEAR_DAMAGE_MULT))
		var args = TakeDamageArgs.new(idx)
		args.armor_applied = false
		args.dodgeable = false
		for enemy in _entity_spawner.get_all_enemies():
			if is_instance_valid(enemy) and not enemy.dead:
				enemy.take_damage(burst_damage, args)

	_play_rebirth_sound()
	_spawn_rebirth_visual(unit, idx)


func _on_wave_end() -> void:
	for idx in _player_nodes.keys():
		_tear_ready[idx] = true


func _is_phoenix(idx: int) -> bool:
	var ch = RunData.get_player_character(idx)
	return ch != null and ch.my_id == PHOENIX_CHAR_ID


func _get_fire_interval(idx: int) -> float:
	var atk_speed = Utils.get_stat(Keys.stat_attack_speed_hash, idx)
	return max(MIN_FIRE_INTERVAL, BASE_FIRE_INTERVAL / (1.0 + atk_speed / 100.0))


func _get_aura_radius(idx: int) -> float:
	var range_stat = RunData.get_player_effect(Keys.stat_range_hash, idx)
	return clamp(range_stat * FIRE_AURA_RANGE_MULT, FIRE_AURA_MIN_RADIUS, FIRE_AURA_MAX_RADIUS)


func _has_item(idx: int, item_id: String) -> bool:
	for item in RunData.get_player_items(idx):
		if item.my_id == item_id:
			return true
	return false


func _apply_body_shader(player: Node, idx: int, shader_res: Shader) -> void:
	var sprite_node = player.get_node_or_null("Animation/Sprite")
	if not sprite_node:
		return

	for child in sprite_node.get_children():
		if not (child is Sprite) or child.texture == null:
			continue
		var path = child.texture.resource_path
		if path != PHOENIX_BODY_PATH and not path.ends_with("phoenix_body.png"):
			continue

		var mat = ShaderMaterial.new()
		mat.shader = shader_res
		mat.set_shader_param("pulse_speed",      BODY_PULSE_SPEED)
		mat.set_shader_param("fire_intensity",   1.0)
		mat.set_shader_param("flicker_strength", 0.12)
		mat.set_shader_param("outline_width",    3.5)
		child.material = mat
		_shader_mats[idx] = mat

		var legs_res = load(SHADER_LEGS_PATH)
		var legs_node = player.get_node_or_null("Animation/Legs")
		if legs_node and legs_res:
			for leg in legs_node.get_children():
				var leg_sprite = leg.get_node_or_null("Sprite")
				if is_instance_valid(leg_sprite):
					var leg_mat = ShaderMaterial.new()
					leg_mat.shader = legs_res
					leg_mat.set_shader_param("pulse_speed", BODY_PULSE_SPEED)
					leg_sprite.material = leg_mat
		return


func _create_aura(player: Node, idx: int) -> void:
	var shader_res = load(SHADER_AURA_PATH)
	if not shader_res:
		return

	var img = Image.new()
	img.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color.white)
	var tex = ImageTexture.new()
	tex.create_from_image(img)

	var radius = _get_aura_radius(idx)
	var mat = ShaderMaterial.new()
	mat.shader = shader_res
	mat.set_shader_param("radius",    radius)
	mat.set_shader_param("half_size", AURA_RECT_SIZE * 0.5)

	var rect = Sprite.new()
	rect.name               = "PhoenixFireAura"
	rect.texture            = tex
	rect.scale              = Vector2.ONE * (AURA_RECT_SIZE / 4.0)
	rect.material           = mat
	rect.show_behind_parent = true
	player.add_child(rect)

	_aura_nodes[idx]  = rect
	_aura_radius[idx] = radius


func _update_aura(idx: int, radius: float) -> void:
	var rect = _aura_nodes.get(idx)
	if is_instance_valid(rect) and rect.material:
		rect.material.set_shader_param("radius", radius)


func _disable_aura(idx: int) -> void:
	var rect = _aura_nodes.get(idx)
	if is_instance_valid(rect):
		rect.queue_free()
	_aura_nodes.erase(idx)


func _fire_tick(player: Node, idx: int) -> void:
	var radius     = _aura_radius.get(idx, FIRE_AURA_MIN_RADIUS)
	var radius_sq  = radius * radius
	var player_pos = player.global_position

	var el_dmg      = Utils.get_stat(Keys.stat_elemental_damage_hash, idx)
	var ranged_dmg  = Utils.get_stat(Keys.stat_ranged_damage_hash,    idx)
	var melee_dmg   = Utils.get_stat(Keys.stat_melee_damage_hash,     idx)
	var percent_dmg = Utils.get_stat(Keys.stat_percent_damage_hash,   idx)

	var base = el_dmg * FIRE_DAMAGE_MULT + ranged_dmg * FIRE_DAMAGE_RANGED_MULT + melee_dmg * FIRE_DAMAGE_MELEE_MULT
	var damage      = max(1, int(base * (1.0 + percent_dmg * FIRE_DAMAGE_PERCENT_MULT / 100.0)))
	var burn_damage = max(1, int(el_dmg * 0.5))

	var bd = WeaponService.init_burning_data(BurningData.new(), idx)
	if bd.is_not_burning():
		bd.chance    = 1.0
		bd.damage    = burn_damage
		bd.duration  = BURN_DURATION
	else:
		bd.damage    = max(bd.damage, burn_damage)
		bd.duration  = max(bd.duration, BURN_DURATION)
	bd.spread = 0
	bd.from   = player

	var fire_args = TakeDamageArgs.new(idx)
	fire_args.armor_applied = false
	fire_args.dodgeable     = false

	var burning      := 0
	var hit_anything := false

	var targets = _entity_spawner.get_all_enemies()
	targets.append_array(_entity_spawner.neutrals)

	for body in targets:
		if not is_instance_valid(body) or body.dead:
			continue
		if player_pos.distance_squared_to(body.global_position) > radius_sq:
			continue

		var result = body.take_damage(damage, fire_args)
		var actual_dmg: int = result[1]
		if actual_dmg > 0:
			RunData.add_tracked_value(idx, _phoenix_char_hash, actual_dmg)

		if body._is_burning:
			if body._burning_timer.time_left < BURN_DURATION * 0.5:
				body._burning_timer.start(BURN_DURATION)
		else:
			body.apply_burning(bd)

		hit_anything = true
		if body.collision_layer & Utils.ENEMIES_BIT:
			burning += 1

	if _has_item(idx, ASHEN_SHROUD_ITEM_ID):
		_spread_acc[idx] = _spread_acc.get(idx, 0.0) + _get_fire_interval(idx)
		if _spread_acc[idx] >= ASHEN_SPREAD_INTERVAL:
			_spread_acc[idx] = 0.0
			_do_ashen_spread(player, idx, bd, radius_sq)

	if hit_anything:
		_voice_acc[idx] = _voice_acc.get(idx, 0.0) + _get_fire_interval(idx)
		if _voice_acc[idx] >= VOICE_INTERVAL:
			_voice_acc[idx] = 0.0
			_play_voice()

	_update_regen(idx, burning)


func _update_regen(idx: int, burning: int) -> void:
	var regen      = min(50, burning / 2)
	var prev_regen = min(50, _prev_burning.get(idx, 0) / 2)
	if regen == prev_regen:
		return
	if regen > prev_regen:
		TempStats.add_stat(Keys.stat_hp_regeneration_hash, regen - prev_regen, idx)
	else:
		TempStats.remove_stat(Keys.stat_hp_regeneration_hash, prev_regen - regen, idx)
	_prev_burning[idx] = burning


func _do_ashen_spread(player: Node, idx: int, bd: BurningData, radius_sq: float) -> void:
	var player_pos = player.global_position
	bd.spread = 1
	for body in _entity_spawner.get_all_enemies():
		if not is_instance_valid(body) or body.dead:
			continue
		if player_pos.distance_squared_to(body.global_position) > radius_sq:
			continue
		if not body._is_burning:
			body.apply_burning(bd)
			break
	bd.spread = 0


func _spawn_rebirth_visual(player: Node, idx: int) -> void:
	var burst = Node2D.new()
	burst.name = "PhoenixRebirthBurst"
	burst.set_meta("age",        0.0)
	burst.set_meta("max_age",    REBIRTH_MAX_AGE)
	burst.set_meta("player_ref", player)

	for i in REBIRTH_RING_COUNT:
		burst.add_child(_make_ring_sprite(i))

	var flash = ColorRect.new()
	flash.name          = "Flash"
	flash.color         = Color(1.0, 0.6, 0.1, REBIRTH_FLASH_ALPHA)
	flash.rect_size     = Vector2(3000, 3000)
	flash.rect_position = Vector2(-1500, -1500)
	flash.mouse_filter  = Control.MOUSE_FILTER_IGNORE
	burst.add_child(flash)

	get_tree().current_scene.add_child(burst)
	burst.global_position = player.global_position
	_tear_burst_nodes[idx] = burst


func _make_ring_sprite(ring_index: int) -> Node2D:
	var img = Image.new()
	img.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color.white)
	var tex = ImageTexture.new()
	tex.create_from_image(img)

	var sprite = Sprite.new()
	sprite.texture = tex
	sprite.scale   = Vector2.ONE * (REBIRTH_HALF_SIZE / 2.0)

	var mat = ShaderMaterial.new()
	var shader_res = load(SHADER_REBIRTH_PATH)
	if shader_res:
		mat.shader = shader_res
		mat.set_shader_param("radius",    60.0 + ring_index * 30.0)
		mat.set_shader_param("half_size", REBIRTH_HALF_SIZE)
		mat.set_shader_param("progress",  0.0)
		mat.set_shader_param("intensity", 1.0)
	sprite.material = mat

	var node = Node2D.new()
	node.name = "Ring%d" % ring_index
	node.add_child(sprite)
	return node


func _update_burst_visual(burst: Node2D, delta: float) -> void:
	var age: float     = burst.get_meta("age") + delta
	var max_age: float = burst.get_meta("max_age")
	burst.set_meta("age", age)

	var player = burst.get_meta("player_ref")
	if is_instance_valid(player):
		burst.global_position = player.global_position

	var flash = burst.get_node_or_null("Flash")
	if flash:
		var alpha = max(0.0, REBIRTH_FLASH_ALPHA * (1.0 - (age / max_age) * 3.0))
		flash.color.a = alpha
		flash.visible = alpha > 0.0

	for i in REBIRTH_RING_COUNT:
		var ring = burst.get_node_or_null("Ring%d" % i)
		if not ring:
			continue
		var delay  = i * REBIRTH_RING_DELAY
		var ring_t = clamp((age - delay) / (max_age - delay), 0.0, 1.0)
		var sprite = ring.get_child(0) if ring.get_child_count() > 0 else null
		if sprite and sprite.material:
			sprite.material.set_shader_param("radius",    lerp(50.0, 900.0 + i * 150.0, ring_t))
			sprite.material.set_shader_param("progress",  ring_t)
			sprite.material.set_shader_param("intensity", 1.0 - ring_t)

	if age >= max_age:
		for idx in _tear_burst_nodes.keys():
			if _tear_burst_nodes[idx] == burst:
				_tear_burst_nodes.erase(idx)
				break
		burst.queue_free()


func _play_rebirth_sound() -> void:
	if not _rebirth_sound:
		return
	var ap = AudioStreamPlayer.new()
	ap.stream      = _rebirth_sound
	ap.bus         = "Master"
	ap.volume_db   = 2.0
	ap.pitch_scale = 1.0 + rand_range(-0.03, 0.03)
	add_child(ap)
	ap.play()
	get_tree().create_timer(ap.stream.get_length() + 0.2, false).connect("timeout", ap, "queue_free")


func _play_voice() -> void:
	if _voice_sounds.empty() or (is_instance_valid(_voice_player) and _voice_player.playing):
		return
	_voice_player.stream      = _voice_sounds[randi() % _voice_sounds.size()]
	_voice_player.volume_db   = -5.0
	_voice_player.pitch_scale = 1.0 + rand_range(-0.05, 0.05)
	_voice_player.play()
