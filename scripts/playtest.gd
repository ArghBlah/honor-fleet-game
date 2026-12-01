extends Control
# PLAYTEST BUILD 6: continuous flight, heading wheel, long-range salvos.
# HOUSE RULES (not in the book) are marked HOUSE.

const FALCON_PATH := "res://data/rmn/falcon_pilot.json"
const CHANSON_PATH := "res://data/rmn/chanson_pilot.json"
const ECM_CSV := "res://data/rules/ecm_kill_table.csv"
const ACTIVE_CSV := "res://data/rules/active_defense_table.csv"

const PANEL_H := 170.0
const CYCLE_SECONDS := 10.0      # game seconds per planning cycle
const SIM_STEP := 0.05           # physics step in game seconds
const TIME_SCALE := 1.0          # game seconds per real second (tune this)
const WHEEL_R := 70.0            # heading wheel radius in pixels
const HEADING_COUNT := 12        # 30 degree steps on the wheel
const BASE_TURN_DEG := 8.0       # HOUSE: turn rate at a standstill, degrees per second
const SPEED_KNEE := 2.0          # HOUSE: turn rate halves at this speed (hexes per second)
const MISSILE_SPEED := 6.0       # HOUSE: hexes per second (about 4x the fastest ship)
const START_RANGE := 200.0       # hexes between the two ships at the start
const ZOOM_MAX := 12.0
const ZOOM_MIN := 0.5
const HEX_GRID_MIN_PX := 14.0    # draw hex cells once a hex is at least this many pixels
const AI_COOLDOWN := 30.0        # HOUSE: game seconds between AI salvos
const NEAR_RANGE := 28           # top of the book's missile range bands
const SENSOR_RANGE := 120.0      # HOUSE: a probe salvo needs the target inside this range
const CM_SPEED := 10.0           # HOUSE: countermissile speed, hexes per second
const CM_INTERCEPT := 0.8        # HOUSE: distance at which a countermissile engages its salvo
const INTEL_CAP := 2             # HOUSE: most probes that can add to launch accuracy

var ecm_rows: Array = []
var active_rows: Array = []
var player: Dictionary
var ai: Dictionary
var missiles: Array = []
var turn := 1
var state := "plan"              # "plan", "exec", or "over"
var cycle_t := 0.0
var ai_cooldown := 0.0
var banner := ""
var last_player_screen := Vector2.ZERO
var zoom := 1.0
var estimate_label: Label
var cms: Array = []
var next_id := 1
var selected_id := -1
var last_px := 1.0
var last_mid_world := Vector2.ZERO
var last_mid_screen := Vector2.ZERO
var probe_check: CheckBox
var cm_spin: SpinBox
var cm_btn: Button
var selected_label: Label
var time_slider: HSlider
var time_label: Label
var queue: Array = []
var preview_on := true

var status_label: Label
var thrust_slider: HSlider
var launch_spin: SpinBox
var launch_btn: Button
var commit_btn: Button
var log_box: RichTextLabel


func _ready() -> void:
    randomize()
    set_anchors_preset(Control.PRESET_FULL_RECT)
    ecm_rows = _load_ecm()
    active_rows = _load_active()
    _build_ui()
    _new_game()


func _new_game() -> void:
    player = _make_ship(FALCON_PATH, Vector2(0, 0), 0.0)
    ai = _make_ship(CHANSON_PATH, Vector2(START_RANGE, 0), PI)
    missiles = []
    cms = []
    selected_id = -1
    turn = 1
    cycle_t = 0.0
    ai_cooldown = 0.0
    state = "plan"
    banner = ""
    log_box.clear()
    launch_spin.max_value = player["total_launchers"]
    launch_spin.value = mini(8, player["total_launchers"])
    thrust_slider.value = 0
    _log("[b]Planning.[/b] Range %d. Choose heading (click the wheel), thrust, and salvo, then commit 10 seconds." % _range())
    _update_status()
    queue_redraw()


# ---------- setup ----------

