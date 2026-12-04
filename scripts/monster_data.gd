extends RefCounted
class_name MonsterData

const DEFAULT_MONSTER := {
	"monster_id": "MON-001-0001",
	"species_id": "MON-001",
	"name": "星紋靈犬",
	"level": 1,
	"experience": 0,
	"life_stage": "Baby",
	"personality": "忠誠",
	"genes": {},
	"stats": {"hp": 30, "atk": 6, "def": 8, "spd": 5, "int": 4, "luck": 5},
	"skills": [],
	"equipment": {"head": "", "body": "", "back": "", "weapon": "", "accessory": ""},
	"condition": {"hunger": 100, "mood": 70, "energy": 100, "affinity": 0, "health": 100},
	"evolution_history": [],
	"created_at": 0
}

static func create_default() -> Dictionary:
	var monster := DEFAULT_MONSTER.duplicate(true)
	monster["created_at"] = int(Time.get_unix_time_from_system())
	return monster
