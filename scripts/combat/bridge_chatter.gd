# Build 124: Vocal Ships / Bridge Chatter Engine (Pure Logic, Voice-Ready).
# Generates Honorverse-style naval CIC radio reports for friendly ships across 16 canonical event IDs,
# flavored by captain personality and bridge station, with per-ship/global anti-spam throttling,
# critical-event priority bypass, floating map callout lifecycle, and sanitized voice-clip cue paths.
# Zero SceneTree/Control dependencies (100% headlessly testable).
class_name BridgeChatter
extends RefCounted

const MAX_LOG_ENTRIES := 120
const MAX_ACTIVE_CALLOUTS := 6
const VOICE_ROOT := "res://audio/voices/"

const SEVERITY_RANK := {
	"order": 1,
	"combat": 2,
	"warning": 3,
	"critical": 4,
}

const CALLOUT_DURATION := {
	"order": 2.3,
	"combat": 2.6,
	"warning": 3.1,
	"critical": 3.9,
}

# Canonical event metadata: station, default severity, per-ship cooldown (s), global cooldown (s),
# and whether critical bypass lets it ignore normal rate limits.
const EVENT_SPECS := {
	"contact_new": {"station": "TAC", "severity": "combat", "ship_cd": 4.0, "global_cd": 2.5, "bypass": false},
	"contact_identified": {"station": "EWO", "severity": "combat", "ship_cd": 4.0, "global_cd": 2.5, "bypass": false},
	"salvo_incoming": {"station": "TAC", "severity": "warning", "ship_cd": 4.0, "global_cd": 2.0, "bypass": false},
	"salvo_launched": {"station": "TAC", "severity": "combat", "ship_cd": 4.5, "global_cd": 2.2, "bypass": false},
	"pods_rolled": {"station": "TAC", "severity": "combat", "ship_cd": 3.5, "global_cd": 1.8, "bypass": false},
	"pods_ignited": {"station": "TAC", "severity": "combat", "ship_cd": 3.5, "global_cd": 1.6, "bypass": false},
	"beams_fired": {"station": "TAC", "severity": "combat", "ship_cd": 5.0, "global_cd": 2.5, "bypass": false},
	"qship_unmasked": {"station": "CO", "severity": "warning", "ship_cd": 0.0, "global_cd": 0.0, "bypass": true},
	"sidewall_down": {"station": "ENG", "severity": "warning", "ship_cd": 0.5, "global_cd": 0.0, "bypass": true},
	"damage_heavy": {"station": "DC", "severity": "warning", "ship_cd": 4.5, "global_cd": 1.5, "bypass": false},
	"system_crippled": {"station": "ENG", "severity": "warning", "ship_cd": 3.5, "global_cd": 1.2, "bypass": false},
	"ammo_low": {"station": "TAC", "severity": "warning", "ship_cd": 12.0, "global_cd": 2.5, "bypass": false},
	"sensors_fouled": {"station": "EWO", "severity": "warning", "ship_cd": 6.0, "global_cd": 2.5, "bypass": false},
	"strike_colors": {"station": "CO", "severity": "critical", "ship_cd": 0.0, "global_cd": 0.0, "bypass": true},
	"abandon_ship": {"station": "CO", "severity": "critical", "ship_cd": 0.0, "global_cd": 0.0, "bypass": true},
	"enemy_destroyed": {"station": "TAC", "severity": "combat", "ship_cd": 2.5, "global_cd": 1.2, "bypass": false},
	"order_ack": {"station": "HELM", "severity": "order", "ship_cd": 2.5, "global_cd": 1.0, "bypass": false},
	"command_rally": {"station": "CO", "severity": "warning", "ship_cd": 0.0, "global_cd": 0.0, "bypass": true},
	"command_press_advantage": {"station": "CO", "severity": "combat", "ship_cd": 0.0, "global_cd": 0.0, "bypass": true},
	"command_second_wind": {"station": "CO", "severity": "order", "ship_cd": 0.0, "global_cd": 0.0, "bypass": true},
	"command_flagship_lost": {"station": "CO", "severity": "critical", "ship_cd": 0.0, "global_cd": 0.0, "bypass": true},
}

