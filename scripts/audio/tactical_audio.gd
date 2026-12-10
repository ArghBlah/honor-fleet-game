# Build 107: Procedural Tactical Audio Engine (zero external audio assets).
# Synthesizes 14 distinct 16-bit PCM AudioStreamWAV sound effects once at startup using pure DSP
# (pitch sweeps, FM synthesis, harmonics, filtered noise, and envelopes) and plays them through
# a fixed 14-voice AudioStreamPlayer pool with per-event cooldowns and viewport/zoom attenuation.
class_name TacticalAudio
extends RefCounted

const MIX_RATE := 22050
const VOICE_POOL_SIZE := 14

const SOUND_KINDS := [
	"missile_launch",
	"cm_launch",
	"cm_intercept",
	"pd_chatter",
	"ecm_hum",
	"ew_burst",
	"beam_laser",
	"beam_graser",
	"sidewall_hit",
	"hull_impact",
	"ship_breakup",
	"ship_explode",
	"sensor_ping",
	"ui_commit",
	"pod_roll",
	"pod_ignite",
]

# Minimum milliseconds between repeated plays of the same sound kind (prevents 12v12 clipping).
const COOLDOWNS_MS := {
	"missile_launch": 80,
	"cm_launch": 65,
	"cm_intercept": 65,
	"pd_chatter": 70,
	"ecm_hum": 120,
	"ew_burst": 180,
	"beam_laser": 85,
	"beam_graser": 110,
	"sidewall_hit": 70,
	"hull_impact": 75,
	"ship_breakup": 140,
	"ship_explode": 160,
	"sensor_ping": 200,
	"ui_commit": 80,
	"pod_roll": 75,
	"pod_ignite": 95,
}

# Base gain (linear 0..1) per sound kind so loud explosions feel weighty without drowning UI cues.
const BASE_GAINS := {
	"missile_launch": 0.42,
	"cm_launch": 0.30,
	"cm_intercept": 0.36,
	"pd_chatter": 0.32,
	"ecm_hum": 0.34,
	"ew_burst": 0.52,
	"beam_laser": 0.46,
	"beam_graser": 0.60,
	"sidewall_hit": 0.36,
	"hull_impact": 0.56,
	"ship_breakup": 0.68,
	"ship_explode": 0.85,
	"sensor_ping": 0.48,
	"ui_commit": 0.38,
	"pod_roll": 0.34,
	"pod_ignite": 0.56,
}

# Priority tiers for voice stealing: high (3) explosions/breakups are never cut off by low (1) PD/CM pings.
const PRIORITIES := {
	"ship_explode": 3,
	"ship_breakup": 3,
	"hull_impact": 2,
	"beam_graser": 2,
	"beam_laser": 2,
	"missile_launch": 2,
	"ew_burst": 2,
	"sensor_ping": 2,
	"pod_ignite": 2,
	"sidewall_hit": 1,
	"cm_intercept": 1,
	"cm_launch": 1,
	"pd_chatter": 1,
	"ecm_hum": 1,
	"ui_commit": 1,
	"pod_roll": 1,
}

var g
var enabled := true
var master_volume := 0.70
var streams: Dictionary = {}
var players: Array = []
var voice_priority := PackedInt32Array()
var voice_started_ms := PackedInt64Array()
var last_played_ms: Dictionary = {}
var rng := RandomNumberGenerator.new()


static func priority_of(kind: String) -> int:
	return int(PRIORITIES.get(kind, 1))


func _init(host = null) -> void:
	g = host
	rng.randomize()


func setup() -> void:
	if g == null:
		return
	if streams.is_empty():
		for kind in SOUND_KINDS:
			streams[kind] = synth_clip(kind)
	if players.is_empty():
		voice_priority.resize(VOICE_POOL_SIZE)
		voice_started_ms.resize(VOICE_POOL_SIZE)
		for i in range(VOICE_POOL_SIZE):
			var p := AudioStreamPlayer.new()
			g.add_child(p)
			players.append(p)
			voice_priority[i] = 0
			voice_started_ms[i] = 0


func set_enabled(on: bool) -> void:
	enabled = on
	if not on:
		stop_all()


