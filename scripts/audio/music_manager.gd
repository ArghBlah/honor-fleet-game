# Build 337: Adaptive Orchestral Soundtrack Engine with Dual-Deck Equal-Power Crossfading.
# Auto-discovers tracks under res://assets/music/ (Intro_*, 4X_*, Battle_*), plays gapless
# OGG Vorbis (or MP3 fallback) directly without requiring .import files, and exposes
# Stellaris-style playlist & transport controls for SettingsOverlay.
class_name MusicManager
extends RefCounted

const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const MusicStingersType = preload("res://scripts/audio/music_stingers.gd")

signal track_changed(info: Dictionary)
signal playback_state_changed(is_playing: bool)

const MUSIC_DIR := "res://assets/music"
const SUITES_DIR := "res://assets/music/suites"
const SUITE_STEM_ORDER := ["stalk", "engaged", "climax"]
# Procedural placeholder suites disabled from active playback until replaced with Suno/Lyria tracks.
const DISABLED_PLACEHOLDER_SUITES := ["hyper_ambush", "manticore_defense"]
const BATTLE_BRIDGE_PATH := "res://assets/audio/stingers/battle_bridge.mp3"
const CONTEXT_ORDER := ["intro", "4x", "battle"]
const CONTEXT_LABELS := {
	"intro": "INTRO",
	"4x": "4X GALAXY",
	"battle": "BATTLE",
}
# Build 387/418: Adaptive music sub-states within 4X and Battle contexts.
const SUBSTATE_LABELS := {
	"intro_main": "TITLE",
	"4x_peace": "PEACE",
	"4x_tension": "TENSION",
	"4x_somber": "SOMBER",
	"battle_stalk": "STALK",
	"battle_engaged": "ENGAGED",
	"battle_climax": "CLIMAX",
	"battle_suite": "ADAPTIVE SUITE",
}
const SUBSTATE_INTENSITY := {
	"intro_main": 0,
	"4x_peace": 0,
	"4x_tension": 1,
	"4x_somber": 1,
	"battle_stalk": 0,
	"battle_engaged": 1,
	"battle_climax": 2,
}
const FACTION_THEME_WEIGHT := 0.60
const SUITE_STEM_FADE_SEC := 2.0
const SUITE_ESCALATE_HOLD_SEC := 0.6
const SUITE_DEESCALATE_HOLD_SEC := 2.5
const CONTEXT_XFADE_SEC := 1.8
const SUBSTATE_XFADE_SEC := 2.8
const SUBSTATE_ESCALATE_MIN_SEC := 10.0
const SUBSTATE_DEESCALATE_MIN_SEC := 28.0
const SUBSTATE_ESCALATE_HOLD_SEC := 1.5
const SUBSTATE_DEESCALATE_HOLD_SEC := 4.0
const LOOP_XFADE_SEC := 2.4
const MANUAL_XFADE_SEC := 0.45
const MUSIC_MAX_LINEAR := 0.72
const STINGER_DUCK_GAIN := 0.56
const STREAM_CACHE_MAX := 8
const SILENCE_4X_PEACE_MIN := 12.0
const SILENCE_4X_PEACE_MAX := 28.0
const SILENCE_BATTLE_OPEN_MIN := 6.0
const SILENCE_BATTLE_OPEN_MAX := 14.0

var g: Control
var _deck_a: AudioStreamPlayer
var _deck_b: AudioStreamPlayer
var _stinger_player: AudioStreamPlayer
var _stingers: MusicStingersType = null
var _stinger_cooldowns: Dictionary = {}
var _duck_hold_sec: float = 0.0
var _duck_gain: float = 1.0
var _active_deck: int = 0
var _tracks: Array[Dictionary] = []
var _stream_cache: Dictionary = {}
var _stream_lru: Array[String] = []
var _current_track_id: String = ""
var _current_context: String = ""
var _current_substate: String = ""
var _active_faction: String = ""
var _pending_substate: String = ""
var _pending_substate_sec: float = 0.0
var _track_elapsed_sec: float = 0.0
var _manual_context_override: bool = false
var _paused: bool = false
var _base_linear: float = 0.45
var _xfade_active: bool = false
var _xfade_t: float = 0.0
var _xfade_dur: float = 1.8
var _fade_in_only: bool = false
var _fade_out_only: bool = false
var _fade_out_start_gain: float = 1.0
var _silence_remaining_sec: float = 0.0
var _silence_reason: String = ""
var _deck_a_gain: float = 0.0
var _deck_b_gain: float = 0.0
var _suite_stem_gains: Array[float] = [1.0, 0.0, 0.0]
var _battle_bridge_stream: AudioStream = null
var _history: Array[String] = []
var _shuffle_bags: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _prefetch_task_id: int = -1
var _prefetch_tid: String = ""
var _prefetch_result: Dictionary = {}
var _prefetched_next_id: String = ""
var _shutdown_requested: bool = false


func _init(host: Control = null) -> void:
	g = host
	_rng.randomize()


func setup() -> void:
	scan_tracks()
	sync_volume_from_settings()
	if g == null:
		return
	var music_bus: StringName = &"Music" if AudioServer.get_bus_index("Music") >= 0 else &"Master"
	if _deck_a == null:
		_deck_a = AudioStreamPlayer.new()
		_deck_a.name = "MusicDeckA"
		_deck_a.bus = music_bus
		_deck_a.volume_db = -80.0
		g.add_child(_deck_a)
	else:
		_deck_a.bus = music_bus
	if _deck_b == null:
		_deck_b = AudioStreamPlayer.new()
		_deck_b.name = "MusicDeckB"
		_deck_b.bus = music_bus
		_deck_b.volume_db = -80.0
		g.add_child(_deck_b)
	else:
		_deck_b.bus = music_bus
	var stinger_bus: StringName = &"Music_Stingers" if AudioServer.get_bus_index("Music_Stingers") >= 0 else music_bus
	if _stinger_player == null:
		_stinger_player = AudioStreamPlayer.new()
		_stinger_player.name = "MusicStingerPlayer"
		_stinger_player.bus = stinger_bus
		_stinger_player.volume_db = -80.0
		g.add_child(_stinger_player)
	else:
		_stinger_player.bus = stinger_bus
	if _stingers == null:
		_stingers = MusicStingersType.new()
	if DisplayServer.get_name() != "headless":
		_stingers.prewarm_all()


static func format_time(sec: float) -> String:
	var s: int = maxi(0, int(floor(sec if is_finite(sec) else 0.0)))
	var mins: int = s / 60
	var rem: int = s % 60
	return "%d:%02d" % [mins, rem]


static func context_label(ctx: String) -> String:
	return str(CONTEXT_LABELS.get(ctx, ctx.to_upper()))


static func substate_label(sub: String) -> String:
	return str(SUBSTATE_LABELS.get(sub, ""))


static func context_and_substate_label(ctx: String, sub: String) -> String:
	var base_lbl: String = context_label(ctx)
	var sub_lbl: String = substate_label(sub)
	if sub_lbl == "" or ctx == "intro":
		return base_lbl
	return "%s · %s" % [base_lbl, sub_lbl]


# Build 418 (Packet 19): Normalize player/polity faction IDs and classify faction-tagged 4X themes.
static func normalize_faction_id(raw: String) -> String:
	var low: String = raw.strip_edges().to_lower()
	if low == "":
		return ""
	if low.find("manticor") >= 0 or low == "rmn" or low.find("star_kingdom") >= 0 or low.find("star kingdom") >= 0:
		return "manticore"
	if low.find("haven") >= 0 or low == "prn" or low.find("iron_republic") >= 0 or low.find("iron republic") >= 0:
		return "haven"
	if low.find("anderm") >= 0 or low == "ian" or low.find("imperial_march") >= 0:
		return "andermani"
	if low.find("silesi") >= 0 or low.find("corsair") >= 0:
		return "silesia"
	return low


