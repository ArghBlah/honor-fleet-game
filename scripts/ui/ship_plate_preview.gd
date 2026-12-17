# Build 182 (Option 3 Phase 3): Framed Warship Hero-Plate Preview Widget.
# Renders the faction x tier/class oil-on-linen .webp ship plate when installed under res://assets/ships/,
# or falls back cleanly to a crisp holographic CAD blueprint preview with zero missing-texture boxes.
class_name ShipPlatePreview
extends Control

const ShipArtLibraryType = preload("res://scripts/ui/ship_art_library.gd")
const ShipCadRendererType = preload("res://scripts/ui/ship_cad_renderer.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")

var _faction := "manticore"
var _tier := "cruiser"
var _class_id := ""
var _title := ""
var _subtitle := ""
var _accent := Color(0.35, 0.88, 1.0)
var _is_pod := false
var _is_clac := false
var _is_lac := false
var _force_cad := false


func _init() -> void:
	clip_contents = true
	custom_minimum_size = Vector2(280.0, 114.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = "Click to toggle between Oil-on-Linen Ship Art and CAD Holo-Plate."


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_force_cad = not _force_cad
			queue_redraw()
			accept_event()


func configure(faction_id: String, tier_id: String, class_id: String, title: String, subtitle: String, accent: Color, is_pod: bool = false, is_clac: bool = false, is_lac: bool = false) -> void:
	_faction = ShipArtLibraryType.normalize_faction(faction_id)
	_is_pod = is_pod
	_is_clac = is_clac
	_is_lac = is_lac
	_tier = ShipArtLibraryType.normalize_tier(tier_id, is_pod, is_clac, is_lac)
	_class_id = class_id.strip_edges().to_lower()
	_title = title
	_subtitle = subtitle
	_accent = accent
	queue_redraw()


func _draw() -> void:
	if size.x <= 4.0 or size.y <= 4.0:
		return
	var font := CicThemeType.regular_font()
	var bold_f := CicThemeType.bold_font()
	var rect := Rect2(Vector2.ZERO, size)
	var bg := CicThemeType.token("bg_elevated")
	draw_rect(rect, Color(bg.r * 0.65, bg.g * 0.65, bg.b * 0.72, 0.96))

	var tex := ShipArtLibraryType.load_ship_plate(_faction, _tier, _class_id)
	var showing_art := (tex != null and not _force_cad)
	if showing_art:
		draw_rect(rect.grow(-1.0), Color(0.02, 0.03, 0.06, 0.98))
		ShipArtLibraryType.draw_contained_texture(self, tex, rect.grow(-1.0), Color.WHITE)
		draw_rect(Rect2(1.0, size.y - 23.0, size.x - 2.0, 22.0), Color(0.02, 0.04, 0.08, 0.80))
		draw_string(font, Vector2(size.x - 56.0, 14.0), "[ CAD ]", HORIZONTAL_ALIGNMENT_RIGHT, 48.0, 9, _accent)
	else:
		# Subtle technical grid + crisp centered Holographic CAD blueprint fallback.
		var grid_col := Color(_accent.r, _accent.g, _accent.b, 0.08)
		var step := 22.0
		var gx := step
		while gx < size.x:
			draw_line(Vector2(gx, 2.0), Vector2(gx, size.y - 2.0), grid_col, 1.0)
			gx += step
		var gy := step
		while gy < size.y:
			draw_line(Vector2(2.0, gy), Vector2(size.x - 2.0, gy), grid_col, 1.0)
			gy += step
		var mock_tons := 320000
		match _tier:
			"podnought": mock_tons = 7800000
			"waller": mock_tons = 6500000
			"cruiser": mock_tons = 420000
			"clac": mock_tons = 4200000
			"escort": mock_tons = 65000
			"lac": mock_tons = 22000
			"merchant": mock_tons = 250000
		var mock_ship := {
			"id": "preview_%s_%s" % [_faction, _tier],
			"alive": true,
			"pod_layer": _is_pod or _tier == "podnought",
			"pods_max": 300 if (_is_pod or _tier == "podnought") else 0,
			"pods_left": 300 if (_is_pod or _tier == "podnought") else 0,
			"clac_carrier": _is_clac or _tier == "clac",
			"is_lac_squadron": _is_lac or _tier == "lac",
			"data": {"navy": _faction, "type": _tier.to_upper()},
		}
		var half_len := minf(size.x * 0.34, size.y * 0.72)
		var center := Vector2(size.x * 0.50, size.y * 0.44)
		ShipCadRendererType.draw_ship(self, mock_ship, mock_tons, center, 0.0, half_len, _accent, _faction, _tier == "merchant", 0.75, 0.0, 1.0)
		draw_string(font, Vector2(8.0, 14.0), "CAD HOLO-PLATE", HORIZONTAL_ALIGNMENT_LEFT, 150.0, 9, Color(_accent.r, _accent.g, _accent.b, 0.72))
		if tex != null:
			draw_string(font, Vector2(size.x - 56.0, 14.0), "[ ART ]", HORIZONTAL_ALIGNMENT_RIGHT, 48.0, 9, _accent)

	# Crisp bottom caption + tier badge + milspec frame
	draw_rect(rect, Color(_accent.r, _accent.g, _accent.b, 0.65), false, 1.2)
	var b_col := Color(_accent.r, _accent.g, _accent.b, 0.90)
	draw_line(Vector2(1.0, 1.0), Vector2(12.0, 1.0), b_col, 2.0)
	draw_line(Vector2(1.0, 1.0), Vector2(1.0, 12.0), b_col, 2.0)
	draw_line(Vector2(size.x - 12.0, size.y - 1.0), Vector2(size.x - 1.0, size.y - 1.0), b_col, 2.0)
	draw_line(Vector2(size.x - 1.0, size.y - 12.0), Vector2(size.x - 1.0, size.y - 1.0), b_col, 2.0)

	var t_lbl := ShipArtLibraryType.tier_label(_tier)
	draw_string(bold_f, Vector2(8.0, size.y - 8.0), _title, HORIZONTAL_ALIGNMENT_LEFT, size.x - 126.0, 12, CicThemeType.token("text_main"))
	draw_string(font, Vector2(size.x - 118.0, size.y - 9.0), t_lbl, HORIZONTAL_ALIGNMENT_RIGHT, 110.0, 10, _accent)
