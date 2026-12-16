# Build 111 (Slice 3): Interactive Color-Coded 11x19 SITS Hit-Location Grid Preview Control.
# Hover over any internal cell to see a plain-English tooltip explaining that subsystem!
class_name HitGridPreview
extends Control

const CicThemeType = preload("res://scripts/ui/cic_theme.gd")

const FULL_COLS := 19

const CODE_TOOLTIPS := {
	"M": ["Missile Launcher", "Fires anti-ship missile salvos. Destroying this cell knocks out one launcher tube on the struck broadside or hammerhead."],
	"L": ["Laser Mount", "Short-to-medium range energy weapon (1-column damage span). Hits reduce facing laser count."],
	"G": ["Graser Mount", "Heavy gamma-ray laser (3-column damage span, high armor penetration). Hits reduce facing graser count."],
	"mag": ["Missile Magazine", "Stores onboard anti-ship missiles. Penetrating hits destroy 2d10- missiles from the facing mount's magazine."],
	"pod": ["External Missile Pod Bay", "POD — External Missile Pod Bay (hits reduce pod roll rate per cycle)"],
	"bay": ["CLAC Hangar & Launch Bay", "BAY — Carrier LAC Hangar & Catapult Bay (hits reduce squadron launch rate and risk damaging embarked LACs)"],
	"PD": ["Point Defense Cluster", "Close-in laser defense that shoots down incoming missiles. Hits reduce point defense power."],
	"CM": ["Countermissile Launcher", "Launches defensive countermissiles to intercept hostile salvos before impact."],
	"dcy": ["Missile Decoy Rack", "Expendable decoy pods that shift ECM defense columns against large incoming salvos."],
	"fcon": ["Fire Control", "Targeting computer and fire-control links. Hits degrade offensive Missile Quality Level (+MQL)."],
	"ECM": ["Electronic Warfare (ECM)", "Active jamming array that blinds incoming missile seekers. Hits reduce ECM track strength."],
	"sdwl": ["Sidewall Generator", "Projects gravitic sidewalls that deflect incoming missiles and beams. Hits weaken sidewall protection."],
	"fwd": ["Forward Impeller Node", "Generates the forward impeller wedge. Hits reduce maximum thrust and acceleration."],
	"aft": ["Aft Impeller Node", "Generates the aft impeller wedge. Hits reduce maximum thrust and acceleration."],
	"2fwd": ["Twin Forward Impeller Node", "Heavy dual forward impeller node. Taking a hit here damages two forward impeller boxes at once."],
	"2aft": ["Twin Aft Impeller Node", "Heavy dual aft impeller node. Taking a hit here damages two aft impeller boxes at once."],
	"piv": ["Pivot Thrusters", "Controls how quickly the ship turns to a new heading."],
	"rol": ["Roll Control", "Controls how quickly the ship rolls its impenetrable impeller wedge to block incoming fire."],
	"SI": ["Structural Integrity (Armored Core)", "Primary structural spine inside the armored core. Core hits deal double hull damage and can cascade into adjacent core systems; losing all SI destroys the ship."],
	"brg": ["Main Bridge (Armored Core)", "Ship command center. Hits degrade command checks and risk wounding or killing assigned BuPers bridge officers!"],
	"flg": ["Flag Bridge (Armored Core)", "Task force command bridge. Hits risk wounding or killing the Commanding Officer."],
	"CIC": ["Combat Information Center (Armored Core)", "Coordinates ship-wide sensor plot and fire distribution."],
	"hyp": ["Hyper Generator (Armored Core)", "Warshawski sails & hyper-space generator required for interstellar travel."],
	"lif": ["Life Support (Armored Core)", "Environmental & atmospheric systems keeping the ship's company alive."],
	"com": ["Communications Array (Armored Core)", "Graviton FTL & tactical laser communications links."],
	"hull": ["Hull Framing & Armor Padding", "Absorbs structural damage and cushions deeper vital systems from penetrating hits."],
}

var grid_rows: Array = []
var hover_row := -1
var hover_col := -1
var _last_pad := 6.0
var _last_cw := 14.0
var _last_ch := 12.0