func set_master_volume(vol: float) -> void:
	master_volume = clampf(vol, 0.0, 1.0)


func stop_all() -> void:
	for i in range(players.size()):
		var p = players[i]
		if p != null and p.playing:
			p.stop()
		if i < voice_priority.size():
			voice_priority[i] = 0
		if i < voice_started_ms.size():
			voice_started_ms[i] = 0


# Play a tactical SFX at an optional world position (pass null for global HUD/ping cues).
func play(kind: String, world_pos = null, intensity: float = 1.0) -> void:
	if not enabled or master_volume <= 0.005 or players.is_empty():
		return
	if g != null and bool(g.replay_mode):
		return
	if not streams.has(kind):
		return
	var now_ms := Time.get_ticks_msec()
	var min_gap := int(COOLDOWNS_MS.get(kind, 75))
	if now_ms - int(last_played_ms.get(kind, -10000)) < min_gap:
		return
	var spatial_gain := 1.0
	if world_pos != null and g != null and float(g.last_px) > 0.01:
		var wp := Vector2(world_pos)
		var sp: Vector2 = Vector2(g.last_mid_screen) + (wp - Vector2(g.last_mid_world)) * float(g.last_px)
		var sz: Vector2 = g.size
		var view := Rect2(Vector2.ZERO, sz)
		if not view.has_point(sp):
			var near_p := Vector2(clampf(sp.x, 0.0, sz.x), clampf(sp.y, 0.0, sz.y))
			var off_px := sp.distance_to(near_p)
			var span := maxf(400.0, sz.x * 0.85)
			spatial_gain = clampf(1.0 - off_px / span, 0.14, 0.72)
			if off_px > span * 1.4 and kind != "ship_explode" and kind != "ship_breakup":
				return
		else:
			# Slight presence lift when zoomed in close on the action!
			var zoom_lift := clampf(0.88 + float(g.last_px) * 0.004, 0.88, 1.15)
			spatial_gain = zoom_lift
	var base_g := float(BASE_GAINS.get(kind, 0.45))
	var final_gain := clampf(base_g * clampf(intensity, 0.45, 1.45) * spatial_gain * master_volume, 0.0, 0.95)
	if final_gain <= 0.01:
		return
	var prio := priority_of(kind)
	var voice_idx := _pick_voice_index(prio)
	if voice_idx < 0:
		return
	var player: AudioStreamPlayer = players[voice_idx]
	last_played_ms[kind] = now_ms
	if voice_idx < voice_priority.size():
		voice_priority[voice_idx] = prio
	if voice_idx < voice_started_ms.size():
		voice_started_ms[voice_idx] = now_ms
	player.stream = streams[kind]
	player.volume_db = linear_to_db(final_gain)
	var pitch_spread := 0.02 if (kind == "sensor_ping" or kind == "ui_commit") else 0.10
	player.pitch_scale = rng.randf_range(1.0 - pitch_spread, 1.0 + pitch_spread)
	player.play()


# Always pick an idle player first; if all players are busy, steal the oldest active player whose
# priority is <= incoming_prio (never let a tiny PD ping cut off a capital-ship explosion).
func _pick_voice_index(incoming_prio: int) -> int:
	for i in range(players.size()):
		var p = players[i]
		if p != null and not p.playing:
			return i
	var best_idx := -1
	var best_prio := incoming_prio + 1
	var oldest_ms := 9223372036854775807
	for i in range(players.size()):
		if players[i] == null:
			continue
		var vp: int = voice_priority[i] if i < voice_priority.size() else 1
		if vp > incoming_prio:
			continue
		var started: int = voice_started_ms[i] if i < voice_started_ms.size() else 0
		if vp < best_prio or (vp == best_prio and started < oldest_ms):
			best_prio = vp
			oldest_ms = started
			best_idx = i
	return best_idx


# ---------- Pure Procedural 16-Bit PCM Synthesis (Headlessly Testable) ----------

