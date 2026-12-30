# Build 387: Procedural Orchestral Brass & Timpani Stingers for Adaptive Music.
# Synthesizes 6 deterministic 44.1 kHz 16-bit PCM AudioStreamWAV musical stingers
# (multi-voice brass harmonics, timpani sub-thumps, shimmer reverb tail) for key
# Honorverse naval battle beats: first salvo, capital ship loss/kill, surrender, victory, defeat.
class_name MusicStingers
extends RefCounted

const MIX_RATE := 44100

const STINGER_KINDS := [
	"first_salvo",
	"capital_loss_friendly",
	"capital_loss_hostile",
	"enemy_surrender",
	"battle_victory",
	"battle_defeat",
]

# Per-stinger cooldown in milliseconds so clustered detonations never muddy the mix.
const COOLDOWNS_MS := {
	"first_salvo": 60000,
	"capital_loss_friendly": 9000,
	"capital_loss_hostile": 8000,
	"enemy_surrender": 7000,
	"battle_victory": 10000,
	"battle_defeat": 10000,
}

# Musical linear gain balance relative to Music volume.
const BASE_GAINS := {
	"first_salvo": 0.72,
	"capital_loss_friendly": 0.78,
	"capital_loss_hostile": 0.76,
	"enemy_surrender": 0.70,
	"battle_victory": 0.84,
	"battle_defeat": 0.82,
}

# Suggested music-bed duck duration (seconds) while the stinger speaks.
const DUCK_DURATIONS := {
	"first_salvo": 2.2,
	"capital_loss_friendly": 3.0,
	"capital_loss_hostile": 2.4,
	"enemy_surrender": 2.4,
	"battle_victory": 3.6,
	"battle_defeat": 3.8,
}

var _cache: Dictionary = {}


func get_stream(kind: String) -> AudioStreamWAV:
	if not (kind in STINGER_KINDS):
		return null
	if _cache.has(kind):
		return _cache[kind] as AudioStreamWAV
	var wav: AudioStreamWAV = synthesize(kind)
	if wav != null:
		_cache[kind] = wav
	return wav


func prewarm_all() -> void:
	for k in STINGER_KINDS:
		get_stream(k)


static func duck_duration_for(kind: String) -> float:
	return float(DUCK_DURATIONS.get(kind, 2.2))


static func base_gain_for(kind: String) -> float:
	return float(BASE_GAINS.get(kind, 0.75))


static func cooldown_ms_for(kind: String) -> int:
	return int(COOLDOWNS_MS.get(kind, 6000))


static func synthesize(kind: String) -> AudioStreamWAV:
	var pcm: PackedFloat32Array
	match kind:
		"first_salvo":
			pcm = _build_first_salvo()
		"capital_loss_friendly":
			pcm = _build_capital_loss_friendly()
		"capital_loss_hostile":
			pcm = _build_capital_loss_hostile()
		"enemy_surrender":
			pcm = _build_enemy_surrender()
		"battle_victory":
			pcm = _build_battle_victory()
		"battle_defeat":
			pcm = _build_battle_defeat()
		_:
			return null
	return _encode_wav(pcm)


# Warm orchestral brass/horn ensemble voice with harmonic brightness envelope & subtle vibrato.
static func _add_brass_note(buf: PackedFloat32Array, start_s: float, dur_s: float, freq_hz: float, amp: float, attack_s: float = 0.08, bright: float = 0.65) -> void:
	var n_total: int = buf.size()
	var i0: int = maxi(0, int(start_s * float(MIX_RATE)))
	var i1: int = mini(n_total, int((start_s + dur_s) * float(MIX_RATE)))
	if i1 <= i0:
		return
	var len_s: float = maxf(0.05, dur_s)
	var rel_s: float = minf(0.45, len_s * 0.42)
	var detune_a: float = freq_hz * 1.0028
	var detune_b: float = freq_hz * 0.9972
	for i in range(i0, i1):
		var t: float = float(i - i0) / float(MIX_RATE)
		var env: float = 1.0
		if t < attack_s:
			env = clampf(t / maxf(0.005, attack_s), 0.0, 1.0)
			env = env * env * (3.0 - 2.0 * env)
		elif t > len_s - rel_s:
			var rt: float = clampf((len_s - t) / maxf(0.01, rel_s), 0.0, 1.0)
			env = rt * rt
		# Subtle ensemble vibrato after initial attack
		var vib: float = 1.0 + 0.0032 * sin(TAU * 4.8 * t) * clampf((t - 0.15) * 2.5, 0.0, 1.0)
		var f0: float = freq_hz * vib
		var ph0: float = TAU * f0 * t
		var ph_a: float = TAU * detune_a * vib * t
		var ph_b: float = TAU * detune_b * vib * t
		# Rich brass harmonic stack (fundamental + 2nd + 3rd + 4th + 5th shaped by brightness)
		var br_env: float = bright * (0.55 + 0.45 * clampf(t / maxf(0.05, attack_s * 1.6), 0.0, 1.0))
		var s: float = 0.52 * sin(ph0) + 0.22 * sin(ph_a) + 0.22 * sin(ph_b)
		s += (0.34 * br_env) * sin(2.0 * ph0)
		s += (0.20 * br_env) * sin(3.0 * ph0 + 0.2)
		s += (0.10 * br_env) * sin(4.0 * ph0 + 0.5)
		s += (0.05 * br_env) * sin(5.0 * ph0)
		buf[i] += s * env * amp