func _init() -> void:
	custom_minimum_size = Vector2(360.0, 145.0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP


func set_rows(rows: Array) -> void:
	grid_rows = rows.duplicate(true)
	hover_row = -1
	hover_col = -1
	queue_redraw()


static func code_description(code: String) -> String:
	if CODE_TOOLTIPS.has(code):
		var pair: Array = CODE_TOOLTIPS[code]
		return "%s (%s)\n%s" % [str(pair[0]), code, str(pair[1])]
	return "%s\nInternal warship compartment." % code


static func _cell_color(code: String) -> Color:
	match code:
		"M", "L", "G":
			return Color(0.95, 0.36, 0.28, 0.92)
		"mag":
			return Color(0.96, 0.78, 0.22, 0.92)
		"pod":
			return Color(0.25, 0.92, 0.98, 0.95)
		"bay":
			return Color(0.24, 0.88, 0.58, 0.95)
		"PD", "CM", "dcy", "sdwl", "ECM", "fcon":
			return Color(0.28, 0.78, 0.92, 0.90)
		"fwd", "aft", "2fwd", "2aft", "piv", "rol":
			return Color(0.32, 0.56, 0.96, 0.90)
		"SI", "brg", "CIC", "flg", "hyp", "lif", "com":
			return Color(1.0, 0.90, 0.44, 0.95)
	return Color(0.20, 0.28, 0.38, 0.75)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		if hover_row >= 0 or hover_col >= 0:
			hover_row = -1
			hover_col = -1
			queue_redraw()


func _cell_at(at_pos: Vector2) -> Dictionary:
	if grid_rows.is_empty():
		return {}
	var ri := int(floor((at_pos.y - _last_pad) / maxf(1.0, _last_ch)))
	var ci_abs := int(floor((at_pos.x - _last_pad) / maxf(1.0, _last_cw)))
	if ri < 0 or ri >= grid_rows.size():
		return {}
	var rd: Dictionary = grid_rows[ri]
	var cells: Array = rd.get("cells", rd.get("locations", []))
	var offset := floori(float(FULL_COLS - cells.size()) / 2.0)
	var local_c := ci_abs - offset
	if local_c < 0 or local_c >= cells.size():
		return {}
	return {
		"row": ri,
		"col": ci_abs,
		"code": str(cells[local_c]),
		"roll": str(rd.get("roll", "%d" % (ri + 1))),
	}


func _get_tooltip(at_position: Vector2) -> String:
	var hit := _cell_at(at_position)
	if hit.is_empty():
		return "Hover over any cell inside the ship silhouette to inspect that internal system."
	return "%s\n[Row %s · Column %d]" % [code_description(str(hit["code"])), str(hit["roll"]), int(hit["col"]) + 2]


func _gui_input(event: InputEvent) -> void:
	if grid_rows.is_empty() or not (event is InputEventMouseMotion):
		return
	var mm: InputEventMouseMotion = event
	var hit := _cell_at(mm.position)
	var new_r := int(hit["row"]) if not hit.is_empty() else -1
	var new_c := int(hit["col"]) if not hit.is_empty() else -1
	if new_r != hover_row or new_c != hover_col:
		hover_row = new_r
		hover_col = new_c
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.035, 0.06, 0.95))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.24, 0.56, 0.78, 0.48), false, 1.0)
	if grid_rows.is_empty():
		return
	var font_bold: Font = CicThemeType.bold_font()
	var font_reg: Font = CicThemeType.regular_font()
	var pad := 8.0
	var legend_h := 24.0
	var avail_w := maxf(40.0, size.x - pad * 2.0)
	var avail_h := maxf(40.0, size.y - pad * 2.0 - legend_h)
	var n_rows := grid_rows.size()
	var cw := avail_w / float(FULL_COLS)
	var ch := avail_h / float(maxi(1, n_rows))
	_last_pad = pad
	_last_cw = cw
	_last_ch = ch
	var cell_sz := Vector2(maxf(4.0, cw - 2.0), maxf(4.0, ch - 2.0))
	var cell_fsize := clampi(int(minf(cw * 0.42, ch * 0.56)), 8, 13)
	for ri in range(n_rows):
		var rd: Dictionary = grid_rows[ri]
		var cells: Array = rd.get("cells", rd.get("locations", []))
		var offset := floori(float(FULL_COLS - cells.size()) / 2.0)
		for ci in range(cells.size()):
			var code := str(cells[ci])
			var abs_c := offset + ci
			var x := pad + float(abs_c) * cw
			var y := pad + float(ri) * ch
			var r_box := Rect2(Vector2(x, y), cell_sz)
			draw_rect(r_box, _cell_color(code))
			if ri == hover_row and abs_c == hover_col:
				draw_rect(r_box, Color(1.0, 1.0, 1.0, 0.98), false, 2.0)
			if cw >= 13.0 and ch >= 10.0 and code != "hull":
				var short_c := "PO" if code == "pod" else ("BY" if code == "bay" else (code.substr(0, 3) if cw >= 28.0 and code.length() <= 3 else (code.substr(0, 2) if code.length() > 2 else code)))
				draw_string(font_bold, Vector2(x, y + ch * 0.70), short_c, HORIZONTAL_ALIGNMENT_CENTER, cell_sz.x, cell_fsize, Color(0.03, 0.04, 0.06, 0.95))
	# Evenly spaced color legend along the bottom
	var legend_items := [
		[Color(0.95, 0.36, 0.28), "Weapons"],
		[Color(0.96, 0.78, 0.22), "Mag"],
		[Color(0.25, 0.92, 0.98), "Pod"],
		[Color(0.24, 0.88, 0.58), "Bay"],
		[Color(0.28, 0.78, 0.92), "Def/EW"],
		[Color(0.32, 0.56, 0.96), "Drive"],
		[Color(1.0, 0.90, 0.44), "Core/SI"],
		[Color(0.24, 0.32, 0.44), "Hull"],
	]
	var ly := size.y - 17.0
	var leg_step := maxf(54.0, avail_w / float(legend_items.size()))
	var leg_fsize := 11 if avail_w >= 460.0 else 9
	var lx := pad
	for item in legend_items:
		draw_rect(Rect2(Vector2(lx, ly + 1.0), Vector2(10.0, 10.0)), Color(item[0]))
		draw_string(font_reg, Vector2(lx + 14.0, ly + 10.0), str(item[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, leg_fsize, Color(0.78, 0.86, 0.94))
		lx += leg_step
