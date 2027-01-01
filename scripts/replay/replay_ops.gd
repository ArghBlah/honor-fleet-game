extends RefCounted
# Replay capture packing, disk export, playback controls, snapshot lookup, and event detail UI
# (extracted from playtest.gd, Build 197).

var g: Control
func _init(host: Control) -> void:
	g = host


func _pack_replay_cycle(replay_record) -> Dictionary:
	var thinned: Array = []
	var samples: Array = replay_record.samples
	var export_every: int = int(g.REPLAY_EXPORT_EVERY)
	var has_end: bool = not (replay_record.end_snapshot as Dictionary).is_empty()
	var dur: float = float(replay_record.duration)
	for i in range(samples.size()):
		if i % export_every == 0 or i == samples.size() - 1:
			# Build 408: avoid duplicating end_snapshot when CycleEventLog.finish() appended it as samples[-1].
			if i == samples.size() - 1 and has_end:
				var last_s: Dictionary = samples[i]
				if absf(float(last_s.get("time", -1.0)) - dur) <= 0.001 and last_s.get("snapshot") == replay_record.end_snapshot:
					continue
			thinned.append(samples[i])
	return {
		"build": str(g.BUILD_LABEL),
		"cycle_number": replay_record.cycle_number,
		"duration": replay_record.duration,
		"start_game_time": replay_record.start_game_time,
		"start_snapshot": replay_record.start_snapshot,
		"end_snapshot": replay_record.end_snapshot,
		"events": replay_record.events,
		"samples": thinned,
		"sample_every_s": float(g.REPLAY_SAMPLE_STEP) * float(export_every),
	}


func cache_sealed_cycle(rec) -> void:
	# Build 318: defer heavy JSON.stringify serialization until _export_replay_debug() is actually
	# invoked so 24v24-48v48 _finish_cycle() never stalls the main thread (~150 ms saved per cycle).
	if rec == null:
		return
	var cache: PackedStringArray = g.replay_cycle_json_cache
	if not cache.is_empty():
		cache.clear()
		g.replay_cycle_json_cache = cache


func _export_replay_debug(replay_record) -> void:
	if replay_record == null:
		return
	var history: Array = g.replay_history
	var cache: PackedStringArray = g.replay_cycle_json_cache
	# Build 303: reuse per-cycle JSON serialized lazily when each cycle sealed; only fill missing entries.
	if cache.size() != history.size():
		cache.clear()
		for rec in history:
			if rec != null:
				cache.append(JSON.stringify(g._json_safe(_pack_replay_cycle(rec))))
		g.replay_cycle_json_cache = cache
	var json_text: String = cache[cache.size() - 1] if not cache.is_empty() else JSON.stringify(g._json_safe(_pack_replay_cycle(replay_record)))
	var path: String = "user://honor_fleet_last_replay.json"
	var latest: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if latest == null:
		g._log("[color=red]Could not export replay debug file.[/color]")
		return
	latest.store_string(json_text)
	latest.close()
	var total_dur: float = 0.0
	for rec in history:
		if rec != null:
			total_dur += float(rec.duration)
	var battle_path: String = "user://honor_fleet_battle_replay.json"
	var battle_kb: int = 0
	if not cache.is_empty():
		var battle_header: String = '{"format":"full_battle","build":"%s","cycle_count":%d,"total_duration":%.2f,"sample_every_s":%.2f,"cycles":[' % [
			str(g.BUILD_LABEL), cache.size(), total_dur, float(g.REPLAY_SAMPLE_STEP) * float(g.REPLAY_EXPORT_EVERY)]
		var battle_json: String = battle_header + ",".join(cache) + "]}"
		var bf: FileAccess = FileAccess.open(battle_path, FileAccess.WRITE)
		if bf != null:
			bf.store_string(battle_json)
			bf.close()
			battle_kb = roundi(float(battle_json.length()) / 1024.0)
	# Older builds also wrote one big file per cycle (honor_fleet_cycle_NNN_replay.json); clear them once.
	if not bool(g.replay_cleanup_done):
		g.replay_cleanup_done = true
		var dir: DirAccess = DirAccess.open("user://")
		if dir != null:
			for fname in dir.get_files():
				if fname.begins_with("honor_fleet_cycle_") and fname.ends_with("_replay.json"):
					dir.remove(fname)
	g._log("[color=gray]Replay exported: last cycle %d KB; full battle (%d cycles) -> %s (%d KB)[/color]" % [
		roundi(float(json_text.length()) / 1024.0), cache.size(), ProjectSettings.globalize_path(battle_path), battle_kb])