func _build_ui() -> void:
    var panel := VBoxContainer.new()
    panel.anchor_left = 0.0
    panel.anchor_right = 1.0
    panel.anchor_top = 1.0
    panel.anchor_bottom = 1.0
    panel.offset_top = -PANEL_H
    panel.offset_bottom = 0.0
    add_child(panel)

    status_label = Label.new()
    panel.add_child(status_label)

    estimate_label = Label.new()
    panel.add_child(estimate_label)

    var row := HBoxContainer.new()
    panel.add_child(row)

    var t_label := Label.new()
    t_label.text = "Thrust:"
    row.add_child(t_label)

    thrust_slider = HSlider.new()
    thrust_slider.min_value = 0
    thrust_slider.max_value = 100
    thrust_slider.step = 10
    thrust_slider.custom_minimum_size = Vector2(180, 0)
    thrust_slider.value_changed.connect(_on_thrust_changed)
    row.add_child(thrust_slider)

    var l_label := Label.new()
    l_label.text = "   Launchers:"
    row.add_child(l_label)

    launch_spin = SpinBox.new()
    launch_spin.min_value = 1
    launch_spin.max_value = 1
    launch_spin.value = 1
    launch_spin.value_changed.connect(func(_v: float) -> void: _update_status())
    row.add_child(launch_spin)

    probe_check = CheckBox.new()
    probe_check.text = "Probe"
    row.add_child(probe_check)

    launch_btn = Button.new()
    launch_btn.text = "Queue salvo"
    launch_btn.pressed.connect(_on_launch)
    row.add_child(launch_btn)

    commit_btn = Button.new()
    commit_btn.text = "Commit 10 s"
    commit_btn.pressed.connect(_on_commit)
    row.add_child(commit_btn)

    var new_btn := Button.new()
    new_btn.text = "New game"
    new_btn.pressed.connect(_new_game)
    row.add_child(new_btn)

    var row3 := HBoxContainer.new()
    panel.add_child(row3)

    var tl := Label.new()
    tl.text = "Time in turn:"
    row3.add_child(tl)

    time_slider = HSlider.new()
    time_slider.min_value = 0.0
    time_slider.max_value = CYCLE_SECONDS
    time_slider.step = 0.5
    time_slider.value = 5.0
    time_slider.custom_minimum_size = Vector2(260, 0)
    time_slider.value_changed.connect(_on_time_changed)
    row3.add_child(time_slider)

    time_label = Label.new()
    row3.add_child(time_label)

    var next_btn := Button.new()
    next_btn.text = "Select next incoming"
    next_btn.pressed.connect(_select_next)
    row3.add_child(next_btn)

    var clear_btn := Button.new()
    clear_btn.text = "Clear queue"
    clear_btn.pressed.connect(_on_clear_queue)
    row3.add_child(clear_btn)

    var row2 := HBoxContainer.new()
    panel.add_child(row2)

    selected_label = Label.new()
    selected_label.text = "Click an incoming missile dot to select it."
    row2.add_child(selected_label)

    var cm_label := Label.new()
    cm_label.text = "  Countermissiles:"
    row2.add_child(cm_label)

    cm_spin = SpinBox.new()
    cm_spin.min_value = 1
    cm_spin.max_value = 200
    cm_spin.value = 10
    row2.add_child(cm_spin)

    cm_btn = Button.new()
    cm_btn.text = "Queue CMs at selected"
    cm_btn.pressed.connect(_on_launch_cm)
    row2.add_child(cm_btn)

    log_box = RichTextLabel.new()
    log_box.bbcode_enabled = true
    log_box.scroll_following = true
    log_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
    panel.add_child(log_box)


func _load_json(path: String) -> Dictionary:
    var real := _resolve(path)
    var f: FileAccess = null
    if real != "":
        f = FileAccess.open(real, FileAccess.READ)
    if f == null:
        _log("[color=red]Could not find %s in the project.[/color]" % path.get_file())
        return {}
    var parsed = JSON.parse_string(f.get_as_text())
    if typeof(parsed) != TYPE_DICTIONARY:
        _log("[color=red]Bad JSON in %s[/color]" % real)
        return {}
    return parsed


func _find_file(fname: String, dir: String = "res://") -> String:
    var da := DirAccess.open(dir)
    if da == null:
        return ""
    da.list_dir_begin()
    var entry := da.get_next()
    while entry != "":
        if not entry.begins_with("."):
            var full := dir.path_join(entry)
            if da.current_is_dir():
                var found := _find_file(fname, full)
                if found != "":
                    da.list_dir_end()
                    return found
            elif entry == fname:
                da.list_dir_end()
                return full
        entry = da.get_next()
    da.list_dir_end()
    return ""


func _resolve(path: String) -> String:
    if FileAccess.file_exists(path):
        return path
    return _find_file(path.get_file())


func _load_csv_rows(path: String) -> Array:
    var rows: Array = []
    var real := _resolve(path)
    var f: FileAccess = null
    if real != "":
        f = FileAccess.open(real, FileAccess.READ)
    if f == null:
        push_error("Missing table: " + path)
        return rows
    var first := true
    while not f.eof_reached():
        var line := f.get_line().strip_edges()
        if line == "":
            continue
        if first:
            first = false
            continue
        rows.append(line.split(","))
    return rows


func _load_ecm() -> Array:
    var out: Array = []
    for cells in _load_csv_rows(ECM_CSV):
        var vals: Array = []
        for i in range(1, 26):
            vals.append(int(cells[i]))
        out.append({"n": int(cells[0]), "vals": vals})
    return out


func _load_active() -> Array:
    var out: Array = []
    for cells in _load_csv_rows(ACTIVE_CSV):
        var vals: Array = []
        for i in range(1, 20):
            vals.append(int(cells[i]))
        out.append({"p": _frac(cells[0]), "vals": vals})
    return out


func _frac(s: String) -> float:
    if "/" in s:
        var parts := s.split("/")
        return float(parts[0]) / float(parts[1])
    return float(s)


func _frac_any(x) -> float:
    if typeof(x) == TYPE_STRING:
        return _frac(x)
    return float(x)


