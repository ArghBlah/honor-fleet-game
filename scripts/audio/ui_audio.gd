# Build 405 (Packet 09): Lightweight Naval-CIC UI Audio Helper for 4X Strategic Map, Bureaus & Orrery.
# Synthesizes 14 subtle 44.1 kHz procedural cues lazily on first use (0 ms startup cost),
# routed strictly through the un-muffled SFX_UI bus with per-cue cooldowns.
class_name UiAudio
extends RefCounted

const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const TacticalAudioType = preload("res://scripts/audio/tactical_audio.gd")

const MIX_RATE := 44100
const POOL_SIZE := 6

const COOLDOWNS_MS := {
	"hover_tick": 65,
	"toggle_click": 45,
	"tab_switch": 60,
	"drawer_open": 120,
	"drawer_close": 120,
	"confirm_chime": 90,
	"reject_thud": 110,
	"keel_laid": 160,
	"drydock_order": 120,
	"diplomacy_seal": 160,
	"war_ultimatum": 180,
	"breakthrough_ping": 180,
	"dive_in": 220,
	"dive_out": 220,
}

const BASE_GAINS := {
	"hover_tick": 0.11,
	"toggle_click": 0.24,
	"tab_switch": 0.26,
	"drawer_open": 0.30,
	"drawer_close": 0.28,
	"confirm_chime": 0.32,
	"reject_thud": 0.34,
	"keel_laid": 0.38,
	"drydock_order": 0.32,
	"diplomacy_seal": 0.36,
	"war_ultimatum": 0.38,
	"breakthrough_ping": 0.36,
	"dive_in": 0.32,
	"dive_out": 0.30,
}

static var _inst: RefCounted = null

var _enabled: bool = true
var _players: Array = []
var _streams: Dictionary = {}
var _last_played_ms: Dictionary = {}
var _cursor: int = 0
var _rng := RandomNumberGenerator.new()


static func bind_host(host: Control) -> RefCounted:
	if _inst != null:
		shutdown()
	if host == null:
		return null
	var inst: RefCounted = (load("res://scripts/audio/ui_audio.gd") as GDScript).new() as RefCounted
	inst.call("_setup", host)
	_inst = inst
	return inst


static func play_cue(cue: String, gain_mult: float = 1.0, pitch_override: float = 0.0) -> void:
	if _inst == null:
		return
	_inst.call("_play_internal", cue, gain_mult, pitch_override)


static func set_enabled(on: bool) -> void:
	if _inst != null:
		_inst.set("_enabled", on)


static func shutdown() -> void:
	if _inst == null:
		return
	var pls: Array = _inst.get("_players") as Array
	for p_v in pls:
		if p_v is AudioStreamPlayer and is_instance_valid(p_v):
			var p: AudioStreamPlayer = p_v as AudioStreamPlayer
			p.stop()
			p.stream = null
	pls.clear()
	(_inst.get("_streams") as Dictionary).clear()
	(_inst.get("_last_played_ms") as Dictionary).clear()
	_inst = null


func _setup(host: Control) -> void:
	_rng.randomize()
	var bus_name: StringName = &"SFX_UI" if AudioServer.get_bus_index("SFX_UI") >= 0 else &"Master"
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "UiAudioVoice%d" % i
		p.bus = bus_name
		host.add_child(p)
		_players.append(p)


func _play_internal(cue: String, gain_mult: float, pitch_override: float) -> void:
	if not _enabled or not TacticalAudioType.global_sfx_enabled:
		return
	if DisplayServer.get_name() == "headless":
		return
	if _players.is_empty() or not BASE_GAINS.has(cue):
		return
	var eff_vol: float = clampf(GameSettingsType.master_volume() * GameSettingsType.sfx_volume(), 0.0, 1.0)
	if eff_vol <= 0.005:
		return
	var now_ms: int = Time.get_ticks_msec()
	var min_gap: int = int(COOLDOWNS_MS.get(cue, 60))
	if now_ms - int(_last_played_ms.get(cue, -10000)) < min_gap:
		return
	_last_played_ms[cue] = now_ms
	if not _streams.has(cue):
		_streams[cue] = synth_cue(cue)
	var stream: AudioStreamWAV = _streams[cue] as AudioStreamWAV
	if stream == null:
		return
	var gain: float = clampf(float(BASE_GAINS.get(cue, 0.25)) * clampf(gain_mult, 0.25, 1.5) * eff_vol, 0.005, 0.90)
	var pick_idx: int = -1
	for i in range(_players.size()):
		var p_c: AudioStreamPlayer = _players[i] as AudioStreamPlayer
		if p_c != null and not p_c.playing:
			pick_idx = i
			break
	if pick_idx < 0:
		pick_idx = _cursor % _players.size()
		_cursor += 1
	var player: AudioStreamPlayer = _players[pick_idx] as AudioStreamPlayer
	if player == null:
		return
	var ui_bus: StringName = &"SFX_UI" if AudioServer.get_bus_index("SFX_UI") >= 0 else &"Master"
	player.bus = ui_bus
	player.stream = stream
	player.volume_db = linear_to_db(gain)
	var spread: float = 0.025 if cue == "hover_tick" or cue == "toggle_click" else 0.012
	player.pitch_scale = clampf(pitch_override, 0.75, 1.35) if pitch_override > 0.0 else _rng.randf_range(1.0 - spread, 1.0 + spread)
	player.play()