static func classify_track_faction(stem: String) -> String:
	var low: String = stem.to_lower()
	if low.find("manticore") >= 0 or low.find("star_kingdom") >= 0 or low.find("rmn_") >= 0:
		return "manticore"
	if low.find("haven") >= 0 or low.find("iron_republic") >= 0 or low.find("prn_") >= 0:
		return "haven"
	if low.find("andermani") >= 0 or low.find("imperial_march") >= 0:
		return "andermani"
	if low.find("silesia") >= 0 or low.find("corsair") >= 0:
		return "silesia"
	return ""


static func _format_suite_title(dir_name: String) -> String:
	var parts: PackedStringArray = dir_name.replace("-", "_").split("_", false)
	var words: PackedStringArray = []
	for p in parts:
		var w: String = str(p).strip_edges()
		if w != "":
			words.append(w.substr(0, 1).to_upper() + w.substr(1).to_lower())
	return " ".join(words) if not words.is_empty() else dir_name


# Build 387/399: Classify any auto-discovered soundtrack stem into its musical sub-state.
static func classify_track_substate(ctx: String, stem: String) -> String:
	var low: String = stem.to_lower()
	if ctx == "intro":
		return "intro_main"
	if ctx == "4x":
		if low.find("grief") >= 0 or low.find("elegy") >= 0 or low.find("requiem") >= 0 or low.find("unresolved") >= 0 or low.find("passacaglia") >= 0 or low.find("dignified") >= 0:
			return "4x_somber"
		if low.find("stalk") >= 0 or low.find("clock") >= 0 or low.find("crisis") >= 0 or low.find("tension") >= 0 or low.find("war") >= 0 or low.find("ostinato") >= 0 or low.find("bolero") >= 0 or low.find("resolve") >= 0:
			return "4x_tension"
		return "4x_peace"
	if ctx == "battle":
		if low.find("stalk") >= 0 or low.find("tension") >= 0 or low.find("measured") >= 0 or low.find("approach") >= 0 or low.find("passacaglia") >= 0 or low.find("dawn") >= 0:
			return "battle_stalk"
		if low.find("apex") >= 0 or low.find("assault") >= 0 or low.find("iron tide") >= 0 or low.find("climax") >= 0 or low.find("ah oh ah") >= 0:
			return "battle_climax"
		return "battle_engaged"
	return "4x_peace"


# Build 387: Pure adaptive sub-state resolvers for tactical battles and 4X strategic map.
static func resolve_battle_substate(_has_contact: bool, shots_fired: bool, combat_heat: float, capital_lost: bool, close_energy: bool) -> String:
	if capital_lost or close_energy or combat_heat >= 0.78:
		return "battle_climax"
	if shots_fired or combat_heat >= 0.42:
		return "battle_engaged"
	return "battle_stalk"


static func resolve_4x_substate(at_war: bool, has_crisis: bool, recent_heavy_loss: bool) -> String:
	if recent_heavy_loss:
		return "4x_somber"
	if at_war or has_crisis:
		return "4x_tension"
	return "4x_peace"


static func _make_track_id(stem: String) -> String:
	var lower: String = stem.to_lower()
	var out: String = ""
	var prev_us: bool = false
	for i in range(lower.length()):
		var ch: String = lower[i]
		var code: int = ch.unicode_at(0)
		var is_alnum: bool = (code >= 97 and code <= 122) or (code >= 48 and code <= 57)
		if is_alnum:
			out += ch
			prev_us = false
		elif not prev_us and out != "":
			out += "_"
			prev_us = true
	return out.trim_suffix("_")


static func _parse_context_and_title(stem: String) -> Dictionary:
	var low: String = stem.to_lower()
	var ctx: String = "4x"
	var raw_title: String = stem
	if low.begins_with("intro_"):
		ctx = "intro"
		raw_title = stem.substr(6)
	elif low.begins_with("4x_"):
		ctx = "4x"
		raw_title = stem.substr(3)
	elif low.begins_with("battle_"):
		ctx = "battle"
		raw_title = stem.substr(7)
	raw_title = raw_title.replace("_", " ").strip_edges()
	var roman_map: Dictionary = {
		"-2": " II",
		"-3": " III",
		"-4": " IV",
		"-5": " V",
		"(1)": " II",
		"(2)": " II",
		"(3)": " III",
		"(4)": " IV",
		"(5)": " V",
	}
	for suf_k in roman_map.keys():
		var suf: String = str(suf_k)
		if raw_title.ends_with(suf):
			raw_title = raw_title.substr(0, raw_title.length() - suf.length()).strip_edges() + str(roman_map[suf_k])
			break
	if raw_title == "":
		raw_title = stem
	return {"context": ctx, "title": raw_title}


static func _probe_ogg_duration(res_path: String) -> float:
	var f: FileAccess = FileAccess.open(res_path, FileAccess.READ)
	if f == null:
		return 0.0
	var total_len: int = f.get_length()
	if total_len < 64:
		f.close()
		return 0.0
	var head_sz: int = mini(4096, total_len)
	var head: PackedByteArray = f.get_buffer(head_sz)
	# Locate Vorbis identification header ("\x01vorbis") and read 32-bit LE sample rate at +12
	var sample_rate: int = 0
	for i in range(head.size() - 16):
		if head[i] == 1 and head[i + 1] == 118 and head[i + 2] == 111 and head[i + 3] == 114 and head[i + 4] == 98 and head[i + 5] == 105 and head[i + 6] == 115:
			sample_rate = int(head.decode_u32(i + 12))
			break
	if sample_rate <= 0:
		f.close()
		return 0.0
	var tail_sz: int = mini(65536, total_len)
	f.seek(total_len - tail_sz)
	var tail: PackedByteArray = f.get_buffer(tail_sz)
	f.close()
	var last_granule: int = -1
	for i in range(tail.size() - 14, -1, -1):
		if tail[i] == 79 and tail[i + 1] == 103 and tail[i + 2] == 103 and tail[i + 3] == 83:
			var gran: int = tail.decode_s64(i + 6)
			if gran > 0:
				last_granule = gran
				break
	if last_granule <= 0:
		return 0.0
	return float(last_granule) / float(sample_rate)


static func _probe_mp3_duration(res_path: String) -> float:
	var f: FileAccess = FileAccess.open(res_path, FileAccess.READ)
	if f == null:
		return 0.0
	var total_len: int = f.get_length()
	if total_len < 128:
		f.close()
		return 0.0
	var buf: PackedByteArray = f.get_buffer(mini(16384, total_len))
	f.close()
	var offset: int = 0
	# Skip ID3v2 header if present (syncsafe 28-bit size)
	if buf.size() >= 10 and buf[0] == 73 and buf[1] == 68 and buf[2] == 51:
		var id3_sz: int = ((buf[6] & 0x7F) << 21) | ((buf[7] & 0x7F) << 14) | ((buf[8] & 0x7F) << 7) | (buf[9] & 0x7F)
		offset = 10 + id3_sz
	if offset + 4 >= buf.size():
		return 0.0
	# Find first MPEG audio frame sync (0xFF, 0xE0+)
	var sr_table_v1: Array[int] = [44100, 48000, 32000, 0]
	var br_table_v1l3: Array[int] = [0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320, 0]
	var frame_off: int = -1
	var sr: int = 44100
	var spf: int = 1152
	var br_kbps: int = 160
	var ch_mode: int = 0
	var ver_bits: int = 3
	for i in range(offset, mini(buf.size() - 4, offset + 2048)):
		if buf[i] == 0xFF and (buf[i + 1] & 0xE0) == 0xE0:
			var b1: int = buf[i + 1]
			var b2: int = buf[i + 2]
			var b3: int = buf[i + 3]
			var v: int = (b1 >> 3) & 3
			var layer: int = (b1 >> 1) & 3
			var br_i: int = (b2 >> 4) & 15
			var sr_i: int = (b2 >> 2) & 3
			if v != 1 and layer == 1 and br_i > 0 and br_i < 15 and sr_i < 3:
				frame_off = i
				ver_bits = v
				sr = sr_table_v1[sr_i] if v == 3 else (sr_table_v1[sr_i] / 2 if v == 2 else sr_table_v1[sr_i] / 4)
				spf = 1152 if v == 3 else 576
				br_kbps = br_table_v1l3[br_i]
				ch_mode = (b3 >> 6) & 3
				break
	if frame_off < 0 or sr <= 0:
		return 0.0
	# Check Xing/Info VBR frame count header for exact duration
	var side_len: int = (32 if ch_mode != 3 else 17) if ver_bits == 3 else (17 if ch_mode != 3 else 9)
	var xing_pos: int = frame_off + 4 + side_len
	if xing_pos + 12 <= buf.size():
		var tag: String = buf.slice(xing_pos, xing_pos + 4).get_string_from_ascii()
		if tag == "Xing" or tag == "Info":
			var flags: int = (buf[xing_pos + 4] << 24) | (buf[xing_pos + 5] << 16) | (buf[xing_pos + 6] << 8) | buf[xing_pos + 7]
			if (flags & 1) != 0:
				var frames: int = (buf[xing_pos + 8] << 24) | (buf[xing_pos + 9] << 16) | (buf[xing_pos + 10] << 8) | buf[xing_pos + 11]
				if frames > 0:
					return float(frames * spf) / float(sr)
	# Fallback CBR estimate
	if br_kbps > 0:
		return float(maxi(0, total_len - frame_off)) * 8.0 / float(br_kbps * 1000)
	return 0.0


