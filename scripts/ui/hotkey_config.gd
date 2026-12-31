# Build 141: Central remappable hotkey registry for Honor of the Fleet.
# Supports ALL keyboard keys including full NUMPAD (KEY_KP_0..9, KP_ENTER, KP_ADD/SUBTRACT/MULTIPLY/DIVIDE/PERIOD),
# function keys, arrows, punctuation, and standard alphanumeric keys.
# Pure RefCounted logic with no scene-tree dependencies so it can be unit-tested headlessly.
class_name HotkeyConfig
extends RefCounted

const BLOCKED_KEYS: Array[int] = [
	KEY_NONE,
	KEY_UNKNOWN,
	KEY_ESCAPE,
	KEY_SHIFT,
	KEY_CTRL,
	KEY_ALT,
	KEY_META,
	KEY_CAPSLOCK,
	KEY_NUMLOCK,
	KEY_SCROLLLOCK,
	KEY_MENU,
]

# Ordered catalog of all remappable actions.
# scope: "tactical" (battle map) or "strategic" (galaxy/system map). Actions in different scopes may share a key.
const ACTIONS: Array[Dictionary] = [
	# --- Tactical Battle ---
	{
		"id": "commit_turn",
		"category": "Tactical Battle",
		"scope": "tactical",
		"label": "Commit Turn / Resume",
		"desc": "Commit the planned 10s tactical turn, or resume from a countermissile pause.",
		"default": KEY_SPACE,
	},
	{
		"id": "fire_salvo",
		"category": "Tactical Battle",
		"scope": "tactical",
		"label": "Queue / Fire Salvo",
		"desc": "Queue the configured missile salvo at the current timeline mark.",
		"default": KEY_G,
	},
	{
		"id": "next_incoming",
		"category": "Tactical Battle",
		"scope": "tactical",
		"label": "Next Incoming Salvo",
		"desc": "Cycle selection to the next detected incoming hostile salvo.",
		"default": KEY_TAB,
	},
	{
		"id": "speed_down",
		"category": "Tactical Battle",
		"scope": "tactical",
		"label": "Battle Speed Slower",
		"desc": "Step tactical execution playback speed down (0.25x / 0.5x / 1x / 2x / 4x / 8x).",
		"default": KEY_BRACKETLEFT,
	},
	{
		"id": "speed_up",
		"category": "Tactical Battle",
		"scope": "tactical",
		"label": "Battle Speed Faster",
		"desc": "Step tactical execution playback speed up (0.25x / 0.5x / 1x / 2x / 4x / 8x).",
		"default": KEY_BRACKETRIGHT,
	},
	{
		"id": "toggle_sfx",
		"category": "Tactical Battle",
		"scope": "tactical",
		"label": "Mute / Unmute Tactical SFX",
		"desc": "Toggle tactical combat sound effects on or off.",
		"default": KEY_M,
	},
	{
		"id": "broadside",
		"category": "Tactical Battle",
		"scope": "tactical",
		"label": "Turn Broadside",
		"desc": "Turn selected ship(s) to present a broadside to the current target.",
		"default": KEY_B,
	},
	{
		"id": "swap_broadside",
		"category": "Tactical Battle",
		"scope": "tactical",
		"label": "Swap Broadside",
		"desc": "Roll/turn selected ship(s) to bring the opposite fresh broadside to bear.",
		"default": KEY_X,
	},
	{
		"id": "wedge_port",
		"category": "Tactical Battle",
		"scope": "tactical",
		"label": "Wedge Roll Port",
		"desc": "Roll the impeller wedge over the port broadside (works during Planning & Pause).",
		"default": KEY_Q,
	},
	{
		"id": "wedge_stbd",
		"category": "Tactical Battle",
		"scope": "tactical",
		"label": "Wedge Roll Starboard",
		"desc": "Roll the impeller wedge over the starboard broadside (works during Planning & Pause).",
		"default": KEY_E,
	},
	{
		"id": "wedge_level",
		"category": "Tactical Battle",
		"scope": "tactical",
		"label": "Wedge Level",
		"desc": "Level the impeller wedge so both sidewalls are up (works during Planning & Pause).",
		"default": KEY_W,
	},
	{
		"id": "toggle_coast",
		"category": "Tactical Battle",
		"scope": "tactical",
		"label": "Coast / Hold Vector",
		"desc": "Toggle ballistic coast (cut throttle and hold current velocity vector).",
		"default": KEY_C,
	},
	{
		"id": "toggle_silent",
		"category": "Tactical Battle",
		"scope": "tactical",
		"label": "Silent / Dark Running",
		"desc": "Toggle Silent Running emissions posture on the selected ship(s).",
		"default": KEY_S,
	},
	{
		"id": "cycle_ew_mode",
		"category": "Tactical Battle",
		"scope": "tactical",
		"label": "Cycle EW Mode",
		"desc": "Cycle Electronic Warfare mode: Passive / Active Jamming / Sensor Burn-Through.",
		"default": KEY_J,
	},
	{
		"id": "pod_roll_ignite",
		"category": "Tactical Battle",
		"scope": "tactical",
		"label": "Pod Roll / Ignite",
		"desc": "Ignite staged cold pods (during Pause/Exec or with Shift) or roll new pods during Planning.",
		"default": KEY_P,
	},
	{
		"id": "undo_waypoint",
		"category": "Tactical Battle",
		"scope": "tactical",
		"label": "Undo Last Waypoint",
		"desc": "Remove the last chained waypoint (or clear move course if none remain).",
		"default": KEY_Z,
	},
	{
		"id": "prev_ship",
		"category": "Tactical Battle",
		"scope": "tactical",
		"label": "Previous Friendly Ship",
		"desc": "Select the previous living friendly ship in the fleet.",
		"default": KEY_COMMA,
	},
	{
		"id": "next_ship",
		"category": "Tactical Battle",
		"scope": "tactical",
		"label": "Next Friendly Ship",
		"desc": "Select the next living friendly ship in the fleet.",
		"default": KEY_PERIOD,
	},
	# --- Camera & View ---
	{
		"id": "cycle_map_view",
		"category": "Camera & View",
		"scope": "tactical",
		"label": "Cycle Map View Preset",
		"desc": "Cycle Clean / Minimal / Full tactical plot-tank overlay detail.",
		"default": KEY_V,
	},
	{
		"id": "peek_arcs",
		"category": "Camera & View",
		"scope": "tactical",
		"label": "Peek Range Rings & Arcs (Hold)",
		"desc": "Hold to temporarily reveal firing arcs and weapon range rings.",
		"default": KEY_R,
	},
	{
		"id": "toggle_clear_view",
		"category": "Camera & View",
		"scope": "tactical",
		"label": "Toggle Clear View",
		"desc": "Collapse or restore floating tactical HUD panels.",
		"default": KEY_H,
	},
	{
		"id": "follow_camera",
		"category": "Camera & View",
		"scope": "tactical",
		"label": "Follow Selected Ship",
		"desc": "Lock the tactical camera to track the currently selected ship.",
		"default": KEY_F,
	},
	{
		"id": "cam_up",
		"category": "Camera & View",
		"scope": "tactical",
		"label": "Pan Camera Up",
		"desc": "Pan the tactical battle map camera upward.",
		"default": KEY_UP,
	},
	{
		"id": "cam_down",
		"category": "Camera & View",
		"scope": "tactical",
		"label": "Pan Camera Down",
		"desc": "Pan the tactical battle map camera downward.",
		"default": KEY_DOWN,
	},
	{
		"id": "cam_left",
		"category": "Camera & View",
		"scope": "tactical",
		"label": "Pan Camera Left",
		"desc": "Pan the tactical battle map camera to the left.",
		"default": KEY_LEFT,
	},
	{
		"id": "cam_right",
		"category": "Camera & View",
		"scope": "tactical",
		"label": "Pan Camera Right",
		"desc": "Pan the tactical battle map camera to the right.",
		"default": KEY_RIGHT,
	},
	# --- Strategic Map ---
	{
		"id": "strat_pause_toggle",
		"category": "Strategic Map",
		"scope": "strategic",
		"label": "Pause / Resume Campaign Clock",
		"desc": "Toggle the strategic campaign clock between paused and running.",
		"default": KEY_SPACE,
	},
	{
		"id": "strat_center_capital",
		"category": "Strategic Map",
		"scope": "strategic",
		"label": "Center on Capital",
		"desc": "Center the star chart on your empire's capital system.",
		"default": KEY_C,
	},
	{
		"id": "strat_system_back",
		"category": "Strategic Map",
		"scope": "strategic",
		"label": "Return to Galaxy Map",
		"desc": "Exit the inner star system view back to the galaxy star chart.",
		"default": KEY_M,
	},
	{
		"id": "strat_speed_pause",
		"category": "Strategic Map",
		"scope": "strategic",
		"label": "Campaign Speed: Pause",
		"desc": "Pause the strategic clock.",
		"default": KEY_1,
	},
	{
		"id": "strat_speed_1",
		"category": "Strategic Map",
		"scope": "strategic",
		"label": "Campaign Speed: 1x",
		"desc": "Set strategic clock speed to 1x.",
		"default": KEY_2,
	},
	{
		"id": "strat_speed_2",
		"category": "Strategic Map",
		"scope": "strategic",
		"label": "Campaign Speed: 2x",
		"desc": "Set strategic clock speed to 2x.",
		"default": KEY_3,
	},
	{
		"id": "strat_speed_4",
		"category": "Strategic Map",
		"scope": "strategic",
		"label": "Campaign Speed: 4x",
		"desc": "Set strategic clock speed to 4x.",
		"default": KEY_4,
	},
	{
		"id": "strat_speed_8",
		"category": "Strategic Map",
		"scope": "strategic",
		"label": "Campaign Speed: 8x",
		"desc": "Set strategic clock speed to 8x.",
		"default": KEY_5,
	},
]


