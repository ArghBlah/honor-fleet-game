# Build 280: SITS Flagship Signals — coordinated fleet-wide maneuvers from the flagship:
# Turn Together, Fleet Broadside, Synchronized Broadside Wedge Rolls, and Emergency Disengage.
class_name FlagshipSignals
extends RefCounted

const SIGNAL_ORDER := [
	"turn_together",
	"drift_pivot",
	"fleet_broadside",
	"sync_roll_port",
	"sync_roll_stbd",
	"sync_roll_level",
	"emergency_disengage",
]

const SIGNAL_DEFS := {
	"turn_together": {
		"label": "Signal: Turn Together (Flagship Heading)",
		"icon": "broadside",
		"desc": "All signaled ships match the flagship's planned heading simultaneously.",
	},
	"drift_pivot": {
		"label": "Signal: Drift & Pivot Together (Hold Vector)",
		"icon": "broadside",
		"desc": "All signaled ships cut forward thrust to coast on their current velocity vector and pivot in place onto the flagship's planned heading without changing formation positions. Impeller wedges and sidewalls stay active for wedge rolls.",
	},
	"fleet_broadside": {
		"label": "Signal: Fleet Broadside on Target",
		"icon": "broadside",
		"desc": "Entire signaled wall turns onto optimal broadside bearing and coasts together.",
	},
	"sync_roll_port": {
		"label": "Signal: Synchronized Wedge Roll — Port (-10% roll time)",
		"icon": "wedge_port",
		"desc": "All signaled ships roll their impeller wedges over the port broadside in unison.",
	},
	"sync_roll_stbd": {
		"label": "Signal: Synchronized Wedge Roll — Starboard (-10% roll time)",
		"icon": "wedge_starboard",
		"desc": "All signaled ships roll their impeller wedges over the starboard broadside in unison.",
	},
	"sync_roll_level": {
		"label": "Signal: Synchronized Wedge Roll — Level (-10% roll time)",
		"icon": "wedge_level",
		"desc": "All signaled ships level their wedges to restore both sidewalls in unison.",
	},
	"emergency_disengage": {
		"label": "Signal: Emergency Disengage (Full Thrust Away + Heavy CM)",
		"icon": "silent",
		"desc": "Break off at full thrust directly away from the hostile centroid, Cautious auto-wedge & Heavy CM.",
	},
}


static func signal_recipients(g: Control) -> Array:
	var post: Array = g._posture_ships()
	var alive_sel: Array = []
	for s_item in post:
		var sh: Dictionary = s_item
		if bool(sh.get("alive", false)):
			alive_sel.append(sh)
	if alive_sel.size() >= 2:
		return alive_sel
	var all_alive: Array = []
	for f_item in (g.friendlies as Array):
		var fh: Dictionary = f_item
		if bool(fh.get("alive", false)):
			all_alive.append(fh)
	return all_alive


static func _flagship_of(g: Control, recipients: Array) -> Dictionary:
	var act: Dictionary = g._active_friendly()
	if not act.is_empty() and bool(act.get("alive", false)):
		return act
	return recipients[0] if not recipients.is_empty() else {}