func scan_tracks() -> Array[Dictionary]:
	_tracks.clear()
	var dir: DirAccess = DirAccess.open(MUSIC_DIR)
	if dir == null:
		return _tracks
	var by_stem: Dictionary = {}
	dir.list_dir_begin()
	var fname: String = dir.get_next()
	while fname != "":
		if not dir.current_is_dir() and not fname.begins_with("."):
			var low: String = fname.to_lower()
			var ext: String = ""
			if low.ends_with(".ogg"):
				ext = "ogg"
			elif low.ends_with(".mp3"):
				ext = "mp3"
			if ext != "":
				var stem: String = fname.substr(0, fname.length() - 4)
				var stem_key: String = stem.to_lower()
				# Prefer mastered .ogg over raw .mp3 if both share the same stem
				if not by_stem.has(stem_key) or ext == "ogg":
					var parsed: Dictionary = _parse_context_and_title(stem)
					var res_path: String = "%s/%s" % [MUSIC_DIR, fname]
					var dur: float = _probe_ogg_duration(res_path) if ext == "ogg" else _probe_mp3_duration(res_path)
					var ctx_s: String = str(parsed["context"])
					by_stem[stem_key] = {
						"id": _make_track_id(stem),
						"stem": stem,
						"title": str(parsed["title"]),
						"context": ctx_s,
						"substate": classify_track_substate(ctx_s, stem),
						"faction": classify_track_faction(stem) if ctx_s == "4x" else "",
						"is_suite": false,
						"path": res_path,
						"ext": ext,
						"duration": dur,
					}
		fname = dir.get_next()
	dir.list_dir_end()
	# Build 418 (Packet 19): Discover phase-locked 3-stem Battle Suites under res://assets/music/suites/<suite_id>/
	var sdir: DirAccess = DirAccess.open(SUITES_DIR)
	if sdir != null:
		sdir.list_dir_begin()
		var sname: String = sdir.get_next()
		while sname != "":
			if sdir.current_is_dir() and not sname.begins_with(".") and not DISABLED_PLACEHOLDER_SUITES.has(sname.to_lower()):
				var stem_paths: Array[String] = []
				var all_ok: bool = true
				for st_name in SUITE_STEM_ORDER:
					var sp: String = "%s/%s/%s.ogg" % [SUITES_DIR, sname, str(st_name)]
					if FileAccess.file_exists(sp):
						stem_paths.append(sp)
					else:
						all_ok = false
						break
				if all_ok and stem_paths.size() == SUITE_STEM_ORDER.size():
					var sid: String = "suite_%s" % _make_track_id(sname)
					by_stem[sid] = {
						"id": sid,
						"stem": sname,
						"title": "%s (Suite)" % _format_suite_title(sname),
						"context": "battle",
						"substate": "battle_suite",
						"faction": "",
						"is_suite": true,
						"suite_paths": stem_paths,
						"path": stem_paths[0],
						"ext": "suite",
						"duration": _probe_ogg_duration(stem_paths[0]),
					}
			sname = sdir.get_next()
		sdir.list_dir_end()
	var raw_list: Array[Dictionary] = []
	for k in by_stem.keys():
		raw_list.append(by_stem[k] as Dictionary)
	raw_list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ia: int = CONTEXT_ORDER.find(str(a["context"]))
		var ib: int = CONTEXT_ORDER.find(str(b["context"]))
		if ia < 0:
			ia = 99
		if ib < 0:
			ib = 99
		if ia != ib:
			return ia < ib
		var sa: bool = bool(a.get("is_suite", false))
		var sb: bool = bool(b.get("is_suite", false))
		if sa != sb:
			return sa
		return str(a["title"]).to_lower() < str(b["title"]).to_lower()
	)
	_tracks = raw_list
	return _tracks


func get_battle_suites() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for tr_d in _tracks:
		if bool(tr_d.get("is_suite", false)):
			out.append(tr_d.duplicate())
	return out


func get_faction_tracks(faction: String) -> Array[Dictionary]:
	var norm: String = normalize_faction_id(faction)
	var out: Array[Dictionary] = []
	for tr_d in _tracks:
		if str(tr_d.get("context", "")) == "4x" and str(tr_d.get("faction", "")) == norm:
			out.append(tr_d.duplicate())
	return out


func set_active_faction(faction: String) -> void:
	_active_faction = normalize_faction_id(faction)


func active_faction() -> String:
	return _active_faction


func is_playing_battle_suite() -> bool:
	var act_p: AudioStreamPlayer = _active_player()
	return act_p != null and act_p.stream is AudioStreamSynchronized


func get_suite_stem_gains() -> Array[float]:
	return _suite_stem_gains.duplicate()


func get_tracks() -> Array:
	var out: Array = []
	for tr_d in _tracks:
		var copy: Dictionary = tr_d.duplicate()
		copy["enabled"] = GameSettingsType.is_music_track_enabled(str(tr_d["id"]))
		copy["is_current"] = (str(tr_d["id"]) == _current_track_id)
		out.append(copy)
	return out


func _find_track(track_id: String) -> Dictionary:
	for tr_d in _tracks:
		if str(tr_d["id"]) == track_id:
			return tr_d
	return {}


func current_substate() -> String:
	return _current_substate


func current_track_info() -> Dictionary:
	var tr_d: Dictionary = _find_track(_current_track_id)
	if tr_d.is_empty():
		return {}
	var copy: Dictionary = tr_d.duplicate()
	copy["enabled"] = GameSettingsType.is_music_track_enabled(_current_track_id)
	copy["is_current"] = true
	copy["active_substate"] = _current_substate
	return copy


func load_track_stream(track_id: String) -> AudioStream:
	var tr_d: Dictionary = _find_track(track_id)
	if tr_d.is_empty():
		return null
	return _load_track_stream(tr_d)


static func _suite_target_gains(substate: String) -> Array[float]:
	match substate:
		"battle_climax":
			return [1.0, 1.0, 1.0]
		"battle_engaged":
			return [1.0, 1.0, 0.0]
		_:
			return [1.0, 0.0, 0.0]


func _apply_suite_stem_volumes(sync_stream: AudioStreamSynchronized) -> void:
	if sync_stream == null:
		return
	var cnt: int = mini(sync_stream.stream_count, _suite_stem_gains.size())
	for i in range(cnt):
		var g_lin: float = clampf(_suite_stem_gains[i], 0.0, 1.0)
		var db_val: float = -60.0 if g_lin <= 0.001 else linear_to_db(g_lin)
		sync_stream.set_sync_stream_volume(i, db_val)


