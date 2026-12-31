# Build 390: Orchestral MP3 Battle Stingers for Adaptive Music.
# Loads real-instrument symphonic MP3 stingers from res://assets/audio/stingers/
# directly via FileAccess (no .import required) for key Honorverse naval battle beats:
# first salvo, friendly/hostile capital ship loss, enemy surrender, battle victory, battle defeat.
# Multi-variant cues (e.g. capital_loss_friendly) alternate cleanly on each trigger/audition.
class_name MusicStingers
extends RefCounted

const STINGER_DIR := "res://assets/audio/stingers"

const STINGER_KINDS := [
	"first_salvo",
	"capital_loss_friendly",
	"capital_loss_hostile",
	"enemy_surrender",
	"battle_victory",
	"battle_defeat",
]

# Ordered MP3 file mapping for each stinger kind (supports multiple alternating variants).
const STINGER_FILES := {
	"first_salvo": [
		"res://assets/audio/stingers/first_salvo.mp3",
	],
	"capital_loss_friendly": [
		"res://assets/audio/stingers/capital_loss_friendly_1.mp3",
		"res://assets/audio/stingers/capital_loss_friendly_2.mp3",
	],
	"capital_loss_hostile": [
		"res://assets/audio/stingers/capital_loss_hostile.mp3",
	],
	"enemy_surrender": [
		"res://assets/audio/stingers/enemy_surrender.mp3",
	],
	"battle_victory": [
		"res://assets/audio/stingers/battle_victory.mp3",
	],
	"battle_defeat": [
		"res://assets/audio/stingers/battle_defeat.mp3",
	],
}

# Per-stinger cooldown in milliseconds so clustered detonations never muddy the mix.
const COOLDOWNS_MS := {
	"first_salvo": 60000,
	"capital_loss_friendly": 12000,
	"capital_loss_hostile": 10000,
	"enemy_surrender": 9000,
	"battle_victory": 12000,
	"battle_defeat": 12000,
}

# Musical linear gain balance relative to Music volume.
const BASE_GAINS := {
	"first_salvo": 0.86,
	"capital_loss_friendly": 0.90,
	"capital_loss_hostile": 0.88,
	"enemy_surrender": 0.84,
	"battle_victory": 0.92,
	"battle_defeat": 0.90,
}

# Fallback music-bed duck duration (seconds) if stream length is unavailable.
const DUCK_DURATIONS := {
	"first_salvo": 5.6,
	"capital_loss_friendly": 7.0,
	"capital_loss_hostile": 5.5,
	"enemy_surrender": 5.8,
	"battle_victory": 6.0,
	"battle_defeat": 4.8,
}

var _cache: Dictionary = {}
var _variant_cursor: Dictionary = {}


func get_all_streams(kind: String) -> Array[AudioStream]:
	var out: Array[AudioStream] = []
	if not (kind in STINGER_KINDS):
		return out
	if _cache.has(kind):
		var cached: Array = _cache[kind] as Array
		for item in cached:
			if item is AudioStream:
				out.append(item as AudioStream)
		return out
	var paths: Array = STINGER_FILES.get(kind, []) as Array
	for p_v in paths:
		var res_path: String = str(p_v)
		var mp3: AudioStreamMP3 = _load_mp3(res_path)
		if mp3 != null:
			out.append(mp3)
	_cache[kind] = out
	return out


func get_stream(kind: String) -> AudioStream:
	var list: Array[AudioStream] = get_all_streams(kind)
	if list.is_empty():
		return null
	if list.size() == 1:
		return list[0]
	var idx: int = int(_variant_cursor.get(kind, 0)) % list.size()
	_variant_cursor[kind] = (idx + 1) % list.size()
	return list[idx]


func variant_count(kind: String) -> int:
	return get_all_streams(kind).size()


func prewarm_all() -> void:
	for k in STINGER_KINDS:
		get_all_streams(k)


func clear_cache() -> void:
	_cache.clear()
	_variant_cursor.clear()


static func duck_duration_for(kind: String) -> float:
	return float(DUCK_DURATIONS.get(kind, 5.5))


static func base_gain_for(kind: String) -> float:
	return float(BASE_GAINS.get(kind, 0.86))


static func cooldown_ms_for(kind: String) -> int:
	return int(COOLDOWNS_MS.get(kind, 10000))


static func _load_mp3(res_path: String) -> AudioStreamMP3:
	if res_path == "" or not FileAccess.file_exists(res_path):
		return null
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(res_path)
	if bytes.is_empty():
		return null
	var mp3 := AudioStreamMP3.new()
	mp3.data = bytes
	mp3.loop = false
	return mp3
