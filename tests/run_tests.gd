extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := load("res://scenes/main.tscn") as PackedScene
	assert(scene != null, "Main scene must load")
	var game = scene.instantiate()
	root.add_child(game)
	await process_frame

	# Start from a deterministic empty pending queue (a prior user save may contain entries).
	game.encounter_queue.restore([])
	game.battle_active = false
	# Rare encounters are queued only; they never auto-open a battle.
	game._spawn_rare_encounter()
	assert(game.encounter_queue.size() == 1, "Rare encounter should enter pending queue")
	assert(not game.battle_active, "Rare encounter must not force a battle")
	assert(not game.queue_open, "Rare encounter must not open the queue panel")
	game._begin_battle(0)
	assert(game.battle_active, "Selecting a pending encounter should begin battle")
	assert(game.encounter_queue.size() == 0, "Selected encounter should leave the pending queue")
	assert(game.battle_panel_open, "Manual selection should open the battle panel")
	game.battle_panel_open = false
	assert(game.battle_active, "Hiding the battle panel must preserve the active encounter")
	game.battle_panel_open = true
	var old_exp: int = game.exp_points
	while game.battle_enemy_hp > 0:
		game._battle_attack()
	assert(game.exp_points > old_exp, "Rare victory should award EXP")
	game.battle_active = false
	game.battle_enemy.clear()

	# Common enemy auto-combat remains independent of the queue.
	game._spawn_common_enemy()
	assert(not game.enemy.is_empty(), "Common enemy should spawn")
	var guard := 0
	while not game.enemy.is_empty() and guard < 20:
		game._auto_attack_common()
		guard += 1
	assert(game.enemy.is_empty(), "Common enemy should be defeated automatically")
	assert(not game.battle_active, "Common enemy must not open a battle")
	assert(not game.items.is_empty(), "Common enemy should drop an item")

	# Queue cap and FIFO order.
	var q := EncounterQueue.new()
	for i in range(5):
		assert(q.enqueue({"id": str(i)}))
	assert(not q.enqueue({"id": "overflow"}), "Queue must cap at five")
	assert(q.pop().id == "0", "Queue must preserve FIFO")
	q.restore([{"id":"a"},{"id":"b"},{"id":"c"},{"id":"d"},{"id":"e"},{"id":"f"}])
	assert(q.size() == 5 and q.peek().id == "a", "Restore must respect queue cap")

	# A full rare queue must not block normal auto-farming.
	game.encounter_queue.restore([{"id":"1"},{"id":"2"},{"id":"3"},{"id":"4"},{"id":"5"}])
	game._spawn_rare_encounter()
	assert(game.encounter_queue.size() == 5, "Full queue must reject extra rare encounters")
	game._spawn_common_enemy()
	guard = 0
	while not game.enemy.is_empty() and guard < 20:
		game._auto_attack_common()
		guard += 1
	assert(game.enemy.is_empty(), "Common auto-farming must continue at queue capacity")

	print("PASS: desktop pet scene, deferred rare queue, manual battle selection, common auto-combat, queue cap/FIFO, full-queue farming")
	game.queue_free()
	quit()