func _build_suite_stream(tr_d: Dictionary) -> AudioStreamSynchronized:
	var paths: Array = tr_d.get("suite_paths", []) as Array
	if paths.size() < SUITE_STEM_ORDER.size():
		return null
	var sync_stream := AudioStreamSynchronized.new()
	sync_stream.stream_count = SUITE_STEM_ORDER.size()
	for i in range(SUITE_STEM_ORDER.size()):
		var sp: String = str(paths[i])
		if not FileAccess.file_exists(sp):
			return null
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(sp)
		if bytes.is_empty():
			return null
		var ogg: AudioStreamOggVorbis = AudioStreamOggVorbis.load_from_buffer(bytes)
		if ogg == null:
			return null
		ogg.loop = true
		sync_stream.set_sync_stream(i, ogg)
	_suite_stem_gains = _suite_target_gains(_current_substate if _current_substate != "" else "battle_stalk")
	_apply_suite_stem_volumes(sync_stream)
	return sync_stream


func _load_track_stream(tr_d: Dictionary) -> AudioStream:
	var tid: String = str(tr_d["id"])
	if _stream_cache.has(tid):
		_stream_lru.erase(tid)
		_stream_lru.append(tid)
		var cached_s: AudioStream = _stream_cache[tid] as AudioStream
		if cached_s is AudioStreamSynchronized:
			_suite_stem_gains = _suite_target_gains(_current_substate if _current_substate != "" else "battle_stalk")
			_apply_suite_stem_volumes(cached_s as AudioStreamSynchronized)
		return cached_s
	var stream: AudioStream = null
	if bool(tr_d.get("is_suite", false)):
		stream = _build_suite_stream(tr_d)
	else:
		var res_path: String = str(tr_d["path"])
		if not FileAccess.file_exists(res_path):
			return null
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(res_path)
		if bytes.is_empty():
			return null
		var ext: String = str(tr_d["ext"])
		if ext == "ogg":
			var ogg: AudioStreamOggVorbis = AudioStreamOggVorbis.load_from_buffer(bytes)
			if ogg != null:
				ogg.loop = false
				stream = ogg
		else:
			var mp3: AudioStreamMP3 = AudioStreamMP3.new()
			mp3.data = bytes
			mp3.loop = false
			stream = mp3
	if stream == null:
		return null
	# Refresh duration with exact decoder length if previously unknown
	var real_len: float = stream.get_length()
	if real_len > 0.1:
		for i in range(_tracks.size()):
			if str(_tracks[i]["id"]) == tid:
				_tracks[i]["duration"] = real_len
				break
	_stream_cache[tid] = stream
	_stream_lru.append(tid)
	while _stream_lru.size() > STREAM_CACHE_MAX:
		var old_id: String = _stream_lru.pop_front()
		if old_id != _current_track_id and _stream_cache.has(old_id):
			_stream_cache.erase(old_id)
	return stream


func _active_player() -> AudioStreamPlayer:
	return _deck_a if _active_deck == 0 else _deck_b


func _inactive_player() -> AudioStreamPlayer:
	return _deck_b if _active_deck == 0 else _deck_a


func _apply_deck_db(player: AudioStreamPlayer, gain01: float) -> void:
	if player == null:
		return
	var eff: float = clampf(gain01 * _base_linear * _duck_gain, 0.0, 1.0)
	if eff <= 0.001:
		player.volume_db = -80.0
	else:
		player.volume_db = linear_to_db(eff)


func sync_volume_from_settings() -> void:
	_base_linear = clampf(GameSettingsType.effective_music_volume() * MUSIC_MAX_LINEAR, 0.0, 1.0)
	_apply_deck_db(_deck_a, _deck_a_gain)
	_apply_deck_db(_deck_b, _deck_b_gain)


# Build 387/389/390: Trigger a real-instrument orchestral MP3 stinger with automatic music-bed ducking.
func play_stinger(kind: String, intensity: float = 1.0, force_audition: bool = false) -> bool:
	if not (kind in MusicStingersType.STINGER_KINDS):
		return false
	if not force_audition and not GameSettingsType.music_stingers_enabled():
		return false
	var now_ms: int = Time.get_ticks_msec()
	var cd_ms: int = MusicStingersType.cooldown_ms_for(kind)
	if not force_audition and _stinger_cooldowns.has(kind) and (now_ms - int(_stinger_cooldowns[kind])) < cd_ms:
		return false
	if not force_audition:
		_stinger_cooldowns[kind] = now_ms
	if _stingers == null:
		_stingers = MusicStingersType.new()
	var stream: AudioStream = _stingers.get_stream(kind)
	if stream == null:
		return false
	if _silence_reason == "battle_open" and (kind == "first_salvo" or kind == "capital_loss_friendly" or kind == "capital_loss_hostile"):
		_silence_remaining_sec = 0.0
		_silence_reason = ""
	var duck_s: float = MusicStingersType.duck_duration_for(kind)
	var slen: float = stream.get_length()
	if slen > 0.5:
		duck_s = clampf(slen - 0.8, 3.0, 9.5)
	_duck_hold_sec = maxf(_duck_hold_sec, duck_s)
	if _stinger_player == null or DisplayServer.get_name() == "headless":
		return true
	var music_vol: float = GameSettingsType.effective_music_volume()
	if not force_audition and music_vol <= 0.001:
		return false
	var eff_vol: float = music_vol if music_vol > 0.001 else 0.65
	var gain: float = clampf(eff_vol * MusicStingersType.base_gain_for(kind) * clampf(intensity, 0.5, 1.25), 0.0, 1.0)
	_stinger_player.stop()
	_stinger_player.stream = stream
	_stinger_player.volume_db = linear_to_db(maxf(0.001, gain))
	_stinger_player.play(0.0)
	return true


# Build 418 (Packet 19): 1.0s timpani/brass transition bridge for legacy single-track battle MP3 crossfades.
func _get_battle_bridge_stream() -> AudioStream:
	if _battle_bridge_stream != null:
		return _battle_bridge_stream
	if not FileAccess.file_exists(BATTLE_BRIDGE_PATH):
		return null
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(BATTLE_BRIDGE_PATH)
	if bytes.is_empty():
		return null
	var mp3 := AudioStreamMP3.new()
	mp3.data = bytes
	mp3.loop = false
	_battle_bridge_stream = mp3
	return _battle_bridge_stream


func play_battle_bridge() -> bool:
	if not GameSettingsType.music_stingers_enabled():
		return false
	var bridge_s: AudioStream = _get_battle_bridge_stream()
	if bridge_s == null:
		return false
	if _stinger_player != null and _stinger_player.playing:
		return false
	_duck_hold_sec = maxf(_duck_hold_sec, 1.0)
	if _stinger_player == null or DisplayServer.get_name() == "headless":
		return true
	var music_vol: float = GameSettingsType.effective_music_volume()
	if music_vol <= 0.001:
		return false
	var gain: float = clampf(music_vol * 0.62, 0.0, 1.0)
	_stinger_player.stop()
	_stinger_player.stream = bridge_s
	_stinger_player.volume_db = linear_to_db(maxf(0.001, gain))
	_stinger_player.play(0.0)
	return true


