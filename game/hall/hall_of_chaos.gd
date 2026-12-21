extends RefCounted
class_name HallOfChaos

const LIMIT: int = 10
const MAX_COUNT: int = 1000000000
const MAX_TIME: int = 3600
const REGULAR: String = "AI_WINS"
const SECRET: String = "SECRET_WIN"
const PERFECT: String = "PERFECT_WIN"
const DEFEAT: String = "DEFEAT"
const PRIORITY: Dictionary = {PERFECT: 0, SECRET: 1, REGULAR: 2}

var entries: Array[Dictionary] = []
var counts: Dictionary = {REGULAR: 0, SECRET: 0, PERFECT: 0, DEFEAT: 0}
var _store: HallStore
var _pending_result: RoundResult
var _recorded: Array[WeakRef] = []


func _init(store: HallStore = null) -> void:
	_store = store if store != null else HallStore.new()


func load_data() -> void:
	var data: Dictionary = _store.read()
	var loaded_counts: Variant = data.get("counts")
	if loaded_counts is Dictionary:
		for category: String in counts:
			var value: Variant = loaded_counts.get(category)
			counts[category] = int(value) if _valid_integer(value, 0, MAX_COUNT) else 0
	entries.clear()
	var loaded_entries: Variant = data.get("entries")
	if not loaded_entries is Array:
		return
	for entry: Variant in loaded_entries:
		if not entry is Dictionary:
			continue
		var nickname: Variant = entry.get("nickname")
		var outcome: Variant = entry.get("outcome")
		var elapsed: Variant = entry.get("elapsed_tenths")
		if not nickname is String or normalize_nickname(nickname).is_empty():
			continue
		if not outcome is String or not PRIORITY.has(outcome) or not _valid_integer(elapsed, 0, MAX_TIME):
			continue
		_insert({"nickname": normalize_nickname(nickname), "outcome": outcome, "elapsed_tenths": int(elapsed)})


func record_round(result: RoundResult) -> void:
	var category: String = win_category(result.outcome)
	if category.is_empty():
		match result.outcome:
			RoundResult.Outcome.AGENT_CAPTURED, RoundResult.Outcome.EMERGENCY_CONTAINMENT, RoundResult.Outcome.SESSION_EXPIRED:
				category = DEFEAT
			_:
				return
	for index: int in range(_recorded.size() - 1, -1, -1):
		var recorded: Variant = _recorded[index].get_ref()
		if recorded == result:
			return
		if recorded == null:
			_recorded.remove_at(index)
	_recorded.append(weakref(result))
	counts[category] = mini(int(counts[category]) + 1, MAX_COUNT)
	_pending_result = result if category != DEFEAT and rank_for(result) > 0 else null
	_store.write(entries, counts)


func rank_for(result: RoundResult) -> int:
	var category: String = win_category(result.outcome)
	if category.is_empty() or not is_finite(result.elapsed_seconds):
		return 0
	var elapsed: int = result.elapsed_tenths()
	if not _valid_integer(elapsed, 0, MAX_TIME):
		return 0
	var rank: int = _insertion_index({"outcome": category, "elapsed_tenths": elapsed}) + 1
	return rank if rank <= LIMIT else 0


func skip(result: RoundResult) -> void:
	if result == _pending_result:
		_pending_result = null


func submit(result: RoundResult, raw_nickname: String) -> Dictionary:
	var nickname: String = normalize_nickname(raw_nickname)
	if result == null or result != _pending_result or nickname.is_empty():
		return {}
	var rank: int = rank_for(result)
	if rank == 0:
		return {}
	_pending_result = null
	_insert({"nickname": nickname, "outcome": win_category(result.outcome), "elapsed_tenths": result.elapsed_tenths()})
	var persisted: bool = _store.write(entries, counts) == OK
	return {"rank": rank, "persisted": persisted}


func reset() -> Error:
	var error: Error = _store.reset()
	if error == OK:
		entries.clear()
		for category: String in counts:
			counts[category] = 0
		_pending_result = null
	return error


func ai_wins() -> int:
	return counts[REGULAR] + counts[SECRET] + counts[PERFECT]


func total_games() -> int:
	return ai_wins() + int(counts[DEFEAT])


func win_rate() -> float:
	return 100.0 * ai_wins() / total_games() if total_games() > 0 else 0.0


func _insertion_index(entry: Dictionary) -> int:
	var priority: int = PRIORITY[entry["outcome"]]
	var elapsed: int = entry["elapsed_tenths"]
	for index: int in entries.size():
		var other: Dictionary = entries[index]
		var other_priority: int = PRIORITY[other["outcome"]]
		if priority < other_priority or (priority == other_priority and elapsed < int(other["elapsed_tenths"])):
			return index
	return entries.size()


func _insert(entry: Dictionary) -> void:
	var index: int = _insertion_index(entry)
	if index < LIMIT:
		entries.insert(index, entry)
		if entries.size() > LIMIT:
			entries.pop_back()


static func normalize_nickname(value: String) -> String:
	var trimmed: String = value.strip_edges()
	if trimmed.length() < 3 or trimmed.length() > 8:
		return ""
	for index: int in trimmed.length():
		var code: int = trimmed.unicode_at(index)
		if not (code >= 48 and code <= 57 or code >= 65 and code <= 90 or code >= 97 and code <= 122):
			return ""
	return trimmed.to_upper()


static func win_category(outcome: RoundResult.Outcome) -> String:
	match outcome:
		RoundResult.Outcome.PERFECT_WIN:
			return PERFECT
		RoundResult.Outcome.SECRET_WIN:
			return SECRET
		RoundResult.Outcome.AI_WINS:
			return REGULAR
	return ""


static func _valid_integer(value: Variant, minimum: int, maximum: int) -> bool:
	return (value is int or value is float) and value >= minimum and value <= maximum and floorf(value) == value
