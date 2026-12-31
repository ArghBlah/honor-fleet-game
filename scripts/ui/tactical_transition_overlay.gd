# Build 366: Sleek Naval CIC Transition Curtain for 4X <-> Tactical Battle handoffs.
class_name TacticalTransitionOverlay
extends Control

const CicThemeType = preload("res://scripts/ui/cic_theme.gd")

const TOTAL_DUR: float = 0.52
const HOLD_DUR: float = 0.16

var _active: bool = false
var _elapsed: float = 0.0
var _title: String = ""
var _subtitle: String = ""
var _accent: Color = Color(0.32, 0.88, 1.0)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	set_process(false)


func play_reveal(title: String, subtitle: String, accent: Color = Color(0.32, 0.88, 1.0)) -> void:
	if DisplayServer.get_name() == "headless":
		return
	_title = title.strip_edges().to_upper()
	_subtitle = subtitle.strip_edges().to_upper()
	_accent = accent
	_elapsed = 0.0
	_active = true
	visible = true
	set_process(true)
	if get_parent() != null:
		get_parent().move_child(self, get_parent().get_child_count() - 1)
	queue_redraw()


func _process(delta: float) -> void:
	if not _active:
		set_process(false)
		return
	_elapsed += minf(delta, 0.05)
	if _elapsed >= TOTAL_DUR:
		_active = false
		visible = false
		set_process(false)
		return
	queue_redraw()


func _draw() -> void:
	if not _active:
		return
	var sz: Vector2 = size
	if sz.x <= 1.0 or sz.y <= 1.0:
		return
	var t_total: float = clampf(_elapsed / TOTAL_DUR, 0.0, 1.0)
	var fade: float = 1.0
	if _elapsed > HOLD_DUR:
		var u: float = clampf((_elapsed - HOLD_DUR) / maxf(0.01, TOTAL_DUR - HOLD_DUR), 0.0, 1.0)
		fade = pow(1.0 - u, 2.2)

	# 1. Deep Naval CIC curtain backdrop
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.020, 0.038, 0.075, 0.96 * fade))

	# 2. Horizontal tactical telemetry scanline sweep
	var scan_y: float = lerpf(-24.0, sz.y + 24.0, clampf(t_total * 1.15, 0.0, 1.0))
	var scan_col := Color(_accent.r, _accent.g, _accent.b, 0.65 * fade)
	draw_line(Vector2(0.0, scan_y), Vector2(sz.x, scan_y), scan_col, 2.0)
	draw_rect(Rect2(0.0, scan_y - 26.0, sz.x, 26.0), Color(_accent.r, _accent.g, _accent.b, 0.10 * fade))

	# 3. Centered CIC tactical bracket plate + engagement/sector title
	var cx: float = sz.x * 0.5
	var cy: float = sz.y * 0.5
	var plate_w: float = clampf(sz.x * 0.42, 340.0, 620.0)
	var plate_h: float = 96.0
	var rect := Rect2(cx - plate_w * 0.5, cy - plate_h * 0.5, plate_w, plate_h)
	draw_rect(rect, Color(0.035, 0.065, 0.12, 0.72 * fade))
	var b_len: float = 18.0
	var b_col := Color(_accent.r, _accent.g, _accent.b, 0.92 * fade)
	# Top-left bracket
	draw_line(rect.position, rect.position + Vector2(b_len, 0.0), b_col, 2.0)
	draw_line(rect.position, rect.position + Vector2(0.0, b_len), b_col, 2.0)
	# Top-right bracket
	var tr := Vector2(rect.end.x, rect.position.y)
	draw_line(tr, tr + Vector2(-b_len, 0.0), b_col, 2.0)
	draw_line(tr, tr + Vector2(0.0, b_len), b_col, 2.0)
	# Bottom-left bracket
	var bl := Vector2(rect.position.x, rect.end.y)
	draw_line(bl, bl + Vector2(b_len, 0.0), b_col, 2.0)
	draw_line(bl, bl + Vector2(0.0, -b_len), b_col, 2.0)
	# Bottom-right bracket
	draw_line(rect.end, rect.end + Vector2(-b_len, 0.0), b_col, 2.0)
	draw_line(rect.end, rect.end + Vector2(0.0, -b_len), b_col, 2.0)

	var font: Font = CicThemeType.bold_font()
	if _title != "":
		var t_sz: Vector2 = font.get_string_size(_title, HORIZONTAL_ALIGNMENT_CENTER, -1, 13)
		draw_string(font, Vector2(cx - t_sz.x * 0.5, cy - 12.0), _title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(_accent.r, _accent.g, _accent.b, 0.95 * fade))
	if _subtitle != "":
		var s_sz: Vector2 = font.get_string_size(_subtitle, HORIZONTAL_ALIGNMENT_CENTER, -1, 22)
		draw_string(font, Vector2(cx - s_sz.x * 0.5, cy + 20.0), _subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.94, 0.97, 1.0, 0.98 * fade))
