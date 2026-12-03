extends RefCounted
class_name MonsterData

const COMMON_MONSTERS: Array[Dictionary] = [
	{"id": "slime", "name": "草原史萊姆", "hp": 12, "exp": 5, "drop": "黏液"},
	{"id": "mushroom", "name": "小菇菇", "hp": 18, "exp": 8, "drop": "蘑菇"},
	{"id": "bat", "name": "夜行蝙蝠", "hp": 15, "exp": 7, "drop": "蝙蝠翅膀"}
]

const RARE_MONSTERS: Array[Dictionary] = [
	{"id": "golden_slime", "name": "黃金史萊姆", "hp": 45, "exp": 35, "drop": "金色核心"},
	{"id": "forest_guardian", "name": "森林守護者", "hp": 70, "exp": 55, "drop": "古樹種子"},
	{"id": "moon_wolf", "name": "月影狼", "hp": 58, "exp": 48, "drop": "月光毛皮"}
]

static func random_common() -> Dictionary:
	return COMMON_MONSTERS.pick_random().duplicate(true)

static func random_rare() -> Dictionary:
	return RARE_MONSTERS.pick_random().duplicate(true)