func _eligible_pool(ctx: String, substate: String = "") -> Array[Dictionary]:
	var mode: String = GameSettingsType.music_context_mode()
	var pool: Array[Dictionary] = []
	if mode == "auto" and ctx != "":
		if substate != "":
			for tr_d in _tracks:
				if str(tr_d["context"]) != ctx or not GameSettingsType.is_music_track_enabled(str(tr_d["id"])):
					continue
				# Build 418: 3-stem Battle Suites match every battle sub-state.
				if ctx == "battle" and bool(tr_d.get("is_suite", false)):
					pool.append(tr_d)
				elif str(tr_d.get("substate", "")) == substate:
					pool.append(tr_d)
		# Graceful fallback if all tracks in the sub-state are unchecked (or 4x_somber falls back to 4x_tension)
		if pool.is_empty() and substate == "4x_somber":
			for tr_d in _tracks:
				if str(tr_d["context"]) == ctx and str(tr_d.get("substate", "")) == "4x_tension" and GameSettingsType.is_music_track_enabled(str(tr_d["id"])):
					pool.append(tr_d)
		# Build 418: In 4X mode, exclude other factions' signature themes when an active faction is set.
		if ctx == "4x" and _active_faction != "":
			var fac_filtered: Array[Dictionary] = []
			for tr_d in pool:
				var tfac: String = str(tr_d.get("faction", ""))
				if tfac == "" or tfac == _active_faction:
					fac_filtered.append(tr_d)
			if not fac_filtered.is_empty():
				pool = fac_filtered
			# Always include the active faction's enabled 4X themes so 60/40 weighting applies across 4X sub-states.
			var seen_f: Dictionary = {}
			for p_tr in pool:
				seen_f[str(p_tr["id"])] = true
			for tr_d in _tracks:
				var tid_f: String = str(tr_d["id"])
				if str(tr_d["context"]) == "4x" and str(tr_d.get("faction", "")) == _active_faction and not seen_f.has(tid_f) and GameSettingsType.is_music_track_enabled(tid_f):
					pool.append(tr_d)
					seen_f[tid_f] = true
		# Build 399: Avoid repeating tiny 1-2 track sub-state pools by padding with remaining enabled tracks from this context.
		if pool.size() < 3:
			var seen_ids: Dictionary = {}
			for p_tr in pool:
				seen_ids[str(p_tr["id"])] = true
			for tr_d in _tracks:
				var tid: String = str(tr_d["id"])
				if str(tr_d["context"]) == ctx and not seen_ids.has(tid) and GameSettingsType.is_music_track_enabled(tid):
					if ctx == "4x" and _active_faction != "" and str(tr_d.get("faction", "")) != "" and str(tr_d.get("faction", "")) != _active_faction:
						continue
					pool.append(tr_d)
					seen_ids[tid] = true
	# If all tracks in current context are unchecked (or mode == "all"), fall back to all enabled tracks
	if pool.is_empty():
		for tr_d in _tracks:
			if GameSettingsType.is_music_track_enabled(str(tr_d["id"])):
				pool.append(tr_d)
	return pool


func _bag_key(ctx: String, substate: String = "") -> String:
	if GameSettingsType.music_context_mode() != "auto" or ctx == "":
		return "all"
	var base_k: String = "%s::%s" % [ctx, substate] if substate != "" else ctx
	if ctx == "4x" and _active_faction != "":
		return "%s::%s" % [base_k, _active_faction]
	return base_k


# Build 418 (Packet 19): 60% faction theme / 40% universal 4X weighted track picker.
func pick_4x_track_for_faction(faction: String, substate: String = "4x_peace", avoid_id: String = "") -> Dictionary:
	var prev_f: String = _active_faction
	_active_faction = normalize_faction_id(faction)
	var pool: Array[Dictionary] = _eligible_pool("4x", substate)
	var res: Dictionary = _pick_shuffled_track(pool, _bag_key("4x", substate), avoid_id)
	_active_faction = prev_f
	return res


# Build 391/418: Shuffle-bag selector with guaranteed anti-repeat and 60%/40% 4X faction weighting.
func _pick_shuffled_track(pool: Array[Dictionary], bag_key: String, avoid_id: String = "") -> Dictionary:
	if pool.is_empty():
		return {}
	if pool.size() == 1:
		return pool[0]
	# Build 418: In 4X context with an active faction, weight 60% faction themes / 40% universal tracks.
	if bag_key.begins_with("4x") and _active_faction != "":
		var fac_pool: Array[Dictionary] = []
		var uni_pool: Array[Dictionary] = []
		for tr_d in pool:
			var tfac: String = str(tr_d.get("faction", ""))
			if tfac == _active_faction:
				fac_pool.append(tr_d)
			elif tfac == "":
				uni_pool.append(tr_d)
		if not fac_pool.is_empty() and not uni_pool.is_empty():
			var single_fac_blocked: bool = (fac_pool.size() == 1 and avoid_id != "" and str(fac_pool[0]["id"]) == avoid_id)
			if not single_fac_blocked and _rng.randf() < FACTION_THEME_WEIGHT:
				return _pick_from_bag(fac_pool, bag_key + "::fac", avoid_id)
			return _pick_from_bag(uni_pool, bag_key + "::uni", avoid_id)
	return _pick_from_bag(pool, bag_key, avoid_id)


func _pick_from_bag(pool: Array[Dictionary], bag_key: String, avoid_id: String = "") -> Dictionary:
	if pool.is_empty():
		return {}
	if pool.size() == 1:
		return pool[0]
	var pool_by_id: Dictionary = {}
	var pool_ids: Array[String] = []
	for tr_d in pool:
		var tid: String = str(tr_d["id"])
		pool_by_id[tid] = tr_d
		pool_ids.append(tid)
	var eff_avoid: String = avoid_id if avoid_id != "" else GameSettingsType.music_last_track(bag_key)
	if eff_avoid == "" and bag_key.find("::") > 0:
		eff_avoid = GameSettingsType.music_last_track(bag_key.get_slice("::", 0))
	var bag: Array = _shuffle_bags.get(bag_key, []) as Array
	var clean_bag: Array = []
	for raw_id in bag:
		var sid: String = str(raw_id)
		if pool_by_id.has(sid):
			clean_bag.append(sid)
	if clean_bag.is_empty():
		clean_bag = pool_ids.duplicate()
		for i in range(clean_bag.size() - 1, 0, -1):
			var j: int = _rng.randi_range(0, i)
			var tmp: Variant = clean_bag[i]
			clean_bag[i] = clean_bag[j]
			clean_bag[j] = tmp
		if clean_bag.size() >= 2 and eff_avoid != "" and str(clean_bag[0]) == eff_avoid:
			var swap_i: int = _rng.randi_range(1, clean_bag.size() - 1)
			var tmp2: Variant = clean_bag[0]
			clean_bag[0] = clean_bag[swap_i]
			clean_bag[swap_i] = tmp2
	elif clean_bag.size() >= 2 and eff_avoid != "" and str(clean_bag[0]) == eff_avoid:
		var swap_j: int = _rng.randi_range(1, clean_bag.size() - 1)
		var tmp3: Variant = clean_bag[0]
		clean_bag[0] = clean_bag[swap_j]
		clean_bag[swap_j] = tmp3
	var picked_id: String = str(clean_bag.pop_front())
	_shuffle_bags[bag_key] = clean_bag
	return pool_by_id.get(picked_id, pool[0]) as Dictionary


