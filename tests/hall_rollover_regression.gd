extends SceneTree


func _initialize() -> void:
	var path: String = "res://build/hall-rollover-repro-%d.json" % OS.get_process_id()
	var hall: HallOfChaos = HallOfChaos.new(HallStore.new(path))
	hall.load_data(1000)
	var result: RoundResult = RoundResult.new(RoundResult.Outcome.PERFECT_WIN, 115, 8, 10.0, true)
	hall.record_round(result, 1000)
	hall.tick(11800)
	var saved: Dictionary = hall.submit(result, "LATE", 11860)
	var restored: HallOfChaos = HallOfChaos.new(HallStore.new(path))
	restored.load_data(11860)
	var passed: bool = saved.get("rank") == 1 and restored.entries.size() == 1 and restored.leaderboard_expires_at == 22660 and restored.total_games() == 1
	print("%s | pending score survives rollover and reload | saved=%s entries=%s expires=%d games=%d" % ["PASS" if passed else "FAIL", saved, restored.entries, restored.leaderboard_expires_at, restored.total_games()])
	DirAccess.remove_absolute(path)
	quit(0 if passed else 1)
