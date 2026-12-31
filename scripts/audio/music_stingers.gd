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
	"war_declared",
	"peace_treaty",
	"tech_breakthrough",
	"capital_commissioned",
	"system_captured_lost",
]

const FOURX_STINGER_KINDS := [
	"war_declared",
	"peace_treaty",
	"tech_breakthrough",
	"capital_commissioned",
	"system_captured_lost",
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
	"war_declared": [
		"res://assets/audio/stingers/war_declared.mp3",
	],
	"peace_treaty": [
		"res://assets/audio/stingers/peace_treaty.mp3",
	],
	"tech_breakthrough": [
		"res://assets/audio/stingers/tech_breakthrough.mp3",
	],
	"capital_commissioned": [
		"res://assets/audio/stingers/capital_commissioned.mp3",
	],
	"system_captured_lost": [
		"res://assets/audio/stingers/system_captured_lost.mp3",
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
	"war_declared": 12000,
	"peace_treaty": 12000,
	"tech_breakthrough": 10000,
	"capital_commissioned": 10000,
	"system_captured_lost": 10000,
}

# Musical linear gain balance relative to Music volume.
const BASE_GAINS := {
	"first_salvo": 0.86,
	"capital_loss_friendly": 0.90,
	"capital_loss_hostile": 0.88,
	"enemy_surrender": 0.84,
	"battle_victory": 0.92,
	"battle_defeat": 0.90,
	"war_declared": 0.90,
	"peace_treaty": 0.84,
	"tech_breakthrough": 0.84,
	"capital_commissioned": 0.86,
	"system_captured_lost": 0.88,
}

# Fallback music-bed duck duration (seconds) if stream length is unavailable.
const DUCK_DURATIONS := {
	"first_salvo": 5.6,
	"capital_loss_friendly": 7.0,
	"capital_loss_hostile": 5.5,
	"enemy_surrender": 5.8,
	"battle_victory": 6.0,
	"battle_defeat": 4.8,
	"war_declared": 4.4,
	"peace_treaty": 4.4,
	"tech_breakthrough": 3.8,
	"capital_commissioned": 4.2,
	"system_captured_lost": 4.2,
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
	if out.is_empty() and (kind in FOURX_STINGER_KINDS):
		var fb: AudioStreamWAV = _synth_4x_stinger_fallback(kind)
		if fb != null:
			out.append(fb)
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
		if k in FOURX_STINGER_KINDS:
			continue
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


# Build 405 (Packet 09): Lazy-cached warm procedural brass/strings/chime fallbacks for 4X stingers
# until Packet 19 MP3 tracks are dropped into res://assets/audio/stingers/.
static func _brass_tone(freq: float, t: float) -> float:
	var raw: float = sin(TAU * freq * t) * 0.56 + sin(TAU * freq * 2.0 * t) * 0.28 + sin(TAU * freq * 3.0 * t) * 0.14 + sin(TAU * freq * 4.0 * t) * 0.06
	return tanh(raw * 1.15)


static func _synth_4x_stinger_fallback(kind: String) -> AudioStreamWAV:
	const SR := 22050
	var dur: float = 2.5
	match kind:
		"war_declared": dur = 2.6
		"peace_treaty": dur = 2.6
		"tech_breakthrough": dur = 2.2
		"capital_commissioned": dur = 2.5
		"system_captured_lost": dur = 2.5
	var total: int = int(round(dur * float(SR)))
	var buf := PackedFloat32Array()
	buf.resize(total)
	var inv_sr: float = 1.0 / float(SR)
	var s_rng := RandomNumberGenerator.new()
	s_rng.seed = hash(kind) ^ 0x4C5854
	var lp: float = 0.0
	for i in range(total):
		var t: float = float(i) * inv_sr
		var wn: float = s_rng.randf_range(-1.0, 1.0)
		var v: float = 0.0
		match kind:
			"war_declared":
				# Ominous timpani roll + dark minor brass fifth (D2/A2 -> Bb1/F2)
				var env_a: float = smoothstep(0.0, 0.09, t) * (1.0 - smoothstep(0.85, 1.45, t))
				var env_b: float = smoothstep(0.95, 1.12, t) * exp(-maxf(0.0, t - 1.12) * 1.45)
				var timp: float = sin(TAU * lerpf(82.0, 54.0, minf(1.0, t / 0.5)) * t) * (0.55 + 0.45 * absf(sin(TAU * 11.0 * t))) * exp(-t * 2.2) * 0.68
				var br_a: float = (_brass_tone(73.42, t) * 0.62 + _brass_tone(110.0, t) * 0.48 + _brass_tone(146.83, t) * 0.30) * env_a
				var br_b: float = (_brass_tone(58.27, t) * 0.68 + _brass_tone(87.31, t) * 0.52 + _brass_tone(116.54, t) * 0.32) * env_b
				var hit2: float = sin(TAU * lerpf(72.0, 46.0, minf(1.0, maxf(0.0, t - 0.98) / 0.35)) * maxf(0.0, t - 0.98)) * (1.0 if t >= 0.98 else 0.0) * exp(-maxf(0.0, t - 0.98) * 3.0) * 0.62
				v = timp + hit2 + (br_a + br_b) * 0.85 + wn * exp(-t * 18.0) * 0.14
			"peace_treaty":
				# Warm horn/strings major resolution (G3/D4 -> C4/E4/G4)
				var pe1: float = smoothstep(0.0, 0.22, t) * (1.0 - smoothstep(0.90, 1.45, t))
				var pe2: float = smoothstep(0.85, 1.20, t) * exp(-maxf(0.0, t - 1.25) * 1.35)
				var c1: float = (_brass_tone(196.0, t) * 0.45 + _brass_tone(293.66, t) * 0.38 + sin(TAU * 246.94 * t) * 0.25) * pe1
				var c2: float = (_brass_tone(261.63, t) * 0.42 + _brass_tone(329.63, t) * 0.36 + _brass_tone(392.0, t) * 0.32 + sin(TAU * 130.81 * t) * 0.32) * pe2
				v = (c1 + c2) * 0.78
			"tech_breakthrough":
				# Luminous ascending celesta/harmonic arpeggio (D4 -> F#4 -> A4 -> D5) + airy pad
				var notes: Array[float] = [293.66, 369.99, 440.0, 587.33]
				var arp: float = 0.0
				for ni in range(notes.size()):
					var nt: float = t - float(ni) * 0.18
					if nt >= 0.0:
						var nf: float = notes[ni]
						var ne: float = minf(1.0, nt / 0.012) * exp(-nt * 2.2)
						arp += (sin(TAU * nf * nt) * 0.65 + sin(TAU * nf * 2.0 * nt) * 0.22 + sin(TAU * nf * 3.0 * nt) * 0.08) * ne * 0.44
				var pad_e: float = smoothstep(0.0, 0.35, t) * exp(-maxf(0.0, t - 0.55) * 1.45)
				var pad: float = (sin(TAU * 146.83 * t) * 0.32 + sin(TAU * 220.0 * t) * 0.24 + sin(TAU * 293.66 * t) * 0.16) * pad_e
				v = arp + pad * 0.65
			"capital_commissioned":
				# Ceremonial ship's bell double-strike + stately naval brass fanfare (C4 -> G4 -> C5)
				var bell_a: float = (sin(TAU * 523.25 * t) * 0.58 + sin(TAU * 1046.5 * t) * 0.22 + sin(TAU * 1569.75 * t) * 0.10) * exp(-t * 3.2) * 0.45
				var bt2: float = maxf(0.0, t - 0.28)
				var bell_b: float = (sin(TAU * 523.25 * bt2) * 0.55 + sin(TAU * 1046.5 * bt2) * 0.20) * (1.0 if t >= 0.28 else 0.0) * exp(-bt2 * 2.8) * 0.42
				var fe1: float = smoothstep(0.32, 0.42, t) * (1.0 - smoothstep(0.85, 1.05, t))
				var fe2: float = smoothstep(0.75, 0.85, t) * (1.0 - smoothstep(1.22, 1.42, t))
				var fe3: float = smoothstep(1.12, 1.24, t) * exp(-maxf(0.0, t - 1.28) * 1.40)
				var fan: float = _brass_tone(261.63, t) * fe1 * 0.55 + _brass_tone(392.0, t) * fe2 * 0.58 + (_brass_tone(523.25, t) * 0.42 + _brass_tone(261.63, t) * 0.40 + _brass_tone(130.81, t) * 0.36) * fe3
				v = bell_a + bell_b + fan * 0.72
			_:
				# system_captured_lost: deep dramatic brass/timpani cadence (E2/B2 -> C2/G2)
				var se1: float = smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.80, 1.28, t))
				var se2: float = smoothstep(0.88, 1.02, t) * exp(-maxf(0.0, t - 1.05) * 1.50)
				var st_a: float = (_brass_tone(82.41, t) * 0.62 + _brass_tone(123.47, t) * 0.44 + _brass_tone(164.81, t) * 0.28) * se1
				var st_b: float = (_brass_tone(65.41, t) * 0.68 + _brass_tone(98.0, t) * 0.48 + _brass_tone(130.81, t) * 0.30) * se2
				var drum: float = sin(TAU * lerpf(90.0, 48.0, minf(1.0, t / 0.35)) * t) * exp(-t * 3.8) * 0.65
				v = drum + (st_a + st_b) * 0.80
		# Warm 1.6 kHz lowpass filter to soften digital harmonics into orchestral tone
		lp += 0.32 * (v - lp)
		buf[i] = lp
	# Subtle concert-hall early reflections
	var d1: int = int(round(0.042 * float(SR)))
	var d2: int = int(round(0.089 * float(SR)))
	for i in range(d2, total):
		buf[i] = buf[i] + buf[i - d1] * 0.20 + buf[i - d2] * 0.12
	var peak: float = 0.001
	for s in buf:
		peak = maxf(peak, absf(s))
	var norm: float = 0.78 / peak
	var pcm := PackedByteArray()
	pcm.resize(total * 2)
	for i in range(total):
		pcm.encode_s16(i * 2, clampi(int(round(buf[i] * norm * 32767.0)), -32767, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SR
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	wav.data = pcm
	return wav