func _make_ship(path: String, pos: Vector2, facing: float) -> Dictionary:
    var data := _load_json(path)
    var ammo := {}
    var total_launchers := 0
    var magazine := 0
    var shot_size := 4
    var first := true
    for mname in data.get("mounts", {}).keys():
        var m: Dictionary = data["mounts"][mname]
        var launchers := int(m.get("missile_launchers", m.get("missile_box_launchers", 0)))
        var dots := 12
        if m.has("magazine") and m["magazine"].has("dots"):
            dots = int(m["magazine"]["dots"])
        if m.has("magazine") and m["magazine"].has("missile_size") and first:
            shot_size = int(m["magazine"]["missile_size"])
        first = false
        ammo[mname] = dots
        total_launchers += launchers
        magazine += launchers * dots
    var top_thrust := 1
    var track = data.get("movement", {}).get("max_thrust_track", [1])
    if track.size() > 0:
        top_thrust = int(track[0])
    var cm_count := 100
    var totals: Dictionary = data.get("magazines_total", {})
    if totals.has("countermissiles"):
        cm_count = int(totals["countermissiles"])
    var ship := {
        "intel": 0,
        "cm_magazine": cm_count,
        "name": data.get("name", path.get_file()),
        "data": data,
        "hull": int(data.get("hull_boxes", 100)),
        "hull_max": int(data.get("hull_boxes", 100)),
        "max_accel": top_thrust * 0.05,        # HOUSE: hexes per second squared
        "max_speed": top_thrust * 0.5,         # HOUSE: hexes per second
        "pos": pos,
        "vel": Vector2.ZERO,
        "facing": facing,
        "plan_facing": facing,
        "plan_thrust": 0.0,
        "magazine": magazine,
        "total_launchers": total_launchers,
        "missile_size": shot_size,
        "alive": true,
        "grid": _load_hit_grid(data),
        "launchers_lost": 0,
    }
    return ship


func _load_hit_grid(data: Dictionary) -> Array:
    var hl: Dictionary = data.get("hit_location", {})
    var fname: String = str(hl.get("file", ""))
    if fname == "":
        return []
    var rows: Array = []
    for cells in _load_csv_rows(fname.get_file() if fname.contains("/") else "res://data/" + fname):
        var label: String = cells[0]
        var entries: Array = []
        for i in range(1, cells.size()):
            if cells[i].strip_edges() != "":
                entries.append(cells[i].strip_edges())
        rows.append({"label": label, "cells": entries})
    return rows


func _roll_location(ship: Dictionary) -> String:
    # 2d10 picks a row of the ship's hit location table, then a random box in that row.
    var grid: Array = ship["grid"]
    if grid.is_empty():
        return "hull"
    var roll := randi_range(1, 10) + randi_range(1, 10)
    for row in grid:
        var bounds: PackedStringArray = str(row["label"]).split("-")
        var lo := int(bounds[0])
        var hi := lo if bounds.size() == 1 else int(bounds[1])
        if roll >= lo and roll <= hi:
            var cells: Array = row["cells"]
            if cells.is_empty():
                return ""
            return str(cells[randi() % cells.size()])
    return "hull"


# ---------- player input ----------

func _on_thrust_changed(v: float) -> void:
    if state == "plan":
        player["plan_thrust"] = v / 100.0


func _on_launch() -> void:
    if state != "plan" or not player["alive"]:
        return
    _queue_add({"t": time_slider.value, "kind": "salvo", "n": int(launch_spin.value), "probe": probe_check.button_pressed})


func _on_time_changed(_v: float) -> void:
    _update_status()
    queue_redraw()


func _select_next() -> void:
    # Cycle through enemy salvos heading for you, soonest arrival first.
    var incoming: Array = []
    for m in missiles:
        if not m["dead"] and m["owner"] == ai["name"]:
            incoming.append(m)
    if incoming.is_empty():
        _log("No incoming salvos.")
        return
    incoming.sort_custom(func(a, b) -> bool: return a["pos"].distance_to(player["pos"]) < b["pos"].distance_to(player["pos"]))
    var idx := 0
    for i in range(incoming.size()):
        if incoming[i]["id"] == selected_id:
            idx = (i + 1) % incoming.size()
    selected_id = incoming[idx]["id"]
    _log("Selected incoming salvo #%d." % selected_id)
    _update_status()
    queue_redraw()


func _on_clear_queue() -> void:
    queue = []
    _log("Queue cleared.")
    _update_status()
    queue_redraw()


func _queue_add(item: Dictionary) -> void:
    queue.append(item)
    var what := "salvo of %d" % int(item["n"]) if item["kind"] == "salvo" else "%d countermissiles" % int(item["n"])
    _log("Queued %s at %.1f s into the turn." % [what, float(item["t"])])
    _update_status()
    queue_redraw()


func _on_launch_cm() -> void:
    if state != "plan" or not player["alive"]:
        return
    var salvo: Dictionary = _find_salvo(selected_id)
    if salvo.is_empty():
        _log("Select an incoming missile first (click its dot).")
        return
    _queue_add({"t": time_slider.value, "kind": "cm", "salvo_id": selected_id, "n": int(cm_spin.value)})