const VALID_PERSONALITIES := ["steady", "honourable", "cautious", "compassionate", "hardline", "glory"]

var entries: Array = []
var active_callouts: Array = []
var _next_id: int = 1
var _last_ship_event_t: Dictionary = {}     # "ship_id|event_id" -> game_time
var _last_global_event_t: Dictionary = {}   # "event_id" -> game_time
var _variant_cursor: int = 0


func reset() -> void:
	entries = []
	active_callouts = []
	_next_id = 1
	_last_ship_event_t = {}
	_last_global_event_t = {}
	_variant_cursor = 0


static func event_ids() -> Array[String]:
	var out: Array[String] = []
	for k in EVENT_SPECS.keys():
		out.append(str(k))
	out.sort()
	return out


static func is_valid_event(event_id: String) -> bool:
	return EVENT_SPECS.has(event_id)


static func severity_rank(sev: String) -> int:
	return int(SEVERITY_RANK.get(sev, 1))


# Strict sanitizer for future voice packs: only [a-z0-9_/], no traversal (".."), fixed res://audio/voices/ root.
static func resolve_voice_path(voice_cue_id: String, ext: String = "ogg") -> String:
	var raw := voice_cue_id.strip_edges().to_lower()
	var clean_ext := ext.strip_edges().to_lower()
	if raw == "" or (clean_ext != "ogg" and clean_ext != "wav"):
		return ""
	if raw.contains("..") or raw.begins_with("/") or raw.ends_with("/") or raw.contains("//"):
		return ""
	var out := ""
	for i in range(raw.length()):
		var ch := raw.unicode_at(i)
		var ok := (ch >= 97 and ch <= 122) or (ch >= 48 and ch <= 57) or ch == 95 or ch == 47
		if not ok:
			return ""
		out += raw.substr(i, 1)
	if out == "":
		return ""
	return VOICE_ROOT + out + "." + clean_ext


static func sanitize_text(raw: String) -> String:
	var cleaned := raw.replace("\r", " ").replace("\n", " ").replace("\t", " ")
	return cleaned.strip_edges()


static func sanitize_bbcode(raw: String) -> String:
	return sanitize_text(raw).replace("[", "[lb]")


static func _norm_personality(raw_pers: String) -> String:
	var p := raw_pers.strip_edges().to_lower()
	if p in VALID_PERSONALITIES:
		return p
	return "steady"


static func _format_bearing(deg_val: float) -> String:
	var d := int(round(fposmod(deg_val, 360.0))) % 360
	return "%03d" % d