func manual_export_replay_debug() -> Dictionary:
	var history: Array = g.replay_history
	var live_rec = g.cycle_event_log
	var include_live: bool = false
	if live_rec != null:
		var already_in_hist: bool = (not history.is_empty() and history[history.size() - 1] == live_rec)
		var has_live_data: bool = (not (live_rec.samples as Array).is_empty()) or (not (live_rec.events as Array).is_empty())
		include_live = (not already_in_hist) and has_live_data
	if history.is_empty() and not include_live:
		return {
			"ok": false,
			"message": "No battle replay data recorded yet (start a tactical battle first).",
		}
	var cache: PackedStringArray = g.replay_cycle_json_cache
	if cache.size() != history.size():
		cache.clear()
		for rec in history:
			if rec != null:
				cache.append(JSON.stringify(g._json_safe(_pack_replay_cycle(rec))))
		g.replay_cycle_json_cache = cache
	var export_chunks: PackedStringArray = cache.duplicate()
	var total_dur: float = 0.0
	for rec in history:
		if rec != null:
			total_dur += float(rec.duration)
	if include_live:
		var live_packed: Dictionary = _pack_replay_cycle(live_rec)
		if float(live_packed.get("duration", 0.0)) <= 0.0:
			live_packed["duration"] = float(g.cycle_t)
		if (live_packed.get("end_snapshot", {}) as Dictionary).is_empty():
			live_packed["end_snapshot"] = g._battle_snapshot()
		live_packed["in_progress"] = true
		export_chunks.append(JSON.stringify(g._json_safe(live_packed)))
		total_dur += float(live_packed["duration"])
	if export_chunks.is_empty():
		return {
			"ok": false,
			"message": "No battle replay data recorded yet.",
		}
	var last_json: String = export_chunks[export_chunks.size() - 1]
	var last_path: String = "user://honor_fleet_last_replay.json"
	var latest: FileAccess = FileAccess.open(last_path, FileAccess.WRITE)
	if latest == null:
		g._log("[color=red]Could not export replay debug file.[/color]")
		return {
			"ok": false,
			"message": "Failed to open %s for writing." % ProjectSettings.globalize_path(last_path),
		}
	latest.store_string(last_json)
	latest.close()
	var last_kb: int = roundi(float(last_json.length()) / 1024.0)
	var battle_path: String = "user://honor_fleet_battle_replay.json"
	var battle_header: String = '{"format":"full_battle","build":"%s","cycle_count":%d,"total_duration":%.2f,"sample_every_s":%.2f,"cycles":[' % [
		str(g.BUILD_LABEL), export_chunks.size(), total_dur, float(g.REPLAY_SAMPLE_STEP) * float(g.REPLAY_EXPORT_EVERY)]
	var battle_json: String = battle_header + ",".join(export_chunks) + "]}"
	var bf: FileAccess = FileAccess.open(battle_path, FileAccess.WRITE)
	if bf == null:
		g._log("[color=red]Could not export full battle replay debug file.[/color]")
		return {
			"ok": false,
			"message": "Failed to open %s for writing." % ProjectSettings.globalize_path(battle_path),
		}
	bf.store_string(battle_json)
	bf.close()
	var battle_kb: int = roundi(float(battle_json.length()) / 1024.0)
	var abs_battle: String = ProjectSettings.globalize_path(battle_path)
	var abs_last: String = ProjectSettings.globalize_path(last_path)
	var live_note: String = " (incl. in-progress cycle)" if include_live else ""
	g._log("[color=#9fd8ff]Manual replay export: %d cycles%s -> %s (%d KB)[/color]" % [
		export_chunks.size(), live_note, abs_battle, battle_kb])
	return {
		"ok": true,
		"cycles": export_chunks.size(),
		"in_progress": include_live,
		"battle_path": abs_battle,
		"last_path": abs_last,
		"battle_kb": battle_kb,
		"last_kb": last_kb,
		"message": "Exported %d cycle%s%s (%d KB) -> %s" % [
			export_chunks.size(), "" if export_chunks.size() == 1 else "s", live_note, battle_kb, abs_battle],
	}


func _enter_replay() -> void:
	var history: Array = g.replay_history
	var cur_state: String = str(g.state)
	if history.is_empty() or cur_state not in ["plan", "over"]:
		return
	var cycle_opt: OptionButton = g.replay_cycle_option
	var selected_cycle: int = clampi(cycle_opt.selected, 0, history.size() - 1)
	g.replay_log = history[selected_cycle]
	g.replay_mode = true
	g.replay_playing = false
	g.replay_time = 0.0
	g.replay_pan = Vector2.ZERO
	g.replay_dragging = false
	var slider: Range = g.replay_slider
	slider.value = 0.0
	var play_btn: Button = g.replay_play_btn
	play_btn.text = "Play"
	_update_replay_event_detail()
	g._log("[color=yellow]REPLAY MODE: viewing sealed Cycle %d. Orders and outcomes are locked.[/color]" % int(g.replay_log.cycle_number))
	g._update_status()
	g.queue_redraw()