func _on_commit() -> void:
    if state != "plan":
        return
    state = "exec"
    cycle_t = 0.0
    _ai_plan()
    _update_status()


func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.pressed:
        if event.button_index == MOUSE_BUTTON_WHEEL_UP:
            zoom = minf(ZOOM_MAX, zoom * 1.15)
            queue_redraw()
            accept_event()
            return
        if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            zoom = maxf(ZOOM_MIN, zoom / 1.15)
            queue_redraw()
            accept_event()
            return
    if state != "plan" or not player["alive"]:
        return
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        var d: Vector2 = event.position - last_player_screen
        if d.length() > WHEEL_R + 25.0 or d.length() < 10.0:
            for m in missiles:
                if m["dead"]:
                    continue
                var ms: Vector2 = last_mid_screen + (m["pos"] - last_mid_world) * last_px
                if ms.distance_to(event.position) < 20.0:
                    selected_id = m["id"]
                    _log("Selected salvo #%d (%d missiles, owner %s)." % [m["id"], m["n"], m["owner"]])
                    accept_event()
                    queue_redraw()
                    return
        if d.length() > 10.0 and d.length() < WHEEL_R + 25.0:
            # Any point on the wheel: snap to whole degrees.
            var deg := roundi(rad_to_deg(d.angle()))
            player["plan_facing"] = deg_to_rad(float(deg))
            _log("Heading planned: %d deg." % deg)
            accept_event()
            queue_redraw()


# ---------- simulation ----------

func _process(delta: float) -> void:
    if state == "exec":
        var remaining := delta * TIME_SCALE
        while remaining > 0.0 and state == "exec":
            var dt := minf(SIM_STEP, remaining)
            _step(dt)
            remaining -= dt
    _update_status()
    queue_redraw()


func _step(dt: float) -> void:
    cycle_t += dt
    _run_queue()
    for s in [player, ai]:
        if s["alive"]:
            _step_ship(s, dt)
    _ai_respond()
    _step_cms(dt)
    _step_missiles(dt)
    for s in [player, ai]:
        if s["alive"] and s["hull"] <= 0:
            s["alive"] = false
            _log("[color=red]%s is destroyed.[/color]" % s["name"])
    if not player["alive"] or not ai["alive"]:
        _end_game()
        return
    if cycle_t >= CYCLE_SECONDS:
        _finish_cycle()


func _run_queue() -> void:
    var due: Array = []
    var rest: Array = []
    for q in queue:
        if float(q["t"]) <= cycle_t:
            due.append(q)
        else:
            rest.append(q)
    queue = rest
    for q in due:
        if q["kind"] == "salvo":
            _launch(player, ai, int(q["n"]), bool(q["probe"]))
        else:
            var salvo: Dictionary = _find_salvo(int(q["salvo_id"]))
            if salvo.is_empty():
                _log("Countermissile launch missed: that salvo has already landed or been destroyed.")
            else:
                _launch_cm(player, salvo, int(q["n"]))


func _step_ship(s: Dictionary, dt: float) -> void:
    # Turn rate falls as speed rises: changing course at speed takes longer.
    var speed: float = s["vel"].length()
    var turn_rate: float = deg_to_rad(BASE_TURN_DEG) / (1.0 + speed / SPEED_KNEE)
    var diff: float = wrapf(s["plan_facing"] - s["facing"], -PI, PI)
    var step_turn: float = turn_rate * dt
    s["facing"] = wrapf(s["facing"] + clampf(diff, -step_turn, step_turn), -PI, PI)
    # Thrust acts along the facing. Reversing means turning around first.
    var accel: Vector2 = Vector2.from_angle(s["facing"]) * (s["max_accel"] * s["plan_thrust"])
    s["vel"] += accel * dt
    if s["vel"].length() > s["max_speed"]:
        s["vel"] = s["vel"].normalized() * s["max_speed"]
    s["pos"] += s["vel"] * dt


func _step_missiles(dt: float) -> void:
    var keep: Array = []
    for m in missiles:
        if m["dead"]:
            continue
        var target: Dictionary = m["target"]
        if not target["alive"]:
            continue
        var dist: float = m["pos"].distance_to(target["pos"])
        if dist < 0.6:
            _resolve_salvo(m)
            continue
        # Lead the target: aim where it will be when the missile arrives.
        var t_go := dist / MISSILE_SPEED
        var aim: Vector2 = target["pos"] + target["vel"] * t_go
        m["vel"] = (aim - m["pos"]).normalized() * MISSILE_SPEED
        m["pos"] += m["vel"] * dt
        keep.append(m)
    missiles = keep


func _finish_cycle() -> void:
    state = "plan"
    ai_cooldown = maxf(0.0, ai_cooldown - CYCLE_SECONDS)
    turn += 1
    _log("[b]Turn %d: planning.[/b] Range %d." % [turn, _range()])


func _end_game() -> void:
    state = "over"
    commit_btn.disabled = true
    launch_btn.disabled = true
    if player["alive"]:
        _log("[color=green]Victory. Your Falcon holds the field.[/color]")
    else:
        _log("[color=red]Defeat. Your Falcon is lost.[/color]")