# Emits a bridge radio transmission for a friendly ship.
# Returns the created entry Dictionary, or {} if suppressed by cooldown or invalid input.
func emit_event(event_id: String, ship: Dictionary, game_time: float, context: Dictionary = {}) -> Dictionary:
	if not EVENT_SPECS.has(event_id) or ship.is_empty():
		return {}
	if bool(ship.get("hostile", false)) or str(ship.get("side", "friendly")) == "hostile":
		return {}
	var ship_id := str(ship.get("id", ""))
	if ship_id == "":
		return {}
	var spec: Dictionary = EVENT_SPECS[event_id]
	var bypass: bool = bool(spec["bypass"]) or bool(context.get("force", false))
	var now_t: float = maxf(0.0, game_time) if is_finite(game_time) else 0.0
	var ship_key := ship_id + "|" + event_id

	if not bypass:
		var ship_cd := float(spec["ship_cd"])
		var global_cd := float(spec["global_cd"])
		if ship_cd > 0.0 and _last_ship_event_t.has(ship_key):
			if now_t - float(_last_ship_event_t[ship_key]) < ship_cd:
				return {}
		if global_cd > 0.0 and _last_global_event_t.has(event_id):
			if now_t - float(_last_global_event_t[event_id]) < global_cd:
				return {}

	_last_ship_event_t[ship_key] = now_t
	_last_global_event_t[event_id] = now_t

	var ship_name := sanitize_text(str(ship.get("name", ship_id)))
	var cap: Dictionary = ship.get("captain", {}) if typeof(ship.get("captain", {})) == TYPE_DICTIONARY else {}
	var personality := _norm_personality(str(cap.get("personality", "steady")))
	var station := str(context.get("station", spec["station"]))
	var severity := str(context.get("severity", spec["severity"]))
	if event_id == "damage_heavy" and int(context.get("hull_pct", 100)) <= 35:
		severity = "critical"

	var speaker := str(cap.get("name", ""))
	if station != "CO":
		var offs: Dictionary = ship.get("officers", {}) if typeof(ship.get("officers", {})) == TYPE_DICTIONARY else {}
		if offs.has(station) and typeof(offs[station]) == TYPE_DICTIONARY:
			var oname := sanitize_text(str((offs[station] as Dictionary).get("name", "")))
			if oname != "":
				speaker = oname
	speaker = sanitize_text(speaker)

	_variant_cursor += 1
	var ctx_in: Dictionary = context.duplicate()
	if not ctx_in.has("faction"):
		ctx_in["faction"] = str(ship.get("faction", "manticore"))
	var composed: Dictionary = _compose_line(event_id, personality, ctx_in, _variant_cursor)
	var variant_idx: int = int(composed["variant"])
	var voice_cue_id := "chatter/%s/%s/%02d" % [event_id, personality, variant_idx]
	var voice_path := resolve_voice_path(voice_cue_id)
	var dur := float(CALLOUT_DURATION.get(severity, 2.6))
	var wpos := Vector2(context.get("world_pos", ship.get("pos", Vector2.ZERO)))

	var fac_key := str(ctx_in.get("faction", "manticore")).strip_edges().to_lower()
	var entry: Dictionary = {
		"id": _next_id,
		"time": now_t,
		"ship_id": ship_id,
		"ship_name": ship_name,
		"station": station,
		"speaker": speaker,
		"personality": personality,
		"faction": fac_key,
		"variant": variant_idx,
		"event_id": event_id,
		"voice_cue_id": voice_cue_id,
		"voice_path": voice_path,
		"severity": severity,
		"short_text": str(composed["short"]),
		"full_text": str(composed["full"]),
		"world_pos": wpos,
		"age": 0.0,
		"duration": dur,
	}
	_next_id += 1

	entries.append(entry)
	if entries.size() > MAX_LOG_ENTRIES:
		entries.remove_at(0)

	_push_callout(entry)
	return entry


func _push_callout(entry: Dictionary) -> void:
	var sid := str(entry["ship_id"])
	var new_rank := severity_rank(str(entry["severity"]))
	# Replace an older lower-or-equal priority callout on the same ship so bubbles never stack on one hull.
	for i in range(active_callouts.size()):
		var existing: Dictionary = active_callouts[i]
		if str(existing["ship_id"]) == sid:
			if new_rank >= severity_rank(str(existing["severity"])):
				active_callouts[i] = entry.duplicate()
			return
	if active_callouts.size() >= MAX_ACTIVE_CALLOUTS:
		var evict_idx := -1
		var lowest_rank := new_rank + 1
		var oldest_age := -1.0
		for i in range(active_callouts.size()):
			var ex: Dictionary = active_callouts[i]
			var r := severity_rank(str(ex["severity"]))
			var a := float(ex.get("age", 0.0))
			if r < lowest_rank or (r == lowest_rank and a > oldest_age):
				lowest_rank = r
				oldest_age = a
				evict_idx = i
		if evict_idx < 0 or lowest_rank > new_rank:
			return
		active_callouts[evict_idx] = entry.duplicate()
		return
	active_callouts.append(entry.duplicate())


func step_callouts(dt: float) -> bool:
	if active_callouts.is_empty() or dt <= 0.0:
		return false
	var write := 0
	for i in range(active_callouts.size()):
		var c: Dictionary = active_callouts[i]
		var next_age := float(c.get("age", 0.0)) + dt
		c["age"] = next_age
		if next_age < float(c.get("duration", 2.6)):
			if write != i:
				active_callouts[write] = c
			write += 1
	if write < active_callouts.size():
		active_callouts.resize(write)
	return true