static func default_bindings() -> Dictionary:
	var out: Dictionary = {}
	for act in ACTIONS:
		out[str(act["id"])] = int(act["default"])
	return out


static func action_def(action_id: String) -> Dictionary:
	for act in ACTIONS:
		if str(act["id"]) == action_id:
			return act
	return {}


static func action_scope(action_id: String) -> String:
	var d := action_def(action_id)
	return str(d.get("scope", "tactical"))


static func categories() -> Array[String]:
	var cats: Array[String] = []
	for act in ACTIONS:
		var c := str(act["category"])
		if not (c in cats):
			cats.append(c)
	return cats


static func is_key_remappable(keycode: int) -> bool:
	if keycode <= 0:
		return false
	if keycode in BLOCKED_KEYS:
		return false
	return true


static func sanitize_bindings(raw: Variant) -> Dictionary:
	var out := default_bindings()
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	var d: Dictionary = raw
	for act in ACTIONS:
		var aid := str(act["id"])
		if d.has(aid):
			var code := int(d[aid])
			if is_key_remappable(code):
				out[aid] = code
	return out


# Rebinds action_id to new_keycode inside bindings (mutating a copy and returning it).
# If another action in the same scope already holds new_keycode, swaps their keys cleanly.
static func rebind(bindings: Dictionary, action_id: String, new_keycode: int) -> Dictionary:
	var out := sanitize_bindings(bindings)
	if not out.has(action_id) or not is_key_remappable(new_keycode):
		return out
	var prev_code := int(out[action_id])
	var scope := action_scope(action_id)
	for act in ACTIONS:
		var other_id := str(act["id"])
		if other_id == action_id:
			continue
		if str(act["scope"]) == scope and int(out.get(other_id, KEY_NONE)) == new_keycode:
			out[other_id] = prev_code
	out[action_id] = new_keycode
	return out


