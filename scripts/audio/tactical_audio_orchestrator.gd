class_name TacticalAudioOrchestrator
extends RefCounted

# Build 419 (Packet 20): Extracted from scripts/playtest.gd.
# Owns per-frame tactical/strategic ambient mix, CIC chatter, missile threat scan caching,
# adaptive music sub-state resolution, stinger triggers, and 4-channel volume synchronization.

const TacticalAudioType = preload("res://scripts/audio/tactical_audio.gd")
const MusicManagerType = preload("res://scripts/audio/music_manager.gd")
const TacticalLodClusterType = preload("res://scripts/ui/tactical_lod_cluster.gd")
const DiplomacySystemType = preload("res://scripts/strategic/diplomacy_system.gd")
const PauseMenuOverlayType = preload("res://scripts/ui/pause_menu_overlay.gd")
const SettingsOverlayType = preload("res://scripts/ui/settings_overlay.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")

signal music_context_changed(context: String, substate: String, faction: String)

var p: Node
var _audio_threat_accum: float = 0.0
var _cached_live_msl_n: int = 0
var _cached_threat_close: bool = false
var _music_battle_shots_fired: bool = false
var _music_battle_capital_lost: bool = false
var _music_battle_capital_lost_sec: float = 0.0
var _music_last_game_time: float = -1.0
var _music_recent_4x_defeat: bool = false
var _music_recent_4x_defeat_sec: float = 0.0
var _last_music_ctx: String = ""
var _last_music_sub: String = ""
var _last_music_fac: String = ""


func _init(playtest_node: Node) -> void:
	p = playtest_node


func step(delta: float, overlay_blocks_tac: bool) -> void:
	if p == null:
		return
	var tac_audio = p.tactical_audio
	if tac_audio != null:
		var in_tac_audio: bool = (not overlay_blocks_tac) and (not bool(p.replay_mode)) and str(p.state) != "edit_scenario" and not PauseMenuOverlayType.is_open() and not SettingsOverlayType.is_open()
		_audio_threat_accum += delta
		if not in_tac_audio:
			_cached_live_msl_n = 0
			_cached_threat_close = false
		elif _audio_threat_accum >= 0.20:
			_audio_threat_accum = 0.0
			var live_msl_n_scan: int = 0
			var threat_close_scan: bool = false
			const THREAT_R2: float = 35.0 * 35.0
			for m_a in p.missiles:
				var ma: Dictionary = m_a as Dictionary
				if bool(ma["dead"]):
					continue
				live_msl_n_scan += 1
				if not threat_close_scan and bool(p._is_hostile_salvo(ma)):
					var mt: Dictionary = ma.get("target", {}) as Dictionary
					if not mt.is_empty() and not bool(p._is_hostile(mt)) and Vector2(ma["pos"]).distance_squared_to(Vector2(mt.get("pos", Vector2.ZERO))) <= THREAT_R2:
						threat_close_scan = true
			_cached_live_msl_n = live_msl_n_scan
			_cached_threat_close = threat_close_scan
		var live_msl_n: int = _cached_live_msl_n
		var threat_close: bool = _cached_threat_close
		var combat_heat: float = 0.0
		if in_tac_audio and str(p.state) == "exec":
			combat_heat = 0.25
			if live_msl_n > 0:
				combat_heat += 0.35
			if threat_close:
				combat_heat += 0.35
			for f_ot in p.friendlies:
				if bool((f_ot as Dictionary).get("alive", false)) and bool((f_ot as Dictionary).get("overthrust", false)):
					combat_heat += 0.25
					break
			combat_heat = clampf(combat_heat, 0.0, 1.0)
		var in_strat_audio: bool = (p.strategic_ui != null and p.strategic_ui.visible) and not (p.main_menu_ui != null and p.main_menu_ui.visible) and not PauseMenuOverlayType.is_open() and not SettingsOverlayType.is_open()
		var zoom_meter_a: float = TacticalLodClusterType.zoom_to_meter(float(p.zoom), float(p.ZOOM_MIN), float(p.ZOOM_MAX)) if in_tac_audio else 50.0
		var bd_spec_a: Dictionary = p.tactical_map_draw_ops.get_backdrop_spec() if p.tactical_map_draw_ops != null else {}
		var amb_biome_a: String = TacticalAudioType.resolve_ambient_biome(in_tac_audio, in_strat_audio, p.strategic_ui != null and bool(p.strategic_ui.system_view_active), bd_spec_a)
		tac_audio.sync_ambient(in_tac_audio, combat_heat, delta, in_strat_audio, amb_biome_a, zoom_meter_a)
		tac_audio.step_cic_chatter(delta, in_tac_audio, str(p.state) == "exec", live_msl_n)
		var in_battle_mix: bool = (not overlay_blocks_tac) and (not bool(p.replay_mode)) and str(p.state) != "edit_scenario"
		var tac_paused_mix: bool = ((str(p.state) != "exec" and str(p.state) != "over") or PauseMenuOverlayType.is_open()) and not SettingsOverlayType.is_open()
		tac_audio.step_mix(delta, tac_paused_mix, in_battle_mix, zoom_meter_a)

	var mm = p.music_manager
	if mm != null:
		var music_ctx: String = "intro"
		var music_sub: String = "intro_main"
		if p.main_menu_ui != null and p.main_menu_ui.visible:
			music_ctx = "intro"
			music_sub = "intro_main"
		elif p.strategic_ui != null and p.strategic_ui.visible:
			music_ctx = "4x"
			if _music_recent_4x_defeat_sec > 0.0:
				_music_recent_4x_defeat_sec = maxf(0.0, _music_recent_4x_defeat_sec - delta)
			_music_recent_4x_defeat = _music_recent_4x_defeat_sec > 0.0
			var at_war_m: bool = false
			var crisis_m: bool = false
			if p.strategic_state != null:
				var pf_m: String = str(p.strategic_state.player_faction)
				at_war_m = DiplomacySystemType.is_at_war_with_any_major(p.strategic_state, pf_m)
				crisis_m = DiplomacySystemType.get_war_exhaustion(p.strategic_state, pf_m) >= 45.0
			music_sub = MusicManagerType.resolve_4x_substate(at_war_m, crisis_m, _music_recent_4x_defeat)
		else:
			music_ctx = "battle"
			var gt: float = float(p.game_time)
			if gt < _music_last_game_time or str(p.state) == "place":
				_music_battle_shots_fired = false
				_music_battle_capital_lost = false
				_music_battle_capital_lost_sec = 0.0
			elif str(p.state) == "exec" and _music_battle_capital_lost_sec > 0.0:
				_music_battle_capital_lost_sec = maxf(0.0, _music_battle_capital_lost_sec - delta)
				_music_battle_capital_lost = _music_battle_capital_lost_sec > 0.0
			_music_last_game_time = gt
			if not _music_battle_shots_fired and (not p.missiles.is_empty() or not p.beam_effects.is_empty()):
				_music_battle_shots_fired = true
				mm.play_stinger("first_salvo")
			var has_contact_m: bool = (not p.hostiles.is_empty() and bool(p._any_alive(p.hostiles)))
			var close_energy_m: bool = (not p.beam_effects.is_empty()) or _cached_threat_close
			var heat_m: float = clampf((0.25 if str(p.state) == "exec" else 0.12) + (0.35 if _cached_live_msl_n > 0 else 0.0) + (0.35 if _cached_threat_close else 0.0), 0.0, 1.0)
			music_sub = MusicManagerType.resolve_battle_substate(has_contact_m, _music_battle_shots_fired, heat_m, _music_battle_capital_lost, close_energy_m)
		var music_fac: String = str(p.strategic_state.player_faction) if p.strategic_state != null else str(p._side_faction(false))
		if music_ctx != _last_music_ctx or music_sub != _last_music_sub or music_fac != _last_music_fac:
			_last_music_ctx = music_ctx
			_last_music_sub = music_sub
			_last_music_fac = music_fac
			music_context_changed.emit(music_ctx, music_sub, music_fac)
		mm.step(delta, music_ctx, music_sub, music_fac)