# ---------- countermissiles ----------

func _find_salvo(id: int) -> Dictionary:
    if id < 0:
        return {}
    for m in missiles:
        if m["id"] == id and not m["dead"]:
            return m
    return {}


func _launch_cm(shooter: Dictionary, salvo: Dictionary, n: int) -> void:
    if n <= 0 or shooter["cm_magazine"] < n:
        _log("%s: no countermissiles to launch." % shooter["name"])
        return
    shooter["cm_magazine"] -= n
    cms.append({
        "pos": shooter["pos"],
        "vel": Vector2.ZERO,
        "n": n,
        "salvo_id": salvo["id"],
        "owner": shooter["name"],
        "alive": true,
    })
    _log("%s launches %d countermissiles against salvo #%d." % [shooter["name"], n, salvo["id"]])


func _step_cms(dt: float) -> void:
    var keep: Array = []
    for cm in cms:
        if not cm["alive"]:
            continue
        var salvo: Dictionary = _find_salvo(cm["salvo_id"])
        if salvo.is_empty():
            continue
        var dist: float = cm["pos"].distance_to(salvo["pos"])
        if dist <= CM_INTERCEPT:
            # Each countermissile is one probable kill, resolved on the active defense table.
            var kills := _active_kills(int(salvo["n"]), float(cm["n"]), int(salvo["mql"]) + randi_range(1, 10))
            salvo["n"] = int(salvo["n"]) - kills
            _log("Countermissiles (%s) destroy %d missiles of salvo #%d; %d remain." % [
                cm["owner"], kills, salvo["id"], salvo["n"]])
            if int(salvo["n"]) <= 0:
                salvo["dead"] = true
                _log("Salvo #%d is destroyed before impact." % salvo["id"])
            continue
        cm["vel"] = (salvo["pos"] - cm["pos"]).normalized() * CM_SPEED
        cm["pos"] += cm["vel"] * dt
        keep.append(cm)
    cms = keep


func _ai_respond() -> void:
    # HOUSE: the AI answers each player salvo that gets within 40 hexes, once, with half its missiles.
    for m in missiles:
        if m["dead"] or m["owner"] != player["name"] or m["ai_responded"]:
            continue
        if m["pos"].distance_to(ai["pos"]) <= 40.0:
            m["ai_responded"] = true
            var n := maxi(1, int(float(m["n"]) / 2.0))
            if ai["cm_magazine"] >= n:
                _launch_cm(ai, m, n)


# ---------- AI ----------

func _ai_plan() -> void:
    ai["plan_facing"] = (player["pos"] - ai["pos"]).angle()
    ai["plan_thrust"] = 1.0
    if ai_cooldown <= 0.0 and ai["alive"] and _range() <= 90 and ai["magazine"] >= 10:
        _launch(ai, player, 10)
        ai_cooldown = AI_COOLDOWN


# ---------- combat ----------

func _range() -> int:
    return int(round(player["pos"].distance_to(ai["pos"])))


func _band_for(ship: Dictionary, r: int) -> Dictionary:
    for band in ship["data"].get("range_bands", []):
        if r >= int(band["min"]) and r <= int(band["max"]):
            return band
    return {}


func _launch_mql(shooter: Dictionary, r: int) -> int:
    # The book's bands stop at 28. HOUSE: beyond that, MQL worsens by 1 per 16 hexes.
    var base_r := mini(r, NEAR_RANGE)
    var band := _band_for(shooter, base_r)
    if band.is_empty():
        return 99
    var mql := int(band["base_mql"])
    if r > NEAR_RANGE:
        mql += int(float(r - NEAR_RANGE) / 16.0)
    return mql


func _launch(shooter: Dictionary, target: Dictionary, n_req: int, probe: bool = false) -> void:
    # Launchers destroyed by hits can't fire, so they cap the salvo.
    var cap: int = int(shooter["total_launchers"]) - int(shooter["launchers_lost"])
    var n: int = mini(n_req, maxi(0, cap))
    if n <= 0 or shooter["magazine"] < n:
        _log("%s: no missiles to launch." % shooter["name"])
        return
    var r := int(round(shooter["pos"].distance_to(target["pos"])))
    if probe and float(r) > SENSOR_RANGE:
        _log("Probe refused: target is outside sensor range (%d hexes)." % int(SENSOR_RANGE))
        return
    var mql := maxi(1, _launch_mql(shooter, r) - int(shooter["intel"]))
    shooter["magazine"] -= n
    var dir: Vector2 = (target["pos"] - shooter["pos"]).normalized()
    var salvo := {
        "id": next_id,
        "pos": shooter["pos"],
        "vel": dir * MISSILE_SPEED + shooter["vel"],
        "n": n,
        "mql": mql,
        "size": shooter["missile_size"],
        "target": target,
        "shooter": shooter,
        "owner": shooter["name"],
        "launch_r": r,
        "probe": probe,
        "dead": false,
        "ai_responded": false,
    }
    next_id += 1
    missiles.append(salvo)
    var tag := " (probe)" if probe else ""
    var intel_note := " (intel -%d)" % int(shooter["intel"]) if int(shooter["intel"]) > 0 else ""
    _log("%s launches %d missiles%s at range %d, MQL %d%s." % [shooter["name"], n, tag, r, mql, intel_note])