static func execute_signal(g: Control, signal_id: String) -> bool:
	if g == null or str(g.state) != "plan" or bool(g.replay_mode):
		return false
	var ships: Array = signal_recipients(g)
	if ships.is_empty():
		return false
	var flag: Dictionary = _flagship_of(g, ships)
	var flag_name: String = str(flag.get("name", "Flagship"))
	var scope_lbl: String = "%d ships" % ships.size()

	if signal_id == "turn_together":
		var hdg: float = float(flag.get("plan_facing", flag.get("facing", 0.0)))
		var deg_i: int = int(round(rad_to_deg(wrapf(hdg, -PI, PI))))
		var updated_forms: Dictionary = {}
		for sh_item in ships:
			var sh: Dictionary = sh_item
			sh["plan_facing"] = hdg
			sh["waypoints"] = []
			sh.erase("dest")
			sh.erase("dest_has_facing")
			sh.erase("dest_facing")
			sh["standing_order"] = "none"
			var fid: int = int(sh.get("formation_id", 0))
			if fid > 0 and not updated_forms.has(fid) and (g.formations as Dictionary).has(fid):
				var form: Dictionary = g.formations[fid]
				var anc: Dictionary = form.get("anchor", {}) as Dictionary
				if not anc.is_empty():
					anc["plan_facing"] = hdg
					anc["waypoints"] = []
					anc.erase("dest")
					anc.erase("dest_has_facing")
					anc.erase("dest_facing")
				updated_forms[fid] = true
		g._log("[color=#70f0ff]FLAGSHIP SIGNAL (%s -> %s): TURN TOGETHER onto heading %d deg.[/color]" % [flag_name, scope_lbl, deg_i])
		g._record_event("flagship_signal", {"signal": signal_id, "flagship": flag_name, "count": ships.size(), "heading_deg": deg_i})
		return true

	if signal_id == "drift_pivot":
		var hdg_d: float = float(flag.get("plan_facing", flag.get("facing", 0.0)))
		var deg_d: int = int(round(rad_to_deg(wrapf(hdg_d, -PI, PI))))
		var updated_d: Dictionary = {}
		for sh_item in ships:
			var sh: Dictionary = sh_item
			sh["plan_facing"] = hdg_d
			if float(sh.get("plan_thrust", 0.0)) > 0.01:
				sh["pre_coast_thrust"] = float(sh["plan_thrust"])
			sh["coast"] = true
			sh["waypoints"] = []
			sh.erase("dest")
			sh.erase("dest_has_facing")
			sh.erase("dest_facing")
			sh["standing_order"] = "none"
			var fid: int = int(sh.get("formation_id", 0))
			if fid > 0 and not updated_d.has(fid) and (g.formations as Dictionary).has(fid):
				var form: Dictionary = g.formations[fid]
				var anc: Dictionary = form.get("anchor", {}) as Dictionary
				if not anc.is_empty():
					anc["plan_facing"] = hdg_d
					if float(anc.get("plan_thrust", 0.0)) > 0.01:
						anc["pre_coast_thrust"] = float(anc["plan_thrust"])
					anc["coast"] = true
					anc["waypoints"] = []
					anc.erase("dest")
					anc.erase("dest_has_facing")
					anc.erase("dest_facing")
				updated_d[fid] = true
		g._log("[color=#70f0ff]FLAGSHIP SIGNAL (%s -> %s): DRIFT & PIVOT TOGETHER onto heading %d deg (holding vector, wedges active).[/color]" % [flag_name, scope_lbl, deg_d])
		g._record_event("flagship_signal", {"signal": signal_id, "flagship": flag_name, "count": ships.size(), "heading_deg": deg_d})
		return true

	if signal_id == "fleet_broadside":
		if not g._any_alive(g.hostiles):
			return false
		var aim_tgt: Dictionary = g._target_of(flag)
		if aim_tgt.is_empty():
			aim_tgt = g._nearest_enemy(flag, false, true)
		if aim_tgt.is_empty():
			return false
		var pick: Dictionary = g._best_broadside_heading(flag, aim_tgt)
		var hdg_b: float = float(pick.get("heading", float(flag.get("facing", 0.0))))
		var deg_b: int = int(round(rad_to_deg(wrapf(hdg_b, -PI, PI))))
		var updated_f: Dictionary = {}
		for sh_item in ships:
			var sh: Dictionary = sh_item
			sh["plan_facing"] = hdg_b
			if float(sh.get("plan_thrust", 0.0)) > 0.01:
				sh["pre_coast_thrust"] = float(sh["plan_thrust"])
			sh["coast"] = true
			sh["waypoints"] = []
			sh.erase("dest")
			sh.erase("dest_has_facing")
			sh.erase("dest_facing")
			sh["standing_order"] = "none"
			var fid: int = int(sh.get("formation_id", 0))
			if fid > 0 and not updated_f.has(fid) and (g.formations as Dictionary).has(fid):
				var form: Dictionary = g.formations[fid]
				var anc: Dictionary = form.get("anchor", {}) as Dictionary
				if not anc.is_empty():
					anc["plan_facing"] = hdg_b
					anc["coast"] = true
					anc["waypoints"] = []
					anc.erase("dest")
					anc.erase("dest_has_facing")
					anc.erase("dest_facing")
				updated_f[fid] = true
		g._log("[color=#70f0ff]FLAGSHIP SIGNAL (%s -> %s): FLEET BROADSIDE on %s (heading %d deg, coasting in unison).[/color]" % [
			flag_name, scope_lbl, g._shown_name(aim_tgt), deg_b])
		g._record_event("flagship_signal", {"signal": signal_id, "flagship": flag_name, "count": ships.size(), "target": str(aim_tgt.get("id", ""))})
		return true

	if signal_id in ["sync_roll_port", "sync_roll_stbd", "sync_roll_level"]:
		var side_str: String = "port" if signal_id == "sync_roll_port" else ("starboard" if signal_id == "sync_roll_stbd" else "")
		var rolled: int = 0
		for sh_item in ships:
			var sh: Dictionary = sh_item
			if str(sh.get("wedge_side", "")) == side_str and float(sh.get("wedge_roll_left", 0.0)) <= 0.0:
				continue
			if str(sh.get("wedge_target", "")) == side_str and float(sh.get("wedge_roll_left", 0.0)) > 0.0:
				continue
			var prev_target: String = str(sh.get("wedge_target", ""))
			g._order_wedge(sh, side_str)
			if prev_target != side_str and str(sh.get("wedge_target", "")) == side_str and float(sh.get("wedge_roll_left", 0.0)) > 0.0:
				# Flagship synchronization cadence reduces coordinated roll time by 10% (applied once per roll).
				sh["wedge_roll_left"] = maxf(0.5, float(sh["wedge_roll_left"]) * 0.90)
				rolled += 1
		var side_lbl: String = "LEVEL" if side_str == "" else side_str.to_upper()
		g._log("[color=#70f0ff]FLAGSHIP SIGNAL (%s -> %d/%d ships): SYNCHRONIZED WEDGE ROLL (%s, -10%% coordinated roll time).[/color]" % [
			flag_name, rolled, ships.size(), side_lbl])
		g._record_event("flagship_signal", {"signal": signal_id, "flagship": flag_name, "count": rolled, "side": side_str})
		return true

	if signal_id == "emergency_disengage":
		var h_sum := Vector2.ZERO
		var h_cnt := 0
		for h_item in (g.hostiles as Array):
			var hs: Dictionary = h_item
			if bool(hs.get("alive", false)):
				h_sum += Vector2(hs.get("pos", Vector2.ZERO))
				h_cnt += 1
		var threat_ctr: Vector2 = (h_sum / float(h_cnt)) if h_cnt > 0 else Vector2.ZERO
		var updated_fd: Dictionary = {}
		for sh_item in ships:
			var sh: Dictionary = sh_item
			var pos_s: Vector2 = Vector2(sh.get("pos", Vector2.ZERO))
			var away: Vector2 = pos_s - threat_ctr
			if away.length_squared() < 0.01:
				away = Vector2.LEFT
			var esc_hdg: float = away.angle()
			sh["plan_facing"] = esc_hdg
			sh["plan_thrust"] = 1.0
			sh["coast"] = false
			sh["waypoints"] = []
			sh.erase("dest")
			sh.erase("dest_has_facing")
			sh.erase("dest_facing")
			sh["standing_order"] = "none"
			sh["auto_wedge"] = "cautious"
			sh["cm_posture"] = "heavy"
			var fid: int = int(sh.get("formation_id", 0))
			if fid > 0 and not updated_fd.has(fid) and (g.formations as Dictionary).has(fid):
				var form: Dictionary = g.formations[fid]
				var anc: Dictionary = form.get("anchor", {}) as Dictionary
				if not anc.is_empty():
					anc["plan_facing"] = esc_hdg
					anc["plan_thrust"] = 1.0
					anc["coast"] = false
					anc["waypoints"] = []
					anc.erase("dest")
					anc.erase("dest_has_facing")
					anc.erase("dest_facing")
				updated_fd[fid] = true
		g._log("[color=#ffd27a]FLAGSHIP SIGNAL (%s -> %s): EMERGENCY DISENGAGE — full thrust away from enemy threat, Cautious auto-wedge & Heavy CM![/color]" % [
			flag_name, scope_lbl])
		g._record_event("flagship_signal", {"signal": signal_id, "flagship": flag_name, "count": ships.size()})
		return true

	return false