# Deep orchestral timpani hit with pitch-drop transient and warm membrane decay.
static func _add_timpani_hit(buf: PackedFloat32Array, start_s: float, dur_s: float, base_hz: float, amp: float) -> void:
	var n_total: int = buf.size()
	var i0: int = maxi(0, int(start_s * float(MIX_RATE)))
	var i1: int = mini(n_total, int((start_s + dur_s) * float(MIX_RATE)))
	if i1 <= i0:
		return
	var phase: float = 0.0
	for i in range(i0, i1):
		var t: float = float(i - i0) / float(MIX_RATE)
		var pitch_drop: float = base_hz * (1.0 + 0.42 * exp(-t * 28.0))
		phase += TAU * pitch_drop / float(MIX_RATE)
		var env: float = (1.0 - exp(-t * 140.0)) * exp(-t * (2.8 / maxf(0.35, dur_s)))
		var body: float = 0.72 * sin(phase) + 0.22 * sin(phase * 1.50) + 0.08 * sin(phase * 2.02)
		buf[i] += body * env * amp


# Soft orchestral hall reflection & warm low-pass smoothing + tanh headroom limiter.
static func _apply_hall_reverb_and_master(buf: PackedFloat32Array, wet: float = 0.26) -> PackedFloat32Array:
	var n: int = buf.size()
	var out := PackedFloat32Array()
	out.resize(n)
	var d1: int = int(0.043 * float(MIX_RATE))
	var d2: int = int(0.079 * float(MIX_RATE))
	var d3: int = int(0.131 * float(MIX_RATE))
	var lp: float = 0.0
	var alpha: float = 0.28
	for i in range(n):
		var x: float = buf[i]
		var r: float = 0.0
		if i >= d1:
			r += buf[i - d1] * 0.48
		if i >= d2:
			r += buf[i - d2] * 0.34
		if i >= d3:
			r += buf[i - d3] * 0.22
		lp = lp + alpha * (r - lp)
		var mixed: float = x * (1.0 - wet * 0.35) + lp * wet
		out[i] = tanh(mixed * 1.15) * 0.88
	return out


static func _build_first_salvo() -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(int(2.4 * float(MIX_RATE)))
	# Deep double timpani pulse + taut D-minor/fifth French horn swell (D2, A2, D3)
	_add_timpani_hit(buf, 0.02, 0.85, 73.42, 0.46)
	_add_timpani_hit(buf, 0.34, 1.15, 73.42, 0.56)
	_add_brass_note(buf, 0.08, 1.90, 146.83, 0.24, 0.16, 0.58) # D3
	_add_brass_note(buf, 0.26, 1.95, 220.00, 0.26, 0.18, 0.72) # A3
	_add_brass_note(buf, 0.48, 1.75, 293.66, 0.20, 0.20, 0.78) # D4
	return _apply_hall_reverb_and_master(buf, 0.28)


static func _build_capital_loss_friendly() -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(int(3.2 * float(MIX_RATE)))
	# Solemn low-brass minor-sixth descent (D3 -> Bb2 -> A2) + muffled timpani toll
	_add_timpani_hit(buf, 0.02, 1.60, 65.41, 0.50)
	_add_brass_note(buf, 0.06, 1.25, 146.83, 0.26, 0.14, 0.46) # D3
	_add_brass_note(buf, 0.06, 2.85, 73.42, 0.22, 0.22, 0.38)  # D2 pedal
	_add_brass_note(buf, 0.88, 1.25, 116.54, 0.26, 0.16, 0.42) # Bb2
	_add_brass_note(buf, 1.68, 1.45, 110.00, 0.28, 0.18, 0.36) # A2
	_add_timpani_hit(buf, 1.66, 1.35, 55.00, 0.38)
	return _apply_hall_reverb_and_master(buf, 0.34)