func _estimate(shooter: Dictionary, target: Dictionary, n: int) -> Dictionary:
    # Planning aid: the expected result using a median (5) for the d10 roll.
    var r := int(round(shooter["pos"].distance_to(target["pos"])))
    var mql := maxi(1, _launch_mql(shooter, r) - int(shooter["intel"]))
    var left := n
    left -= _ecm_kills(left, mql + _ecm_of(target))
    left -= _active_kills(left, _sum_track(target, "cm_track"), mql + 5)
    left -= _active_kills(left, _sum_track(target, "pd_track"), mql + 5)
    return {"range": r, "mql": mql, "hits": maxi(0, left), "boxes": maxi(0, left) * maxi(1, ceili(int(shooter["missile_size"]) / 4.0))}


func _resolve_salvo(m: Dictionary) -> void:
    var target: Dictionary = m["target"]
    var n: int = m["n"]
    var mql: int = m["mql"]
    var ecm := _ecm_kills(n, mql + _ecm_of(target))
    n -= ecm
    var cm := _active_kills(n, _sum_track(target, "cm_track"), mql + randi_range(1, 10))
    n -= cm
    var pd := _active_kills(n, _sum_track(target, "pd_track"), mql + randi_range(1, 10))
    n -= pd
    var hits := maxi(0, n)
    var boxes := 0
    var core_hits := 0
    var weapon_hits := 0
    var mag_hits := 0
    var per_hit := maxi(1, ceili(int(m["size"]) / 4.0))
    for i in range(hits):
        var loc := _roll_location(target)
        if loc in ["SI", "brg", "com", "lif", "CIC", "hyp", "flg"]:
            # Core: double damage, and the box is lost.
            core_hits += 1
            boxes += per_hit * 2
        elif loc in ["M", "L", "G", "MB"]:
            weapon_hits += 1
            target["launchers_lost"] += 1
            boxes += per_hit
        elif loc == "mag":
            mag_hits += 1
            target["magazine"] = maxi(0, int(target["magazine"]) - 4)
            boxes += per_hit
        else:
            boxes += per_hit
    target["hull"] -= boxes
    _log("Impact on %s: %d missiles. ECM %d, CM %d, PD %d. %d hit: %d core, %d weapon, %d magazine. %d hull boxes." % [
        target["name"], m["n"], ecm, cm, pd, hits, core_hits, weapon_hits, mag_hits, boxes])
    if m["probe"]:
        var shooter: Dictionary = m["shooter"]
        shooter["intel"] = mini(INTEL_CAP, int(shooter["intel"]) + 1)
        _log("[color=cyan]Probe data: enemy ECM stopped %d, countermissiles %d, point defense %d. Intel level now %d (-1 MQL on future salvos).[/color]" % [
            ecm, cm, pd, shooter["intel"]])
    m["dead"] = true


func _ecm_of(ship: Dictionary) -> int:
    var track = ship["data"].get("defenses_ship", {}).get("ecm_track", [0])
    return int(track[0]) if track.size() > 0 else 0


func _sum_track(ship: Dictionary, key: String) -> float:
    var total := 0.0
    for mname in ship["data"].get("mounts", {}).keys():
        var track = ship["data"]["mounts"][mname].get(key, [])
        for x in track:
            total += _frac_any(x)
    return total


func _ecm_kills(missiles_n: int, quality: int) -> int:
    if missiles_n <= 0 or ecm_rows.is_empty():
        return 0
    var best = ecm_rows[0]
    for row in ecm_rows:
        if abs(row["n"] - missiles_n) < abs(best["n"] - missiles_n):
            best = row
    var q := clampi(quality, 1, 25)
    return mini(missiles_n, best["vals"][q - 1])


func _active_kills(missiles_n: int, probable: float, quality: int) -> int:
    if missiles_n <= 0 or probable <= 0.0 or active_rows.is_empty():
        return 0
    var best = active_rows[0]
    for row in active_rows:
        if abs(row["p"] - probable) < abs(best["p"] - probable):
            best = row
    var q := clampi(quality, 1, 19)
    return mini(missiles_n, best["vals"][q - 1])


# ---------- display ----------