func recent_entries(limit: int = 40, alerts_only: bool = false) -> Array:
	var out: Array = []
	for item in entries:
		var e: Dictionary = item
		if alerts_only:
			var sev := str(e.get("severity", "order"))
			if sev != "warning" and sev != "critical":
				continue
		out.append(e)
	if limit > 0 and out.size() > limit:
		return out.slice(out.size() - limit, out.size())
	return out


static func _compose_line(event_id: String, personality: String, ctx: Dictionary, seed_idx: int) -> Dictionary:
	var tgt := sanitize_text(str(ctx.get("target_name", "hostile")))
	var count := int(ctx.get("count", 0))
	var rng_hex := int(round(float(ctx.get("range", 0.0))))
	var bearing := _format_bearing(float(ctx.get("bearing_deg", 0.0)))
	var hull_pct := clampi(int(ctx.get("hull_pct", 100)), 0, 100)
	var side_str := sanitize_text(str(ctx.get("side", "Port")))
	var sys_name := sanitize_text(str(ctx.get("system", "primary systems")))
	var extra := sanitize_text(str(ctx.get("detail", "")))
	var fac := str(ctx.get("faction", "manticore")).strip_edges().to_lower()
	var v := (seed_idx % 2) + 1

	match event_id:
		"contact_new":
			if fac == "haven" and v == 2:
				return {
					"variant": 2,
					"short": "CONTACT! BRG %s" % bearing,
					"full": "Citizen-Captain, impeller wedge on scopes — bearing %s, %d hexes!" % [bearing, rng_hex],
				}
			if fac == "andermani" and v == 2:
				return {
					"variant": 2,
					"short": "FEINDKONTAKT! BRG %s" % bearing,
					"full": "Grav contact bearing %s at %d hexes — Imperial plot tracking!" % [bearing, rng_hex],
				}
			if fac == "silesia" and v == 2:
				return {
					"variant": 2,
					"short": "HOSTILE WEDGE! BRG %s" % bearing,
					"full": "Armed impeller signature bearing %s, %d hexes — raiders or regulars!" % [bearing, rng_hex],
				}
			if v == 1:
				return {
					"variant": 1,
					"short": "NEW CONTACT! BRG %s" % bearing,
					"full": "New grav contact — bearing %s, range %d hexes!" % [bearing, rng_hex],
				}
			return {
				"variant": 2,
				"short": "HOSTILE ON SCOPES!",
				"full": "Sensors picking up an impeller signature, bearing %s at %d hexes!" % [bearing, rng_hex],
			}

		"contact_identified":
			return {
				"variant": 1,
				"short": "ID: %s" % tgt.left(24),
				"full": "Contact classified: %s%s." % [tgt, (" (%s)" % extra) if extra != "" else ""],
			}

		"salvo_incoming":
			var birds := "%d birds" % count if count > 0 else "multiple birds"
			if fac == "haven" and v == 2:
				return {
					"variant": 2,
					"short": "SALVO INBOUND! (%d)" % maxi(1, count),
					"full": "Incoming salvo — %s bearing %s! Republican point defense to full auto!" % [birds, bearing],
				}
			if fac == "andermani" and v == 2:
				return {
					"variant": 2,
					"short": "FLUGKÖRPER! (%d)" % maxi(1, count),
					"full": "%s inbound bearing %s — Imperial point defense engaging cleanly!" % [birds, bearing],
				}
			if personality == "cautious" or personality == "compassionate":
				return {
					"variant": 1,
					"short": "VAMPIRES INBOUND! (%d)" % maxi(1, count),
					"full": "Vampires inbound — %s bearing %s! Brace point defense!" % [birds, bearing],
				}
			return {
				"variant": v,
				"short": "VAMPIRES! %d INBOUND" % maxi(1, count),
				"full": "Missile warning! %s inbound bearing %s — tracking for intercept." % [birds, bearing],
			}

		"salvo_launched":
			var lbl := "%d birds away!" % count if count > 0 else "Salvo away!"
			if fac == "haven" and v == 2:
				return {
					"variant": 2,
					"short": "SALVO AWAY! (%d)" % maxi(1, count),
					"full": "%s For the Republic — good track on %s!" % [lbl, tgt],
				}
			if fac == "andermani" and v == 2:
				return {
					"variant": 2,
					"short": "FEUER FREI! (%d)" % maxi(1, count),
					"full": "%s Imperial broadside away at %s!" % [lbl, tgt],
				}
			if fac == "silesia" and v == 2:
				return {
					"variant": 2,
					"short": "BIRDS LOOSE! (%d)" % maxi(1, count),
					"full": "%s Let %s chew on that salvo!" % [lbl, tgt],
				}
			if personality == "glory" or personality == "hardline":
				return {
					"variant": 2,
					"short": "BIRDS AWAY! (%d)" % maxi(1, count),
					"full": "%s Sending our compliments to %s!" % [lbl, tgt],
				}
			return {
				"variant": 1,
				"short": "SALVO AWAY (%d)" % maxi(1, count),
				"full": "%s Good lock on %s." % [lbl, tgt],
			}

		"pods_rolled":
			var p_cnt := maxi(1, count)
			return {
				"variant": 1,
				"short": "ROLLING %d POD%s!" % [p_cnt, "" if p_cnt == 1 else "S"],
				"full": "Rolling %d missile pod%s astern — pattern staging on target." % [p_cnt, "" if p_cnt == 1 else "s"],
			}

		"pods_ignited":
			var m_cnt := maxi(1, count)
			return {
				"variant": 1,
				"short": "POD WAVE HOT! (%d)" % m_cnt,
				"full": "Pod wave away! %d missiles burning hard for %s!" % [m_cnt, tgt],
			}

		"beams_fired":
			return {
				"variant": v,
				"short": "ENERGY BROADSIDE!",
				"full": "Engaging %s with energy broadside — grasers and lasers firing!" % tgt,
			}

		"qship_unmasked":
			return {
				"variant": 1,
				"short": "UNMASKING BROADSIDE!",
				"full": "Blowing merchant hull plates — unmasking full Q-Ship broadside! Surprise alpha!" ,
			}

		"sidewall_down":
			return {
				"variant": 1,
				"short": "%s SIDEWALL DOWN!" % side_str.to_upper(),
				"full": "%s sidewall collapsed! We are taking fire on bare hull!" % side_str,
			}

		"damage_heavy":
			if hull_pct <= 35:
				if personality == "hardline":
					return {
						"variant": 2,
						"short": "HULL %d%% — STILL FIGHTING!" % hull_pct,
						"full": "Heavy internal hits — hull at %d%%, we aren't done yet!" % hull_pct,
					}
				return {
					"variant": 1,
					"short": "CRITICAL HULL (%d%%)!" % hull_pct,
					"full": "Critical hull breach — integrity down to %d%%! Damage control swamped!" % hull_pct,
				}
			return {
				"variant": 1,
				"short": "HEAVY HIT! HULL %d%%" % hull_pct,
				"full": "Took a hard hit — hull down to %d%%, DC teams sealing compartments." % hull_pct,
			}

		"system_crippled":
			return {
				"variant": 1,
				"short": "%s HIT!" % sys_name.to_upper().left(22),
				"full": "Lost %s! Engineering routing emergency bypasses." % sys_name,
			}

		"ammo_low":
			if count <= 0:
				return {
					"variant": 2,
					"short": "MAGAZINES DRY!",
					"full": "Missile magazines empty — switching to energy range!",
				}
			return {
				"variant": 1,
				"short": "LOW AMMO (%d MSL)" % count,
				"full": "Magazines running dry — only %d missiles remaining." % count,
			}

		"sensors_fouled":
			if v == 1:
				return {
					"variant": 1,
					"short": "SENSORS FOULED! EW JAM",
					"full": "Enemy EW burst! Sensors jammed — CMs, point defense, and fire control degraded!",
				}
			return {
				"variant": 2,
				"short": "EW INTERFERENCE!",
				"full": "Heavy EM jamming across our grav arrays! Fighting through sensor static!",
			}

		"strike_colors":
			if personality == "honourable":
				return {
					"variant": 2,
					"short": "STRIKING COLORS",
					"full": "She can't fight anymore, Admiral. On my honour, we are striking our colors.",
				}
			return {
				"variant": 1,
				"short": "STRIKING COLORS!",
				"full": "Hull failing and weapons gone — striking our colors to save the crew.",
			}

		"abandon_ship":
			return {
				"variant": 1,
				"short": "ABANDON SHIP!",
				"full": "Catastrophic containment failure! All hands, abandon ship! Launch escape pods!",
			}

		"enemy_destroyed":
			if fac == "haven" and v == 2:
				return {
					"variant": 2,
					"short": "TARGET SUNK! %s" % tgt.left(18),
					"full": "Scratch %s — one for the Republic!" % tgt,
				}
			if fac == "andermani" and v == 2:
				return {
					"variant": 2,
					"short": "ZIEL VERNICHTET!",
					"full": "Confirmed kill on %s — for the Kaiser!" % tgt,
				}
			if personality == "glory":
				return {
					"variant": 2,
					"short": "SPLASH ONE! %s" % tgt.left(18),
					"full": "Scratch %s! One for the Admiralty books!" % tgt,
				}
			if personality == "compassionate":
				return {
					"variant": 2,
					"short": "TARGET DOWN",
					"full": "%s is breaking up — God help her crew." % tgt,
				}
			return {
				"variant": 1,
				"short": "TARGET DESTROYED!",
				"full": "Confirmed kill — %s is gone!" % tgt,
			}

		"order_ack":
			var ord_txt := extra if extra != "" else "coming to new course"
			if fac == "haven" and v == 2:
				return {
					"variant": 2,
					"short": "AYE, CITIZEN-ADM.",
					"full": "Aye, Citizen-Admiral — %s." % ord_txt,
				}
			if fac == "andermani" and v == 2:
				return {
					"variant": 2,
					"short": "JAWOHL, ADMIRAL!",
					"full": "Jawohl, Admiral — %s." % ord_txt,
				}
			if fac == "silesia" and v == 2:
				return {
					"variant": 2,
					"short": "ROGER, BOSS",
					"full": "Copy that, Admiral — %s." % ord_txt,
				}
			if personality == "hardline" or personality == "glory":
				return {
					"variant": 2,
					"short": "AYE! ENGAGING",
					"full": "Aye, Admiral — %s. Ready for a fight!" % ord_txt,
				}
			return {
				"variant": 1,
				"short": "AYE, ADMIRAL",
				"full": "Aye, Admiral — %s." % ord_txt,
			}

		"command_rally":
			match personality:
				"hardline":
					return {
						"variant": 1,
						"short": "HOLD THE LINE!",
						"full": "Hold the line! Seal those bulkheads and keep the tubes cycling!",
					}
				"compassionate":
					return {
						"variant": 1,
						"short": "STEADY, CREW!",
						"full": "Steady, people — damage control first, we're bringing everyone home!",
					}
				"honourable":
					return {
						"variant": 1,
						"short": "STAND FAST!",
						"full": "Stand to your posts! Show them how this navy takes a punch!",
					}
				"cautious":
					return {
						"variant": 1,
						"short": "BRACE & SEAL!",
						"full": "Brace and seal! Trim power to sidewalls and keep her intact!",
					}
				"glory":
					return {
						"variant": 1,
						"short": "GIVE IT BACK!",
						"full": "Just a scratch! Give them twice as much back!",
					}
				_:
					return {
						"variant": 1,
						"short": "RALLY STATIONS!",
						"full": "All hands, stay sharp — damage control on the breaches, hold formation.",
					}

		"command_press_advantage":
			match personality:
				"glory":
					return {
						"variant": 1,
						"short": "PRESS THE ATTACK!",
						"full": "%s is gone! Press home while they're reeling!" % tgt,
					}
				"hardline":
					return {
						"variant": 1,
						"short": "NO QUARTER!",
						"full": "One down — shift fire and finish the rest of them!",
					}
				"honourable":
					return {
						"variant": 1,
						"short": "SEIZE THE MOMENT",
						"full": "Well struck! Shift target and press our advantage cleanly.",
					}
				_:
					return {
						"variant": 1,
						"short": "MOMENTUM! -1 MQL",
						"full": "Good kill on %s — fire control riding the momentum, shift fire!" % tgt,
					}

		"command_second_wind":
			match personality:
				"compassionate":
					return {
						"variant": 1,
						"short": "ROTATE WATCHES!",
						"full": "Rotate the bridge watches and get stims to DC — stay with me, people!",
					}
				"hardline":
					return {
						"variant": 1,
						"short": "STAY SHARP!",
						"full": "No one quits on my bridge — dig deep and hold Action Stations!",
					}
				_:
					return {
						"variant": 1,
						"short": "SECOND WIND!",
						"full": "All stations, steady breathing — catch your second wind and hold the plot!",
					}

		"command_flagship_lost":
			return {
				"variant": 1,
				"short": "ASSUMING FLAG!",
				"full": "%s is down — assuming tactical command! Close up the line!" % tgt,
			}

	return {"variant": 1, "short": event_id.to_upper(), "full": event_id}


