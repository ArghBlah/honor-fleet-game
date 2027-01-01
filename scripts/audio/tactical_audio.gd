# Build 107 / Build 121 / Build 122: Procedural Tactical Audio Engine 2.0 (FreeSpace 2-Inspired War Audio).
# Synthesizes 17 distinct 44.1 kHz 16-bit PCM AudioStreamWAV sound effects deterministically
# using multi-layered military DSP (2-pole resonant SVF bandpass/lowpass filters, pink/white noise
# shaping, tanh overdrive saturation, and short early-reflection comb delay) and plays them through
# a fixed 14-voice AudioStreamPlayer pool with per-event cooldowns and viewport/zoom attenuation.
class_name TacticalAudio
extends RefCounted

const GameSettingsType = preload("res://scripts/ui/game_settings.gd")

const MIX_RATE := 44100
const VOICE_POOL_SIZE := 14

const SOUND_KINDS := [
	"missile_launch",
	"missile_ripple",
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
	"ui_click",
	"pod_roll",
	"pod_ignite",
	"qship_unmask",
	"comms_chirp",
	"comms_order",
	"comms_combat",
	"comms_warning",
	"comms_critical",
	"wedge_roll",
	"lac_launch",
	"cookoff",
	"flag_signal",
	"contact_alert",
	"incoming_alarm",
	"surrender_chime",
	"missile_disarm",
]

const STATION_PITCH := {
	"CO": 0.94,
	"ENG": 0.97,
	"DC": 0.96,
	"HELM": 1.00,
	"TAC": 1.04,
	"EWO": 1.08,
}

# Minimum milliseconds between repeated plays of the same sound kind (prevents 12v12 clipping).
const COOLDOWNS_MS := {
	"missile_launch": 85,
	"missile_ripple": 95,
	"cm_launch": 65,
	"cm_intercept": 65,
	"pd_chatter": 75,
	"ecm_hum": 120,
	"ew_burst": 180,
	"beam_laser": 95,
	"beam_graser": 140,
	"sidewall_hit": 75,
	"hull_impact": 80,
	"ship_breakup": 150,
	"ship_explode": 180,
	"sensor_ping": 200,
	"ui_commit": 70,
	"ui_click": 35,
	"pod_roll": 75,
	"pod_ignite": 110,
	"qship_unmask": 160,
	"comms_chirp": 550,
	"comms_order": 420,
	"comms_combat": 460,
	"comms_warning": 340,
	"comms_critical": 260,
	"wedge_roll": 160,
	"lac_launch": 110,
	"cookoff": 100,
	"flag_signal": 220,
	"contact_alert": 600,
	"incoming_alarm": 5000,
	"surrender_chime": 1200,
	"missile_disarm": 350,
}

# Base gain (linear 0..1) per sound kind so capital beams & explosions feel weighty without drowning UI cues.
const BASE_GAINS := {
	"missile_launch": 0.48,
	"missile_ripple": 0.56,
	"cm_launch": 0.34,
	"cm_intercept": 0.48,
	"pd_chatter": 0.34,
	"ecm_hum": 0.38,
	"ew_burst": 0.62,
	"beam_laser": 0.52,
	"beam_graser": 0.72,
	"sidewall_hit": 0.42,
	"hull_impact": 0.62,
	"ship_breakup": 0.74,
	"ship_explode": 0.90,
	"sensor_ping": 0.44,
	"ui_commit": 0.36,
	"ui_click": 0.24,
	"pod_roll": 0.38,
	"pod_ignite": 0.62,
	"qship_unmask": 0.70,
	"comms_chirp": 0.24,
	"comms_order": 0.28,
	"comms_combat": 0.34,
	"comms_warning": 0.48,
	"comms_critical": 0.64,
	"wedge_roll": 0.44,
	"lac_launch": 0.50,
	"cookoff": 0.58,
	"flag_signal": 0.42,
	"contact_alert": 0.46,
	"incoming_alarm": 0.30,
	"surrender_chime": 0.36,
	"missile_disarm": 0.28,
}

# Priority tiers for voice stealing: high (3) explosions/breakups are never cut off by low (1) PD/CM bursts.
const PRIORITIES := {
	"ship_explode": 3,
	"ship_breakup": 3,
	"comms_critical": 3,
	"comms_warning": 2,
	"hull_impact": 2,
	"beam_graser": 2,
	"beam_laser": 2,
	"missile_launch": 2,
	"missile_ripple": 2,
	"ew_burst": 2,
	"sensor_ping": 2,
	"pod_ignite": 2,
	"qship_unmask": 2,
	"comms_combat": 1,
	"sidewall_hit": 1,
	"cm_intercept": 1,
	"cm_launch": 1,
	"pd_chatter": 1,
	"ecm_hum": 1,
	"ui_commit": 1,
	"pod_roll": 1,
	"ui_click": 0,
	"comms_chirp": 0,
	"comms_order": 0,
	"wedge_roll": 1,
	"lac_launch": 2,
	"cookoff": 2,
	"flag_signal": 2,
	"contact_alert": 2,
	"incoming_alarm": 2,
	"surrender_chime": 2,
	"missile_disarm": 1,
}

const BUS_MASTER := "Master"
const BUS_MUSIC := "Music"
const BUS_MUSIC_STINGERS := "Music_Stingers"
const BUS_SFX_WEAPONS := "SFX_Weapons"
const BUS_SFX_EXPLOSIONS := "SFX_Explosions"
const BUS_SFX_FAR := "SFX_Far"
const BUS_SFX_UI := "SFX_UI"
const BUS_AMBIENCE := "Ambience"
const BUS_RADIO := "Radio"

const SPATIAL_POOL_SIZE := 24
const AMBIENT_RATE := 22050
const AMBIENT_BIOMES := ["4x_galaxy", "4x_orrery", "tac_deep_space", "tac_nebula", "tac_asteroids"]
const SFX_SAMPLE_DIR := "res://assets/audio/sfx"
const SFX_MAX_VARIANTS := 6

static var global_sfx_enabled: bool = true

var g: Control
var enabled := true
var master_volume := 0.85
var sfx_volume := 0.85
var chatter_volume := 0.80
var streams: Dictionary = {}
var variant_streams: Dictionary = {}
var _last_variant_idx: Dictionary = {}
var _voice_cache: Dictionary = {}
var players: Array = []
var spatial_players: Array = []
var _audio_listener: AudioListener2D = null
var ambient_player: AudioStreamPlayer = null
var _amb_deck_a: AudioStreamPlayer = null
var _amb_deck_b: AudioStreamPlayer = null
var _amb_active_deck: int = 0
var _amb_xfade_t: float = 1.0
var _amb_deck_a_fade: float = 1.0
var _amb_deck_b_fade: float = 0.0
var _ambient_stream: AudioStreamWAV = null
var _ambient_streams: Dictionary = {}
var _active_biome: String = ""
var _ambient_active: bool = false
var _ambient_strategic: bool = false
var _ambient_intensity: float = 0.0
var _ambient_fade: float = 0.0
var _impeller_player: AudioStreamPlayer = null
var _impeller_stream: AudioStreamWAV = null
var _impeller_level: float = 0.0
var _density_bed_player: AudioStreamPlayer = null
var _density_stream: AudioStreamWAV = null
var _density_level: float = 0.0
var _recent_combat_ms: Array[int] = []
var _sub_thump_stream: AudioStreamWAV = null
var chatter_bg_player: AudioStreamPlayer = null
var _chatter_clips: Dictionary = {"calm": [], "active": [], "enemy_hit": [], "friendly_hit": []}
var _enemy_hit_heat: float = 0.0
var _friendly_hit_heat: float = 0.0
var _chatter_timer: float = 5.5
var _last_chatter_tier: String = ""
var _last_chatter_idx: Dictionary = {}
var voice_priority := PackedInt32Array()
var voice_started_ms := PackedInt64Array()
var spatial_priority := PackedInt32Array()
var spatial_started_ms := PackedInt64Array()
var _spatial_steal_t := PackedFloat32Array()
var _spatial_target_gain := PackedFloat32Array()
var last_played_ms: Dictionary = {}
var rng := RandomNumberGenerator.new()
var _pause_lpf_blend: float = 0.0
var _zoom_far_blend: float = 0.0
var _explosion_duck: float = 0.0
var _radio_duck: float = 0.0
var _radio_voice_player: AudioStreamPlayer = null
var _applied_lpf_on: bool = false
var _applied_lpf_blend: float = -1.0
var _applied_wpn_lpf_on: bool = false
var _applied_wpn_lpf_hz: float = -1.0
var _applied_rev_on: bool = false
var _applied_rev_wet: float = -1.0
var _applied_music_db: float = -999.0
var _applied_wpn_db: float = -999.0
var _applied_exp_db: float = -999.0
var _applied_amb_db: float = -999.0
var _applied_amb_a_db: float = -999.0
var _applied_amb_b_db: float = -999.0
var _applied_amb_pitch: float = -1.0
var _applied_imp_db: float = -999.0
var _applied_imp_pitch: float = -1.0
var _applied_dens_db: float = -999.0


static func priority_of(kind: String) -> int:
	return int(PRIORITIES.get(kind, 1))


static func bus_for_kind(kind: String) -> String:
	if kind.begins_with("comms_"):
		return BUS_RADIO
	match kind:
		"ship_explode", "ship_breakup", "hull_impact", "cookoff", "qship_unmask":
			return BUS_SFX_EXPLOSIONS
		"ui_commit", "ui_click", "sensor_ping", "flag_signal", "contact_alert", "incoming_alarm", "surrender_chime", "missile_disarm":
			return BUS_SFX_UI
		_:
			return BUS_SFX_WEAPONS


static func compute_lpf_cutoff_hz(blend: float, min_hz: float, max_hz: float = 20500.0) -> float:
	var b: float = clampf(blend, 0.0, 1.0)
	var lo: float = maxf(120.0, min_hz)
	var hi: float = maxf(lo + 1.0, max_hz)
	return lo * pow(hi / lo, 1.0 - b)


static func _ensure_bus(bus_name: String, send_to: String = BUS_MASTER) -> int:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		idx = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, send_to)
	return idx


static func _ensure_bus_lpf(bus_idx: int) -> AudioEffectLowPassFilter:
	if bus_idx < 0:
		return null
	var cnt: int = AudioServer.get_bus_effect_count(bus_idx)
	for ei in range(cnt):
		var eff: AudioEffect = AudioServer.get_bus_effect(bus_idx, ei)
		if eff is AudioEffectLowPassFilter:
			return eff as AudioEffectLowPassFilter
	var lpf := AudioEffectLowPassFilter.new()
	lpf.cutoff_hz = 20500.0
	lpf.resonance = 0.55
	AudioServer.add_bus_effect(bus_idx, lpf)
	AudioServer.set_bus_effect_enabled(bus_idx, AudioServer.get_bus_effect_count(bus_idx) - 1, false)
	return lpf


