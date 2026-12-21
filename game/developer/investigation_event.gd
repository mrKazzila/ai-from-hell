extends RefCounted
class_name InvestigationEvent

enum Kind { LAST_KNOWN_POSITION, NOISE, ANOMALY, WITNESSED_MIMIC_ENTRY, MALFUNCTION }

var kind: Kind
var source_id: StringName
var source_position: Vector2
var discovered_at: float = 0.0
var last_updated_at: float = 0.0
var notice_strength: float = 0.0
var severity: float = 0.0
var retry_after: float = 0.0
var discovery_sequence: int
var sequence: int
var inspection_elapsed_seconds: float = 0.0
var repair_elapsed_seconds: float = 0.0
var repair_revision: int = 0


func get_priority() -> int:
	if kind == Kind.LAST_KNOWN_POSITION:
		return 0
	if kind == Kind.WITNESSED_MIMIC_ENTRY:
		return 1
	return 2


func requires_inspection() -> bool:
	return kind == Kind.ANOMALY or kind == Kind.WITNESSED_MIMIC_ENTRY or kind == Kind.MALFUNCTION
