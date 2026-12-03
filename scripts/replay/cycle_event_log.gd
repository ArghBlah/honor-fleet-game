class_name CycleEventLog
extends RefCounted

var cycle_number: int = 0
var duration: float = 10.0
var start_game_time: float = 0.0
var start_snapshot: Dictionary = {}
var end_snapshot: Dictionary = {}
var events: Array[Dictionary] = []
var samples: Array[Dictionary] = []
var sealed: bool = false

func begin(new_cycle_number: int, new_start_game_time: float, snapshot: Dictionary, cycle_duration: float = 10.0) -> void:
	cycle_number = new_cycle_number
	start_game_time = new_start_game_time
	duration = cycle_duration
	start_snapshot = snapshot.duplicate(true)
	end_snapshot = {}
	events.clear()
	samples.clear()
	sealed = false
	record(0.0, "cycle_start", {"cycle": cycle_number})

func record(cycle_time: float, event_type: String, payload: Dictionary = {}) -> void:
	if sealed:
		return
	var entry := {
		"time": clampf(cycle_time, 0.0, duration),
		"type": event_type,
		"payload": payload.duplicate(true),
	}
	events.append(entry)

func sample(cycle_time: float, snapshot: Dictionary) -> void:
	if sealed:
		return
	samples.append({
		"time": clampf(cycle_time, 0.0, duration),
		"snapshot": snapshot.duplicate(true),
	})

func finish(snapshot: Dictionary) -> void:
	if sealed:
		return
	end_snapshot = snapshot.duplicate(true)
	# Guarantee an exact T+duration frame. Timed sampling can otherwise stop
	# one physics step before the endpoint (for example T+9.927 of 10.0).
	sample(duration, end_snapshot)
	record(duration, "cycle_end", {"cycle": cycle_number})
	sealed = true

func event_count() -> int:
	return events.size()

func events_at_or_before(replay_time: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for event in events:
		if float(event["time"]) <= replay_time:
			result.append(event)
	return result

func snapshot_at(replay_time: float) -> Dictionary:
	var best := start_snapshot
	for item in samples:
		if float(item["time"]) <= replay_time:
			best = item["snapshot"]
		else:
			break
	if replay_time >= duration and not end_snapshot.is_empty():
		best = end_snapshot
	return best.duplicate(true)

func summary() -> String:
	return "Cycle %d: %d events, %d timeline samples" % [cycle_number, events.size(), samples.size()]