static func _set_bus_lpf_state(bus_name: String, active: bool, cutoff_hz: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var cnt: int = AudioServer.get_bus_effect_count(idx)
	for ei in range(cnt):
		var eff: AudioEffect = AudioServer.get_bus_effect(idx, ei)
		if eff is AudioEffectLowPassFilter:
			(eff as AudioEffectLowPassFilter).cutoff_hz = cutoff_hz
			if AudioServer.is_bus_effect_enabled(idx, ei) != active:
				AudioServer.set_bus_effect_enabled(idx, ei, active)
			return


static func _ensure_bus_reverb(bus_idx: int) -> AudioEffectReverb:
	if bus_idx < 0:
		return null
	var cnt: int = AudioServer.get_bus_effect_count(bus_idx)
	for ei in range(cnt):
		var eff: AudioEffect = AudioServer.get_bus_effect(bus_idx, ei)
		if eff is AudioEffectReverb:
			return eff as AudioEffectReverb
	var rev := AudioEffectReverb.new()
	rev.room_size = 0.62
	rev.damping = 0.55
	rev.spread = 0.85
	rev.dry = 1.0
	rev.wet = 0.0
	AudioServer.add_bus_effect(bus_idx, rev)
	AudioServer.set_bus_effect_enabled(bus_idx, AudioServer.get_bus_effect_count(bus_idx) - 1, false)
	return rev


static func _set_bus_reverb_state(bus_name: String, active: bool, wet: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var cnt: int = AudioServer.get_bus_effect_count(idx)
	for ei in range(cnt):
		var eff: AudioEffect = AudioServer.get_bus_effect(idx, ei)
		if eff is AudioEffectReverb:
			(eff as AudioEffectReverb).wet = wet
			if AudioServer.is_bus_effect_enabled(idx, ei) != active:
				AudioServer.set_bus_effect_enabled(idx, ei, active)
			return


static func resolve_ambient_biome(in_battle: bool, is_strategic: bool, system_view_active: bool, backdrop_spec: Dictionary) -> String:
	if in_battle:
		if bool(backdrop_spec.get("has_nebula", false)):
			return "tac_nebula"
		if bool(backdrop_spec.get("has_asteroids", false)) or bool(backdrop_spec.get("has_wormhole", false)):
			return "tac_asteroids"
		return "tac_deep_space"
	if is_strategic:
		return "4x_orrery" if system_view_active else "4x_galaxy"
	return "tac_deep_space"


static func ensure_audio_buses() -> void:
	var master_idx: int = AudioServer.get_bus_index(BUS_MASTER)
	if master_idx >= 0:
		var has_lim: bool = false
		for ei in range(AudioServer.get_bus_effect_count(master_idx)):
			if AudioServer.get_bus_effect(master_idx, ei) is AudioEffectLimiter:
				has_lim = true
				break
		if not has_lim:
			var lim := AudioEffectLimiter.new()
			lim.ceiling_db = -0.5
			lim.threshold_db = -1.5
			lim.soft_clip_db = 2.0
			AudioServer.add_bus_effect(master_idx, lim)
	var music_idx: int = _ensure_bus(BUS_MUSIC, BUS_MASTER)
	_ensure_bus_lpf(music_idx)
	_ensure_bus(BUS_MUSIC_STINGERS, BUS_MASTER)
	var wpn_idx: int = _ensure_bus(BUS_SFX_WEAPONS, BUS_MASTER)
	if wpn_idx >= 0:
		var has_comp: bool = false
		for ei in range(AudioServer.get_bus_effect_count(wpn_idx)):
			if AudioServer.get_bus_effect(wpn_idx, ei) is AudioEffectCompressor:
				has_comp = true
				break
		if not has_comp:
			var comp := AudioEffectCompressor.new()
			comp.threshold = -8.0
			comp.ratio = 2.5
			comp.attack_us = 8000.0
			comp.release_ms = 180.0
			AudioServer.add_bus_effect(wpn_idx, comp)
	_ensure_bus_lpf(wpn_idx)
	_ensure_bus_reverb(wpn_idx)
	var exp_idx: int = _ensure_bus(BUS_SFX_EXPLOSIONS, BUS_MASTER)
	if exp_idx >= 0:
		var has_exp_comp: bool = false
		for ei in range(AudioServer.get_bus_effect_count(exp_idx)):
			if AudioServer.get_bus_effect(exp_idx, ei) is AudioEffectCompressor:
				has_exp_comp = true
				break
		if not has_exp_comp:
			var ecomp := AudioEffectCompressor.new()
			ecomp.threshold = -8.0
			ecomp.ratio = 3.5
			ecomp.attack_us = 10000.0
			ecomp.release_ms = 180.0
			AudioServer.add_bus_effect(exp_idx, ecomp)
	_ensure_bus_lpf(exp_idx)
	_ensure_bus_reverb(exp_idx)
	var far_existed: bool = AudioServer.get_bus_index(BUS_SFX_FAR) >= 0
	var far_idx: int = _ensure_bus(BUS_SFX_FAR, BUS_MASTER)
	if far_idx >= 0:
		var far_lpf: AudioEffectLowPassFilter = _ensure_bus_lpf(far_idx)
		if far_lpf != null:
			far_lpf.cutoff_hz = 2800.0
			far_lpf.resonance = 0.50
		for ei in range(AudioServer.get_bus_effect_count(far_idx)):
			if AudioServer.get_bus_effect(far_idx, ei) is AudioEffectLowPassFilter:
				if not AudioServer.is_bus_effect_enabled(far_idx, ei):
					AudioServer.set_bus_effect_enabled(far_idx, ei, true)
				break
		if not far_existed:
			AudioServer.set_bus_volume_db(far_idx, -4.0)
	_ensure_bus(BUS_SFX_UI, BUS_MASTER)
	var amb_idx: int = _ensure_bus(BUS_AMBIENCE, BUS_MASTER)
	_ensure_bus_lpf(amb_idx)
	_ensure_bus_reverb(amb_idx)
	_ensure_bus(BUS_RADIO, BUS_MASTER)


func _init(host: Control = null) -> void:
	g = host
	rng.randomize()


func _eff_sfx() -> float:
	return clampf(master_volume * sfx_volume, 0.0, 1.0)


func _eff_chatter() -> float:
	return clampf(master_volume * chatter_volume, 0.0, 1.0)


func setup() -> void:
	ensure_audio_buses()
	_applied_lpf_on = false
	_applied_lpf_blend = -1.0
	_applied_wpn_lpf_on = false
	_applied_wpn_lpf_hz = -1.0
	_applied_rev_on = false
	_applied_rev_wet = -1.0
	_applied_music_db = -999.0
	_applied_wpn_db = -999.0
	_applied_exp_db = -999.0
	_applied_amb_db = -999.0
	_applied_amb_a_db = -999.0
	_applied_amb_b_db = -999.0
	_applied_amb_pitch = -1.0
	_applied_imp_db = -999.0
	_applied_imp_pitch = -1.0
	_applied_dens_db = -999.0
	sync_volumes_from_settings()
	if g == null:
		return
	if _audio_listener == null:
		_audio_listener = AudioListener2D.new()
		_audio_listener.name = "TacticalAudioListener"
		_audio_listener.position = g.size * 0.5
		g.add_child(_audio_listener)
		_audio_listener.make_current()
	if streams.is_empty():
		for kind_raw in SOUND_KINDS:
			var kind_s: String = str(kind_raw)
			var loaded_vars: Array = _load_sfx_variants(kind_s)
			if not loaded_vars.is_empty():
				variant_streams[kind_s] = loaded_vars
				streams[kind_s] = loaded_vars[0]
			else:
				var synth_w: AudioStreamWAV = synth_clip(kind_s)
				streams[kind_s] = synth_w
				variant_streams[kind_s] = [synth_w]
		var cap_exp_vars: Array = _load_sfx_variants("ship_explode_capital")
		if not cap_exp_vars.is_empty():
			variant_streams["ship_explode_capital"] = cap_exp_vars
			streams["ship_explode_capital"] = cap_exp_vars[0]
	if players.is_empty():
		voice_priority.resize(VOICE_POOL_SIZE)
		voice_started_ms.resize(VOICE_POOL_SIZE)
		for i in range(VOICE_POOL_SIZE):
			var p := AudioStreamPlayer.new()
			p.bus = StringName(BUS_SFX_UI)
			g.add_child(p)
			players.append(p)
			voice_priority[i] = 0
			voice_started_ms[i] = 0
	if spatial_players.is_empty():
		spatial_priority.resize(SPATIAL_POOL_SIZE)
		spatial_started_ms.resize(SPATIAL_POOL_SIZE)
		_spatial_steal_t.resize(SPATIAL_POOL_SIZE)
		_spatial_target_gain.resize(SPATIAL_POOL_SIZE)
		for i in range(SPATIAL_POOL_SIZE):
			var sp := AudioStreamPlayer2D.new()
			sp.bus = StringName(BUS_SFX_WEAPONS)
			sp.attenuation = 0.0
			sp.panning_strength = 1.25
			sp.max_distance = 3200.0
			g.add_child(sp)
			spatial_players.append(sp)
			spatial_priority[i] = 0
			spatial_started_ms[i] = 0
			_spatial_steal_t[i] = 0.0
			_spatial_target_gain[i] = 1.0
	if _amb_deck_a == null:
		_amb_deck_a = AudioStreamPlayer.new()
		_amb_deck_a.name = "CicAmbientDeckA"
		_amb_deck_a.bus = StringName(BUS_AMBIENCE)
		_amb_deck_a.volume_db = -80.0
		g.add_child(_amb_deck_a)
		ambient_player = _amb_deck_a
	if _amb_deck_b == null:
		_amb_deck_b = AudioStreamPlayer.new()
		_amb_deck_b.name = "CicAmbientDeckB"
		_amb_deck_b.bus = StringName(BUS_AMBIENCE)
		_amb_deck_b.volume_db = -80.0
		g.add_child(_amb_deck_b)
	if _impeller_player == null:
		_impeller_player = AudioStreamPlayer.new()
		_impeller_player.name = "ImpellerHumPlayer"
		_impeller_player.bus = StringName(BUS_AMBIENCE)
		_impeller_player.volume_db = -80.0
		g.add_child(_impeller_player)
	if _density_bed_player == null:
		_density_bed_player = AudioStreamPlayer.new()
		_density_bed_player.name = "BattleDensityBedPlayer"
		_density_bed_player.bus = StringName(BUS_SFX_FAR)
		_density_bed_player.volume_db = -80.0
		g.add_child(_density_bed_player)
	if chatter_bg_player == null:
		for tier_k in ["calm", "active", "enemy_hit", "friendly_hit"]:
			var list_c: Array = []
			for vi in range(1, 13):
				var wav_p: String = "res://assets/audio/cic_chatter/%s/chatter_%02d.wav" % [str(tier_k), vi]
				var loaded_w: AudioStreamWAV = _load_wav_direct(wav_p)
				if loaded_w != null:
					list_c.append(loaded_w)
			_chatter_clips[tier_k] = list_c
		chatter_bg_player = AudioStreamPlayer.new()
		chatter_bg_player.name = "CicChatterBgPlayer"
		chatter_bg_player.bus = StringName(BUS_RADIO)
		g.add_child(chatter_bg_player)


func notify_combat_hit(target_is_friendly: bool, severity: float = 1.0) -> void:
	if target_is_friendly:
		_friendly_hit_heat = clampf(_friendly_hit_heat + 0.55 * severity, 0.0, 1.5)
		_chatter_timer = minf(_chatter_timer, 0.35)
	else:
		_enemy_hit_heat = clampf(_enemy_hit_heat + 0.45 * severity, 0.0, 1.5)
		_chatter_timer = minf(_chatter_timer, 0.55)


func step_cic_chatter(delta: float, in_battle: bool, sim_running: bool, missiles_in_flight: int) -> void:
	var decay_mult: float = 1.0 if sim_running else 0.35
	_enemy_hit_heat = maxf(0.0, _enemy_hit_heat - delta * (decay_mult / 6.0))
	_friendly_hit_heat = maxf(0.0, _friendly_hit_heat - delta * (decay_mult / 7.5))
	if chatter_bg_player == null:
		return
	var eff_chat: float = _eff_chatter()
	var allowed: bool = enabled and eff_chat > 0.005 and in_battle and sim_running and not (g != null and bool(g.replay_mode)) and GameSettingsType.chatter_sfx_enabled()
	if not allowed:
		var pause_only: bool = enabled and eff_chat > 0.005 and in_battle and (not sim_running) and not (g != null and bool(g.replay_mode)) and GameSettingsType.chatter_sfx_enabled()
		if chatter_bg_player.playing and not pause_only:
			chatter_bg_player.stop()
		_chatter_timer = maxf(_chatter_timer, 0.55)
		return
	var tier: String = "calm"
	if _friendly_hit_heat > 0.20:
		tier = "friendly_hit"
	elif _enemy_hit_heat > 0.20:
		tier = "enemy_hit"
	elif missiles_in_flight > 0:
		tier = "active"
	# If escalating into urgent combat, jump timer down so bridge reacts immediately
	if tier != _last_chatter_tier:
		if tier == "friendly_hit":
			_chatter_timer = minf(_chatter_timer, 0.35)
		elif tier == "enemy_hit":
			_chatter_timer = minf(_chatter_timer, 0.65)
		elif tier == "active" and _last_chatter_tier == "calm":
			_chatter_timer = minf(_chatter_timer, 1.4)
		_last_chatter_tier = tier
	# Packet 18 (Build 417): Generic timer CIC chatter is demoted to a subtle -18 dB background bridge murmur
	# and yields whenever an event-matched neural VHF officer voice is actively transmitting.
	var voice_active: bool = _radio_voice_player != null and is_instance_valid(_radio_voice_player) and _radio_voice_player.playing
	if voice_active:
		if chatter_bg_player.playing:
			chatter_bg_player.stop()
		_chatter_timer = maxf(_chatter_timer, 1.2)
		return
	_chatter_timer -= delta
	if _chatter_timer > 0.0 or chatter_bg_player.playing:
		return
	var pool: Array = _chatter_clips.get(tier, [])
	if pool.is_empty():
		return
	var prev_idx: int = int(_last_chatter_idx.get(tier, -1))
	var pick_idx: int = rng.randi_range(0, pool.size() - 1)
	if pool.size() > 1 and pick_idx == prev_idx:
		pick_idx = (pick_idx + 1 + rng.randi_range(0, pool.size() - 2)) % pool.size()
	_last_chatter_idx[tier] = pick_idx
	chatter_bg_player.stream = pool[pick_idx] as AudioStream
	var gain_t: float = 0.020
	var wait_lo: float = 14.0
	var wait_hi: float = 24.0
	match tier:
		"friendly_hit":
			gain_t = 0.038
			wait_lo = 3.5
			wait_hi = 6.5
		"enemy_hit":
			gain_t = 0.032
			wait_lo = 4.5
			wait_hi = 8.0
		"active":
			gain_t = 0.026
			wait_lo = 6.5
			wait_hi = 11.5
		_:
			gain_t = 0.020
			wait_lo = 14.0
			wait_hi = 24.0
	chatter_bg_player.volume_db = linear_to_db(clampf(gain_t * _eff_chatter(), 0.002, 0.08))
	chatter_bg_player.pitch_scale = rng.randf_range(0.98, 1.02)
	chatter_bg_player.play()
	_chatter_timer = rng.randf_range(wait_lo, wait_hi)


func _get_biome_stream(biome: String) -> AudioStreamWAV:
	var key: String = biome if (biome in AMBIENT_BIOMES) else "tac_deep_space"
	if not _ambient_streams.has(key):
		var wav: AudioStreamWAV = synth_ambient_biome(key)
		_ambient_streams[key] = wav
		if key == "tac_deep_space":
			_ambient_stream = wav
	return _ambient_streams[key] as AudioStreamWAV


func sync_ambient(in_battle: bool, combat_heat: float = 0.0, delta: float = 0.0, is_strategic: bool = false, biome: String = "tac_deep_space", zoom_meter: float = 50.0) -> void:
	_ambient_active = in_battle
	_ambient_strategic = is_strategic
	if _amb_deck_a == null or _amb_deck_b == null:
		return
	var target_h: float = clampf(combat_heat, 0.0, 1.0)
	if delta > 0.0:
		_ambient_intensity = lerpf(_ambient_intensity, target_h, minf(1.0, delta * 1.8))
	else:
		_ambient_intensity = target_h
	var eff_sfx: float = _eff_sfx()
	var should_play: bool = enabled and eff_sfx > 0.005 and (in_battle or is_strategic) and not (g != null and bool(g.replay_mode))
	var fade_tgt: float = 1.0 if should_play else 0.0
	if delta > 0.0:
		_ambient_fade = move_toward(_ambient_fade, fade_tgt, delta * 4.5)
	else:
		_ambient_fade = fade_tgt
	var want_biome: String = biome if (biome in AMBIENT_BIOMES) else "tac_deep_space"
	if should_play and want_biome != _active_biome:
		var next_stream: AudioStreamWAV = _get_biome_stream(want_biome)
		if _active_biome == "" or delta <= 0.0:
			_active_biome = want_biome
			_amb_active_deck = 0
			_amb_deck_a.stream = next_stream
			_amb_deck_a_fade = 1.0
			_amb_deck_b_fade = 0.0
			_amb_xfade_t = 1.0
			if _amb_deck_b.playing:
				_amb_deck_b.stop()
			_applied_amb_a_db = -999.0
			_applied_amb_b_db = -999.0
		else:
			_active_biome = want_biome
			_amb_active_deck = 1 - _amb_active_deck
			var target_d: AudioStreamPlayer = _amb_deck_a if _amb_active_deck == 0 else _amb_deck_b
			target_d.stop()
			target_d.stream = next_stream
			_amb_xfade_t = 0.0
			target_d.play()
			_applied_amb_a_db = -999.0
			_applied_amb_b_db = -999.0
	if _amb_xfade_t < 1.0:
		_amb_xfade_t = minf(1.0, _amb_xfade_t + maxf(0.0, delta) / 1.6)
		var in_f: float = sin(_amb_xfade_t * PI * 0.5)
		var out_f: float = cos(_amb_xfade_t * PI * 0.5)
		if _amb_active_deck == 0:
			_amb_deck_a_fade = in_f
			_amb_deck_b_fade = out_f
		else:
			_amb_deck_b_fade = in_f
			_amb_deck_a_fade = out_f
		if _amb_xfade_t >= 1.0:
			var old_d: AudioStreamPlayer = _amb_deck_b if _amb_active_deck == 0 else _amb_deck_a
			if old_d.playing:
				old_d.stop()
	if should_play or _ambient_fade > 0.01:
		var amb_gain: float = lerpf(0.14, 0.21, _ambient_intensity) if in_battle else 0.095
		var base_eff: float = maxf(0.001, amb_gain * maxf(eff_sfx, 0.001) * _ambient_fade)
		var target_amb_pitch: float = lerpf(0.985, 1.045, _ambient_intensity) if in_battle else 0.975
		if absf(target_amb_pitch - _applied_amb_pitch) >= 0.005:
			_applied_amb_pitch = target_amb_pitch
			_amb_deck_a.pitch_scale = target_amb_pitch
			_amb_deck_b.pitch_scale = target_amb_pitch
		var gain_a: float = base_eff * _amb_deck_a_fade
		var db_a: float = -80.0 if gain_a <= 0.001 else linear_to_db(clampf(gain_a, 0.001, 0.28))
		if absf(db_a - _applied_amb_a_db) >= 0.08:
			_applied_amb_a_db = db_a
			_amb_deck_a.volume_db = db_a
		var gain_b: float = base_eff * _amb_deck_b_fade
		var db_b: float = -80.0 if gain_b <= 0.001 else linear_to_db(clampf(gain_b, 0.001, 0.28))
		if absf(db_b - _applied_amb_b_db) >= 0.08:
			_applied_amb_b_db = db_b
			_amb_deck_b.volume_db = db_b
		if should_play:
			var act_d: AudioStreamPlayer = _amb_deck_a if _amb_active_deck == 0 else _amb_deck_b
			if act_d.stream != null and not act_d.playing:
				act_d.play()
			var oth_d: AudioStreamPlayer = _amb_deck_b if _amb_active_deck == 0 else _amb_deck_a
			var oth_f: float = _amb_deck_b_fade if _amb_active_deck == 0 else _amb_deck_a_fade
			if oth_f > 0.01 and oth_d.stream != null and not oth_d.playing:
				oth_d.play()
	else:
		if _amb_deck_a.playing:
			_amb_deck_a.stop()
		if _amb_deck_b.playing:
			_amb_deck_b.stop()
	# Close-zoom Honorverse impeller wedge hum layer
	if _impeller_player != null:
		var imp_tgt: float = clampf((zoom_meter - 62.0) / 30.0, 0.0, 1.0) if (should_play and in_battle) else 0.0
		if delta > 0.0:
			_impeller_level = move_toward(_impeller_level, imp_tgt, delta * 3.5)
		else:
			_impeller_level = imp_tgt
		if _impeller_level > 0.01 and should_play and in_battle:
			if _impeller_stream == null:
				_impeller_stream = synth_impeller_hum()
				_impeller_player.stream = _impeller_stream
			var imp_gain: float = lerpf(0.04, 0.11, _impeller_level) * (0.72 + 0.28 * _ambient_intensity) * eff_sfx * _impeller_level
			var imp_db: float = linear_to_db(clampf(imp_gain, 0.001, 0.20))
			var imp_pitch: float = lerpf(0.96, 1.08, _ambient_intensity)
			if absf(imp_db - _applied_imp_db) >= 0.10:
				_applied_imp_db = imp_db
				_impeller_player.volume_db = imp_db
			if absf(imp_pitch - _applied_imp_pitch) >= 0.006:
				_applied_imp_pitch = imp_pitch
				_impeller_player.pitch_scale = imp_pitch
			if not _impeller_player.playing:
				_impeller_player.play()
		elif _impeller_player.playing:
			_impeller_player.stop()
			_applied_imp_db = -999.0


func set_enabled(on: bool) -> void:
	enabled = on
	global_sfx_enabled = on
	if not on:
		stop_all()
	else:
		sync_ambient(_ambient_active, _ambient_intensity, 0.0, _ambient_strategic, _active_biome if _active_biome != "" else "tac_deep_space")


func sync_volumes_from_settings() -> void:
	master_volume = clampf(GameSettingsType.master_volume(), 0.0, 1.0)
	sfx_volume = clampf(GameSettingsType.sfx_volume(), 0.0, 1.0)
	chatter_volume = clampf(GameSettingsType.chatter_volume(), 0.0, 1.0)
	var eff_sfx: float = _eff_sfx()
	_applied_amb_a_db = -999.0
	_applied_amb_b_db = -999.0
	_applied_imp_db = -999.0
	_applied_dens_db = -999.0
	if eff_sfx <= 0.005:
		if _amb_deck_a != null and _amb_deck_a.playing:
			_amb_deck_a.stop()
		if _amb_deck_b != null and _amb_deck_b.playing:
			_amb_deck_b.stop()
		if _impeller_player != null and _impeller_player.playing:
			_impeller_player.stop()
		if _density_bed_player != null and _density_bed_player.playing:
			_density_bed_player.stop()
	var eff_chat: float = _eff_chatter()
	if chatter_bg_player != null and chatter_bg_player.playing:
		if eff_chat <= 0.005:
			chatter_bg_player.stop()
		else:
			chatter_bg_player.volume_db = linear_to_db(clampf(0.028 * eff_chat, 0.002, 0.08))


func set_master_volume(v: float) -> void:
	var clean_v: float = v if is_finite(v) else 0.85
	master_volume = clampf(clean_v, 0.0, 1.0)
	_applied_amb_a_db = -999.0
	_applied_amb_b_db = -999.0
	_applied_imp_db = -999.0
	_applied_dens_db = -999.0
	var eff_sfx: float = _eff_sfx()
	if eff_sfx <= 0.005:
		if _amb_deck_a != null and _amb_deck_a.playing:
			_amb_deck_a.stop()
		if _amb_deck_b != null and _amb_deck_b.playing:
			_amb_deck_b.stop()
		if _impeller_player != null and _impeller_player.playing:
			_impeller_player.stop()
		if _density_bed_player != null and _density_bed_player.playing:
			_density_bed_player.stop()


func step_mix(delta: float, is_paused: bool, in_battle: bool, zoom_meter: float = 65.0) -> void:
	if g != null and _audio_listener != null:
		_audio_listener.position = g.size * 0.5
	var target_pause: float = 1.0 if (in_battle and is_paused) else 0.0
	_pause_lpf_blend = lerpf(_pause_lpf_blend, target_pause, minf(1.0, delta * 6.5))
	if absf(_pause_lpf_blend - target_pause) < 0.004:
		_pause_lpf_blend = target_pause
	var target_zoom_far: float = clampf((65.0 - zoom_meter) / 50.0, 0.0, 1.0) if in_battle else 0.0
	_zoom_far_blend = lerpf(_zoom_far_blend, target_zoom_far, minf(1.0, delta * 7.0))
	if absf(_zoom_far_blend - target_zoom_far) < 0.004:
		_zoom_far_blend = target_zoom_far

	# Music & Ambience follow pause LPF only.
	var lpf_on: bool = _pause_lpf_blend > 0.01
	var at_lpf_endpoint: bool = is_equal_approx(_pause_lpf_blend, target_pause) and not is_equal_approx(_applied_lpf_blend, _pause_lpf_blend)
	if _applied_lpf_blend < 0.0 or lpf_on != _applied_lpf_on or at_lpf_endpoint or absf(_pause_lpf_blend - _applied_lpf_blend) >= 0.025:
		_applied_lpf_on = lpf_on
		_applied_lpf_blend = _pause_lpf_blend
		_set_bus_lpf_state(BUS_MUSIC, lpf_on, compute_lpf_cutoff_hz(_pause_lpf_blend, 1250.0))
		_set_bus_lpf_state(BUS_AMBIENCE, lpf_on, compute_lpf_cutoff_hz(_pause_lpf_blend, 850.0))

	# Weapons & Explosions compose logarithmic zoom LPF (20.5k -> 3.6k) with pause LPF (20.5k -> 1.65k).
	var zoom_hz: float = compute_lpf_cutoff_hz(_zoom_far_blend, 3600.0, 20500.0)
	var pause_wpn_hz: float = compute_lpf_cutoff_hz(_pause_lpf_blend, 1650.0, 20500.0)
	var eff_wpn_hz: float = minf(zoom_hz, pause_wpn_hz)
	var wpn_lpf_on: bool = (_pause_lpf_blend > 0.01) or (_zoom_far_blend > 0.02)
	var at_wpn_ep: bool = is_equal_approx(_pause_lpf_blend, target_pause) and is_equal_approx(_zoom_far_blend, target_zoom_far) and absf(eff_wpn_hz - _applied_wpn_lpf_hz) > 2.0
	if _applied_wpn_lpf_hz < 0.0 or wpn_lpf_on != _applied_wpn_lpf_on or at_wpn_ep or absf(eff_wpn_hz - _applied_wpn_lpf_hz) >= maxf(40.0, _applied_wpn_lpf_hz * 0.03):
		_applied_wpn_lpf_on = wpn_lpf_on
		_applied_wpn_lpf_hz = eff_wpn_hz
		_set_bus_lpf_state(BUS_SFX_WEAPONS, wpn_lpf_on, eff_wpn_hz)
		_set_bus_lpf_state(BUS_SFX_EXPLOSIONS, wpn_lpf_on, eff_wpn_hz)

	# Subtle pause Reverb (0.0 -> 0.22) on combat & ambience buses (never touches Radio/UI).
	var rev_on: bool = _pause_lpf_blend > 0.015
	var rev_wet: float = _pause_lpf_blend * 0.22
	var at_rev_ep: bool = is_equal_approx(_pause_lpf_blend, target_pause) and absf(rev_wet - _applied_rev_wet) > 0.002
	if _applied_rev_wet < 0.0 or rev_on != _applied_rev_on or at_rev_ep or absf(rev_wet - _applied_rev_wet) >= 0.012:
		_applied_rev_on = rev_on
		_applied_rev_wet = rev_wet
		_set_bus_reverb_state(BUS_SFX_WEAPONS, rev_on, rev_wet)
		_set_bus_reverb_state(BUS_SFX_EXPLOSIONS, rev_on, rev_wet)
		_set_bus_reverb_state(BUS_AMBIENCE, rev_on, rev_wet)

	# Click-free voice-steal micro-fade ramp (0.014s).
	for i in range(_spatial_steal_t.size()):
		var st: float = _spatial_steal_t[i]
		if st > 0.0 and i < spatial_players.size():
			var sp_r: AudioStreamPlayer2D = spatial_players[i]
			var next_st: float = st + delta
			var frac: float = clampf(next_st / 0.014, 0.0, 1.0)
			if sp_r != null and sp_r.playing:
				sp_r.volume_db = linear_to_db(maxf(0.001, _spatial_target_gain[i] * lerpf(0.08, 1.0, frac)))
			_spatial_steal_t[i] = 0.0 if frac >= 1.0 else next_st

	# Battle Density bed when >= 5 combat events fire within 250 ms.
	var now_ms: int = Time.get_ticks_msec()
	while not _recent_combat_ms.is_empty() and (now_ms - _recent_combat_ms[0]) > 250:
		_recent_combat_ms.pop_front()
	var dens_tgt: float = 0.0
	if in_battle and not is_paused and _recent_combat_ms.size() >= 5:
		dens_tgt = clampf(float(_recent_combat_ms.size() - 4) / 8.0, 0.25, 1.0)
	var dens_rate: float = 4.5 if dens_tgt > _density_level else 1.4
	_density_level = move_toward(_density_level, dens_tgt, delta * dens_rate)
	if _density_bed_player != null:
		var eff_sfx_d: float = _eff_sfx()
		if _density_level > 0.015 and enabled and eff_sfx_d > 0.005 and in_battle and not (g != null and bool(g.replay_mode)):
			if _density_stream == null:
				_density_stream = synth_battle_density_bed()
				_density_bed_player.stream = _density_stream
			var dg: float = lerpf(0.08, 0.24, _density_level) * eff_sfx_d * _density_level
			var d_db: float = linear_to_db(clampf(dg, 0.001, 0.30))
			if absf(d_db - _applied_dens_db) >= 0.10:
				_applied_dens_db = d_db
				_density_bed_player.volume_db = d_db
			if not _density_bed_player.playing:
				_density_bed_player.play()
		elif _density_bed_player.playing:
			_density_bed_player.stop()
			_applied_dens_db = -999.0

	# Dynamic ducking + zoom far rolloff (-5 dB at overview): capital explosions & radio duck music/weapons.
	_explosion_duck = maxf(0.0, _explosion_duck - delta * 0.72)
	var radio_active: bool = (chatter_bg_player != null and chatter_bg_player.playing) or (_radio_voice_player != null and is_instance_valid(_radio_voice_player) and _radio_voice_player.playing)
	var target_radio: float = 1.0 if radio_active else 0.0
	var radio_rate: float = 10.0 if radio_active else 2.5
	_radio_duck = lerpf(_radio_duck, target_radio, minf(1.0, delta * radio_rate))
	var far_rolloff_db: float = _zoom_far_blend * 5.0
	var music_idx: int = AudioServer.get_bus_index(BUS_MUSIC)
	if music_idx >= 0:
		var music_duck_db: float = -(maxf(_explosion_duck * 5.0, _radio_duck * 3.5) + _pause_lpf_blend * 1.5)
		if absf(music_duck_db - _applied_music_db) >= 0.08:
			_applied_music_db = music_duck_db
			AudioServer.set_bus_volume_db(music_idx, music_duck_db)
	var wpn_idx: int = AudioServer.get_bus_index(BUS_SFX_WEAPONS)
	if wpn_idx >= 0:
		var wpn_duck_db: float = -(maxf(_explosion_duck * 3.0, _radio_duck * 2.5) + far_rolloff_db)
		if absf(wpn_duck_db - _applied_wpn_db) >= 0.08:
			_applied_wpn_db = wpn_duck_db
			AudioServer.set_bus_volume_db(wpn_idx, wpn_duck_db)
	var exp_idx: int = AudioServer.get_bus_index(BUS_SFX_EXPLOSIONS)
	if exp_idx >= 0:
		var exp_db: float = -far_rolloff_db
		if absf(exp_db - _applied_exp_db) >= 0.08:
			_applied_exp_db = exp_db
			AudioServer.set_bus_volume_db(exp_idx, exp_db)
	var amb_idx: int = AudioServer.get_bus_index(BUS_AMBIENCE)
	if amb_idx >= 0:
		var amb_duck_db: float = -(_pause_lpf_blend * 3.0 + _radio_duck * 1.5)
		if absf(amb_duck_db - _applied_amb_db) >= 0.08:
			_applied_amb_db = amb_duck_db
			AudioServer.set_bus_volume_db(amb_idx, amb_duck_db)


func stop_all() -> void:
	_applied_lpf_on = false
	_applied_lpf_blend = -1.0
	_applied_wpn_lpf_on = false
	_applied_wpn_lpf_hz = -1.0
	_applied_rev_on = false
	_applied_rev_wet = -1.0
	_applied_music_db = -999.0
	_applied_wpn_db = -999.0
	_applied_exp_db = -999.0
	_applied_amb_db = -999.0
	_applied_amb_a_db = -999.0
	_applied_amb_b_db = -999.0
	_applied_amb_pitch = -1.0
	_applied_imp_db = -999.0
	_applied_imp_pitch = -1.0
	_applied_dens_db = -999.0
	if _amb_deck_a != null and _amb_deck_a.playing:
		_amb_deck_a.stop()
	if _amb_deck_b != null and _amb_deck_b.playing:
		_amb_deck_b.stop()
	if _impeller_player != null and _impeller_player.playing:
		_impeller_player.stop()
	if _density_bed_player != null and _density_bed_player.playing:
		_density_bed_player.stop()
	if chatter_bg_player != null and chatter_bg_player.playing:
		chatter_bg_player.stop()
	_enemy_hit_heat = 0.0
	_friendly_hit_heat = 0.0
	_explosion_duck = 0.0
	_radio_duck = 0.0
	_density_level = 0.0
	_impeller_level = 0.0
	_recent_combat_ms.clear()
	_radio_voice_player = null
	for i in range(players.size()):
		var p = players[i]
		if p != null and p.playing:
			p.stop()
		if i < voice_priority.size():
			voice_priority[i] = 0
		if i < voice_started_ms.size():
			voice_started_ms[i] = 0
	for i in range(spatial_players.size()):
		var sp = spatial_players[i]
		if sp != null and sp.playing:
			sp.stop()
		if i < spatial_priority.size():
			spatial_priority[i] = 0
		if i < spatial_started_ms.size():
			spatial_started_ms[i] = 0
		if i < _spatial_steal_t.size():
			_spatial_steal_t[i] = 0.0


func _play_sub_thump(screen_pos: Vector2, use_spatial: bool, cap_t: float, ch_vol: float) -> void:
	if _sub_thump_stream == null:
		_sub_thump_stream = synth_sub_thump()
	var sub_gain: float = clampf(lerpf(0.28, 0.52, sqrt(cap_t)) * ch_vol, 0.0, 0.85)
	if sub_gain <= 0.02:
		return
	var sub_pitch: float = lerpf(1.0, 0.80, cap_t)
	if use_spatial and not spatial_players.is_empty():
		var si: int = _pick_pool_index(spatial_players, spatial_priority, spatial_started_ms, 2)
		if si >= 0:
			var sp: AudioStreamPlayer2D = spatial_players[si]
			spatial_priority[si] = 2
			spatial_started_ms[si] = Time.get_ticks_msec()
			_spatial_steal_t[si] = 0.0
			sp.bus = StringName(BUS_SFX_EXPLOSIONS)
			sp.position = screen_pos
			sp.stream = _sub_thump_stream
			sp.volume_db = linear_to_db(sub_gain)
			sp.pitch_scale = sub_pitch
			sp.play()
	else:
		var vi: int = _pick_voice_index(2)
		if vi >= 0:
			var p: AudioStreamPlayer = players[vi]
			voice_priority[vi] = 2
			voice_started_ms[vi] = Time.get_ticks_msec()
			p.bus = StringName(BUS_SFX_EXPLOSIONS)
			p.stream = _sub_thump_stream
			p.volume_db = linear_to_db(sub_gain)
			p.pitch_scale = sub_pitch
			p.play()


# Play a tactical SFX at an optional world position (pass null for global HUD/ping cues).
func play(kind: String, world_pos = null, intensity: float = 1.0, pitch_override: float = 0.0, tons: float = 0.0) -> void:
	var ch_vol: float = _eff_chatter() if kind.begins_with("comms_") else _eff_sfx()
	if not enabled or ch_vol <= 0.005 or players.is_empty():
		return
	if g != null and bool(g.replay_mode):
		return
	if not streams.has(kind):
		return
	var now_ms := Time.get_ticks_msec()
	var spatial_gain := 1.0
	var use_spatial := false
	var offscreen := false
	var near_edge := false
	var zone_idx := 1
	var screen_pos := Vector2.ZERO
	var view_sz := Vector2(1920.0, 1080.0)
	if world_pos != null and g != null and float(g.last_px) > 0.01:
		var wp := Vector2(world_pos)
		var sp: Vector2 = Vector2(g.last_mid_screen) + (wp - Vector2(g.last_mid_world)) * float(g.last_px)
		view_sz = g.size
		var view := Rect2(Vector2.ZERO, view_sz)
		zone_idx = clampi(int(floor((sp.x / maxf(1.0, view_sz.x)) * 3.0)), 0, 2)
		if not view.has_point(sp):
			offscreen = true
			var near_p := Vector2(clampf(sp.x, 0.0, view_sz.x), clampf(sp.y, 0.0, view_sz.y))
			var off_px := sp.distance_to(near_p)
			var span := maxf(400.0, view_sz.x * 0.85)
			spatial_gain = clampf(1.0 - off_px / span, 0.14, 0.72)
			if off_px > span * 1.4 and kind != "ship_explode" and kind != "ship_breakup" and kind != "beam_graser":
				return
		else:
			var edge_m: float = view_sz.x * 0.06
			near_edge = sp.x < edge_m or sp.x > (view_sz.x - edge_m)
			var zoom_lift := clampf(0.88 + float(g.last_px) * 0.004, 0.88, 1.15)
			spatial_gain = zoom_lift
		screen_pos = Vector2(clampf(sp.x, -view_sz.x * 0.25, view_sz.x * 1.25), clampf(sp.y, -view_sz.y * 0.25, view_sz.y * 1.25))
		use_spatial = not spatial_players.is_empty()
	# 3-zone spatial cooldown buckets so 24v24 flanks never mute each other.
	var cd_key: String = ("%s#%d" % [kind, zone_idx]) if use_spatial else kind
	var min_gap := int(COOLDOWNS_MS.get(kind, 75))
	if now_ms - int(last_played_ms.get(cd_key, -10000)) < min_gap:
		return
	var cap_t: float = 0.0
	var ton_pitch_mult: float = 1.0
	var ton_gain_mult: float = 1.0
	if tons >= 450000.0:
		cap_t = clampf((tons - 450000.0) / 7500000.0, 0.0, 1.0)
		ton_pitch_mult = lerpf(0.92, 0.78, sqrt(cap_t))
		ton_gain_mult = lerpf(1.06, 1.18, sqrt(cap_t))
	var base_g := float(BASE_GAINS.get(kind, 0.45))
	var final_gain := clampf(base_g * clampf(intensity, 0.45, 1.45) * ton_gain_mult * spatial_gain * ch_vol, 0.0, 0.96)
	if final_gain <= 0.01:
		return
	var prio := priority_of(kind)
	var base_bus_s: String = bus_for_kind(kind)
	var is_combat_bus: bool = (base_bus_s == BUS_SFX_WEAPONS or base_bus_s == BUS_SFX_EXPLOSIONS)
	var target_bus: StringName = StringName(BUS_SFX_FAR) if (use_spatial and (offscreen or near_edge) and is_combat_bus) else StringName(base_bus_s)
	var tight_pitch := kind == "sensor_ping" or kind == "ui_commit" or kind == "ui_click" or kind == "qship_unmask" or kind == "comms_chirp" or kind == "comms_order" or kind == "comms_combat" or kind == "comms_warning" or kind == "comms_critical"
	var pitch_spread := 0.015 if tight_pitch else 0.075
	var stream_kind: String = kind
	if kind == "ship_explode" and tons >= 450000.0 and variant_streams.has("ship_explode_capital"):
		stream_kind = "ship_explode_capital"
	var raw_pitch: float = pitch_override if pitch_override > 0.0 else 1.0
	var chosen_pitch: float = clampf(raw_pitch * ton_pitch_mult * rng.randf_range(1.0 - pitch_spread, 1.0 + pitch_spread), 0.68, 1.35)
	if use_spatial:
		var s_idx := _pick_pool_index(spatial_players, spatial_priority, spatial_started_ms, prio)
		if s_idx < 0:
			return
		var sp_player: AudioStreamPlayer2D = spatial_players[s_idx]
		var was_playing: bool = sp_player.playing
		last_played_ms[cd_key] = now_ms
		spatial_priority[s_idx] = prio
		spatial_started_ms[s_idx] = now_ms
		sp_player.bus = target_bus
		sp_player.position = screen_pos
		sp_player.max_distance = maxf(2400.0, view_sz.x * 2.4)
		sp_player.stream = _pick_stream_for(stream_kind)
		if was_playing and s_idx < _spatial_steal_t.size():
			_spatial_steal_t[s_idx] = 0.001
			_spatial_target_gain[s_idx] = final_gain
			sp_player.volume_db = linear_to_db(maxf(0.001, final_gain * 0.08))
		else:
			if s_idx < _spatial_steal_t.size():
				_spatial_steal_t[s_idx] = 0.0
			sp_player.volume_db = linear_to_db(final_gain)
		sp_player.pitch_scale = chosen_pitch
		sp_player.play()
	else:
		var voice_idx := _pick_voice_index(prio)
		if voice_idx < 0:
			return
		var player: AudioStreamPlayer = players[voice_idx]
		last_played_ms[cd_key] = now_ms
		if voice_idx < voice_priority.size():
			voice_priority[voice_idx] = prio
		if voice_idx < voice_started_ms.size():
			voice_started_ms[voice_idx] = now_ms
		player.bus = target_bus
		player.stream = _pick_stream_for(stream_kind)
		player.volume_db = linear_to_db(final_gain)
		player.pitch_scale = chosen_pitch
		player.play()
	if is_combat_bus:
		_recent_combat_ms.append(now_ms)
		if _recent_combat_ms.size() > 64:
			_recent_combat_ms.pop_front()
	if cap_t > 0.0 and (kind == "ship_explode" or kind == "ship_breakup" or kind == "beam_graser" or kind == "hull_impact"):
		_play_sub_thump(screen_pos, use_spatial, cap_t, ch_vol)
	if kind == "ship_explode" or kind == "ship_breakup":
		_explosion_duck = 1.0
	elif kind == "hull_impact" or kind == "qship_unmask":
		_explosion_duck = maxf(_explosion_duck, 0.45)


func _resolve_cached_voice_stream(entry: Dictionary) -> AudioStream:
	var candidates: Array[String] = []
	var vpath: String = str(entry.get("voice_path", ""))
	if vpath.begins_with("res://audio/voices/") and not vpath.contains(".."):
		candidates.append(vpath)
		if vpath.ends_with(".ogg"):
			candidates.append(vpath.trim_suffix(".ogg") + ".wav")
	var ev_id: String = str(entry.get("event_id", "")).strip_edges().to_lower()
	var fac: String = str(entry.get("faction", "manticore")).strip_edges().to_lower()
	var var_i: int = clampi(int(entry.get("variant", 1)), 1, 2)
	var alt_i: int = 2 if var_i == 1 else 1
	if ev_id != "" and not ev_id.contains("..") and not ev_id.contains("/"):
		if fac != "" and fac != "manticore" and not fac.contains("..") and not fac.contains("/"):
			candidates.append("res://audio/voices/chatter/%s/%s/%02d.wav" % [ev_id, fac, var_i])
			candidates.append("res://audio/voices/chatter/%s/%s/01.wav" % [ev_id, fac])
		candidates.append("res://audio/voices/chatter/%s/default/%02d.wav" % [ev_id, var_i])
		candidates.append("res://audio/voices/chatter/%s/default/%02d.wav" % [ev_id, alt_i])
	for cand in candidates:
		if _voice_cache.has(cand):
			var cached: Variant = _voice_cache[cand]
			if cached is AudioStream:
				return cached as AudioStream
			continue
		var loaded: AudioStream = null
		if cand.ends_with(".wav"):
			loaded = _load_wav_direct(cand)
		elif ResourceLoader.exists(cand):
			var res: Variant = ResourceLoader.load(cand)
			if res is AudioStream:
				loaded = res as AudioStream
		_voice_cache[cand] = loaded
		if loaded != null:
			return loaded
	return null


# Packet 18 (Build 417): Event-matched neural VHF radio voice playback with faction/default fallback.
# Plays the matching res://audio/voices/chatter/<event_id>/ WAV directly via _load_wav_direct() so
# spoken officer audio aligns 1:1 with RadioSubtitleBanner; falls back to procedural CIC cues if absent.
func play_chatter(entry: Dictionary) -> void:
	var eff_chat: float = _eff_chatter()
	if not enabled or eff_chat <= 0.005 or players.is_empty():
		return
	if not GameSettingsType.chatter_sfx_enabled():
		return
	if g != null and bool(g.replay_mode):
		return
	var sev := str(entry.get("severity", "order"))
	var vstream: AudioStream = _resolve_cached_voice_stream(entry)
	if vstream != null:
		var vprio := 3 if sev == "critical" else (2 if sev == "warning" else 1)
		var vidx := _pick_voice_index(vprio)
		if vidx >= 0:
			if chatter_bg_player != null and chatter_bg_player.playing:
				chatter_bg_player.stop()
			var p: AudioStreamPlayer = players[vidx]
			if vidx < voice_priority.size():
				voice_priority[vidx] = vprio
			if vidx < voice_started_ms.size():
				voice_started_ms[vidx] = Time.get_ticks_msec()
			p.bus = StringName(BUS_RADIO)
			p.stream = vstream
			p.volume_db = linear_to_db(clampf(0.76 * eff_chat, 0.01, 0.96))
			p.pitch_scale = rng.randf_range(0.985, 1.015)
			p.play()
			_radio_voice_player = p
			return
	var cue_kind := "comms_order"
	var mult := 0.90
	match sev:
		"critical":
			cue_kind = "comms_critical"
			mult = 1.15
		"warning":
			cue_kind = "comms_warning"
			mult = 1.05
		"combat":
			cue_kind = "comms_combat"
			mult = 0.95
		_:
			cue_kind = "comms_order"
			mult = 0.90
	var station := str(entry.get("station", "HELM"))
	var st_pitch := float(STATION_PITCH.get(station, 1.0))
	play(cue_kind, null, mult, st_pitch)


# Always pick an idle player first; if all players are busy, steal the oldest active player whose
# priority is <= incoming_prio (never let a tiny PD burst cut off a capital-ship explosion).
func _pick_voice_index(incoming_prio: int) -> int:
	return _pick_pool_index(players, voice_priority, voice_started_ms, incoming_prio)


func _pick_pool_index(pool: Array, prios: PackedInt32Array, starts: PackedInt64Array, incoming_prio: int) -> int:
	for i in range(pool.size()):
		var p = pool[i]
		if p != null and not p.playing:
			return i
	var best_idx := -1
	var best_prio := incoming_prio + 1
	var oldest_ms := 9223372036854775807
	for i in range(pool.size()):
		if pool[i] == null:
			continue
		var vp: int = prios[i] if i < prios.size() else 1
		if vp > incoming_prio:
			continue
		var started: int = starts[i] if i < starts.size() else 0
		if vp < best_prio or (vp == best_prio and started < oldest_ms):
			best_prio = vp
			oldest_ms = started
			best_idx = i
	return best_idx


func _load_sfx_variants(kind: String) -> Array:
	var out: Array = []
	for vi in range(1, SFX_MAX_VARIANTS + 1):
		var vp: String = "%s/%s_%02d.wav" % [SFX_SAMPLE_DIR, kind, vi]
		var w: AudioStreamWAV = _load_wav_direct(vp)
		if w != null:
			out.append(w)
	if out.is_empty():
		var single_w: AudioStreamWAV = _load_wav_direct("%s/%s.wav" % [SFX_SAMPLE_DIR, kind])
		if single_w != null:
			out.append(single_w)
	return out


func _pick_stream_for(kind: String) -> AudioStream:
	var pool: Array = variant_streams.get(kind, []) as Array
	if pool.size() <= 1:
		return streams[kind] as AudioStream
	var prev_idx: int = int(_last_variant_idx.get(kind, -1))
	var idx: int = rng.randi_range(0, pool.size() - 1)
	if idx == prev_idx:
		idx = (idx + 1 + rng.randi_range(0, pool.size() - 2)) % pool.size()
	_last_variant_idx[kind] = idx
	return pool[idx] as AudioStream


# ---------- Pure Procedural 44.1 kHz 16-Bit War DSP (Headlessly Testable) ----------

static func _apply_early_reflections(buf: PackedFloat32Array, d1_ms: float, g1: float, d2_ms: float, g2: float) -> void:
	var n := buf.size()
	var d1 := clampi(int(round(d1_ms * 0.001 * float(MIX_RATE))), 16, n - 1)
	var d2 := clampi(int(round(d2_ms * 0.001 * float(MIX_RATE))), 24, n - 1)
	var wet := PackedFloat32Array()
	wet.resize(n)
	for i in range(n):
		var s: float = buf[i]
		if i >= d1:
			s += buf[i - d1] * g1
		if i >= d2:
			s += buf[i - d2] * g2
		wet[i] = s
	for i in range(n):
		buf[i] = wet[i]


static func synth_clip(kind: String) -> AudioStreamWAV:
	var dur := 0.28
	match kind:
		"beam_graser": dur = 1.05
		"beam_laser": dur = 0.60
		"missile_launch": dur = 0.56
		"missile_ripple": dur = 0.72
		"pod_ignite": dur = 0.78
		"pod_roll": dur = 0.26
		"pd_chatter": dur = 0.52
		"cm_launch": dur = 0.22
		"cm_intercept": dur = 0.28
		"sidewall_hit": dur = 0.34
		"hull_impact": dur = 0.46
		"ship_breakup": dur = 0.88
		"ship_explode": dur = 1.35
		"ecm_hum": dur = 0.42
		"ew_burst": dur = 0.58
		"sensor_ping": dur = 0.55
		"ui_commit": dur = 0.12
		"ui_click": dur = 0.045
		"qship_unmask": dur = 0.48
		"comms_chirp": dur = 0.095
		"comms_order": dur = 0.11
		"comms_combat": dur = 0.14
		"comms_warning": dur = 0.24
		"comms_critical": dur = 0.40
		"wedge_roll": dur = 0.42
		"lac_launch": dur = 0.32
		"cookoff": dur = 0.48
		"flag_signal": dur = 0.36
		"contact_alert": dur = 0.38
		"incoming_alarm": dur = 0.58
		"surrender_chime": dur = 0.62
		"missile_disarm": dur = 0.26
	var total := maxi(128, int(round(dur * float(MIX_RATE))))
	var buf := PackedFloat32Array()
	buf.resize(total)
	var s_rng := RandomNumberGenerator.new()
	s_rng.seed = hash(kind) ^ 0x5A17C9
	var inv_sr := 1.0 / float(MIX_RATE)

	# Oscillator phases
	var ph1 := 0.0
	var ph2 := 0.0
	var ph3 := 0.0
	var ph4 := 0.0

	# 3-pole Paul Kellet pink noise state
	var pk0 := 0.0
	var pk1 := 0.0
	var pk2 := 0.0

	# Two independent Chamberlin 2-pole State Variable Filters (low / band / high)
	var sv1_low := 0.0
	var sv1_band := 0.0
	var sv2_low := 0.0
	var sv2_band := 0.0

	for i in range(total):
		var t := float(i) * inv_sr
		var u := float(i) / float(total - 1)
		var wn := s_rng.randf_range(-1.0, 1.0)
		# Pink noise approximation (warm low-heavy noise floor)
		pk0 = 0.99765 * pk0 + wn * 0.0990460
		pk1 = 0.96300 * pk1 + wn * 0.2965164
		pk2 = 0.57000 * pk2 + wn * 1.0526913
		var pink := (pk0 + pk1 + pk2 + wn * 0.1848) * 0.22
		var val := 0.0

		match kind:
			"beam_graser":
				# FreeSpace 2 Capital Graser Beam (1.05s):
				# 0.00-0.20s rising capacitor charge -> 0.20s violent plasma CRACK ->
				# 0.20-0.84s overdriven tearing plasma roar -> 0.84-1.05s metallic resonator tail.
				if t < 0.20:
					var cu := t / 0.20
					var c_env := pow(cu, 1.45) * minf(1.0, t / 0.025)
					var cf := lerpf(120.0, 440.0, cu * cu)
					ph1 += TAU * cf * inv_sr
					ph2 += TAU * lerpf(55.0, 92.0, cu) * inv_sr
					var saw_c := 2.0 * fmod(ph1 / TAU, 1.0) - 1.0
					var sv_f := clampf(TAU * lerpf(320.0, 1800.0, cu) * inv_sr, 0.01, 0.80)
					sv1_low += sv_f * sv1_band
					var sv_h := (saw_c * 0.65 + pink * 0.45) - sv1_low - 0.38 * sv1_band
					sv1_band += sv_f * sv_h
					val = tanh((sv1_band * 0.72 + sin(ph1) * 0.35 + sin(ph2) * 0.58) * c_env * 1.6) * 0.68
				elif t < 0.84:
					var bt := t - 0.20
					var bu := bt / 0.64
					# Violent 0.20s plasma crack transient
					var crack_env := exp(-bt * 42.0)
					var sub_crack := sin(TAU * lerpf(85.0, 44.0, minf(1.0, bt * 18.0)) * bt) * exp(-bt * 18.0) * 1.25
					var crack := (wn * 0.95 + pink * 1.35) * crack_env + sub_crack
					# Sustained tearing plasma roar with 18 Hz flutter
					var sus_env := minf(1.0, bt / 0.012) * (1.0 - 0.16 * bu)
					var flutter := 0.76 + 0.24 * sin(TAU * 18.0 * bt)
					ph1 += TAU * 65.0 * inv_sr
					ph2 += TAU * (131.0 + 4.5 * sin(TAU * 18.0 * bt)) * inv_sr
					ph3 += TAU * (198.0 - 6.0 * sin(TAU * 18.0 * bt)) * inv_sr
					var saw2 := 2.0 * fmod(ph2 / TAU, 1.0) - 1.0
					var saw3 := 2.0 * fmod(ph3 / TAU, 1.0) - 1.0
					var bp_fc := lerpf(1850.0, 760.0, bu) + 340.0 * sin(TAU * 18.0 * bt)
					var sv_f2 := clampf(TAU * clampf(bp_fc, 600.0, 2200.0) * inv_sr, 0.02, 0.80)
					sv2_low += sv_f2 * sv2_band
					var sv_h2 := (wn * 0.85 + pink * 0.65) - sv2_low - 0.55 * sv2_band
					sv2_band += sv_f2 * sv_h2
					var roar := (sin(ph1) * 0.72 + saw2 * 0.55 + saw3 * 0.42) * flutter + sv2_band * 1.25
					val = tanh((roar * sus_env * 1.55 + crack * 1.35))
				else:
					var dt_tail := t - 0.84
					var tu := dt_tail / 0.21
					var t_env := pow(maxf(0.0, 1.0 - tu), 2.1)
					var tf := lerpf(198.0, 58.0, tu)
					ph2 += TAU * tf * inv_sr
					ph3 += TAU * (tf * 1.51) * inv_sr
					var sv_f3 := clampf(TAU * lerpf(1100.0, 260.0, tu) * inv_sr, 0.01, 0.75)
					sv2_low += sv_f3 * sv2_band
					var sv_h3 := pink - sv2_low - 0.45 * sv2_band
					sv2_band += sv_f3 * sv_h3
					val = tanh((sin(ph2) * 0.52 + sin(ph3) * 0.34 + sv2_band * 0.90) * t_env * 1.35) * 0.78

			"beam_laser":
				# 0.60s: 0.07s magnetic capacitor snap -> ionized high-voltage sear (1600-4200 Hz) -> dry decay.
				if t < 0.07:
					var lu := t / 0.07
					var snap_env := minf(1.0, t / 0.004) * exp(-t * 32.0)
					ph1 += TAU * lerpf(240.0, 540.0, lu) * inv_sr
					var sv_f := clampf(TAU * 2800.0 * inv_sr, 0.02, 0.82)
					sv1_low += sv_f * sv1_band
					var sv_h := wn - sv1_low - 0.50 * sv1_band
					sv1_band += sv_f * sv_h
					val = tanh((sv1_band * 1.25 + sin(ph1) * 0.55) * snap_env * 1.7) * 0.85
				else:
					var st := t - 0.07
					var su := st / 0.53
					var sear_env := minf(1.0, st / 0.010) * pow(maxf(0.0, 1.0 - su), 1.65)
					var jitter := 1.0 + 0.14 * sin(TAU * 42.0 * st)
					ph2 += TAU * 220.0 * inv_sr
					ph3 += TAU * 440.0 * inv_sr
					var buzz := tanh((sin(ph2) * 0.75 + sin(ph3) * 0.55) * 2.4)
					var bp_fc := clampf(lerpf(3800.0, 1750.0, su) * jitter, 1600.0, 4200.0)
					var sv_f2 := clampf(TAU * bp_fc * inv_sr, 0.04, 0.84)
					sv2_low += sv_f2 * sv2_band
					var sv_h2 := (wn * 0.90 + pink * 0.35) - sv2_low - 0.55 * sv2_band
					sv2_band += sv_f2 * sv_h2
					val = tanh((sv2_band * 1.35 + buzz * 0.58) * sear_env * 1.5)

			"missile_launch":
				# 0.56s: Heavy VLS rocket/impeller thruster WHOOSH (72 -> 34 Hz thump + swept 320 -> 1450 -> 260 Hz rush).
				var env := minf(1.0, t / 0.045) * pow(maxf(0.0, 1.0 - u), 1.45)
				var sub_f := lerpf(72.0, 34.0, pow(u, 0.65))
				ph1 += TAU * sub_f * inv_sr
				var thump_env := minf(1.0, t / 0.012) * exp(-t * 8.5)
				var bp_fc := lerpf(320.0, 1450.0, u / 0.32) if u < 0.32 else lerpf(1450.0, 260.0, (u - 0.32) / 0.68)
				var sv_f := clampf(TAU * bp_fc * inv_sr, 0.01, 0.82)
				sv1_low += sv_f * sv1_band
				var sv_h := (wn * 0.75 + pink * 0.95) - sv1_low - 0.65 * sv1_band
				sv1_band += sv_f * sv_h
				var lp_f := clampf(TAU * lerpf(520.0, 160.0, u) * inv_sr, 0.008, 0.60)
				sv2_low += lp_f * sv2_band
				var sv_h2 := pink - sv2_low - 0.85 * sv2_band
				sv2_band += lp_f * sv_h2
				val = tanh((sin(ph1) * 0.85 * thump_env + sv1_band * 1.35 * env + sv2_low * 1.45 * env) * 1.35)

			"pod_ignite":
				# 0.78s: 4 micro-staggered rocket whoosh swells + chest-rattling sub-bass ignition roar.
				var roar_env := minf(1.0, t / 0.055) * pow(maxf(0.0, 1.0 - u), 1.25)
				var sub_f := lerpf(68.0, 28.0, pow(u, 0.55))
				ph1 += TAU * sub_f * inv_sr
				ph2 += TAU * (sub_f * 1.98) * inv_sr
				var swell := 0.0
				for st_t in [0.00, 0.09, 0.19, 0.30]:
					var dt_s := t - float(st_t)
					if dt_s >= 0.0:
						swell += minf(1.0, dt_s / 0.025) * exp(-dt_s * 6.5)
				var bp_fc := clampf(420.0 + swell * 460.0 - u * 220.0, 220.0, 1850.0)
				var sv_f := clampf(TAU * bp_fc * inv_sr, 0.01, 0.80)
				sv1_low += sv_f * sv1_band
				var sv_h := (wn * 0.75 + pink * 1.05) - sv1_low - 0.60 * sv1_band
				sv1_band += sv_f * sv_h
				var lp_f := clampf(TAU * lerpf(360.0, 120.0, u) * inv_sr, 0.008, 0.55)
				sv2_low += lp_f * sv2_band
				var sv_h2 := pink - sv2_low - 0.90 * sv2_band
				sv2_band += lp_f * sv_h2
				val = tanh(((sin(ph1) * 0.95 + sin(ph2) * 0.32) * roar_env + sv1_band * (0.55 + swell * 0.65) + sv2_low * 1.65 * roar_env) * 1.35)

			"pod_roll":
				# 0.26s: Heavy damped metallic rail thunk (95 -> 48 Hz) + pressurized cold-gas pneumatic hiss.
				var env := minf(1.0, t / 0.008) * pow(maxf(0.0, 1.0 - u), 1.8)
				var th_f := lerpf(95.0, 48.0, pow(u, 0.55))
				ph1 += TAU * th_f * inv_sr
				var thunk := sin(ph1) * exp(-t * 14.0) * 0.95
				var rail_clang := (sin(TAU * 215.0 * t) * 0.35 + sin(TAU * 348.0 * t) * 0.22) * exp(-t * 24.0)
				var sv_f := clampf(TAU * lerpf(1900.0, 820.0, u) * inv_sr, 0.02, 0.80)
				sv1_low += sv_f * sv1_band
				var sv_h := wn - sv1_low - 0.65 * sv1_band
				sv1_band += sv_f * sv_h
				var hiss := sv1_band * minf(1.0, maxf(0.0, t - 0.025) / 0.02) * exp(-maxf(0.0, t - 0.025) * 9.5) * 0.72
				val = tanh((thunk + rail_clang + hiss) * (0.45 + 0.55 * env) * 1.35)

			"pd_chatter":
				# 0.52s: Heavy Phalanx CIWS / A-10 GAU-8 rotary cannon BRRRRRRRRRT!
				# 38 Hz rapid barrel cadence (~19 overlapping rounds) with 0.035s drive spin-up & 0.085s wind-down,
				# built from 3 deep layers: sub-bass recoil punch + 76 Hz hull rumble, hard-clipped mid-low rotary bark,
				# and aggressive metallic muzzle crack.
				var spin_env := minf(1.0, t / 0.035) * (1.0 if t <= 0.435 else pow(maxf(0.0, (0.52 - t) / 0.085), 1.35))
				var fire_env := minf(1.0, t / 0.018) * (1.0 if t <= 0.435 else exp(-(t - 0.435) * 30.0))
				var shot_phase := fmod(t * 38.0, 1.0)
				var shot_env := minf(1.0, shot_phase / 0.05) * (0.30 + 0.70 * exp(-shot_phase * 3.4))
				# Layer 1: Deep Sub-Bass Cannon Recoil Punch (145 -> 58 Hz) + 76 Hz sustained turret hull rumble
				var sub_f := lerpf(145.0, 58.0, pow(shot_phase, 0.52))
				ph1 += TAU * sub_f * inv_sr
				var tri1 := 2.0 * absf(2.0 * fmod(ph1 / TAU, 1.0) - 1.0) - 1.0
				var recoil_punch := (sin(ph1) * 0.78 + tri1 * 0.36) * shot_env * fire_env
				var hull_f := 76.0 if t <= 0.435 else lerpf(76.0, 44.0, clampf((t - 0.435) / 0.085, 0.0, 1.0))
				ph2 += TAU * hull_f * inv_sr
				var hull_rumble := (sin(ph2) * 0.68 + sin(ph2 * 1.5) * 0.24) * spin_env
				var layer_sub := recoil_punch * 1.15 + hull_rumble * 0.62
				# Layer 2: Hard-Clipped Mid-Low Rotary Bark (170-440 Hz saturated sawtooth + pink-noise horn rip)
				var bark_f := lerpf(420.0, 175.0, pow(shot_phase, 0.65))
				ph3 += TAU * bark_f * inv_sr
				var saw_bark := 2.0 * fmod(ph3 / TAU, 1.0) - 1.0
				var bark_fc := lerpf(440.0, 180.0, shot_phase)
				var sv_f2 := clampf(TAU * bark_fc * inv_sr, 0.015, 0.75)
				sv2_low += sv_f2 * sv2_band
				var sv_h2 := (saw_bark * 0.85 + pink * 1.15) - sv2_low - 0.46 * sv2_band
				sv2_band += sv_f2 * sv_h2
				var layer_bark := tanh((saw_bark * 0.58 + sv2_band * 1.12 + pink * 0.44) * 2.8) * (0.36 + 0.64 * shot_env) * fire_env
				# Electric rotary turret drive whirr & mechanical wind-down tail
				var drive_f := lerpf(165.0, 295.0, minf(1.0, t / 0.035)) if t <= 0.435 else lerpf(295.0, 115.0, clampf((t - 0.435) / 0.085, 0.0, 1.0))
				ph4 += TAU * drive_f * inv_sr
				var motor_tail := (sin(ph4) * 0.26 + sin(ph4 * 2.0) * 0.12) * spin_env * (0.32 if t <= 0.435 else 0.72)
				# Layer 3: Aggressive Metallic Muzzle Crack (1050-3200 Hz bandpass transient per round)
				var crack_fc := lerpf(3200.0, 1050.0, pow(shot_phase, 0.55))
				var sv_f1 := clampf(TAU * crack_fc * inv_sr, 0.04, 0.82)
				sv1_low += sv_f1 * sv1_band
				var sv_h1 := (wn * 0.95 + pink * 0.55) - sv1_low - 0.50 * sv1_band
				sv1_band += sv_f1 * sv_h1
				var crack_env := minf(1.0, shot_phase / 0.03) * exp(-shot_phase * 5.6)
				var bolt_slam := wn * exp(-t * 140.0) * 0.65
				var layer_crack := sv1_band * (0.28 + 1.08 * crack_env) * fire_env + bolt_slam
				val = tanh((layer_sub * 0.96 + layer_bark * 0.88 + layer_crack * 0.78 + motor_tail) * spin_env * 1.40)

			"cm_launch":
				# 0.22s: Snappy pressurized pneumatic tube whoosh (850 -> 2600 -> 600 Hz noise sweep, zero cartoon chirp).
				var env := minf(1.0, t / 0.012) * pow(maxf(0.0, 1.0 - u), 1.65)
				var bp_fc := lerpf(850.0, 2600.0, u / 0.28) if u < 0.28 else lerpf(2600.0, 600.0, (u - 0.28) / 0.72)
				var sv_f := clampf(TAU * bp_fc * inv_sr, 0.02, 0.82)
				sv1_low += sv_f * sv1_band
				var sv_h := (wn * 0.85 + pink * 0.45) - sv1_low - 0.60 * sv1_band
				sv1_band += sv_f * sv_h
				ph1 += TAU * lerpf(135.0, 62.0, u) * inv_sr
				var pop := sin(ph1) * exp(-t * 28.0) * 0.55
				val = tanh((sv1_band * 1.40 * env + pop) * 1.35)

			"cm_intercept":
				# 0.28s: Dry high-altitude flak CRACK (sharp impulse burst + tight mid-low shock thud + shrapnel hiss).
				var crack := wn * exp(-t * 52.0) * 1.25
				ph1 += TAU * lerpf(145.0, 42.0, pow(u, 0.5)) * inv_sr
				var thud := sin(ph1) * exp(-t * 20.0) * 0.85
				var sv_f := clampf(TAU * lerpf(2400.0, 950.0, u) * inv_sr, 0.02, 0.82)
				sv1_low += sv_f * sv1_band
				var sv_h := wn - sv1_low - 0.70 * sv1_band
				sv1_band += sv_f * sv_h
				var shrapnel := sv1_band * exp(-t * 11.5) * 0.82
				val = tanh((crack + thud + shrapnel) * 1.45)

			"sidewall_hit":
				# 0.34s: Deep electromagnetic gravitic shear thrum (75-145 Hz FM growl) + electrical static crackle.
				var env := minf(1.0, t / 0.010) * pow(maxf(0.0, 1.0 - u), 1.65)
				var fm := sin(TAU * 38.0 * t) * 34.0
				var carrier_f := clampf(lerpf(142.0, 76.0, u) + fm, 55.0, 195.0)
				ph1 += TAU * carrier_f * inv_sr
				ph2 += TAU * (carrier_f * 1.52) * inv_sr
				var sv_f := clampf(TAU * 3200.0 * inv_sr, 0.04, 0.84)
				sv1_low += sv_f * sv1_band
				var sv_h := wn - sv1_low - 0.65 * sv1_band
				sv1_band += sv_f * sv_h
				var spark_gate := 1.0 if absf(sin(TAU * 53.0 * t + sin(TAU * 19.0 * t))) > 0.72 else 0.18
				var static_crackle := sv_h * spark_gate * exp(-t * 8.5) * 0.65
				val = tanh(((sin(ph1) * 0.78 + sin(ph2) * 0.40) * env + static_crackle) * 1.55)

			"hull_impact":
				# 0.46s: Armor breach concussive thump (88 -> 26 Hz) + overdriven steel crunch (240-700 Hz) + debris rattle.
				var env := minf(1.0, t / 0.006) * pow(maxf(0.0, 1.0 - u), 1.65)
				var sub_f := lerpf(88.0, 26.0, pow(u, 0.45))
				ph1 += TAU * sub_f * inv_sr
				var breach_hit := wn * exp(-t * 44.0) * 0.90
				var sv_f := clampf(TAU * lerpf(680.0, 240.0, u) * inv_sr, 0.01, 0.75)
				sv1_low += sv_f * sv1_band
				var sv_h := (wn * 0.70 + pink * 1.00) - sv1_low - 0.50 * sv1_band
				sv1_band += sv_f * sv_h
				var rattle_gate := exp(-maxf(0.0, t - 0.05) * 11.0) * (0.45 + 0.55 * absf(sin(TAU * 31.0 * t)))
				var metal := (sin(TAU * 312.0 * t) * 0.25 + sin(TAU * 487.0 * t) * 0.18 + sin(TAU * 695.0 * t) * 0.12) * rattle_gate
				val = tanh((sin(ph1) * 0.95 * exp(-t * 7.5) + sv1_band * 1.45 * env + breach_hit + metal) * 1.45)

			"ship_breakup":
				# 0.88s: Twisting hull-steel groans (58 -> 28 Hz) + 2 staggered bulkhead snaps + escaping air rush.
				var env := minf(1.0, t / 0.030) * pow(maxf(0.0, 1.0 - u), 1.15)
				var groan_f := lerpf(58.0, 28.0, u) + 5.5 * sin(TAU * 6.5 * t)
				ph1 += TAU * groan_f * inv_sr
				ph2 += TAU * (groan_f * 2.41) * inv_sr
				ph3 += TAU * (groan_f * 3.83) * inv_sr
				var saw_g := 2.0 * fmod(ph1 / TAU, 1.0) - 1.0
				var groan := tanh((saw_g * 0.65 + sin(ph2) * 0.42 + sin(ph3) * 0.24) * 2.0) * env
				var snap1 := exp(-absf(u - 0.22) * 55.0) * (wn * 1.05 + sin(TAU * 165.0 * t) * 0.6)
				var snap2 := exp(-absf(u - 0.56) * 48.0) * (wn * 0.95 + sin(TAU * 128.0 * t) * 0.55)
				var sv_f := clampf(TAU * lerpf(1700.0, 620.0, u) * inv_sr, 0.02, 0.80)
				sv1_low += sv_f * sv1_band
				var sv_h := wn - sv1_low - 0.65 * sv1_band
				sv1_band += sv_f * sv_h
				var air_rush := sv1_band * minf(1.0, maxf(0.0, u - 0.20) * 5.0) * (1.0 - u) * 0.85
				val = tanh((groan * 0.88 + snap1 * 1.15 + snap2 * 1.05 + air_rush + pink * 0.65 * env) * 1.30)

			"ship_explode":
				# 1.35s: Sharp flash crack -> colossal sub-bass pressure wave (52 -> 18 Hz) -> rolling shockwave thunder.
				var env := minf(1.0, t / 0.008) * pow(maxf(0.0, 1.0 - u), 1.35)
				var flash_crack := (wn * 1.15 + pink * 0.85) * exp(-t * 36.0)
				var sub_f := lerpf(52.0, 18.0, pow(u, 0.45))
				ph1 += TAU * sub_f * inv_sr
				var pressure := sin(ph1) * minf(1.0, t / 0.018) * pow(maxf(0.0, 1.0 - u), 1.10) * 1.15
				var lp_fc := lerpf(1650.0, 155.0, pow(u, 0.58))
				var sv_f := clampf(TAU * lp_fc * inv_sr, 0.006, 0.78)
				sv1_low += sv_f * sv1_band
				var sv_h := (pink * 1.35 + wn * 0.65) - sv1_low - 0.78 * sv1_band
				sv1_band += sv_f * sv_h
				var rumble_mod := 0.80 + 0.20 * sin(TAU * 9.5 * t)
				val = tanh((flash_crack * 1.20 + pressure + sv1_low * 1.85 * env * rumble_mod) * 1.35)

			"ecm_hum":
				# 0.42s: Serious military EW static/jamming wash (450-1600 Hz LFO swept) + 92 Hz transformer hum.
				var env := sin(PI * u) * pow(maxf(0.0, 1.0 - u), 0.45)
				ph1 += TAU * 92.0 * inv_sr
				var bp_fc := 950.0 + 520.0 * sin(TAU * 14.0 * t)
				var sv_f := clampf(TAU * bp_fc * inv_sr, 0.02, 0.80)
				sv1_low += sv_f * sv1_band
				var sv_h := (wn * 0.80 + pink * 0.55) - sv1_low - 0.50 * sv1_band
				sv1_band += sv_f * sv_h
				var buzz := tanh((sin(ph1) * 0.65 + sin(ph1 * 3.0) * 0.25) * 1.8)
				val = (sv1_band * 1.15 + buzz * 0.48) * env

			"ew_burst":
				# 0.58s: Heavy EM pulse thump (110 -> 28 Hz) + ring-modulated broadband jamming wash + high-voltage EM arc zap.
				var env := minf(1.0, t / 0.010) * pow(maxf(0.0, 1.0 - u), 1.40)
				var emp_f := lerpf(110.0, 28.0, pow(u, 0.45))
				ph1 += TAU * emp_f * inv_sr
				var thump := sin(ph1) * exp(-t * 9.0) * 0.95
				var bp_fc := lerpf(2400.0, 340.0, pow(u, 0.6))
				var sv_f := clampf(TAU * bp_fc * inv_sr, 0.01, 0.82)
				sv1_low += sv_f * sv1_band
				var sv_h := (wn * 0.90 + pink * 0.60) - sv1_low - 0.55 * sv1_band
				sv1_band += sv_f * sv_h
				var arc_fc := clampf(TAU * lerpf(3600.0, 1400.0, u) * inv_sr, 0.03, 0.84)
				sv2_low += arc_fc * sv2_band
				var sv_h2 := wn - sv2_low - 0.48 * sv2_band
				sv2_band += arc_fc * sv_h2
				var arc_gate := 1.0 if absf(sin(TAU * 47.0 * t + sin(TAU * 13.0 * t))) > 0.68 else 0.14
				var arc_zap := sv2_band * arc_gate * exp(-t * 6.5) * 0.78
				var ring := 0.55 + 0.45 * sin(TAU * 36.0 * t)
				val = tanh((thump + sv1_band * 1.35 * ring * env + arc_zap) * 1.45)

			"sensor_ping":
				# 0.55s: Authentic damped naval CIC sonar-style active gravitic ping (780 Hz + metallic harmonic ring).
				var env := minf(1.0, t / 0.006) * exp(-t * 6.4)
				var body := sin(TAU * 780.0 * t) * 0.72 + sin(TAU * 1560.0 * t) * 0.18 + sin(TAU * 2340.0 * t) * 0.06
				var click := wn * exp(-t * 140.0) * 0.14
				val = body * env + click

			"ui_commit":
				# 0.12s: Dry, crisp mechanical military CIC console relay switch clack (ZERO musical chime!).
				var click_env := minf(1.0, t / 0.0015) * exp(-t * 155.0)
				var sv_f := clampf(TAU * 1950.0 * inv_sr, 0.04, 0.80)
				sv1_low += sv_f * sv1_band
				var sv_h := wn - sv1_low - 0.55 * sv1_band
				sv1_band += sv_f * sv_h
				ph1 += TAU * lerpf(165.0, 72.0, minf(1.0, t / 0.06)) * inv_sr
				var relay_thud := sin(ph1) * exp(-t * 48.0) * 0.68
				var latch2 := exp(-absf(t - 0.036) * 210.0) * sv1_band * 0.48
				val = tanh((sv1_band * 1.35 * click_env + relay_thud + latch2) * 1.35)

			"qship_unmask":
				# 0.48s: Heavy hydraulic hull-plate jettison CLANG + weapon bay clank + weapons capacitor rumble!
				var env := minf(1.0, t / 0.006) * pow(maxf(0.0, 1.0 - u), 0.85)
				# 0.00s explosive shear bolts + massive steel bulkhead plate drop
				var bolt_pop := wn * exp(-t * 58.0) * 0.95
				ph1 += TAU * lerpf(98.0, 42.0, minf(1.0, t / 0.18)) * inv_sr
				var plate_sub := sin(ph1) * exp(-t * 13.0) * 0.90
				var clang_env := exp(-t * 14.5)
				var clang := (sin(TAU * 195.0 * t) * 0.45 + sin(TAU * 312.0 * t) * 0.36 + sin(TAU * 487.0 * t) * 0.28 + sin(TAU * 742.0 * t) * 0.18) * clang_env
				# Secondary weapon bay lock clank at t = 0.16s
				var clank_t := maxf(0.0, t - 0.16)
				var clank_env := (1.0 if t >= 0.16 else 0.0) * exp(-clank_t * 26.0)
				var clank := (sin(TAU * 268.0 * clank_t) * 0.42 + sin(TAU * 435.0 * clank_t) * 0.30 + wn * 0.45 * exp(-clank_t * 60.0)) * clank_env
				# Rising weapons capacitor power-up rumble (0.12-0.48s)
				var cap_u := clampf((t - 0.10) / 0.38, 0.0, 1.0)
				var cap_env := (1.0 if t >= 0.10 else 0.0) * sin(PI * cap_u) * 0.85
				ph4 += TAU * lerpf(62.0, 152.0, cap_u) * inv_sr
				var cap_saw := 2.0 * fmod(ph4 / TAU, 1.0) - 1.0
				var sv_f := clampf(TAU * lerpf(280.0, 1100.0, cap_u) * inv_sr, 0.01, 0.78)
				sv2_low += sv_f * sv2_band
				var sv_h2 := (cap_saw * 0.70 + pink * 0.55) - sv2_low - 0.50 * sv2_band
				sv2_band += sv_f * sv_h2
				var cap_rumble := (sin(ph4) * 0.62 + sv2_band * 0.78) * cap_env
				val = tanh((bolt_pop + plate_sub + clang * 1.15 + clank * 0.95 + cap_rumble) * (0.45 + 0.55 * env) * 1.40)

			"comms_chirp":
				# 0.095s: Subtle dry military CIC radio mic-click + bandpass squelch + crisp two-step comm pip.
				var sv_f := clampf(TAU * 2350.0 * inv_sr, 0.05, 0.82)
				sv1_low += sv_f * sv1_band
				var sv_h := wn - sv1_low - 0.52 * sv1_band
				sv1_band += sv_f * sv_h
				var squelch := sv1_band * exp(-t * 48.0) * 0.55
				var p1_env := minf(1.0, t / 0.002) * exp(-t * 58.0)
				var p2_t := maxf(0.0, t - 0.032)
				var p2_env := (1.0 if t >= 0.032 else 0.0) * minf(1.0, p2_t / 0.002) * exp(-p2_t * 64.0)
				var pip := sin(TAU * 1380.0 * t) * p1_env * 0.34 + sin(TAU * 1840.0 * p2_t) * p2_env * 0.28
				val = tanh((squelch + pip) * 1.15)

			"comms_order":
				# 0.11s: Dry headset PTT click + short 2.2 kHz bandpass squelch + two-step ack pip (1080 -> 1340 Hz).
				var sv_f := clampf(TAU * 2200.0 * inv_sr, 0.05, 0.82)
				sv1_low += sv_f * sv1_band
				var sv_h := wn - sv1_low - 0.54 * sv1_band
				sv1_band += sv_f * sv_h
				var ptt_click := wn * exp(-t * 145.0) * 0.48
				var squelch := sv1_band * exp(-t * 42.0) * 0.44
				var p1_env := minf(1.0, t / 0.002) * exp(-t * 52.0)
				var p2_t := maxf(0.0, t - 0.038)
				var p2_env := (1.0 if t >= 0.038 else 0.0) * minf(1.0, p2_t / 0.002) * exp(-p2_t * 58.0)
				var pip := sin(TAU * 1080.0 * t) * p1_env * 0.38 + sin(TAU * 1340.0 * p2_t) * p2_env * 0.34
				val = tanh((ptt_click + squelch + pip) * 1.20)

			"comms_combat":
				# 0.14s: Brisk mic key-up + tighter 2.6 kHz squelch + two-tone CIC combat beep (1460 -> 1880 Hz) + release click.
				var sv_f := clampf(TAU * 2600.0 * inv_sr, 0.05, 0.84)
				sv1_low += sv_f * sv1_band
				var sv_h := wn - sv1_low - 0.50 * sv1_band
				sv1_band += sv_f * sv_h
				var key_click := wn * exp(-t * 130.0) * 0.55
				var rel_t := maxf(0.0, t - 0.118)
				var rel_click := wn * (1.0 if t >= 0.118 else 0.0) * exp(-rel_t * 160.0) * 0.42
				var squelch := sv1_band * exp(-t * 32.0) * 0.52
				var b1_env := minf(1.0, t / 0.002) * exp(-t * 46.0)
				var b2_t := maxf(0.0, t - 0.044)
				var b2_env := (1.0 if t >= 0.044 else 0.0) * minf(1.0, b2_t / 0.002) * exp(-b2_t * 44.0)
				var beep := sin(TAU * 1460.0 * t) * b1_env * 0.42 + sin(TAU * 1880.0 * b2_t) * b2_env * 0.40
				val = tanh((key_click + rel_click + squelch + beep) * 1.28)

			"comms_warning":
				# 0.24s: Urgent dual-pulse naval caution cue (980 Hz / 1310 Hz overdriven pulses over bandpass squelch).
				var sv_f := clampf(TAU * 2150.0 * inv_sr, 0.04, 0.82)
				sv1_low += sv_f * sv1_band
				var sv_h := (wn * 0.85 + pink * 0.35) - sv1_low - 0.52 * sv1_band
				sv1_band += sv_f * sv_h
				var static_env := minf(1.0, t / 0.004) * pow(maxf(0.0, 1.0 - u), 1.35)
				var sq := sv1_band * static_env * 0.45
				var p1 := 1.0 if (t >= 0.004 and t < 0.088) else 0.0
				var p2 := 1.0 if (t >= 0.110 and t < 0.205) else 0.0
				var e1 := p1 * minf(1.0, (t - 0.004) / 0.004) * minf(1.0, (0.088 - t) / 0.014)
				var e2 := p2 * minf(1.0, (t - 0.110) / 0.004) * minf(1.0, (0.205 - t) / 0.016)
				var tone := tanh((sin(TAU * 980.0 * t) * 0.65 + sin(TAU * 1310.0 * t) * 0.55) * 1.8) * (e1 + e2) * 0.68
				var ptt := wn * exp(-t * 110.0) * 0.45
				val = tanh((sq + tone + ptt) * 1.30)

			"comms_critical":
				# 0.40s: CIC red-alert klaxon double-blast (descending 740 -> 520 Hz saturated horn + radio carrier & PTT tail).
				var sv_f := clampf(TAU * 1950.0 * inv_sr, 0.04, 0.80)
				sv1_low += sv_f * sv1_band
				var sv_h := (wn * 0.80 + pink * 0.45) - sv1_low - 0.54 * sv1_band
				sv1_band += sv_f * sv_h
				var carrier := sv1_band * minf(1.0, t / 0.006) * pow(maxf(0.0, 1.0 - u), 0.90) * 0.42
				var b1_on := t >= 0.005 and t < 0.165
				var b2_on := t >= 0.190 and t < 0.365
				var h_env := 0.0
				var hu := 0.0
				if b1_on:
					hu = (t - 0.005) / 0.160
					h_env = minf(1.0, (t - 0.005) / 0.008) * minf(1.0, (0.165 - t) / 0.018)
				elif b2_on:
					hu = (t - 0.190) / 0.175
					h_env = minf(1.0, (t - 0.190) / 0.008) * minf(1.0, (0.365 - t) / 0.022)
				var kf := lerpf(740.0, 520.0, hu)
				ph1 += TAU * kf * inv_sr
				var horn := tanh((sin(ph1) * 0.72 + sin(ph1 * 2.0) * 0.38 + sin(ph1 * 3.0) * 0.18) * 2.4) * h_env * 0.82
				var tail_t := maxf(0.0, t - 0.368)
				var ptt_tail := wn * (1.0 if t >= 0.368 else 0.0) * exp(-tail_t * 140.0) * 0.48
				val = tanh((carrier + horn + ptt_tail) * 1.32)

			"ui_click":
				# 0.045s: Crisp CIC tactical console micro-switch snap (2.8 kHz bandpass tick + damped 185 Hz tactile thud).
				var sv_f := clampf(TAU * 2800.0 * inv_sr, 0.05, 0.82)
				sv1_low += sv_f * sv1_band
				var sv_h := wn - sv1_low - 0.35 * sv1_band
				sv1_band += sv_f * sv_h
				var snap := sv1_band * exp(-t * 165.0) * 1.35
				var thud := sin(TAU * lerpf(240.0, 145.0, u) * t) * exp(-t * 95.0) * 0.55
				val = tanh((snap + thud) * 1.30)

			"missile_ripple":
				# 0.72s: Staggered 5-tube broadside VLS ignition ripple + sub-bass booster roar + swept plasma rush.
				var rip_env := 0.0
				var rip_pop := 0.0
				var offsets: Array[float] = [0.00, 0.065, 0.135, 0.205, 0.285]
				for off_t in offsets:
					if t >= off_t:
						var dt_r := t - off_t
						rip_env += minf(1.0, dt_r / 0.010) * exp(-dt_r * 5.2) * 0.42
						rip_pop += sin(TAU * lerpf(155.0, 58.0, minf(1.0, dt_r * 16.0)) * dt_r) * exp(-dt_r * 34.0) * 0.52
				var bp_fc := lerpf(680.0, 2350.0, minf(1.0, u * 1.35)) * (1.0 - 0.38 * u)
				var sv_f := clampf(TAU * clampf(bp_fc, 380.0, 2600.0) * inv_sr, 0.02, 0.80)
				sv1_low += sv_f * sv1_band
				var sv_h := (wn * 0.75 + pink * 0.95) - sv1_low - 0.48 * sv1_band
				sv1_band += sv_f * sv_h
				var sub_roar := sin(TAU * lerpf(74.0, 42.0, u) * t) * rip_env * 0.65
				var fade_tail := minf(1.0, (1.0 - u) / 0.14)
				val = tanh((sv1_band * rip_env * 1.55 + rip_pop + sub_roar) * fade_tail * 1.18)

			"wedge_roll":
				# 0.42s: Deep gravitic harmonic sweep + resonant hull-turn air whoosh.
				var wf: float = lerpf(72.0, 118.0, sin(u * PI))
				ph1 += TAU * wf * inv_sr
				ph2 += TAU * (wf * 1.503) * inv_sr
				var sv_f := clampf(TAU * lerpf(240.0, 620.0, sin(u * PI)) * inv_sr, 0.02, 0.60)
				sv1_low += sv_f * sv1_band
				var sv_h := pink - sv1_low - 0.55 * sv1_band
				sv1_band += sv_f * sv_h
				var w_env: float = sin(u * PI)
				val = tanh((sin(ph1) * 0.65 + sin(ph2) * 0.35 + sv1_low * 0.72) * w_env * 1.32)

			"lac_launch":
				# 0.32s: Electromagnetic catapult rail snap + rising strike-craft turbine whine.
				var tf: float = lerpf(280.0, 960.0, pow(u, 0.72))
				ph1 += TAU * tf * inv_sr
				ph2 += TAU * (tf * 2.02) * inv_sr
				var snap_e: float = exp(-t * 48.0)
				var whine_e: float = minf(1.0, t / 0.02) * pow(maxf(0.0, 1.0 - u), 1.15)
				val = tanh((wn * snap_e * 0.85 + (sin(ph1) * 0.55 + sin(ph2) * 0.25) * whine_e) * 1.28)

			"cookoff":
				# 0.48s: Secondary magazine thump + crackling metallic bulkhead debris.
				var sub_f: float = lerpf(96.0, 34.0, pow(u, 0.65))
				ph1 += TAU * sub_f * inv_sr
				var thump: float = sin(ph1) * exp(-t * 8.5) * 0.95
				var sv_f := clampf(TAU * lerpf(2400.0, 900.0, u) * inv_sr, 0.04, 0.80)
				sv1_low += sv_f * sv1_band
				var sv_h := (wn * 0.9 + pink * 0.4) - sv1_low - 0.45 * sv1_band
				sv1_band += sv_f * sv_h
				var crack: float = sv1_band * exp(-t * 5.8) * (0.55 + 0.45 * sin(t * 95.0))
				val = tanh((thump + crack * 0.92) * 1.25)

			"flag_signal":
				# 0.36s: Crisp 2-tone naval FTL command broadcast chime (660 Hz -> 990 Hz).
				var s_tone: float = 0.0
				if t < 0.16:
					var e1: float = minf(1.0, t / 0.008) * exp(-t * 14.0)
					s_tone = (sin(TAU * 660.0 * t) * 0.72 + sin(TAU * 1320.0 * t) * 0.22) * e1
				else:
					var t2: float = t - 0.14
					var e2: float = minf(1.0, t2 / 0.008) * exp(-t2 * 10.5)
					s_tone = (sin(TAU * 990.0 * t2) * 0.72 + sin(TAU * 1980.0 * t2) * 0.18) * e2
				val = tanh(s_tone * 1.18)

			"contact_alert":
				# 0.38s: Tasteful CIC double sonar ping (1180 Hz + 1480 Hz).
				var ping_v: float = 0.0
				if t < 0.17:
					var pe1: float = minf(1.0, t / 0.005) * exp(-t * 18.0)
					ping_v = sin(TAU * 1180.0 * t) * pe1
				else:
					var tp2: float = t - 0.15
					var pe2: float = minf(1.0, tp2 / 0.005) * exp(-tp2 * 14.0)
					ping_v = sin(TAU * 1480.0 * tp2) * pe2
				val = tanh(ping_v * 1.15)

			"incoming_alarm":
				# 0.58s: Submarine/CIC dual-tone tactical incoming-vampire warning chime (640 Hz -> 510 Hz).
				var al_v: float = 0.0
				if t < 0.27:
					var ae1: float = minf(1.0, t / 0.012) * exp(-t * 8.5)
					var tri1: float = asin(sin(TAU * 640.0 * t)) * (2.0 / PI)
					al_v = (sin(TAU * 640.0 * t) * 0.68 + tri1 * 0.22 + sin(TAU * 1280.0 * t) * 0.12) * ae1
				else:
					var ta2: float = t - 0.25
					var ae2: float = minf(1.0, ta2 / 0.012) * exp(-ta2 * 7.2)
					var tri2: float = asin(sin(TAU * 510.0 * ta2)) * (2.0 / PI)
					al_v = (sin(TAU * 510.0 * ta2) * 0.70 + tri2 * 0.22 + sin(TAU * 1020.0 * ta2) * 0.10) * ae2
				val = tanh(al_v * 1.12)

			"surrender_chime":
				# 0.62s: Dignified naval 3-note descending chime (880 -> 660 -> 523 Hz).
				var sc_v: float = 0.0
				if t < 0.21:
					var e1: float = minf(1.0, t / 0.010) * exp(-t * 9.0)
					sc_v = (sin(TAU * 880.0 * t) * 0.78 + sin(TAU * 1760.0 * t) * 0.16) * e1
				elif t < 0.42:
					var ts2: float = t - 0.19
					var e2: float = minf(1.0, ts2 / 0.010) * exp(-ts2 * 9.0)
					sc_v = (sin(TAU * 660.0 * ts2) * 0.78 + sin(TAU * 1320.0 * ts2) * 0.15) * e2
				else:
					var ts3: float = t - 0.39
					var e3: float = minf(1.0, ts3 / 0.010) * exp(-ts3 * 8.0)
					sc_v = (sin(TAU * 523.0 * ts3) * 0.80 + sin(TAU * 1046.0 * ts3) * 0.14) * e3
				val = tanh(sc_v * 1.08)

			"missile_disarm":
				# 0.26s: Crisp descending electronic stand-down chirp (1150 -> 420 Hz) + soft relay click.
				var md_f: float = lerpf(1150.0, 420.0, clampf(t / 0.22, 0.0, 1.0))
				ph1 += TAU * md_f * inv_sr
				var md_env: float = minf(1.0, t / 0.005) * exp(-t * 11.5)
				var md_clk: float = s_rng.randf_range(-1.0, 1.0) * exp(-t * 220.0) * 0.22
				val = tanh((sin(ph1) * 0.82 * md_env + md_clk) * 1.1)

		buf[i] = val

	# Subtle early-reflection comb delay for acoustic weight on capital weapons, hull impacts, explosions & bulkheads.
	match kind:
		"beam_graser":
			_apply_early_reflections(buf, 18.0, 0.22, 37.0, 0.14)
		"missile_ripple":
			_apply_early_reflections(buf, 14.0, 0.18, 28.0, 0.11)
		"pd_chatter":
			_apply_early_reflections(buf, 11.0, 0.24, 23.0, 0.14)
		"ship_explode":
			_apply_early_reflections(buf, 29.0, 0.28, 58.0, 0.18)
		"ship_breakup", "hull_impact", "qship_unmask":
			_apply_early_reflections(buf, 16.0, 0.22, 31.0, 0.13)
		"sensor_ping":
			_apply_early_reflections(buf, 42.0, 0.18, 86.0, 0.09)
		"ew_burst":
			_apply_early_reflections(buf, 20.0, 0.20, 41.0, 0.12)
		"comms_critical":
			_apply_early_reflections(buf, 14.0, 0.18, 29.0, 0.10)
		"cookoff":
			_apply_early_reflections(buf, 15.0, 0.22, 33.0, 0.12)
		"flag_signal", "contact_alert", "incoming_alarm", "surrender_chime":
			_apply_early_reflections(buf, 26.0, 0.16, 52.0, 0.09)

	# Peak-normalize cleanly to 0.84 so every clip hits hard without digital clipping.
	var peak := 0.001
	for s in buf:
		peak = maxf(peak, absf(s))
	var norm := 0.84 / peak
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


# Seamless 6.0-second stereo ambient loops (22.05 kHz, integer-cycle harmonics + crossfaded L/R pink noise).
static func _build_stereo_loop(buf_l: PackedFloat32Array, buf_r: PackedFloat32Array, rate: int, norm_peak: float = 0.78) -> AudioStreamWAV:
	var total: int = buf_l.size()
	var xf: int = mini(total / 4, int(round(0.25 * float(rate))))
	for j in range(xf):
		var frac: float = float(j) / float(xf)
		var tail_i: int = total - xf + j
		var bl: float = buf_l[tail_i] * (1.0 - frac) + buf_l[j] * frac
		buf_l[j] = bl
		buf_l[tail_i] = bl
		var br: float = buf_r[tail_i] * (1.0 - frac) + buf_r[j] * frac
		buf_r[j] = br
		buf_r[tail_i] = br
	var peak: float = 0.001
	for i in range(total):
		peak = maxf(peak, maxf(absf(buf_l[i]), absf(buf_r[i])))
	var norm: float = norm_peak / peak
	var pcm := PackedByteArray()
	pcm.resize(total * 4)
	for i in range(total):
		var sl: int = clampi(int(round(buf_l[i] * norm * 32767.0)), -32767, 32767)
		var sr: int = clampi(int(round(buf_r[i] * norm * 32767.0)), -32767, 32767)
		pcm.encode_s16(i * 4, sl)
		pcm.encode_s16(i * 4 + 2, sr)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = true
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = total
	wav.data = pcm
	return wav


static func synth_ambient_biome(biome: String) -> AudioStreamWAV:
	var dur: float = 6.0
	var rate: int = AMBIENT_RATE
	var total: int = int(round(dur * float(rate)))
	var buf_l := PackedFloat32Array()
	var buf_r := PackedFloat32Array()
	buf_l.resize(total)
	buf_r.resize(total)
	var s_rng := RandomNumberGenerator.new()
	s_rng.seed = hash(biome) ^ 0xC1C8A07
	var inv_sr: float = 1.0 / float(rate)
	var lp_l: float = 0.0
	var lp_r: float = 0.0
	var bp_l_low: float = 0.0
	var bp_l_band: float = 0.0
	var bp_r_low: float = 0.0
	var bp_r_band: float = 0.0
	var pk0_l: float = 0.0
	var pk1_l: float = 0.0
	var pk0_r: float = 0.0
	var pk1_r: float = 0.0
	var alpha_lp: float = clampf(TAU * (180.0 if biome == "4x_galaxy" else 220.0) * inv_sr, 0.005, 0.25)
	for i in range(total):
		var t: float = float(i) * inv_sr
		var wl: float = s_rng.randf_range(-1.0, 1.0)
		var wr: float = s_rng.randf_range(-1.0, 1.0)
		pk0_l = 0.996 * pk0_l + wl * 0.035
		pk1_l = 0.960 * pk1_l + wl * 0.055
		pk0_r = 0.996 * pk0_r + wr * 0.035
		pk1_r = 0.960 * pk1_r + wr * 0.055
		var pl: float = pk0_l + pk1_l + wl * 0.022
		var pr: float = pk0_r + pk1_r + wr * 0.022
		lp_l += alpha_lp * (pl - lp_l)
		lp_r += alpha_lp * (pr - lp_r)
		var sl: float = 0.0
		var sr: float = 0.0
		match biome:
			"4x_galaxy":
				var sw_l: float = 0.72 + 0.28 * sin(TAU * (1.0 / 6.0) * t)
				var sw_r: float = 0.72 + 0.28 * cos(TAU * (1.0 / 6.0) * t)
				var sub: float = sin(TAU * 45.0 * t) * 0.44 + sin(TAU * 67.5 * t) * 0.22
				var shim_l: float = sin(TAU * 135.0 * t) * 0.075 * sw_l + sin(TAU * 202.5 * t) * 0.035 * sw_r
				var shim_r: float = sin(TAU * 135.0 * t + 0.6) * 0.075 * sw_r + sin(TAU * 202.5 * t + 1.1) * 0.035 * sw_l
				sl = sub * 0.56 + shim_l + lp_l * 1.15 * sw_l
				sr = sub * 0.56 + shim_r + lp_r * 1.15 * sw_r
			"4x_orrery":
				var orb_l: float = 0.78 + 0.22 * sin(TAU * (1.0 / 6.0) * t)
				var orb_r: float = 0.78 + 0.22 * cos(TAU * (1.0 / 6.0) * t)
				var hum: float = sin(TAU * 55.0 * t) * 0.36 + sin(TAU * 82.5 * t) * 0.20
				sl = hum * 0.54 + sin(TAU * 165.0 * t) * 0.055 * orb_l + sin(TAU * 220.0 * t) * 0.032 * orb_r + lp_l * 1.10
				sr = hum * 0.54 + sin(TAU * 165.0 * t + 0.9) * 0.055 * orb_r + sin(TAU * 220.0 * t + 1.5) * 0.032 * orb_l + lp_r * 1.10
			"tac_nebula":
				var sw: float = 0.68 + 0.32 * sin(TAU * (1.0 / 3.0) * t)
				var neb_sub: float = sin(TAU * 48.0 * t) * 0.42 + sin(TAU * 72.0 * t) * 0.20
				var fc_l: float = 520.0 + 260.0 * sin(TAU * (1.0 / 6.0) * t)
				var fc_r: float = 640.0 + 280.0 * cos(TAU * (1.0 / 6.0) * t)
				var fl: float = clampf(TAU * fc_l * inv_sr, 0.015, 0.65)
				bp_l_low += fl * bp_l_band
				bp_l_band += fl * (pl - bp_l_low - 0.38 * bp_l_band)
				var fr: float = clampf(TAU * fc_r * inv_sr, 0.015, 0.65)
				bp_r_low += fr * bp_r_band
				bp_r_band += fr * (pr - bp_r_low - 0.38 * bp_r_band)
				sl = neb_sub * 0.55 * sw + bp_l_band * 1.85 + lp_l * 0.95
				sr = neb_sub * 0.55 * (1.36 - sw) + bp_r_band * 1.85 + lp_r * 0.95
			"tac_asteroids":
				var beat_l: float = 0.72 + 0.28 * sin(TAU * 0.5 * t)
				var beat_r: float = 0.72 + 0.28 * cos(TAU * 0.5 * t)
				var belt_sub: float = sin(TAU * 42.0 * t) * 0.46 + sin(TAU * 63.0 * t) * 0.24
				var wisp_fc_l: float = clampf(TAU * (380.0 + 180.0 * sin(TAU * (1.0 / 3.0) * t)) * inv_sr, 0.015, 0.60)
				bp_l_low += wisp_fc_l * bp_l_band
				bp_l_band += wisp_fc_l * (wl * 0.25 - bp_l_low - 0.52 * bp_l_band)
				var wisp_fc_r: float = clampf(TAU * (460.0 + 210.0 * cos(TAU * (1.0 / 3.0) * t)) * inv_sr, 0.015, 0.60)
				bp_r_low += wisp_fc_r * bp_r_band
				bp_r_band += wisp_fc_r * (wr * 0.25 - bp_r_low - 0.52 * bp_r_band)
				sl = belt_sub * 0.58 * beat_l + bp_l_band * 1.25 + lp_l * 1.25
				sr = belt_sub * 0.58 * beat_r + bp_r_band * 1.25 + lp_r * 1.25
			_:
				# tac_deep_space: wide stereo CIC hull/ventilation & grav-plate drone
				var vent_l: float = 0.78 + 0.22 * sin(TAU * (1.0 / 6.0) * t)
				var vent_r: float = 0.78 + 0.22 * cos(TAU * (1.0 / 6.0) * t)
				var hum_d: float = sin(TAU * 55.0 * t) * 0.42 + sin(TAU * 82.5 * t) * 0.22 + sin(TAU * 110.0 * t) * 0.14
				var holo_l: float = (sin(TAU * 220.0 * t) * 0.042 + sin(TAU * 330.0 * t) * 0.025) * vent_l
				var holo_r: float = (sin(TAU * 220.0 * t + 0.4) * 0.042 + sin(TAU * 330.0 * t + 0.8) * 0.025) * vent_r
				sl = hum_d * 0.55 + lp_l * 1.45 * vent_l + holo_l
				sr = hum_d * 0.55 + lp_r * 1.45 * vent_r + holo_r
		buf_l[i] = sl
		buf_r[i] = sr
	return _build_stereo_loop(buf_l, buf_r, rate, 0.78)


static func synth_ambient_cic() -> AudioStreamWAV:
	return synth_ambient_biome("tac_deep_space")


static func synth_impeller_hum() -> AudioStreamWAV:
	var dur: float = 4.0
	var rate: int = AMBIENT_RATE
	var total: int = int(round(dur * float(rate)))
	var buf_l := PackedFloat32Array()
	var buf_r := PackedFloat32Array()
	buf_l.resize(total)
	buf_r.resize(total)
	var s_rng := RandomNumberGenerator.new()
	s_rng.seed = 0x1A9E11E
	var inv_sr: float = 1.0 / float(rate)
	var lp_l: float = 0.0
	var lp_r: float = 0.0
	var alpha: float = clampf(TAU * 320.0 * inv_sr, 0.008, 0.35)
	for i in range(total):
		var t: float = float(i) * inv_sr
		lp_l += alpha * (s_rng.randf_range(-0.35, 0.35) - lp_l)
		lp_r += alpha * (s_rng.randf_range(-0.35, 0.35) - lp_r)
		var mod_l: float = 0.84 + 0.16 * sin(TAU * 0.75 * t)
		var mod_r: float = 0.84 + 0.16 * cos(TAU * 0.75 * t)
		var core: float = sin(TAU * 78.0 * t) * 0.52 + sin(TAU * 117.0 * t) * 0.24 + sin(TAU * 156.0 * t) * 0.12
		buf_l[i] = core * mod_l + lp_l * 0.65
		buf_r[i] = core * mod_r + lp_r * 0.65
	return _build_stereo_loop(buf_l, buf_r, rate, 0.74)


static func synth_battle_density_bed() -> AudioStreamWAV:
	var dur: float = 4.0
	var rate: int = AMBIENT_RATE
	var total: int = int(round(dur * float(rate)))
	var buf_l := PackedFloat32Array()
	var buf_r := PackedFloat32Array()
	buf_l.resize(total)
	buf_r.resize(total)
	var s_rng := RandomNumberGenerator.new()
	s_rng.seed = 0xBA771ED
	var inv_sr: float = 1.0 / float(rate)
	var lp_l: float = 0.0
	var lp_r: float = 0.0
	var pk_l: float = 0.0
	var pk_r: float = 0.0
	var alpha: float = clampf(TAU * 185.0 * inv_sr, 0.008, 0.28)
	for i in range(total):
		var t: float = float(i) * inv_sr
		var wl: float = s_rng.randf_range(-1.0, 1.0)
		var wr: float = s_rng.randf_range(-1.0, 1.0)
		pk_l = 0.96 * pk_l + wl * 0.16
		pk_r = 0.96 * pk_r + wr * 0.16
		lp_l += alpha * (pk_l - lp_l)
		lp_r += alpha * (pk_r - lp_r)
		var throb_l: float = 0.65 + 0.35 * sin(TAU * 1.25 * t) * sin(TAU * 0.5 * t + 0.3)
		var throb_r: float = 0.65 + 0.35 * cos(TAU * 1.5 * t) * sin(TAU * 0.5 * t + 1.1)
		var sub: float = sin(TAU * 46.0 * t) * 0.36 + sin(TAU * 69.0 * t) * 0.16
		buf_l[i] = sub * 0.6 + lp_l * 2.2 * throb_l
		buf_r[i] = sub * 0.6 + lp_r * 2.2 * throb_r
	return _build_stereo_loop(buf_l, buf_r, rate, 0.78)


static func synth_sub_thump() -> AudioStreamWAV:
	var dur: float = 0.38
	var total: int = int(round(dur * float(MIX_RATE)))
	var pcm := PackedByteArray()
	pcm.resize(total * 2)
	var inv_sr: float = 1.0 / float(MIX_RATE)
	var ph: float = 0.0
	for i in range(total):
		var t: float = float(i) * inv_sr
		var u: float = float(i) / float(total - 1)
		var f: float = lerpf(56.0, 22.0, pow(u, 0.55))
		ph += TAU * f * inv_sr
		var env: float = minf(1.0, t / 0.008) * exp(-t * 8.5)
		var v: float = tanh(sin(ph) * env * 1.45) * 0.85
		pcm.encode_s16(i * 2, clampi(int(round(v * 32767.0)), -32767, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	wav.data = pcm
	return wav


# Packet 01 (Build 394): Audition the Build 365 studio WAV variant when present, falling back to procedural synth.
static func load_audition_clip(kind: String) -> AudioStreamWAV:
	var wav_path: String = "%s/%s_01.wav" % [SFX_SAMPLE_DIR, kind]
	var wav: AudioStreamWAV = _load_wav_direct(wav_path)
	if wav != null:
		return wav
	return synth_clip(kind)


# Direct RIFF/WAVE PCM loader so raw .wav radio chatter clips play immediately without .import files.
static func _load_wav_direct(res_path: String) -> AudioStreamWAV:
	if not FileAccess.file_exists(res_path):
		return null
	var f: FileAccess = FileAccess.open(res_path, FileAccess.READ)
	if f == null or f.get_length() < 44:
		return null
	var bytes: PackedByteArray = f.get_buffer(f.get_length())
	f.close()
	if bytes.size() < 44:
		return null
	if bytes.slice(0, 4).get_string_from_ascii() != "RIFF" or bytes.slice(8, 12).get_string_from_ascii() != "WAVE":
		return null
	var channels: int = 1
	var sample_rate: int = 16000
	var bits_per_sample: int = 16
	var data_offset: int = -1
	var data_size: int = 0
	var pos: int = 12
	while pos + 8 <= bytes.size():
		var chunk_id: String = bytes.slice(pos, pos + 4).get_string_from_ascii()
		var chunk_sz: int = bytes.decode_u32(pos + 4)
		pos += 8
		if chunk_id == "fmt " and chunk_sz >= 16 and pos + 16 <= bytes.size():
			channels = bytes.decode_u16(pos + 2)
			sample_rate = bytes.decode_u32(pos + 4)
			bits_per_sample = bytes.decode_u16(pos + 14)
		elif chunk_id == "data" and pos + chunk_sz <= bytes.size():
			data_offset = pos
			data_size = chunk_sz
			break
		pos += chunk_sz + (chunk_sz & 1)
	if data_offset < 0 or data_size <= 0 or sample_rate <= 0:
		return null
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS if bits_per_sample == 8 else AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = (channels >= 2)
	wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	wav.data = bytes.slice(data_offset, data_offset + data_size)
	return wav


func shutdown() -> void:
	for p_v in players:
		if p_v is AudioStreamPlayer and is_instance_valid(p_v):
			var p: AudioStreamPlayer = p_v as AudioStreamPlayer
			p.stop()
			p.stream = null
	for sp_v in spatial_players:
		if sp_v is AudioStreamPlayer2D and is_instance_valid(sp_v):
			var sp: AudioStreamPlayer2D = sp_v as AudioStreamPlayer2D
			sp.stop()
			sp.stream = null
	if _amb_deck_a != null and is_instance_valid(_amb_deck_a):
		_amb_deck_a.stop()
		_amb_deck_a.stream = null
	if _amb_deck_b != null and is_instance_valid(_amb_deck_b):
		_amb_deck_b.stop()
		_amb_deck_b.stream = null
	ambient_player = null
	if _impeller_player != null and is_instance_valid(_impeller_player):
		_impeller_player.stop()
		_impeller_player.stream = null
	if _density_bed_player != null and is_instance_valid(_density_bed_player):
		_density_bed_player.stop()
		_density_bed_player.stream = null
	if chatter_bg_player != null and is_instance_valid(chatter_bg_player):
		chatter_bg_player.stop()
		chatter_bg_player.stream = null
	streams.clear()
	variant_streams.clear()
	_chatter_clips.clear()
	_ambient_streams.clear()
	_ambient_stream = null
	_impeller_stream = null
	_density_stream = null
	_sub_thump_stream = null
	_recent_combat_ms.clear()
	g = null
