extends Node

const TRANSLATIONS = {
"ru": {
	"PHOENIX_FIRE_AURA": "Поджигает врагов в радиусе {pos}200%{/pos} от текущей дальности (макс {pos}500{/pos}), нанося {pos}200%{/pos}[img=15x15]res://items/stats/elemental_damage.png[/img] + {pos}20%{/pos}[img=15x15]res://items/stats/ranged_damage.png[/img] + {pos}10%{/pos}[img=15x15]res://items/stats/melee_damage.png[/img] + {pos}20%{/pos}[img=15x15]res://items/stats/percent_damage.png[/img] в секунду. Даёт {pos}+5{/pos} к регенерации ОЗ за каждых 2 горящих врага (макс {pos}+50{/pos}). Скорость атаки сокращает интервал (убывающая полезность, мин. {pos}0.35 сек{/pos}, при ~{pos}186{/pos}[img=15x15]res://items/stats/attack_speed.png[/img]).",
	"PHOENIX_CHAR_DESCRIPTION": "Бессмертная огненная птица. Не может носить оружие, но само её присутствие поджигает мир.",
	"ITEM_EMBER_CORE": "Ядро Феникса",
	"ITEM_SMOLDERING_FEATHER": "Тлеющее Перо",
	"ITEM_ASHEN_SHROUD": "Пепельная завеса",
	"ASHEN_SHROUD_BURN_DESCRIPTION": "Горящие враги поджигают соседних врагов при гибели.",
	"ITEM_PHOENIX_TEAR": "Слеза Феникса",
	"PHOENIX_TEAR_DESCRIPTION": "Раз за волну: Вы переживаете смертельный удар, полностью восстанавливаете ОЗ и наносите {pos}1000%{/pos} стихийного урона всем врагам."
},

"en": {
	"PHOENIX_FIRE_AURA": "Ignites enemies within {pos}200%{/pos} of current Range (max {pos}500{/pos}), dealing {pos}200%{/pos}[img=15x15]res://items/stats/elemental_damage.png[/img] + {pos}20%{/pos}[img=15x15]res://items/stats/ranged_damage.png[/img] + {pos}10%{/pos}[img=15x15]res://items/stats/melee_damage.png[/img] + {pos}20%{/pos}[img=15x15]res://items/stats/percent_damage.png[/img] per second. Grants {pos}+5{/pos} HP regen per 2 burning enemies (max {pos}+50{/pos}). Attack Speed reduces fire interval (diminishing efficiency, min. {pos}0.35s{/pos} at ~{pos}186{/pos}[img=15x15]res://items/stats/attack_speed.png[/img]).",
	"PHOENIX_CHAR_DESCRIPTION": "An immortal fire bird. Cannot wield weapons, but its very presence sets the world ablaze.",
	"ITEM_EMBER_CORE": "Phoenix Core",
	"ITEM_SMOLDERING_FEATHER": "Smoldering Feather",
	"ITEM_ASHEN_SHROUD": "Ashen Shroud",
	"ASHEN_SHROUD_BURN_DESCRIPTION": "Burning enemies ignite nearby enemies on death.",
	"ITEM_PHOENIX_TEAR": "Phoenix Tear",
	"PHOENIX_TEAR_DESCRIPTION": "Once per wave: you survive a killing blow, fully restore HP and deal {pos}1000%{/pos} elemental damage to all enemies."
},

"zh": {
	"PHOENIX_FIRE_AURA": "点燃当前射程 {pos}200%{/pos} 范围内的敌人（最大 {pos}500{/pos}），每秒造成 {pos}200%{/pos}[img=15x15]res://items/stats/elemental_damage.png[/img] + {pos}20%{/pos}[img=15x15]res://items/stats/ranged_damage.png[/img] + {pos}10%{/pos}[img=15x15]res://items/stats/melee_damage.png[/img] + {pos}20%{/pos}[img=15x15]res://items/stats/percent_damage.png[/img]。每2个燃烧敌人获得 {pos}+5{/pos} 生命回复（最多 {pos}+50{/pos}）。攻击速度缩短触发间隔（递减效益，最低 {pos}0.35秒{/pos}，约 {pos}186{/pos}[img=15x15]res://items/stats/attack_speed.png[/img] 时达到）。",
	"PHOENIX_CHAR_DESCRIPTION": "不死的火焰之鸟。无法装备武器，但它的存在本身就会点燃世界。",
	"ITEM_EMBER_CORE": "凤凰之核",
	"ITEM_SMOLDERING_FEATHER": "余烬之羽",
	"ITEM_ASHEN_SHROUD": "灰烬斗篷",
	"ASHEN_SHROUD_BURN_DESCRIPTION": "燃烧中的敌人在死亡时会点燃附近的敌人。",
	"ITEM_PHOENIX_TEAR": "凤凰之泪",
	"PHOENIX_TEAR_DESCRIPTION": "每波一次：你会从致命一击中存活，完全恢复 HP，并对所有敌人造成 {pos}1000%{/pos} 元素伤害。"
},

"ja": {
	"PHOENIX_FIRE_AURA": "現在の射程の {pos}200%{/pos} の範囲内の敵を燃焼させ（最大 {pos}500{/pos}）、毎秒 {pos}200%{/pos}[img=15x15]res://items/stats/elemental_damage.png[/img] + {pos}20%{/pos}[img=15x15]res://items/stats/ranged_damage.png[/img] + {pos}10%{/pos}[img=15x15]res://items/stats/melee_damage.png[/img] + {pos}20%{/pos}[img=15x15]res://items/stats/percent_damage.png[/img] のダメージを与える。燃焼中の敵2体ごとに {pos}+5{/pos} HP回復を得る（最大 {pos}+50{/pos}）。攻撃速度は逓減効率で炎の間隔を短縮（最低 {pos}0.35秒{/pos}、約 {pos}186{/pos}[img=15x15]res://items/stats/attack_speed.png[/img] で到達）。",
	"PHOENIX_CHAR_DESCRIPTION": "不死の火の鳥。武器を装備できないが、その存在だけで世界を炎に包む。",
	"ITEM_EMBER_CORE": "フェニックスコア",
	"ITEM_SMOLDERING_FEATHER": "くすぶる羽",
	"ITEM_ASHEN_SHROUD": "灰のヴェール",
	"ASHEN_SHROUD_BURN_DESCRIPTION": "燃焼中の敵は死亡時に周囲の敵を燃やす。",
	"ITEM_PHOENIX_TEAR": "フェニックスの涙",
	"PHOENIX_TEAR_DESCRIPTION": "1ウェーブに1回：致命的なダメージを受けても生き残り、HPを全回復し、すべての敵に {pos}1000%{/pos} の属性ダメージを与える。"
	},
}


func register() -> void:
	var raw_pos = ProgressData.settings.get("color_positive", Color.green.to_html())
	var raw_neg = ProgressData.settings.get("color_negative", Color.red.to_html())

	var clr_pos = "[color=#" + raw_pos + "]"
	var clr_neg = "[color=#" + raw_neg + "]"
	var clr_end = "[/color]"

	for locale in TRANSLATIONS:
		var t = Translation.new()
		t.locale = locale
		for key in TRANSLATIONS[locale]:
			var text = TRANSLATIONS[locale][key]
			text = text.replace("{pos}", clr_pos)
			text = text.replace("{/pos}", clr_end)
			text = text.replace("{neg}", clr_neg)
			text = text.replace("{/neg}", clr_end)
			t.add_message(key, text)
		TranslationServer.add_translation(t)