static func synth_cue(cue: String) -> AudioStreamWAV:
	var dur: float = 0.08
	match cue:
		"hover_tick": dur = 0.028
		"toggle_click": dur = 0.048
		"tab_switch": dur = 0.065
		"drawer_open": dur = 0.18
		"drawer_close": dur = 0.15
		"confirm_chime": dur = 0.19
		"reject_thud": dur = 0.14
		"keel_laid": dur = 0.34
		"drydock_order": dur = 0.22
		"diplomacy_seal": dur = 0.30
		"war_ultimatum": dur = 0.28
		"breakthrough_ping": dur = 0.32
		"dive_in": dur = 0.38
		"dive_out": dur = 0.34
	var total: int = maxi(128, int(round(dur * float(MIX_RATE))))
	var buf := PackedFloat32Array()
	buf.resize(total)
	var inv_sr: float = 1.0 / float(MIX_RATE)
	var s_rng := RandomNumberGenerator.new()
	s_rng.seed = hash(cue) ^ 0xA17B33
	var ph: float = 0.0
	var sv_low: float = 0.0
	var sv_band: float = 0.0
	for i in range(total):
		var t: float = float(i) * inv_sr
		var u: float = float(i) / float(total - 1)
		var wn: float = s_rng.randf_range(-1.0, 1.0)
		var v: float = 0.0
		match cue:
			"hover_tick":
				var f_h: float = clampf(TAU * 3400.0 * inv_sr, 0.05, 0.80)
				sv_low += f_h * sv_band
				sv_band += f_h * (wn - sv_low - 0.55 * sv_band)
				v = sv_band * exp(-t * 210.0) + sin(TAU * 1950.0 * t) * exp(-t * 260.0) * 0.25
			"toggle_click":
				var f_c: float = clampf(TAU * 2550.0 * inv_sr, 0.05, 0.80)
				sv_low += f_c * sv_band
				sv_band += f_c * (wn - sv_low - 0.45 * sv_band)
				v = sv_band * exp(-t * 140.0) + sin(TAU * lerpf(280.0, 150.0, u) * t) * exp(-t * 95.0) * 0.48
			"tab_switch":
				var f_ts: float = clampf(TAU * lerpf(1600.0, 2900.0, u) * inv_sr, 0.04, 0.80)
				sv_low += f_ts * sv_band
				sv_band += f_ts * (wn - sv_low - 0.50 * sv_band)
				v = sv_band * exp(-t * 92.0) * 0.85 + sin(TAU * 1180.0 * t) * exp(-t * 68.0) * 0.34
			"drawer_open":
				var f_do: float = clampf(TAU * lerpf(320.0, 1480.0, pow(u, 0.7)) * inv_sr, 0.015, 0.78)
				sv_low += f_do * sv_band
				sv_band += f_do * (wn - sv_low - 0.55 * sv_band)
				var hiss_o: float = sv_band * sin(PI * u) * 0.82
				var latch_o: float = sin(TAU * lerpf(180.0, 92.0, minf(1.0, t / 0.04)) * t) * exp(-t * 54.0) * 0.55
				var stop_o: float = exp(-absf(t - 0.135) * 140.0) * sin(TAU * 480.0 * t) * 0.32
				v = hiss_o + latch_o + stop_o
			"drawer_close":
				var f_dc: float = clampf(TAU * lerpf(1320.0, 260.0, pow(u, 0.7)) * inv_sr, 0.015, 0.78)
				sv_low += f_dc * sv_band
				sv_band += f_dc * (wn - sv_low - 0.55 * sv_band)
				var hiss_c: float = sv_band * sin(PI * u) * 0.78
				var seat_c: float = sin(TAU * lerpf(150.0, 68.0, clampf((t - 0.08) / 0.07, 0.0, 1.0)) * t) * (1.0 if t >= 0.08 else 0.0) * exp(-maxf(0.0, t - 0.08) * 58.0) * 0.65
				v = hiss_c + seat_c
			"confirm_chime":
				var n1: float = sin(TAU * 659.25 * t) * minf(1.0, t / 0.005) * exp(-t * 18.0)
				var t2: float = maxf(0.0, t - 0.055)
				var n2: float = (sin(TAU * 987.77 * t2) * 0.82 + sin(TAU * 1975.5 * t2) * 0.16) * (1.0 if t >= 0.055 else 0.0) * minf(1.0, t2 / 0.005) * exp(-t2 * 14.0)
				v = n1 * 0.58 + n2 * 0.72
			"reject_thud":
				ph += TAU * lerpf(148.0, 62.0, pow(u, 0.55)) * inv_sr
				var th: float = sin(ph) * minf(1.0, t / 0.004) * exp(-t * 22.0) * 0.92
				var buzz: float = (sin(TAU * 190.0 * t) + sin(TAU * 238.0 * t)) * 0.25 * exp(-t * 24.0)
				v = tanh((th + buzz) * 1.45)
			"keel_laid":
				# Ship's bell + damped metallic weld spark
				var bell1: float = (sin(TAU * 523.25 * t) * 0.65 + sin(TAU * 1046.5 * t) * 0.26 + sin(TAU * 1569.75 * t) * 0.12) * exp(-t * 8.0)
				var bt2: float = maxf(0.0, t - 0.13)
				var bell2: float = (sin(TAU * 783.99 * bt2) * 0.62 + sin(TAU * 1567.98 * bt2) * 0.22) * (1.0 if t >= 0.13 else 0.0) * exp(-bt2 * 9.5)
				var f_w: float = clampf(TAU * 2600.0 * inv_sr, 0.04, 0.82)
				sv_low += f_w * sv_band
				sv_band += f_w * (wn - sv_low - 0.52 * sv_band)
				var weld: float = sv_band * exp(-t * 28.0) * 0.42
				v = tanh((bell1 * 0.72 + bell2 * 0.68 + weld) * 1.15)
			"drydock_order":
				var cl1: float = sin(TAU * lerpf(190.0, 82.0, minf(1.0, t / 0.07)) * t) * exp(-t * 36.0) * 0.72
				var dt2: float = maxf(0.0, t - 0.075)
				var cl2: float = (sin(TAU * 440.0 * dt2) * 0.45 + sin(TAU * 660.0 * dt2) * 0.28) * (1.0 if t >= 0.075 else 0.0) * exp(-dt2 * 16.0)
				v = tanh((cl1 + cl2) * 1.2)
			"diplomacy_seal":
				var ch_env: float = minf(1.0, t / 0.010) * exp(-t * 7.5)
				var chord: float = sin(TAU * 392.0 * t) * 0.46 + sin(TAU * 493.88 * t) * 0.34 + sin(TAU * 587.33 * t) * 0.32
				var wax: float = wn * exp(-t * 120.0) * 0.30
				v = tanh((chord * ch_env + wax) * 1.15)
			"war_ultimatum":
				ph += TAU * lerpf(110.0, 68.0, u) * inv_sr
				var horn_e: float = minf(1.0, t / 0.012) * pow(maxf(0.0, 1.0 - u), 1.35)
				var horn: float = tanh((sin(ph) * 0.75 + sin(ph * 1.498) * 0.45 + sin(ph * 2.0) * 0.25) * 1.9) * horn_e
				v = horn * 0.85
			"breakthrough_ping":
				var bp1: float = sin(TAU * 587.33 * t) * minf(1.0, t / 0.005) * exp(-t * 12.0)
				var t_b2: float = maxf(0.0, t - 0.075)
				var bp2: float = sin(TAU * 880.0 * t_b2) * (1.0 if t >= 0.075 else 0.0) * minf(1.0, t_b2 / 0.005) * exp(-t_b2 * 10.0)
				var t_b3: float = maxf(0.0, t - 0.15)
				var bp3: float = (sin(TAU * 1174.66 * t_b3) * 0.72 + sin(TAU * 1760.0 * t_b3) * 0.24) * (1.0 if t >= 0.15 else 0.0) * minf(1.0, t_b3 / 0.005) * exp(-t_b3 * 9.0)
				v = (bp1 * 0.48 + bp2 * 0.54 + bp3 * 0.68) * 0.95
			"dive_in":
				var f_di: float = clampf(TAU * lerpf(1800.0, 190.0, pow(u, 0.72)) * inv_sr, 0.012, 0.80)
				sv_low += f_di * sv_band
				sv_band += f_di * (wn - sv_low - 0.48 * sv_band)
				ph += TAU * lerpf(240.0, 62.0, pow(u, 0.75)) * inv_sr
				v = tanh((sv_band * 1.35 + sin(ph) * 0.48) * sin(PI * u) * 1.15)
			"dive_out":
				var f_du: float = clampf(TAU * lerpf(220.0, 1650.0, pow(u, 0.68)) * inv_sr, 0.012, 0.80)
				sv_low += f_du * sv_band
				sv_band += f_du * (wn - sv_low - 0.48 * sv_band)
				ph += TAU * lerpf(68.0, 220.0, pow(u, 0.72)) * inv_sr
				v = tanh((sv_band * 1.25 + sin(ph) * 0.42) * sin(PI * u) * 1.15)
		buf[i] = v
	var peak: float = 0.001
	for s in buf:
		peak = maxf(peak, absf(s))
	var norm: float = 0.82 / peak
	var pcm := PackedByteArray()
	pcm.resize(total * 2)
	for i in range(total):
		pcm.encode_s16(i * 2, clampi(int(round(buf[i] * norm * 32767.0)), -32767, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	wav.data = pcm
	return wav