static func keycode_for(bindings: Dictionary, action_id: String) -> int:
	if bindings.has(action_id):
		var c := int(bindings[action_id])
		if is_key_remappable(c):
			return c
	var d := action_def(action_id)
	return int(d.get("default", KEY_NONE))


static func event_matches(event: InputEvent, bindings: Dictionary, action_id: String) -> bool:
	if not (event is InputEventKey):
		return false
	var kev: InputEventKey = event
	var want := keycode_for(bindings, action_id)
	if want <= 0:
		return false
	return kev.keycode == want or (kev.keycode == KEY_NONE and kev.physical_keycode == want)


static func is_held(bindings: Dictionary, action_id: String) -> bool:
	var want := keycode_for(bindings, action_id)
	if want <= 0:
		return false
	return Input.is_key_pressed(want)


# Human-readable label for any keyboard key, with explicit clear names for all NUMPAD keys.
static func format_keycode(keycode: int) -> String:
	match keycode:
		KEY_NONE, KEY_UNKNOWN:
			return "Unbound"
		KEY_SPACE:
			return "Space"
		KEY_ENTER:
			return "Enter"
		KEY_TAB:
			return "Tab"
		KEY_BACKSPACE:
			return "Backspace"
		KEY_DELETE:
			return "Del"
		KEY_INSERT:
			return "Ins"
		KEY_HOME:
			return "Home"
		KEY_END:
			return "End"
		KEY_PAGEUP:
			return "PgUp"
		KEY_PAGEDOWN:
			return "PgDn"
		KEY_UP:
			return "↑"
		KEY_DOWN:
			return "↓"
		KEY_LEFT:
			return "←"
		KEY_RIGHT:
			return "→"
		KEY_BRACKETLEFT:
			return "["
		KEY_BRACKETRIGHT:
			return "]"
		KEY_BACKSLASH:
			return "\\"
		KEY_SLASH:
			return "/"
		KEY_SEMICOLON:
			return ";"
		KEY_APOSTROPHE:
			return "'"
		KEY_COMMA:
			return ","
		KEY_PERIOD:
			return "."
		KEY_MINUS:
			return "-"
		KEY_EQUAL:
			return "="
		KEY_QUOTELEFT:
			return "`"
		# Explicit Numpad support
		KEY_KP_0:
			return "Num 0"
		KEY_KP_1:
			return "Num 1"
		KEY_KP_2:
			return "Num 2"
		KEY_KP_3:
			return "Num 3"
		KEY_KP_4:
			return "Num 4"
		KEY_KP_5:
			return "Num 5"
		KEY_KP_6:
			return "Num 6"
		KEY_KP_7:
			return "Num 7"
		KEY_KP_8:
			return "Num 8"
		KEY_KP_9:
			return "Num 9"
		KEY_KP_ENTER:
			return "Num Enter"
		KEY_KP_ADD:
			return "Num +"
		KEY_KP_SUBTRACT:
			return "Num -"
		KEY_KP_MULTIPLY:
			return "Num *"
		KEY_KP_DIVIDE:
			return "Num /"
		KEY_KP_PERIOD:
			return "Num ."
		_:
			var s := OS.get_keycode_string(keycode)
			if s == "":
				return "Key %d" % keycode
			return s


# Compact short badge suitable for header buttons like [V], [Num 5], [Space].
static func short_badge(bindings: Dictionary, action_id: String) -> String:
	return format_keycode(keycode_for(bindings, action_id))