func _update_status() -> void:
    var sel: Dictionary = _find_salvo(selected_id)
    var incoming_txt := ""
    for m in missiles:
        if not m["dead"] and m["owner"] == ai["name"]:
            var eta: float = m["pos"].distance_to(player["pos"]) / MISSILE_SPEED
            incoming_txt += "  #%d: %d (%.0f s)" % [m["id"], m["n"], eta]
    if not sel.is_empty():
        selected_label.text = "Selected #%d: %d missiles.%s" % [sel["id"], sel["n"], ("  Incoming:" + incoming_txt) if incoming_txt != "" else ""]
    else:
        selected_label.text = "Click a dot or use Select next." + (("  Incoming:" + incoming_txt) if incoming_txt != "" else "")
    time_label.text = "t+%.1f s" % time_slider.value
    if state == "plan" and player["alive"] and ai["alive"]:
        var e := _estimate(player, ai, int(launch_spin.value))
        estimate_label.text = "Salvo of %d at range %d: MQL %d. Expected to land about %d missiles (%d hull boxes)." % [
            int(launch_spin.value), e["range"], e["mql"], e["hits"], e["boxes"]]
    var txt := "%s   Range %d   Speed %.2f hex/s   Your hull %d/%d   Enemy hull %d/%d   Magazine %d   CMs %d   Intel %d" % [
        state.to_upper(), _range(), player["vel"].length(), player["hull"], player["hull_max"],
        ai["hull"], ai["hull_max"], player["magazine"], player["cm_magazine"], player["intel"]]
    if state == "exec":
        txt += "   Cycle %.1f/%.0f s" % [cycle_t, CYCLE_SECONDS]
    status_label.text = txt
    commit_btn.disabled = state != "plan"
    launch_btn.disabled = state != "plan"


func _log(msg: String) -> void:
    log_box.append_text(msg + "\n")
    var plain := RegEx.new()
    plain.compile("\\[[^\\]]*\\]")
    banner += plain.sub(msg, "", true) + "\n"
    var lines := banner.split("\n")
    if lines.size() > 8:
        banner = "\n".join(lines.slice(lines.size() - 8))


func _draw() -> void:
    var map_h: float = size.y - PANEL_H
    var mid_world: Vector2 = (player["pos"] + ai["pos"]) * 0.5
    var span: float = maxf(60.0, player["pos"].distance_to(ai["pos"]) * 1.4)
    var px: float = minf(size.x, map_h) * 0.8 / span * zoom
    var mid_screen := Vector2(size.x * 0.5, map_h * 0.5)
    var font := ThemeDB.fallback_font

    last_px = px
    last_mid_world = mid_world
    last_mid_screen = mid_screen
    if px >= HEX_GRID_MIN_PX * 0.5:
        _draw_hex_grid(mid_world, mid_screen, px, map_h)

    var p_screen: Vector2 = mid_screen + (player["pos"] - mid_world) * px
    var a_screen: Vector2 = mid_screen + (ai["pos"] - mid_world) * px
    last_player_screen = p_screen

    # Range rings around the enemy: where a salvo is accurate.
    _draw_range_ring(ai, 28.0, Color(0.3, 1.0, 0.3), "28: book band limit", a_screen, mid_world, mid_screen, px, font)
    _draw_range_ring(ai, 56.0, Color(1.0, 0.9, 0.3), "56", a_screen, mid_world, mid_screen, px, font)
    _draw_range_ring(ai, 90.0, Color(1.0, 0.4, 0.3), "90: AI fires", a_screen, mid_world, mid_screen, px, font)

    draw_line(p_screen, a_screen, Color(0.3, 0.3, 0.3), 1.0)

    var y := 20.0
    for line in banner.split("\n"):
        if line.strip_edges() != "":
            draw_string(font, Vector2(12, y), line, HORIZONTAL_ALIGNMENT_LEFT, size.x - 24, 13, Color(1, 1, 0.8))
            y += 17.0

    for cm in cms:
        var cs: Vector2 = mid_screen + (cm["pos"] - mid_world) * px
        draw_circle(cs, 2.0, Color(0.5, 0.8, 1.0))

    for m in missiles:
        if m["dead"]:
            continue
        var ms: Vector2 = mid_screen + (m["pos"] - mid_world) * px
        if m["id"] == selected_id:
            draw_arc(ms, 9.0, 0.0, TAU, 24, Color(1, 1, 1), 1.5)
        var tgt: Dictionary = m["target"]
        var d: float = m["pos"].distance_to(tgt["pos"])
        var col := Color(0.3, 1.0, 0.3) if d <= 28.0 else (Color(1.0, 0.9, 0.3) if d <= 56.0 else Color(1.0, 0.4, 0.3))
        draw_circle(ms, 3.0, col)
        var eta: float = d / MISSILE_SPEED
        draw_string(font, ms + Vector2(6, -6), "#%d  %d missiles, %d hexes, %.0f s" % [m["id"], m["n"], int(round(d)), eta], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col)

    _draw_ship(player, p_screen, Color(0.3, 0.8, 1.0), font)
    _draw_ship(ai, a_screen, Color(1.0, 0.5, 0.3), font)

    if state == "plan" and player["alive"]:
        _draw_wheel(p_screen, font)
        _draw_ghosts(mid_world, mid_screen, px, font)


func _draw_range_ring(s: Dictionary, radius: float, col: Color, label: String, _a: Vector2, mid_world: Vector2, mid_screen: Vector2, px: float, font: Font) -> void:
    var c: Vector2 = mid_screen + (s["pos"] - mid_world) * px
    draw_arc(c, radius * px, 0.0, TAU, 96, Color(col.r, col.g, col.b, 0.5), 1.5)
    if label != "":
        draw_string(font, c + Vector2(0, -radius * px - 4), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col)