func notify_battle_ended(won: bool) -> void:
	_music_recent_4x_defeat_sec = 0.0 if won else 240.0
	_music_recent_4x_defeat = not won
	if p != null and p.music_manager != null:
		p.music_manager.play_stinger("battle_victory" if won else "battle_defeat")


func notify_capital_lost(is_hostile: bool) -> void:
	_music_battle_capital_lost_sec = 75.0
	_music_battle_capital_lost = true
	if p != null and p.music_manager != null:
		p.music_manager.play_stinger("capital_loss_hostile" if is_hostile else "capital_loss_friendly")


func reset_battle_threat_cache() -> void:
	_audio_threat_accum = 0.0
	_cached_live_msl_n = 0
	_cached_threat_close = false


func clear_recent_4x_defeat() -> void:
	_music_recent_4x_defeat_sec = 0.0
	_music_recent_4x_defeat = false


func sync_volumes_from_settings() -> void:
	if p == null:
		return
	var vol: float = GameSettingsType.sfx_volume()
	if p.tactical_audio != null:
		p.tactical_audio.sync_volumes_from_settings()
	if p.music_manager != null:
		p.music_manager.sync_volume_from_settings()
	if p.audio_vol_slider != null:
		p.audio_vol_slider.set_value_no_signal(roundf(vol * 100.0))


func get_state_snapshot() -> Dictionary:
	return {
		"live_missiles": _cached_live_msl_n,
		"threat_close": _cached_threat_close,
		"shots_fired": _music_battle_shots_fired,
		"capital_lost": _music_battle_capital_lost,
		"recent_4x_defeat": _music_recent_4x_defeat,
		"music_ctx": _last_music_ctx,
		"music_sub": _last_music_sub,
		"music_fac": _last_music_fac,
	}