func _start_track(tr_d: Dictionary, xfade_sec: float, record_history: bool = true) -> bool:
	if tr_d.is_empty() or _deck_a == null or _deck_b == null:
		return false
	var tid: String = str(tr_d["id"])
	var stream: AudioStream = _load_track_stream(tr_d)
	if stream == null:
		return false
	if record_history and _current_track_id != "" and _current_track_id != tid:
		_history.append(_current_track_id)
		if _history.size() > 24:
			_history.pop_front()
	var old_deck_idx: int = _active_deck
	var old_p: AudioStreamPlayer = _active_player()
	var new_deck_idx: int = 1 - _active_deck
	var new_p: AudioStreamPlayer = _inactive_player()

	var old_playing: bool = (old_p != null and old_p.playing and not _paused)
	new_p.stop()
	new_p.stream = stream
	new_p.stream_paused = _paused
	new_p.pitch_scale = 1.0
	_active_deck = new_deck_idx
	_current_track_id = tid
	_track_elapsed_sec = 0.0

	if old_playing and xfade_sec > 0.05:
		_xfade_active = true
		_fade_in_only = false
		_fade_out_only = false
		_xfade_t = 0.0
		_xfade_dur = xfade_sec
		if new_deck_idx == 0:
			_deck_a_gain = 0.0
			_deck_b_gain = maxf(0.05, _deck_b_gain)
		else:
			_deck_b_gain = 0.0
			_deck_a_gain = maxf(0.05, _deck_a_gain)
		_apply_deck_db(new_p, 0.0)
		new_p.play(0.0)
	elif xfade_sec > 0.05 and not _paused:
		if old_p != null:
			old_p.stop()
		_xfade_active = true
		_fade_in_only = true
		_fade_out_only = false
		_xfade_t = 0.0
		_xfade_dur = minf(xfade_sec, 1.0)
		if new_deck_idx == 0:
			_deck_a_gain = 0.0
			_deck_b_gain = 0.0
		else:
			_deck_b_gain = 0.0
			_deck_a_gain = 0.0
		_apply_deck_db(new_p, 0.0)
		new_p.play(0.0)
	else:
		if old_p != null and old_deck_idx != new_deck_idx:
			old_p.stop()
		_xfade_active = false
		_fade_in_only = false
		_fade_out_only = false
		_deck_a_gain = 1.0 if new_deck_idx == 0 else 0.0
		_deck_b_gain = 1.0 if new_deck_idx == 1 else 0.0
		_apply_deck_db(_deck_a, _deck_a_gain)
		_apply_deck_db(_deck_b, _deck_b_gain)
		new_p.play(0.0)

	var persist_last: bool = (DisplayServer.get_name() != "headless")
	var tr_ctx: String = str(tr_d.get("context", ""))
	var tr_sub: String = str(tr_d.get("substate", ""))
	if tr_ctx != "":
		GameSettingsType.set_music_last_track(tr_ctx, tid, false)
		if tr_sub != "":
			GameSettingsType.set_music_last_track("%s::%s" % [tr_ctx, tr_sub], tid, false)
	GameSettingsType.set_music_last_track("all", tid, persist_last)
	track_changed.emit(current_track_info())
	playback_state_changed.emit(is_playing())
	return true


func _poll_prefetch() -> void:
	if _prefetch_task_id < 0:
		return
	if not WorkerThreadPool.is_task_completed(_prefetch_task_id):
		return
	WorkerThreadPool.wait_for_task_completion(_prefetch_task_id)
	_prefetch_task_id = -1
	var tid: String = _prefetch_tid
	var res: Dictionary = _prefetch_result
	_prefetch_tid = ""
	_prefetch_result = {}
	if _shutdown_requested or tid == "":
		return
	var stream: AudioStream = res.get("stream", null) as AudioStream
	if stream == null:
		return
	var real_len: float = float(res.get("duration", 0.0))
	if real_len > 0.1:
		for i in range(_tracks.size()):
			if str(_tracks[i]["id"]) == tid:
				_tracks[i]["duration"] = real_len
				break
	_stream_cache[tid] = stream
	_stream_lru.erase(tid)
	_stream_lru.append(tid)
	while _stream_lru.size() > STREAM_CACHE_MAX:
		var old_id: String = _stream_lru.pop_front()
		if old_id != _current_track_id and _stream_cache.has(old_id):
			_stream_cache.erase(old_id)


func _request_prefetch(tr_d: Dictionary) -> void:
	if tr_d.is_empty() or bool(tr_d.get("is_suite", false)) or _prefetch_task_id >= 0 or _shutdown_requested or DisplayServer.get_name() == "headless":
		return
	var tid: String = str(tr_d["id"])
	if _stream_cache.has(tid):
		return
	var res_path: String = str(tr_d["path"])
	var ext: String = str(tr_d["ext"])
	if not FileAccess.file_exists(res_path):
		return
	var out_d: Dictionary = {}
	_prefetch_tid = tid
	_prefetch_result = out_d
	_prefetch_task_id = WorkerThreadPool.add_task(func() -> void:
		if _shutdown_requested:
			return
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(res_path)
		if bytes.is_empty() or _shutdown_requested:
			return
		var stream: AudioStream = null
		if ext == "ogg":
			var ogg: AudioStreamOggVorbis = AudioStreamOggVorbis.load_from_buffer(bytes)
			if ogg != null:
				ogg.loop = false
				stream = ogg
		else:
			var mp3: AudioStreamMP3 = AudioStreamMP3.new()
			mp3.data = bytes
			mp3.loop = false
			stream = mp3
		if stream != null:
			out_d["stream"] = stream
			out_d["duration"] = stream.get_length()
	)


func _peek_next_track(pool: Array[Dictionary], bag_key: String, avoid_id: String) -> Dictionary:
	if pool.is_empty():
		return {}
	if pool.size() == 1:
		return pool[0]
	var pool_by_id: Dictionary = {}
	for tr_d in pool:
		pool_by_id[str(tr_d["id"])] = tr_d
	var bag: Array = _shuffle_bags.get(bag_key, []) as Array
	for raw_id in bag:
		var sid: String = str(raw_id)
		if pool_by_id.has(sid) and sid != avoid_id:
			return pool_by_id[sid] as Dictionary
	for tr_d in pool:
		var tid: String = str(tr_d["id"])
		if tid != avoid_id:
			return tr_d
	return pool[0]


func is_in_silence_gap() -> bool:
	return _silence_remaining_sec > 0.0


func _enter_silence_gap(duration_sec: float, reason: String, fade_out_sec: float = 1.6) -> void:
	_silence_remaining_sec = maxf(0.0, duration_sec)
	_silence_reason = reason
	var act_p: AudioStreamPlayer = _active_player()
	if act_p != null and act_p.playing and fade_out_sec > 0.05 and not _paused:
		_xfade_active = true
		_fade_out_only = true
		_fade_in_only = false
		_xfade_t = 0.0
		_xfade_dur = fade_out_sec
		_fade_out_start_gain = _deck_a_gain if _active_deck == 0 else _deck_b_gain
	else:
		_xfade_active = false
		_fade_out_only = false
		_fade_in_only = false
		if _deck_a != null and _deck_a.playing:
			_deck_a.stop()
		if _deck_b != null and _deck_b.playing:
			_deck_b.stop()
		_deck_a_gain = 0.0
		_deck_b_gain = 0.0