static func synth_clip(kind: String) -> AudioStreamWAV:
	var dur := 0.25
	match kind:
		"missile_launch": dur = 0.28
		"cm_launch": dur = 0.14
		"cm_intercept": dur = 0.22
		"pd_chatter": dur = 0.16
		"ecm_hum": dur = 0.36
		"ew_burst": dur = 0.52
		"beam_laser": dur = 0.30
		"beam_graser": dur = 0.44
		"sidewall_hit": dur = 0.24
		"hull_impact": dur = 0.34
		"ship_breakup": dur = 0.68
		"ship_explode": dur = 1.10
		"sensor_ping": dur = 0.65
		"ui_commit": dur = 0.18
		"pod_roll": dur = 0.20
		"pod_ignite": dur = 0.48
	var total := maxi(64, int(round(dur * float(MIX_RATE))))
	var buf := PackedFloat32Array()
	buf.resize(total)
	var s_rng := RandomNumberGenerator.new()
	s_rng.seed = hash(kind) ^ 0x5A17
	var phase := 0.0
	var phase2 := 0.0
	var lp := 0.0
	var lp2 := 0.0
	var inv_sr := 1.0 / float(MIX_RATE)
	for i in range(total):
		var t := float(i) * inv_sr
		var u := float(i) / float(total - 1)
		var n := s_rng.randf_range(-1.0, 1.0)
		lp = lp * 0.84 + n * 0.16
		lp2 = lp2 * 0.94 + n * 0.06
		var val := 0.0
		match kind:
			"missile_launch":
				var env := minf(1.0, u * 18.0) * pow(1.0 - u, 1.8)
				var freq := lerpf(115.0, 42.0, u)
				phase += TAU * freq * inv_sr
				val = (sin(phase) * 0.55 + lp * 1.45 + (n - lp) * 0.25) * env
			"cm_launch":
				var env := minf(1.0, u * 25.0) * pow(1.0 - u, 2.2)
				var freq := lerpf(580.0, 1480.0, pow(u, 0.7))
				phase += TAU * freq * inv_sr
				val = (sin(phase) * 0.65 + (n - lp) * 0.35) * env
			"cm_intercept":
				var env := pow(1.0 - u, 2.5)
				var pop := exp(-u * 26.0) * n * 0.75
				var bell := (sin(TAU * 1320.0 * t) * 0.45 + sin(TAU * 1985.0 * t) * 0.35) * env
				val = pop + bell
			"pd_chatter":
				var burst := fmod(u * 3.0, 1.0)
				var pulse_env := minf(1.0, burst * 16.0) * exp(-burst * 6.5) * (1.0 - u * 0.25)
				var idx_b := int(u * 3.0)
				var p_freq := 1620.0 if idx_b == 0 else (1840.0 if idx_b == 1 else 1510.0)
				phase += TAU * p_freq * inv_sr
				val = (sin(phase) * 0.6 + sin(phase * 2.0) * 0.25 + (n - lp) * 0.35) * pulse_env
			"ecm_hum":
				var env := sin(PI * u) * pow(1.0 - u, 0.6)
				var mod := sin(TAU * 28.0 * t) * 65.0
				phase += TAU * (260.0 + mod) * inv_sr
				phase2 += TAU * (780.0 - mod * 1.4) * inv_sr
				val = (sin(phase) * 0.55 + sin(phase2) * 0.32) * env
			"ew_burst":
				var env := minf(1.0, u * 22.0) * pow(1.0 - u, 1.5)
				var freq := lerpf(920.0, 88.0, pow(u, 0.55))
				phase += TAU * freq * inv_sr
				var ring := sin(TAU * 42.0 * t)
				val = (sin(phase) * 0.55 * (0.6 + 0.4 * ring) + lp * 0.9 * ring) * env
			"beam_laser":
				var env := minf(1.0, u * 35.0) * pow(1.0 - u, 1.7)
				var freq := lerpf(1520.0, 480.0, pow(u, 0.45))
				phase += TAU * freq * inv_sr
				var saw := 2.0 * fmod(phase / TAU, 1.0) - 1.0
				val = (sin(phase) * 0.55 + saw * 0.28 + (n - lp) * 0.22) * env
			"beam_graser":
				var env := minf(1.0, u * 28.0) * pow(1.0 - u, 1.35)
				var freq := lerpf(390.0, 108.0, pow(u, 0.5))
				phase += TAU * freq * inv_sr
				phase2 += TAU * (freq * 3.02) * inv_sr
				val = (tanh(sin(phase) * 2.2) * 0.55 + sin(phase2) * 0.32 + lp * 0.7) * env
			"sidewall_hit":
				var env := minf(1.0, u * 40.0) * pow(1.0 - u, 2.1)
				var bend := lerpf(1.18, 0.92, u)
				phase += TAU * 430.0 * bend * inv_sr
				phase2 += TAU * 648.0 * bend * inv_sr
				val = (sin(phase) * 0.55 + sin(phase2) * 0.40) * env
			"hull_impact":
				var env := minf(1.0, u * 50.0) * pow(1.0 - u, 2.0)
				var sub_f := lerpf(135.0, 36.0, pow(u, 0.5))
				phase += TAU * sub_f * inv_sr
				var clang := sin(TAU * 318.0 * t) * exp(-u * 11.0) * 0.35
				val = (sin(phase) * 0.65 + lp * 1.4 + clang) * env
			"ship_breakup":
				var env := minf(1.0, u * 30.0) * pow(1.0 - u, 1.35)
				var groan_f := lerpf(92.0, 34.0, u)
				phase += TAU * groan_f * inv_sr
				var snap := exp(-absf(u - 0.18) * 32.0) * n * 0.65
				var metal := sin(TAU * lerpf(280.0, 145.0, u) * t) * 0.25
				val = (sin(phase) * 0.5 + lp2 * 2.1 + metal) * env + snap
			"ship_explode":
				var env := minf(1.0, u * 45.0) * pow(1.0 - u, 1.45)
				var sub_f := lerpf(82.0, 22.0, pow(u, 0.45))
				phase += TAU * sub_f * inv_sr
				var blast_hit := exp(-u * 14.0) * n * 0.75
				val = tanh((sin(phase) * 0.8 + lp2 * 2.8 + lp * 0.9) * env + blast_hit)
			"sensor_ping":
				var env := minf(1.0, u * 60.0) * exp(-u * 4.2)
				val = (sin(TAU * 1180.0 * t) * 0.68 + sin(TAU * 2360.0 * t) * 0.24) * env
			"ui_commit":
				var note2 := u >= 0.45
				var loc := (u - 0.45) / 0.55 if note2 else u / 0.45
				var n_env := minf(1.0, loc * 25.0) * exp(-loc * 4.5)
				var f_ui := 880.0 if note2 else 587.33
				val = (sin(TAU * f_ui * t) * 0.75 + sin(TAU * f_ui * 2.0 * t) * 0.15) * n_env
			"pod_roll":
				var env := minf(1.0, u * 30.0) * pow(1.0 - u, 2.2)
				var rail_f := lerpf(195.0, 68.0, pow(u, 0.65))
				phase += TAU * rail_f * inv_sr
				var latch := exp(-u * 36.0) * sin(TAU * 720.0 * t) * 0.42
				var hiss := (n - lp) * 0.28 * exp(-u * 6.0)
				val = (sin(phase) * 0.65 + lp * 0.65 + latch + hiss) * env
			"pod_ignite":
				var env := minf(1.0, u * 18.0) * pow(1.0 - u, 1.35)
				var roar_f := lerpf(145.0, 48.0, pow(u, 0.6))
				phase += TAU * roar_f * inv_sr
				phase2 += TAU * (roar_f * 2.03) * inv_sr
				var rip := fmod(u * 4.0, 1.0)
				var crackle := exp(-rip * 10.0) * (n - lp) * 0.35
				val = tanh((sin(phase) * 0.65 + sin(phase2) * 0.28 + lp * 1.65 + lp2 * 1.15 + crackle) * env)
		buf[i] = val
	# Peak-normalize cleanly to 0.80 so every clip sits comfortably below clipping.
	var peak := 0.001
	for s in buf:
		peak = maxf(peak, absf(s))
	var norm := 0.80 / peak
	var pcm := PackedByteArray()
	pcm.resize(total * 2)
	for i in range(total):
		var sample_i := clampi(int(round(buf[i] * norm * 32767.0)), -32767, 32767)
		pcm.encode_s16(i * 2, sample_i)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	wav.data = pcm
	return wav