static func _build_capital_loss_hostile() -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(int(2.6 * float(MIX_RATE)))
	# Triumphant brass fifth/octave punch (D3 -> A3 -> D4) + resonant timpani impact
	_add_timpani_hit(buf, 0.02, 1.20, 73.42, 0.52)
	_add_brass_note(buf, 0.04, 0.72, 146.83, 0.26, 0.06, 0.76) # D3
	_add_brass_note(buf, 0.30, 0.88, 220.00, 0.28, 0.07, 0.84) # A3
	_add_brass_note(buf, 0.56, 1.90, 293.66, 0.30, 0.08, 0.88) # D4
	_add_brass_note(buf, 0.56, 1.90, 146.83, 0.22, 0.10, 0.65) # D3 support
	_add_timpani_hit(buf, 0.55, 1.30, 73.42, 0.46)
	return _apply_hall_reverb_and_master(buf, 0.26)


static func _build_enemy_surrender() -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(int(2.6 * float(MIX_RATE)))
	# Noble ceremonial brass cadence (C3 -> G3 -> E4)
	_add_timpani_hit(buf, 0.04, 0.95, 65.41, 0.34)
	_add_brass_note(buf, 0.06, 0.85, 130.81, 0.22, 0.10, 0.58) # C3
	_add_brass_note(buf, 0.44, 0.95, 196.00, 0.24, 0.10, 0.66) # G3
	_add_brass_note(buf, 0.84, 1.65, 329.63, 0.24, 0.14, 0.68) # E4
	_add_brass_note(buf, 0.84, 1.65, 261.63, 0.20, 0.14, 0.56) # C4
	return _apply_hall_reverb_and_master(buf, 0.30)


static func _build_battle_victory() -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(int(3.8 * float(MIX_RATE)))
	# Heroic Royal Manticoran fanfare: D major -> A major -> resonant D major resolution
	_add_timpani_hit(buf, 0.02, 1.05, 73.42, 0.48)
	_add_brass_note(buf, 0.04, 0.95, 146.83, 0.24, 0.07, 0.72) # D3
	_add_brass_note(buf, 0.04, 0.95, 220.00, 0.22, 0.08, 0.75) # A3
	_add_brass_note(buf, 0.28, 0.85, 293.66, 0.24, 0.08, 0.80) # D4
	# Turnaround on A major
	_add_timpani_hit(buf, 0.96, 0.95, 110.00, 0.42)
	_add_brass_note(buf, 0.96, 0.92, 220.00, 0.24, 0.08, 0.78) # A3
	_add_brass_note(buf, 0.96, 0.92, 277.18, 0.22, 0.09, 0.80) # C#4
	_add_brass_note(buf, 0.96, 0.92, 329.63, 0.24, 0.09, 0.84) # E4
	# Triumphant D major final chord
	_add_timpani_hit(buf, 1.76, 1.80, 73.42, 0.56)
	_add_brass_note(buf, 1.76, 1.95, 146.83, 0.24, 0.10, 0.74) # D3
	_add_brass_note(buf, 1.76, 1.95, 220.00, 0.22, 0.10, 0.76) # A3
	_add_brass_note(buf, 1.76, 1.95, 293.66, 0.26, 0.12, 0.86) # D4
	_add_brass_note(buf, 1.76, 1.95, 369.99, 0.22, 0.14, 0.82) # F#4
	return _apply_hall_reverb_and_master(buf, 0.32)


static func _build_battle_defeat() -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(int(4.0 * float(MIX_RATE)))
	# Somber minor elegy: D minor -> Bb major -> A minor -> D2 pedal fade
	_add_timpani_hit(buf, 0.04, 1.50, 73.42, 0.44)
	_add_brass_note(buf, 0.06, 1.35, 146.83, 0.24, 0.18, 0.44) # D3
	_add_brass_note(buf, 0.06, 1.35, 174.61, 0.22, 0.20, 0.44) # F3
	_add_brass_note(buf, 1.18, 1.25, 116.54, 0.24, 0.18, 0.40) # Bb2
	_add_brass_note(buf, 1.18, 1.25, 174.61, 0.20, 0.20, 0.40) # F3
	_add_timpani_hit(buf, 2.22, 1.65, 55.00, 0.42)
	_add_brass_note(buf, 2.22, 1.70, 110.00, 0.24, 0.20, 0.36) # A2
	_add_brass_note(buf, 2.22, 1.70, 130.81, 0.18, 0.22, 0.34) # C3
	_add_brass_note(buf, 2.22, 1.70, 73.42, 0.22, 0.24, 0.32)  # D2 pedal
	return _apply_hall_reverb_and_master(buf, 0.38)


static func _encode_wav(pcm: PackedFloat32Array) -> AudioStreamWAV:
	var n: int = pcm.size()
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in range(n):
		var v: int = clampi(int(round(pcm[i] * 32767.0)), -32768, 32767)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	return wav