func step(delta: float, active_context: String, active_substate: String = "", active_faction_id: String = "") -> void:
	_poll_prefetch()
	if active_faction_id != "":
		_active_faction = normalize_faction_id(active_faction_id)
	if _tracks.is_empty() or _deck_a == null or _deck_b == null:
		return
	# Build 387: Smooth music-bed ducking while orchestral stingers speak.
	var target_duck: float = 1.0
	if _duck_hold_sec > 0.0:
		_duck_hold_sec = maxf(0.0, _duck_hold_sec - delta)
		target_duck = STINGER_DUCK_GAIN
	var duck_rate: float = 8.0 if target_duck < _duck_gain else 1.4
	var next_duck: float = lerpf(_duck_gain, target_duck, clampf(delta * duck_rate, 0.0, 1.0))
	if absf(next_duck - _duck_gain) > 0.002:
		_duck_gain = next_duck
		_apply_deck_db(_deck_a, _deck_a_gain)
		_apply_deck_db(_deck_b, _deck_b_gain)

	if not _paused:
		_track_elapsed_sec += delta

	# Build 418 (Packet 19): Smooth beat-locked vertical stem fading for AudioStreamSynchronized suites.
	var act_deck_s: AudioStreamPlayer = _active_player()
	var playing_suite: bool = (act_deck_s != null and act_deck_s.stream is AudioStreamSynchronized)
	if playing_suite and not _paused:
		var targets: Array[float] = _suite_target_gains(_current_substate)
		var step_g: float = delta / maxf(0.1, SUITE_STEM_FADE_SEC)
		var stem_dirty: bool = false
		for si in range(mini(_suite_stem_gains.size(), targets.size())):
			var cur_g: float = _suite_stem_gains[si]
			var tgt_g: float = targets[si]
			if absf(tgt_g - cur_g) > 0.001:
				_suite_stem_gains[si] = move_toward(cur_g, tgt_g, step_g)
				stem_dirty = true
		if stem_dirty:
			_apply_suite_stem_volumes(act_deck_s.stream as AudioStreamSynchronized)

	var ctx_changed: bool = (active_context != "" and active_context != _current_context)
	if ctx_changed:
		var was_empty: bool = (_current_context == "")
		_current_context = active_context
		_current_substate = active_substate
		_pending_substate = ""
		_pending_substate_sec = 0.0
		if was_empty or (GameSettingsType.music_context_mode() == "auto" and not _paused):
			_manual_context_override = false
			if not was_empty and active_context == "battle" and active_substate == "battle_stalk":
				var stalk_pool: Array[Dictionary] = _eligible_pool(active_context, active_substate)
				if not stalk_pool.is_empty():
					var stalk_cand: Dictionary = _peek_next_track(stalk_pool, _bag_key(active_context, active_substate), _current_track_id)
					if not stalk_cand.is_empty():
						_prefetched_next_id = str(stalk_cand["id"])
						_request_prefetch(stalk_cand)
				_enter_silence_gap(_rng.randf_range(SILENCE_BATTLE_OPEN_MIN, SILENCE_BATTLE_OPEN_MAX), "battle_open", 1.6)
			else:
				_silence_remaining_sec = 0.0
				_silence_reason = ""
				var cur_d: Dictionary = _find_track(_current_track_id)
				var already_matching: bool = (not cur_d.is_empty() and str(cur_d["context"]) == active_context and GameSettingsType.is_music_track_enabled(_current_track_id))
				if already_matching and active_substate != "" and not bool(cur_d.get("is_suite", false)) and str(cur_d.get("substate", "")) != active_substate:
					already_matching = false
				if was_empty or not already_matching:
					var pool_c: Array[Dictionary] = _eligible_pool(active_context, active_substate)
					if not pool_c.is_empty():
						var pick_c: Dictionary = _pick_shuffled_track(pool_c, _bag_key(active_context, active_substate), _current_track_id)
						_start_track(pick_c, 0.8 if was_empty else CONTEXT_XFADE_SEC, not was_empty)
	elif _silence_remaining_sec > 0.0 and not _paused:
		# Break silence immediately on combat/tension escalation.
		var escalating_out: bool = (active_substate == "battle_engaged" or active_substate == "battle_climax" or active_substate == "4x_tension" or active_substate == "4x_somber")
		if escalating_out and GameSettingsType.music_context_mode() == "auto" and not _manual_context_override:
			_silence_remaining_sec = 0.0
			_silence_reason = ""
			_current_substate = active_substate
			var pool_e: Array[Dictionary] = _eligible_pool(_current_context, active_substate)
			if not pool_e.is_empty():
				var pick_e: Dictionary = _pick_shuffled_track(pool_e, _bag_key(_current_context, active_substate), _current_track_id)
				_start_track(pick_e, 1.2, true)
		else:
			_silence_remaining_sec = maxf(0.0, _silence_remaining_sec - delta)
			if _silence_remaining_sec <= 0.0:
				_silence_reason = ""
				_advance_auto(2.4)
	elif active_substate != "" and active_substate != _current_substate and GameSettingsType.music_context_mode() == "auto" and not _manual_context_override and not _paused:
		# Build 387/418: Anti-thrash sub-state transitions — phase-locked stem fading for Battle Suites,
		# or 1.0s timpani/brass bridge + crossfade for legacy single-track battle MP3s.
		if active_substate == _pending_substate:
			_pending_substate_sec += delta
		else:
			_pending_substate = active_substate
			_pending_substate_sec = delta
		var cur_int: int = int(SUBSTATE_INTENSITY.get(_current_substate, 0))
		var nxt_int: int = int(SUBSTATE_INTENSITY.get(active_substate, 0))
		var escalating: bool = (nxt_int > cur_int)
		var min_track_s: float = 0.0 if playing_suite else (SUBSTATE_ESCALATE_MIN_SEC if escalating else SUBSTATE_DEESCALATE_MIN_SEC)
		var min_hold_s: float = (SUITE_ESCALATE_HOLD_SEC if escalating else SUITE_DEESCALATE_HOLD_SEC) if playing_suite else (SUBSTATE_ESCALATE_HOLD_SEC if escalating else SUBSTATE_DEESCALATE_HOLD_SEC)
		if _pending_substate_sec >= min_hold_s and _track_elapsed_sec >= min_track_s and not _xfade_active:
			_current_substate = active_substate
			_pending_substate = ""
			_pending_substate_sec = 0.0
			if playing_suite:
				track_changed.emit(current_track_info())
			else:
				var cur_d2: Dictionary = _find_track(_current_track_id)
				if str(cur_d2.get("substate", "")) != active_substate:
					var pool_s: Array[Dictionary] = _eligible_pool(_current_context, active_substate)
					if not pool_s.is_empty():
						var pick_s: Dictionary = _pick_shuffled_track(pool_s, _bag_key(_current_context, active_substate), _current_track_id)
						if _current_context == "battle":
							play_battle_bridge()
						_start_track(pick_s, SUBSTATE_XFADE_SEC, true)
				else:
					track_changed.emit(current_track_info())
	else:
		_pending_substate = ""
		_pending_substate_sec = 0.0

	# Advance active crossfade (including fade-out-to-silence)
	if _xfade_active and not _paused:
		_xfade_t = minf(1.0, _xfade_t + delta / maxf(0.05, _xfade_dur))
		if _fade_out_only:
			var fo_g: float = _fade_out_start_gain * cos(_xfade_t * PI * 0.5)
			if _active_deck == 0:
				_deck_a_gain = fo_g
				_deck_b_gain = 0.0
			else:
				_deck_b_gain = fo_g
				_deck_a_gain = 0.0
			_apply_deck_db(_deck_a, _deck_a_gain)
			_apply_deck_db(_deck_b, _deck_b_gain)
			if _xfade_t >= 1.0:
				_xfade_active = false
				_fade_out_only = false
				if _deck_a != null and _deck_a.playing:
					_deck_a.stop()
				if _deck_b != null and _deck_b.playing:
					_deck_b.stop()
		else:
			var in_g: float = sin(_xfade_t * PI * 0.5)
			var out_g: float = 0.0 if _fade_in_only else cos(_xfade_t * PI * 0.5)
			if _active_deck == 0:
				_deck_a_gain = in_g
				_deck_b_gain = out_g
			else:
				_deck_b_gain = in_g
				_deck_a_gain = out_g
			_apply_deck_db(_deck_a, _deck_a_gain)
			_apply_deck_db(_deck_b, _deck_b_gain)
			if _xfade_t >= 1.0:
				_xfade_active = false
				_fade_in_only = false
				var off_p: AudioStreamPlayer = _inactive_player()
				if off_p != null and off_p.playing:
					off_p.stop()

	if _paused or _current_track_id == "" or _silence_remaining_sec > 0.0:
		return

	# Monitor active track end for graceful looping / playlist progression (with 4X peace breathing gap).
	var act_p: AudioStreamPlayer = _active_player()
	if act_p == null or act_p.stream is AudioStreamSynchronized:
		return
	var dur: float = current_duration_sec()
	var want_peace_gap: bool = (_current_context == "4x" and _current_substate == "4x_peace" and not _manual_context_override and not GameSettingsType.music_repeat_one())
	if not act_p.playing:
		if want_peace_gap:
			_enter_silence_gap(_rng.randf_range(SILENCE_4X_PEACE_MIN, SILENCE_4X_PEACE_MAX), "4x_peace", 0.0)
		else:
			_advance_auto(LOOP_XFADE_SEC)
	elif not _xfade_active and dur > LOOP_XFADE_SEC * 2.5:
		var pos: float = act_p.get_playback_position()
		if pos >= dur - 10.0 and _prefetch_task_id < 0:
			var eff_ctx_p: String = _current_context if not _manual_context_override else ""
			var eff_sub_p: String = _current_substate if not _manual_context_override else ""
			var pool_p: Array[Dictionary] = _eligible_pool(eff_ctx_p, eff_sub_p)
			if not pool_p.is_empty() and not GameSettingsType.music_repeat_one() and pool_p.size() > 1:
				var next_cand: Dictionary = _peek_next_track(pool_p, _bag_key(eff_ctx_p, eff_sub_p), _current_track_id)
				if not next_cand.is_empty():
					_prefetched_next_id = str(next_cand["id"])
					_request_prefetch(next_cand)
		if want_peace_gap:
			if pos >= dur - 0.18:
				_enter_silence_gap(_rng.randf_range(SILENCE_4X_PEACE_MIN, SILENCE_4X_PEACE_MAX), "4x_peace", 0.0)
		elif pos >= dur - LOOP_XFADE_SEC:
			_advance_auto(LOOP_XFADE_SEC)