func _draw_hex_grid(mid_world: Vector2, mid_screen: Vector2, px: float, map_h: float) -> void:
    # Hex cells of 1 hex across centre-to-centre, drawn only when zoomed in enough.
    var half_w: float = (size.x * 0.5) / px + 2.0
    var half_h: float = (map_h * 0.5) / px + 2.0
    var root3 := sqrt(3.0)
    var rr := 1.0 / root3
    var col := Color(0.25, 0.25, 0.3, 0.8)
    var jmin := int(floor((mid_world.y - half_h) / (root3 * 0.5))) - 1
    var jmax := int(ceil((mid_world.y + half_h) / (root3 * 0.5))) + 1
    for j in range(jmin, jmax + 1):
        var y: float = j * root3 * 0.5
        var shift: float = 0.5 * float(j)
        var imin := int(floor(mid_world.x - half_w - shift)) - 1
        var imax := int(ceil(mid_world.x + half_w - shift)) + 1
        for i in range(imin, imax + 1):
            var cx: float = i + 0.5 * j
            if absf(cx - mid_world.x) > half_w + 1.0 or absf(y - mid_world.y) > half_h + 1.0:
                continue
            var centre := Vector2(cx, y)
            var pts := PackedVector2Array()
            for k in range(7):
                var ang := deg_to_rad(30.0 + 60.0 * (k % 6))
                var vtx: Vector2 = centre + Vector2(cos(ang), sin(ang)) * rr
                pts.append(mid_screen + (vtx - mid_world) * px)
            draw_polyline(pts, col, 1.0)


func _predict(t: float) -> Dictionary:
    var pc: Dictionary = player.duplicate(true)
    var ac: Dictionary = ai.duplicate(true)
    var n := maxi(1, int(t * 10.0))
    var dt := t / float(n)
    for i in range(n):
        _step_ship(pc, dt)
        _step_ship(ac, dt)
    var shots: Array = []
    for m in missiles:
        if not m["dead"]:
            shots.append(m["pos"] + m["vel"] * t)
    return {"player": pc["pos"], "ai": ac["pos"], "missiles": shots}


func _draw_ghosts(mid_world: Vector2, mid_screen: Vector2, px: float, font: Font) -> void:
    var t := time_slider.value
    var pred := _predict(t)
    var pp: Vector2 = mid_screen + (pred["player"] - mid_world) * px
    var ap: Vector2 = mid_screen + (pred["ai"] - mid_world) * px
    draw_circle(pp, 8.0, Color(0.3, 0.8, 1.0, 0.35))
    draw_circle(ap, 8.0, Color(1.0, 0.5, 0.3, 0.35))
    for sp in pred["missiles"]:
        draw_circle(mid_screen + (sp - mid_world) * px, 2.5, Color(1, 0.9, 0.2, 0.35))
    draw_string(font, pp + Vector2(12, -10), "SIMULATED t+%.1f s (not happening yet)" % t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.6))


func _draw_wheel(sc: Vector2, font: Font) -> void:
    draw_arc(sc, WHEEL_R, 0.0, TAU, 64, Color(0.4, 0.4, 0.4), 1.0)
    for deg in range(0, 360, 10):
        var a: float = deg_to_rad(float(deg))
        var is_major: bool = deg % 30 == 0
        var inner: Vector2 = sc + Vector2.from_angle(a) * (WHEEL_R - (6.0 if is_major else 3.0))
        draw_line(inner, sc + Vector2.from_angle(a) * WHEEL_R, Color(0.6, 0.6, 0.6), 1.0)
        if is_major:
            var lbl: Vector2 = sc + Vector2.from_angle(a) * (WHEEL_R + 14.0)
            draw_string(font, lbl + Vector2(-10, 4), "%d" % deg, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.8, 0.8, 0.8))
    var plan_deg := int(round(rad_to_deg(player["plan_facing"])))
    var plan_pt: Vector2 = sc + Vector2.from_angle(player["plan_facing"]) * WHEEL_R
    draw_circle(plan_pt, 5.0, Color(1, 0.9, 0.2))
    draw_string(font, sc + Vector2(-30, WHEEL_R + 30), "planned %d" % plan_deg, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 0.9, 0.2))
    # current facing (solid) and planned facing (yellow)
    draw_line(sc, sc + Vector2.from_angle(player["facing"]) * WHEEL_R, Color(0.3, 0.8, 1.0), 2.0)
    draw_line(sc, sc + Vector2.from_angle(player["plan_facing"]) * (WHEEL_R - 8.0), Color(1, 0.9, 0.2), 2.0)


func _draw_ship(s: Dictionary, sc: Vector2, col: Color, font: Font) -> void:
    if not s["alive"]:
        draw_circle(sc, 8.0, Color(0.3, 0.3, 0.3))
        draw_string(font, sc + Vector2(12, 4), "%s (destroyed)" % s["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.6, 0.6, 0.6))
        return
    draw_circle(sc, 8.0, col)
    draw_line(sc, sc + Vector2.from_angle(s["facing"]) * 18.0, col, 2.0)
    draw_string(font, sc + Vector2(12, 4), s["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col)