func _reset_replay_camera() -> void:
	g.replay_pan = Vector2.ZERO
	g.queue_redraw()


func _exit_replay() -> void:
	g.replay_mode = false
	g.replay_playing = false
	g.replay_time = 0.0
	g.replay_log = null
	var play_btn: Button = g.replay_play_btn
	play_btn.text = "Play"
	_update_replay_event_detail()
	g._log("Replay closed. Authoritative state remains at the committed cycle end.")
	g._update_status()
	g.queue_redraw()


func _set_replay_time(value: float) -> void:
	if not bool(g.replay_mode) or g.replay_log == null:
		return
	var dur: float = float(g.replay_log.duration)
	var next_t: float = clampf(value, 0.0, dur)
	g.replay_time = next_t
	var slider: Range = g.replay_slider
	if not is_equal_approx(float(slider.value), next_t):
		slider.set_value_no_signal(next_t)
	if next_t >= dur:
		g.replay_playing = false
		var play_btn: Button = g.replay_play_btn
		play_btn.text = "Play"
	_update_replay_event_detail()
	g._update_status()
	g.queue_redraw()


func _on_replay_slider_changed(value: float) -> void:
	if bool(g.replay_mode):
		_set_replay_time(value)


func _toggle_replay_play() -> void:
	if not bool(g.replay_mode):
		return
	if float(g.replay_time) >= float(g.replay_log.duration):
		_set_replay_time(0.0)
	var playing: bool = not bool(g.replay_playing)
	g.replay_playing = playing
	var play_btn: Button = g.replay_play_btn
	play_btn.text = "Pause" if playing else "Play"


func _on_replay_speed_selected(index: int) -> void:
	var speeds: Array = [0.25, 0.5, 1.0, 2.0, 4.0]
	g.replay_speed = float(speeds[clampi(index, 0, speeds.size() - 1)])


func _replay_previous_event() -> void:
	if not bool(g.replay_mode):
		return
	var cur_t: float = float(g.replay_time)
	var target: float = 0.0
	var events: Array = g.replay_log.events
	for ev_item in events:
		var ev: Dictionary = ev_item
		var event_time: float = float(ev["time"])
		if event_time < cur_t - 0.001:
			target = event_time
		else:
			break
	_set_replay_time(target)


func _replay_next_event() -> void:
	if not bool(g.replay_mode):
		return
	var cur_t: float = float(g.replay_time)
	var events: Array = g.replay_log.events
	for ev_item in events:
		var ev: Dictionary = ev_item
		var event_time: float = float(ev["time"])
		if event_time > cur_t + 0.001:
			_set_replay_time(event_time)
			return
	_set_replay_time(float(g.replay_log.duration))


func _replay_snapshot() -> Dictionary:
	if not bool(g.replay_mode) or g.replay_log == null:
		return {}
	return g.replay_log.snapshot_at(float(g.replay_time))


func _replay_ship(snapshot: Dictionary, ship_id: String) -> Dictionary:
	var ships_arr: Array = snapshot.get("ships", [])
	for ship_item in ships_arr:
		var ship: Dictionary = ship_item
		if str(ship.get("id", "")) == ship_id:
			return ship
	return {}


func _style_replay_section(on: bool) -> void:
	var panel: PanelContainer = g.replay_section_panel
	if panel == null:
		return
	panel.visible = on
	var style: StyleBoxFlat = panel.get_theme_stylebox("panel") as StyleBoxFlat
	if style != null:
		style.border_color = Color(1.0, 0.72, 0.2, 0.9) if on else Color(0.2, 0.34, 0.45, 0.6)
		style.set_border_width_all(2 if on else 1)


func _update_replay_event_detail() -> void:
	var detail: RichTextLabel = g.replay_event_detail
	if detail == null:
		return
	if not bool(g.replay_mode) or g.replay_log == null:
		detail.text = ""
		return
	var cur_t: float = float(g.replay_time)
	var lines: PackedStringArray = PackedStringArray(["[b]Events near T+%.2f[/b]" % cur_t])
	var shown: int = 0
	var events: Array = g.replay_log.events
	for ev_item in events:
		var ev: Dictionary = ev_item
		var ev_t: float = float(ev["time"])
		var difference: float = absf(ev_t - cur_t)
		if difference <= 0.6:
			lines.append("T+%.2f  %s" % [ev_t, str(g._event_description(ev))])
			shown += 1
			if shown >= 3:
				break
	if shown == 0:
		lines.append("No event within 0.6 seconds of the cursor.")
	detail.text = "\n".join(lines)
