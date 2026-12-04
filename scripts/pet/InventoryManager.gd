extends RefCounted
class_name InventoryManager

const DEFAULT_ITEMS := {
	"starlight_cookie": 3,
	"spring_dew": 3,
	"stardust_candy": 3,
	"energy_pack": 3,
}

const ITEM_DATA := {
	"starlight_cookie": {"name": "星光餅乾", "effect": "飢餓 +20、心情 +5", "status": {"hunger": 20.0, "mood": 5.0}},
	"spring_dew": {"name": "靈泉露水", "effect": "精力 +25、健康 +5", "status": {"energy": 25.0, "health": 5.0}},
	"stardust_candy": {"name": "星塵糖果", "effect": "心情 +20、親密度 +8", "status": {"mood": 20.0, "affinity": 8.0}},
	"energy_pack": {"name": "元氣補給包", "effect": "飢餓 +15、精力 +15、健康 +10", "status": {"hunger": 15.0, "energy": 15.0, "health": 10.0}},
}

var quantities: Dictionary = DEFAULT_ITEMS.duplicate(true)


func load_data(saved: Variant) -> void:
	quantities = DEFAULT_ITEMS.duplicate(true)
	if saved is Dictionary:
		for item_id in DEFAULT_ITEMS:
			quantities[item_id] = maxi(0, int(saved.get(item_id, DEFAULT_ITEMS[item_id])))


func get_items() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item_id in ITEM_DATA:
		var item: Dictionary = ITEM_DATA[item_id].duplicate(true)
		item["id"] = item_id
		item["quantity"] = int(quantities.get(item_id, 0))
		result.append(item)
	return result


func use_item(item_id: String, status: Dictionary) -> Dictionary:
	if not ITEM_DATA.has(item_id) or int(quantities.get(item_id, 0)) <= 0:
		return {"success": false, "message": "道具數量不足。"}
	quantities[item_id] = int(quantities[item_id]) - 1
	var effects: Dictionary = ITEM_DATA[item_id]["status"]
	for key in effects:
		status[key] = clampf(float(status.get(key, 0.0)) + float(effects[key]), 0.0, 100.0)
	var item: Dictionary = ITEM_DATA[item_id]
	return {"success": true, "message": "已使用%s。" % item["name"]}


func replenish_for_test(amount: int = 3) -> void:
	for item_id in DEFAULT_ITEMS:
		quantities[item_id] = maxi(0, amount)


func reset_for_test() -> void:
	quantities = DEFAULT_ITEMS.duplicate(true)