func _advance_auto(xfade_sec: float) -> void:
	var eff_ctx: String = _current_context if not _manual_context_override else ""
	var eff_sub: String = _current_substate if not _manual_context_override else ""
	var pool: Array[Dictionary] = _eligible_pool(eff_ctx, eff_sub)
	if pool.is_empty():
		return
	if GameSettingsType.music_repeat_one() or pool.size() == 1:
		var same: Dictionary = _find_track(_current_track_id)
		if not same.is_empty() and GameSettingsType.is_music_track_enabled(_current_track_id):
			_start_track(same, xfade_sec, false)
			return
		_start_track(pool[0], xfade_sec, false)
		return
	var pref_d: Dictionary = _find_track(_prefetched_next_id) if _prefetched_next_id != "" else {}
	_prefetched_next_id = ""
	if not pref_d.is_empty() and _stream_cache.has(str(pref_d["id"])) and GameSettingsType.is_music_track_enabled(str(pref_d["id"])) and str(pref_d["id"]) != _current_track_id:
		var bkey: String = _bag_key(eff_ctx, eff_sub)
		var bag_arr: Array = _shuffle_bags.get(bkey, []) as Array
		bag_arr.erase(str(pref_d["id"]))
		_shuffle_bags[bkey] = bag_arr
		_start_track(pref_d, xfade_sec, true)
		return
	var pick_next: Dictionary = _pick_shuffled_track(pool, _bag_key(eff_ctx, eff_sub), _current_track_id)
	_start_track(pick_next, xfade_sec, true)


func toggle_play_pause() -> void:
	set_paused(not _paused)


func set_paused(p: bool) -> void:
	_paused = p
	if _deck_a != null:
		_deck_a.stream_paused = p
	if _deck_b != null:
		_deck_b.stream_paused = p
	if not p and _active_player() != null and not _active_player().playing:
		if _current_track_id != "":
			var cur_d: Dictionary = _find_track(_current_track_id)
			if not cur_d.is_empty():
				_start_track(cur_d, 0.35, false)
		else:
			_advance_auto(0.35)
	playback_state_changed.emit(is_playing())


func is_paused() -> bool:
	return _paused


func is_playing() -> bool:
	if _paused or _active_player() == null:
		return false
	return _active_player().playing


func next_track() -> void:
	if _tracks.is_empty():
		return
	var pool: Array[Dictionary] = _eligible_pool(_current_context if not _manual_context_override else "")
	if pool.is_empty():
		pool = _tracks
	var idx: int = -1
	for i in range(pool.size()):
		if str(pool[i]["id"]) == _current_track_id:
			idx = i
			break
	var next_i: int = (idx + 1) % pool.size() if idx >= 0 else 0
	_paused = false
	_silence_remaining_sec = 0.0
	_silence_reason = ""
	_start_track(pool[next_i], MANUAL_XFADE_SEC, true)


func prev_track() -> void:
	if _tracks.is_empty():
		return
	# Restart current track if more than 4 seconds in (standard player UX)
	if playback_position_sec() > 4.0 and _current_track_id != "":
		var cur_d: Dictionary = _find_track(_current_track_id)
		if not cur_d.is_empty():
			_paused = false
			_start_track(cur_d, 0.25, false)
			return
	while not _history.is_empty():
		var prev_id: String = _history.pop_back()
		var pd: Dictionary = _find_track(prev_id)
		if not pd.is_empty():
			_paused = false
			_start_track(pd, MANUAL_XFADE_SEC, false)
			return
	var pool: Array[Dictionary] = _eligible_pool(_current_context if not _manual_context_override else "")
	if pool.is_empty():
		pool = _tracks
	var idx: int = -1
	for i in range(pool.size()):
		if str(pool[i]["id"]) == _current_track_id:
			idx = i
			break
	var prev_i: int = (idx - 1 + pool.size()) % pool.size() if idx >= 0 else pool.size() - 1
	_paused = false
	_silence_remaining_sec = 0.0
	_silence_reason = ""
	_start_track(pool[prev_i], MANUAL_XFADE_SEC, false)


func play_track_by_id(track_id: String) -> bool:
	var tr_d: Dictionary = _find_track(track_id)
	if tr_d.is_empty():
		return false
	_paused = false
	_silence_remaining_sec = 0.0
	_silence_reason = ""
	if GameSettingsType.music_context_mode() == "auto" and str(tr_d["context"]) != _current_context:
		_manual_context_override = true
	else:
		_manual_context_override = false
	return _start_track(tr_d, MANUAL_XFADE_SEC, true)


func set_track_enabled(track_id: String, enabled: bool) -> void:
	GameSettingsType.set_music_track_enabled(track_id, enabled, true)
	# Ensure at least one track remains enabled if the user tries to uncheck the active one and alternatives exist
	if not enabled and track_id == _current_track_id:
		var pool: Array[Dictionary] = _eligible_pool(_current_context if not _manual_context_override else "")
		if not pool.is_empty():
			_start_track(pool[0], MANUAL_XFADE_SEC, false)
	track_changed.emit(current_track_info())


func set_context_mode(mode: String) -> void:
	var clean_m: String = GameSettingsType.set_music_context_mode(mode, true)
	if clean_m == "auto":
		_manual_context_override = false
	track_changed.emit(current_track_info())


func set_repeat_one(on: bool) -> void:
	GameSettingsType.set_music_repeat_one(on, true)
	track_changed.emit(current_track_info())


func playback_position_sec() -> float:
	var act_p: AudioStreamPlayer = _active_player()
	if act_p == null or not act_p.playing:
		return 0.0
	return maxf(0.0, act_p.get_playback_position())


func current_duration_sec() -> float:
	var act_p: AudioStreamPlayer = _active_player()
	if act_p != null and act_p.stream != null:
		var sl: float = act_p.stream.get_length()
		if sl > 0.1:
			return sl
	var tr_d: Dictionary = _find_track(_current_track_id)
	return float(tr_d.get("duration", 0.0))


func stop_all() -> void:
	_xfade_active = false
	_fade_in_only = false
	_fade_out_only = false
	_silence_remaining_sec = 0.0
	_silence_reason = ""
	if _deck_a != null:
		_deck_a.stop()
	if _deck_b != null:
		_deck_b.stop()
	_deck_a_gain = 0.0
	_deck_b_gain = 0.0
	playback_state_changed.emit(false)


func shutdown() -> void:
	_shutdown_requested = true
	if _prefetch_task_id >= 0:
		WorkerThreadPool.wait_for_task_completion(_prefetch_task_id)
		_prefetch_task_id = -1
	_prefetch_tid = ""
	_prefetch_result.clear()
	_prefetched_next_id = ""
	stop_all()
	if _deck_a != null and is_instance_valid(_deck_a):
		_deck_a.stream = null
	if _deck_b != null and is_instance_valid(_deck_b):
		_deck_b.stream = null
	if _stinger_player != null and is_instance_valid(_stinger_player):
		_stinger_player.stop()
		_stinger_player.stream = null
	_stream_cache.clear()
	_stream_lru.clear()
	_battle_bridge_stream = null
	if _stingers != null:
		_stingers.clear_cache()
	g = null