func to_dict() -> Dictionary:
	var out_entries: Array = []
	for item in entries:
		var e: Dictionary = item
		var wp: Vector2 = Vector2(e.get("world_pos", Vector2.ZERO))
		out_entries.append({
			"id": int(e.get("id", 0)),
			"time": float(e.get("time", 0.0)),
			"ship_id": str(e.get("ship_id", "")),
			"ship_name": str(e.get("ship_name", "")),
			"station": str(e.get("station", "CO")),
			"speaker": str(e.get("speaker", "")),
			"personality": str(e.get("personality", "steady")),
			"event_id": str(e.get("event_id", "")),
			"voice_cue_id": str(e.get("voice_cue_id", "")),
			"voice_path": str(e.get("voice_path", "")),
			"severity": str(e.get("severity", "order")),
			"short_text": str(e.get("short_text", "")),
			"full_text": str(e.get("full_text", "")),
			"world_pos": {"x": wp.x, "y": wp.y},
		})
	return {
		"next_id": _next_id,
		"variant_cursor": _variant_cursor,
		"entries": out_entries,
	}


func from_dict(data: Dictionary) -> void:
	reset()
	_next_id = maxi(1, int(data.get("next_id", 1)))
	_variant_cursor = maxi(0, int(data.get("variant_cursor", 0)))
	var raw_entries = data.get("entries", [])
	if typeof(raw_entries) != TYPE_ARRAY:
		return
	for item in (raw_entries as Array):
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = item
		var wp_raw = d.get("world_pos", {})
		var wp := Vector2.ZERO
		if typeof(wp_raw) == TYPE_DICTIONARY:
			wp = Vector2(float((wp_raw as Dictionary).get("x", 0.0)), float((wp_raw as Dictionary).get("y", 0.0)))
		var cue_id := str(d.get("voice_cue_id", ""))
		var sev := str(d.get("severity", "order"))
		if not SEVERITY_RANK.has(sev):
			sev = "order"
		entries.append({
			"id": maxi(1, int(d.get("id", _next_id))),
			"time": maxf(0.0, float(d.get("time", 0.0))),
			"ship_id": str(d.get("ship_id", "")),
			"ship_name": sanitize_text(str(d.get("ship_name", ""))),
			"station": sanitize_text(str(d.get("station", "CO"))),
			"speaker": sanitize_text(str(d.get("speaker", ""))),
			"personality": _norm_personality(str(d.get("personality", "steady"))),
			"event_id": str(d.get("event_id", "")),
			"voice_cue_id": cue_id,
			"voice_path": resolve_voice_path(cue_id),
			"severity": sev,
			"short_text": sanitize_text(str(d.get("short_text", ""))),
			"full_text": sanitize_text(str(d.get("full_text", ""))),
			"world_pos": wp,
			"age": 0.0,
			"duration": float(CALLOUT_DURATION.get(sev, 2.6)),
		})
	if entries.size() > MAX_LOG_ENTRIES:
		entries = entries.slice(entries.size() - MAX_LOG_ENTRIES, entries.size())
