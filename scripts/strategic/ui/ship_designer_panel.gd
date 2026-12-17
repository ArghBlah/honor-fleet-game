# Build 111 (Slice 3): Modular Ship Designer UI Panel (hosted inside BuShips).
class_name ShipDesignerPanel
extends VBoxContainer

const StrategicStateType = preload("res://scripts/strategic/strategic_state.gd")
const ShipDesignerType = preload("res://scripts/strategic/ship_designer.gd")
const BuResType = preload("res://scripts/strategic/bures_system.gd")
const HitGridPreviewType = preload("res://scripts/strategic/ui/hit_grid_preview.gd")
const GameSettingsType = preload("res://scripts/ui/game_settings.gd")
const CicPagedListType = preload("res://scripts/ui/cic_paged_list.gd")
const CicThemeType = preload("res://scripts/ui/cic_theme.gd")
const CicWidgetsType = preload("res://scripts/ui/cic_widgets.gd")
const ShipPlatePreviewType = preload("res://scripts/ui/ship_plate_preview.gd")
const ShipArtLibraryType = preload("res://scripts/ui/ship_art_library.gd")

signal design_saved(msg: String)

var state: StrategicStateType
var _bound_state_id := 0
var working_design: Dictionary = {}
var _frame_btns: Dictionary = {}
var _space_fill_sb: StyleBoxFlat = null

var saved_pager: CicPagedListType
var saved_list_box: VBoxContainer
var clone_opt: OptionButton
var name_edit: LineEdit
var arch_conv_btn: Button
var arch_pod_btn: Button
var arch_lbl: Label
var space_lbl: Label
var space_bar: ProgressBar
var slots_box: VBoxContainer
var specs_box: RichTextLabel
var grid_preview: HitGridPreviewType
var plate_preview: ShipPlatePreviewType
var err_lbl: Label
var save_btn: Button


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)


func _ready() -> void:
	_build_ui()


func _build_ui() -> void:
	var cols := HBoxContainer.new()
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 10)
	add_child(cols)

	# Left Column: New Hull Frames, Clone Existing, Saved Custom Designs
	var lp := PanelContainer.new()
	lp.custom_minimum_size = Vector2(240.0, 0.0)
	lp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lp.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.32, 0.68, 0.90, 0.82), 0.14, 2, 10.0, 8.0))
	cols.add_child(lp)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	lp.add_child(lv)
	var lh1_strip := CicWidgetsType.make_header_strip(Color(0.38, 0.82, 1.0), 8.0, 5.0)
	lv.add_child(lh1_strip)
	var lh1 := Label.new()
	lh1.text = "NEW HULL FRAME"
	lh1.add_theme_font_size_override("font_size", 12)
	lh1.add_theme_color_override("font_color", Color(0.55, 0.90, 1.0))
	CicThemeType.apply_bold(lh1)
	lh1_strip.add_child(lh1)
	var fg := GridContainer.new()
	fg.columns = 3
	fg.add_theme_constant_override("h_separation", 4)
	fg.add_theme_constant_override("v_separation", 4)
	lv.add_child(fg)
	_frame_btns.clear()
	for hf in ShipDesignerType.FRAME_ORDER:
		var fdef: Dictionary = ShipDesignerType.HULL_FRAMES[hf]
		var fb := Button.new()
		fb.text = str(fdef["role"])
		fb.tooltip_text = "Start a fresh %s design (%d Space, Tier %d Yard)" % [str(fdef["label"]), int(fdef["space_max"]), int(fdef["min_yard_tier"])]
		if str(hf) == "clac":
			fb.tooltip_text += " (Requires BuRes Propulsion Lv 3 + Logistics Lv 2)"
		var cap_hf := str(hf)
		fb.pressed.connect(func() -> void:
			var fac := state.player_faction if state != null else "manticore"
			var emp_c: Dictionary = state.empires.get(fac, {}) if state != null else {}
			var cur_arch := str(working_design.get("architecture", ShipDesignerType.ARCH_CONVENTIONAL))
			if cap_hf == "lac" or cap_hf == "clac" or (cur_arch == ShipDesignerType.ARCH_POD_LAYER and not BuResType.pod_layers_unlocked(emp_c)):
				cur_arch = ShipDesignerType.ARCH_CONVENTIONAL
			working_design = ShipDesignerType.make_default_design(cap_hf, fac, cur_arch)
			_refresh_editor()
		)
		fg.add_child(fb)
		_frame_btns[cap_hf] = fb

	var lh_arch := Label.new()
	lh_arch.text = "HULL ARCHITECTURE"
	lh_arch.add_theme_font_size_override("font_size", 11)
	lh_arch.add_theme_color_override("font_color", Color(0.55, 0.90, 1.0))
	CicThemeType.apply_bold(lh_arch)
	lv.add_child(lh_arch)
	var arch_row := HBoxContainer.new()
	arch_row.add_theme_constant_override("separation", 4)
	lv.add_child(arch_row)
	arch_conv_btn = Button.new()
	arch_conv_btn.text = "Conventional"
	arch_conv_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arch_conv_btn.tooltip_text = "Standard internal-launcher hull architecture."
	arch_conv_btn.pressed.connect(func() -> void:
		if str(working_design.get("architecture", ShipDesignerType.ARCH_CONVENTIONAL)) == ShipDesignerType.ARCH_CONVENTIONAL:
			return
		var fac := state.player_faction if state != null else "manticore"
		var cur_hf := str(working_design.get("hull_frame", "ca"))
		var prev_name := str(working_design.get("name", ""))
		working_design = ShipDesignerType.make_default_design(cur_hf, fac, ShipDesignerType.ARCH_CONVENTIONAL)
		if prev_name != "" and not prev_name.begins_with("Custom "):
			working_design["name"] = prev_name
		_refresh_editor()
	)
	arch_row.add_child(arch_conv_btn)
	arch_pod_btn = Button.new()
	arch_pod_btn.text = "Pod-Layer (P)"
	arch_pod_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arch_pod_btn.pressed.connect(func() -> void:
		if str(working_design.get("architecture", ShipDesignerType.ARCH_CONVENTIONAL)) == ShipDesignerType.ARCH_POD_LAYER:
			return
		var fac := state.player_faction if state != null else "manticore"
		var cur_hf := str(working_design.get("hull_frame", "ca"))
		var prev_name := str(working_design.get("name", ""))
		working_design = ShipDesignerType.make_default_design(cur_hf, fac, ShipDesignerType.ARCH_POD_LAYER)
		if prev_name != "" and not prev_name.begins_with("Custom "):
			working_design["name"] = prev_name
		_refresh_editor()
	)
	arch_row.add_child(arch_pod_btn)

	var lh2 := Label.new()
	lh2.text = "CLONE HISTORICAL CLASS"
	lh2.add_theme_font_size_override("font_size", 11)
	lh2.add_theme_color_override("font_color", Color(0.76, 0.86, 0.95))
	CicThemeType.apply_bold(lh2)
	lv.add_child(lh2)
	var cl_row := HBoxContainer.new()
	cl_row.add_theme_constant_override("separation", 4)
	lv.add_child(cl_row)
	clone_opt = OptionButton.new()
	clone_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cl_row.add_child(clone_opt)
	var cl_btn := Button.new()
	cl_btn.text = "Clone"
	cl_btn.pressed.connect(func() -> void:
		if state == null or clone_opt.item_count == 0:
			return
		var cid := str(clone_opt.get_item_metadata(clone_opt.selected))
		working_design = ShipDesignerType.clone_from_book_class(cid, state.player_faction)
		_refresh_editor()
	)
	cl_row.add_child(cl_btn)

	lv.add_child(HSeparator.new())
	var lh3_strip := CicWidgetsType.make_header_strip(Color(0.35, 0.92, 0.65), 8.0, 4.0)
	lv.add_child(lh3_strip)
	var lh3_hdr := HBoxContainer.new()
	lh3_hdr.add_theme_constant_override("separation", 6)
	lh3_strip.add_child(lh3_hdr)
	var lh3 := Label.new()
	lh3.text = "SAVED EMPIRE DESIGNS"
	lh3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lh3.add_theme_font_size_override("font_size", 12)
	lh3.add_theme_color_override("font_color", Color(0.50, 1.0, 0.72))
	CicThemeType.apply_bold(lh3)
	lh3_hdr.add_child(lh3)
	saved_pager = CicPagedListType.new(6, 1, 4)
	saved_pager.attach_pager_to(lh3_hdr)
	lv.add_child(saved_pager)
	saved_list_box = saved_pager.content_box as VBoxContainer

	# Center Column: Name, Space Budget & Modular Slot Counters
	var cp := PanelContainer.new()
	cp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cp.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.36, 0.76, 0.96, 0.88), 0.20, 3, 10.0, 8.0))
	cols.add_child(cp)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 4)
	cp.add_child(cv)

	var cfg_strip := CicWidgetsType.make_header_strip(Color(0.42, 0.86, 1.0), 8.0, 4.0)
	cv.add_child(cfg_strip)
	var cfg_lbl := Label.new()
	cfg_lbl.text = "WARSHIP CONFIGURATION"
	cfg_lbl.add_theme_font_size_override("font_size", 12)
	cfg_lbl.add_theme_color_override("font_color", Color(0.58, 0.92, 1.0))
	CicThemeType.apply_bold(cfg_lbl)
	cfg_strip.add_child(cfg_lbl)

	var nh := HBoxContainer.new()
	nh.add_theme_constant_override("separation", 8)
	cv.add_child(nh)
	var nl := Label.new()
	nl.text = "Class Name:"
	CicThemeType.apply_bold(nl)
	nh.add_child(nl)
	name_edit = LineEdit.new()
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.placeholder_text = "e.g. Saganami-B"
	name_edit.text_changed.connect(func(nt: String) -> void:
		working_design["name"] = nt
	)
	nh.add_child(name_edit)

	arch_lbl = Label.new()
	arch_lbl.add_theme_font_size_override("font_size", 11)
	arch_lbl.add_theme_color_override("font_color", Color(0.75, 0.85, 0.94))
	cv.add_child(arch_lbl)

	var sp_row := HBoxContainer.new()
	sp_row.add_theme_constant_override("separation", 8)
	cv.add_child(sp_row)
	space_lbl = Label.new()
	space_lbl.text = "Internal Space: 0 / 260"
	CicThemeType.apply_bold(space_lbl)
	sp_row.add_child(space_lbl)
	space_bar = ProgressBar.new()
	space_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	space_bar.show_percentage = false
	space_bar.custom_minimum_size = Vector2(0.0, 11.0)
	var sp_bg := StyleBoxFlat.new()
	sp_bg.bg_color = Color(0.06, 0.10, 0.16, 0.95)
	sp_bg.border_color = Color(0.24, 0.44, 0.62, 0.55)
	sp_bg.set_border_width_all(1)
	sp_bg.set_corner_radius_all(2)
	space_bar.add_theme_stylebox_override("background", sp_bg)
	_space_fill_sb = StyleBoxFlat.new()
	_space_fill_sb.bg_color = Color(0.32, 0.90, 0.64, 0.95)
	_space_fill_sb.set_corner_radius_all(2)
	space_bar.add_theme_stylebox_override("fill", _space_fill_sb)
	sp_row.add_child(space_bar)

	# Build 151: No-scroll center column — mount component steppers directly above a compact hit-location grid.
	slots_box = VBoxContainer.new()
	slots_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slots_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	slots_box.add_theme_constant_override("separation", 3)
	cv.add_child(slots_box)

	var gh := Label.new()
	gh.text = "GENERATED 11x19 SITS HIT-LOCATION GRID (HOVER ANY COMPARTMENT FOR DETAILS)"
	gh.add_theme_font_size_override("font_size", 10)
	gh.add_theme_color_override("font_color", Color(0.58, 0.90, 1.0))
	CicThemeType.apply_bold(gh)
	cv.add_child(gh)
	grid_preview = HitGridPreviewType.new()
	grid_preview.custom_minimum_size = Vector2(360.0, 145.0)
	cv.add_child(grid_preview)

	# Right Column: Live Specs, Build Requirements & Save Button
	var rp := PanelContainer.new()
	rp.custom_minimum_size = Vector2(315.0, 0.0)
	rp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rp.add_theme_stylebox_override("panel", CicWidgetsType.make_card_style(Color(0.88, 0.70, 0.30, 0.86), 0.18, 2, 10.0, 8.0))
	cols.add_child(rp)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 6)
	rp.add_child(rv)
	var rh_strip := CicWidgetsType.make_header_strip(Color(0.98, 0.82, 0.36), 8.0, 5.0)
	rv.add_child(rh_strip)
	var rh := Label.new()
	rh.text = "PROJECTED WARSHIP SPECS"
	rh.add_theme_font_size_override("font_size", 13)
	rh.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	CicThemeType.apply_bold(rh)
	rh_strip.add_child(rh)
	plate_preview = ShipPlatePreviewType.new()
	plate_preview.custom_minimum_size = Vector2(290.0, 114.0)
	rv.add_child(plate_preview)
	specs_box = RichTextLabel.new()
	specs_box.bbcode_enabled = true
	specs_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	specs_box.add_theme_font_size_override("normal_font_size", 12)
	rv.add_child(specs_box)

	err_lbl = Label.new()
	err_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	err_lbl.add_theme_color_override("font_color", Color(1.0, 0.42, 0.36))
	err_lbl.visible = false
	CicThemeType.apply_bold(err_lbl)
	rv.add_child(err_lbl)

	save_btn = Button.new()
	save_btn.text = "Save Class to BuShips Catalog"
	save_btn.custom_minimum_size = Vector2(0.0, 36.0)
	save_btn.add_theme_color_override("font_color", Color(0.45, 1.0, 0.68))
	save_btn.pressed.connect(_on_save_pressed)
	rv.add_child(save_btn)


func reset_working_design() -> void:
	working_design = {}
	_bound_state_id = 0
	if saved_pager != null:
		saved_pager.reset_page()


func refresh(st: StrategicStateType) -> void:
	if st != null:
		var inst_id := st.get_instance_id()
		if inst_id != _bound_state_id:
			_bound_state_id = inst_id
			working_design = {}
	else:
		_bound_state_id = 0
		working_design = {}
	state = st
	if state == null or saved_list_box == null:
		return
	if working_design.is_empty():
		working_design = ShipDesignerType.make_default_design("ca", state.player_faction)
	# Populate clone dropdown with faction's historical classes
	clone_opt.clear()
	var fdef: Dictionary = StrategicStateType.FACTION_DEFS[state.player_faction]
	var pool: Array = fdef.get("ship_pool", [])
	for i in range(pool.size()):
		var cid := str(pool[i])
		clone_opt.add_item(StrategicStateType.class_label(cid))
		clone_opt.set_item_metadata(i, cid)
	_refresh_saved_list()
	_refresh_editor()


func _refresh_saved_list() -> void:
	for ch in saved_list_box.get_children():
		ch.queue_free()
	var any := false
	for did in state.custom_designs.keys():
		var cd: Dictionary = state.custom_designs[did]
		if str(cd.get("faction", "")) != state.player_faction:
			continue
		any = true
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = state.class_label_for(str(did))
		var cap_d := cd.duplicate(true)
		b.pressed.connect(func() -> void:
			working_design = cap_d.duplicate(true)
			_refresh_editor()
		)
		saved_list_box.add_child(b)
	if not any:
		var e := Label.new()
		e.text = "No custom classes yet. Design one and click Save!"
		e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		e.add_theme_font_size_override("font_size", 11)
		e.add_theme_color_override("font_color", Color(0.66, 0.76, 0.86))
		saved_list_box.add_child(e)
	if saved_pager != null:
		saved_pager.sync_pages()


func _refresh_editor() -> void:
	if state == null or slots_box == null:
		return
	var emp: Dictionary = state.empires.get(state.player_faction, {})
	var ev := ShipDesignerType.evaluate_design(working_design, emp)
	var d: Dictionary = ev["design"]
	working_design = d
	if name_edit.text != str(d["name"]):
		name_edit.text = str(d["name"])
	var hf := str(d["hull_frame"])
	for k in _frame_btns.keys():
		var fb: Button = _frame_btns[k]
		var is_sel_f: bool = (str(k) == hf)
		fb.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", is_sel_f))
		fb.add_theme_color_override("font_color", Color(0.45, 0.96, 1.0) if is_sel_f else Color(0.84, 0.90, 0.96))
	var fdef: Dictionary = ShipDesignerType.HULL_FRAMES[hf]
	var is_pod := bool(ev["pod_layer"])
	var is_clac := bool(ev.get("clac_carrier", false))
	var is_lac := bool(ev.get("is_lac_squadron", false))
	var pod_unlocked := BuResType.pod_layers_unlocked(emp)
	var clac_unlocked := BuResType.clac_unlocked(emp)
	if arch_conv_btn != null and arch_pod_btn != null:
		arch_conv_btn.modulate = Color(0.55, 1.0, 0.78) if not is_pod else Color(0.76, 0.82, 0.88)
		arch_pod_btn.disabled = (not pod_unlocked) or is_clac or is_lac
		if is_clac or is_lac:
			arch_pod_btn.tooltip_text = "Pod-Layer architecture is not available on LAC or CLAC frames."
			arch_pod_btn.modulate = Color(0.60, 0.60, 0.62)
		elif not pod_unlocked:
			arch_pod_btn.tooltip_text = "Locked — Requires BuRes Missiles Level 3 (External Missile Pod Doctrine). Conventional ships cannot be refitted into Pod-Layers."
			arch_pod_btn.modulate = Color(0.65, 0.62, 0.58)
		else:
			arch_pod_btn.tooltip_text = "Pod-Layer (P) hollow-spine hull — rolls external 10-missile pods per cycle. Conventional ships cannot be refitted into Pod-Layers."
			arch_pod_btn.modulate = Color(0.35, 0.96, 1.0) if is_pod else Color(0.76, 0.86, 0.94)
	if is_clac:
		arch_lbl.text = "%s Frame (%s) · Carrier Architecture (Internal LAC Bays & FTL Control Links)" % [
			str(fdef["label"]), str(ev["role"])]
		arch_lbl.add_theme_color_override("font_color", Color(0.32, 0.92, 0.68))
	elif is_lac:
		var lac_tier_txt := "Advanced Multi-Crew LAC Squadron (6x craft, grasers unlocked)" if clac_unlocked else "Basic Patrol/Customs LAC Squadron (6x craft — unlock CLAC tech for grasers)"
		arch_lbl.text = "%s Frame (%s) · %s" % [str(fdef["label"]), str(ev["role"]), lac_tier_txt]
		arch_lbl.add_theme_color_override("font_color", Color(0.42, 0.96, 0.76))
	elif is_pod:
		arch_lbl.text = "%s Frame (%s) · Pod-Layer Architecture (Hollow Spine — external missile pods)" % [
			str(fdef["label"]), str(ev["role"])]
		arch_lbl.add_theme_color_override("font_color", Color(0.35, 0.94, 1.0))
	else:
		arch_lbl.text = "%s Frame (%s) · Conventional Architecture (cannot refit into Pod-Layer)" % [
			str(fdef["label"]), str(ev["role"])]
		arch_lbl.add_theme_color_override("font_color", Color(0.75, 0.85, 0.94))

	var s_used := int(ev["space_used"])
	var s_max := int(ev["space_max"])
	space_lbl.text = "Internal Space: %d / %d" % [s_used, s_max]
	space_lbl.add_theme_color_override("font_color", Color(1.0, 0.42, 0.36) if s_used > s_max else Color(0.50, 1.0, 0.72))
	if _space_fill_sb != null:
		_space_fill_sb.bg_color = Color(0.96, 0.34, 0.32, 0.95) if s_used > s_max else Color(0.32, 0.90, 0.64, 0.95)
	space_bar.max_value = float(s_max)
	space_bar.value = float(mini(s_used, s_max))

	for ch in slots_box.get_children():
		ch.queue_free()
	var bm_max := maxi(0, int(int(fdef["max_bm"]) / 2)) if is_pod else int(fdef["max_bm"])
	var bg_max := 0 if (is_lac and not clac_unlocked) else int(fdef["max_bg"])
	var cgw_max := 0 if (is_lac and not clac_unlocked) else int(fdef["max_cg_w"])
	var off_specs: Array = []
	if is_pod:
		off_specs.append(["pod_roll_rate", "Pod Roll Rate (pods/cyc)", 1, int(fdef["max_pod_roll"]), 1, "External missile pods rolled from the hollow spine per tactical cycle (10 missiles/pod). Spine 'pod' hits degrade roll rate."])
		off_specs.append(["pod_capacity", "Pod Capacity (pods x 10 msl)", 8, int(fdef["max_pods"]), 4, "Total external missile pods stowed along the hollow spine (each pod holds 10 anti-ship missiles)."])
	if is_clac:
		off_specs.append(["lac_bays", "LAC Bay Capacity (sqns)", 4, int(fdef.get("max_lac_bays", 8)), 1, "Number of 6-craft Multi-Crew LAC Squadrons carried in internal hangar bays. Spine 'bay' hits can knock out embarked craft."])
		off_specs.append(["lac_launch_rate", "LAC Launch Rate (sqns/cyc)", 2, int(fdef.get("max_lac_launch", 4)), 1, "Maximum LAC squadrons launched or recovered per tactical cycle. Degrades if 'bay' cells are damaged."])
	off_specs.append_array([
		["broadside_missiles", "Broadside Missiles (per side)", 0, bm_max, 1, "Missile launchers on Port & Starboard broadsides. Sets main volley size (halved on Pod-Layer hulls to clear the spine bay)."],
		["broadside_lasers", "Broadside Lasers (per side)", 0, int(fdef["max_bl"]), 1, "Close-in laser mounts (1-column beam span)."],
		["broadside_grasers", "Broadside Grasers (per side)", 0, bg_max, 1, "Heavy capital grasers (3-column beam span). LAC grasers require BuRes Propulsion Lv 3 + Logistics Lv 2."],
		["chase_missiles", "Chase Missiles (Fwd & Aft)", 0, int(fdef["max_cm_w"]), 1, "Hammerhead missile launchers for pursuit and stern defense."],
		["chase_lasers", "Chase Lasers (Fwd & Aft)", 0, int(fdef["max_cl_w"]), 1, "Hammerhead laser mounts."],
		["chase_grasers", "Chase Grasers (Fwd & Aft)", 0, cgw_max, 1, "Heavy hammerhead grasers (CA+ hulls, or advanced Shrike-tier LACs)."],
		["salvo_depth", "Magazine Depth (salvos/tube)", 10, 30, 2, "Total salvos per launcher. Deeper magazines carry more missiles but add more volatile 'mag' boxes to your hit-location grid!"],
	])
	var def_specs: Array = [
		["cm_depth", "Countermissile Storage Tier", 1, 4, 1, "Size of onboard countermissile magazines for long engagements."],
		["pd_clusters", "Point Defense Clusters", 1, int(fdef["max_pd"]), 1, "Close-in laser clusters per broadside that shoot down incoming missiles."],
		["cm_launchers", "Countermissile Launchers", 1, int(fdef["max_cml"]), 1, "Active countermissile launchers per broadside."],
		["ecm_suite", "ECM Jamming Suite", 1, int(fdef["max_ecm"]), 1, "Electronic warfare track strength against hostile missile guidance."],
		["decoys", "Decoy Racks (per broadside)", 0, int(fdef["max_decoys"]), 1, "Expendable missile decoys that shift ECM columns on large salvos."],
		["sidewall_tier", "Sidewall Generator Tier", 1, int(fdef["max_sidewall"]), 1, "Deflects incoming hits. Tier 5 unlocks at BuRes Defenses Lv 2."],
		["core_armor", "Core Armor Thickness", 0, int(fdef["max_armor"]), 1, "Extra damage points required to pierce into or out of the inner core (SI/Bridge/CIC)."],
		["drive_tier", "Impeller Drive Rating", 1, 3, 1, "1=Standard, 2=High-Output (+1 thrust), 3=Overdrive (+2 thrust, unlocks at BuRes Propulsion Lv 2)."],
	]

	var cols_box := HBoxContainer.new()
	cols_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols_box.add_theme_constant_override("separation", 16)
	slots_box.add_child(cols_box)

	var col_groups := [
		["OFFENSIVE & ORDNANCE SYSTEMS", Color(1.0, 0.62, 0.45), off_specs],
		["DEFENSIVE, EW & HULL SYSTEMS", Color(0.48, 0.88, 1.0), def_specs],
	]
	for cg in col_groups:
		var col_v := VBoxContainer.new()
		col_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col_v.add_theme_constant_override("separation", 2)
		cols_box.add_child(col_v)

		var hdr := Label.new()
		hdr.text = str(cg[0])
		hdr.add_theme_font_size_override("font_size", 10)
		hdr.add_theme_color_override("font_color", Color(cg[1]))
		CicThemeType.apply_bold(hdr)
		col_v.add_child(hdr)

		for sp in (cg[2] as Array):
			var key := str(sp[0])
			var lbl_txt := str(sp[1])
			var min_v := int(sp[2])
			var max_v := int(sp[3])
			var step_v := int(sp[4])
			var tip := str(sp[5])
			if max_v <= 0 and min_v == 0:
				continue
			var cur_v := int(d[key])
			var hb := HBoxContainer.new()
			hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hb.add_theme_constant_override("separation", 4)
			col_v.add_child(hb)
			var l := Label.new()
			l.text = lbl_txt
			l.add_theme_font_size_override("font_size", 11)
			l.tooltip_text = tip
			l.mouse_filter = Control.MOUSE_FILTER_STOP
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.custom_minimum_size = Vector2(165.0, 0.0)
			hb.add_child(l)
			var minus_b := Button.new()
			minus_b.text = "-"
			minus_b.add_theme_font_size_override("font_size", 11)
			minus_b.custom_minimum_size = Vector2(24.0, 22.0)
			minus_b.disabled = cur_v <= min_v
			var cap_k := key
			var cap_step := step_v
			minus_b.pressed.connect(func() -> void:
				working_design[cap_k] = int(working_design[cap_k]) - cap_step
				_refresh_editor()
			)
			hb.add_child(minus_b)
			var vl := Label.new()
			vl.text = "%d" % cur_v
			vl.add_theme_font_size_override("font_size", 11)
			vl.custom_minimum_size = Vector2(30.0, 0.0)
			vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			vl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45))
			CicThemeType.apply_bold(vl)
			hb.add_child(vl)
			var plus_b := Button.new()
			plus_b.text = "+"
			plus_b.add_theme_font_size_override("font_size", 11)
			plus_b.custom_minimum_size = Vector2(24.0, 22.0)
			var eff_max := max_v
			var lock_tip := ""
			if key == "sidewall_tier" and max_v >= 5 and BuResType.field_level(emp, "defenses") < 2:
				eff_max = 4
				if cur_v >= eff_max:
					lock_tip = "Tech Locked: Sidewall Tier 5 requires BuRes Defenses Lv 2 (currently Lv %d)." % BuResType.field_level(emp, "defenses")
			elif key == "drive_tier" and max_v >= 3 and BuResType.field_level(emp, "propulsion") < 2:
				eff_max = 2
				if cur_v >= eff_max:
					lock_tip = "Tech Locked: Overdrive (Tier 3) requires BuRes Propulsion Lv 2 (currently Lv %d)." % BuResType.field_level(emp, "propulsion")
			plus_b.disabled = cur_v >= eff_max
			if lock_tip != "":
				plus_b.tooltip_text = lock_tip
				plus_b.modulate = Color(0.85, 0.72, 0.58)
			else:
				plus_b.tooltip_text = tip
			plus_b.pressed.connect(func() -> void:
				working_design[cap_k] = int(working_design[cap_k]) + cap_step
				_refresh_editor()
			)
			hb.add_child(plus_b)

	if plate_preview != null:
		var p_col := Color(0.28, 0.92, 0.68) if (is_clac or is_lac) else (Color(0.35, 0.90, 1.0) if is_pod else Color(0.95, 0.80, 0.36))
		plate_preview.configure(
			str(state.player_faction),
			hf,
			str(d.get("class_id", "")),
			str(d.get("name", "Custom Design")),
			str(ev["role"]),
			p_col,
			is_pod,
			is_clac,
			is_lac
		)
	var spec_lines := PackedStringArray([
		"[b]Displacement:[/b] %d kt  (%s · Scale %d · %d Hull Boxes)" % [roundi(float(ev["tons"]) / 1000.0), str(ev["role"]), int(ev["scale"]), int(ev["hull_boxes"])],
		"[b]Broadside:[/b] %dM · %dL · %dG   |   [b]Chase:[/b] %dM · %dL · %dG" % [
			int(d["broadside_missiles"]), int(d["broadside_lasers"]), int(d["broadside_grasers"]),
			int(d["chase_missiles"]), int(d["chase_lasers"]), int(d["chase_grasers"])],
	])
	if is_pod:
		spec_lines.append("[color=#45f0ff][b]POD BAY:[/b] %d pods/cyc · %d pods (%d pod missiles)[/color]" % [
			int(ev["pod_roll_rate"]), int(ev["pod_capacity"]), int(ev["pod_missiles"])])
	if is_clac:
		spec_lines.append("[color=#45f0a8][b]LAC CARRIER BAYS:[/b] %d Squadrons (%d craft) · Launch %d sqns/cyc · 160 Control Links[/color]" % [
			int(ev["lac_bays_max"]), int(ev["lac_bays_max"]) * 6, int(ev["lac_launch_rate"])])
	elif is_lac:
		spec_lines.append("[color=#45f0a8][b]LAC SQUADRON:[/b] 6 Multi-Crew Craft · 12 Control Links · Shares Fleet/CLAC Links[/color]")
	spec_lines.append("[b]Magazines:[/b] %d Missiles (Size %d) · %d Countermissiles" % [int(ev["total_missiles"]), int(ev["missile_size"]), int(ev["total_cms"])])
	spec_lines.append("[b]Defenses:[/b] Sidewall %d · Core Armor %d · PD %d · CM %d · ECM %d" % [
		int(ev["sidewall_start"]), int(ev["core_armor"]), int(d["pd_clusters"]), int(d["cm_launchers"]), int(d["ecm_suite"])])
	spec_lines.append("[b]Propulsion:[/b] Max Thrust %d   |   [b]Combat Rating:[/b] %.0f" % [int(ev["max_thrust"]), float(ev["combat_power"])])
	spec_lines.append("")
	spec_lines.append("[color=#ffe066][b]SHIPYARD BUILD REQUIREMENTS[/b][/color]")
	spec_lines.append("  Cost: [b]%d Cr[/b] · [b]%d Spares[/b] · [b]%d Crew[/b]" % [int(ev["cost_cr"]), int(ev["cost_spares"]), int(ev["crew_req"])])
	spec_lines.append("  Build Time: [b]%d days[/b] (Tier %d Yard · %d slip%s)" % [
		roundi(float(ev["build_days"])), int(ev["min_yard_tier"]), int(ev["slip_weight"]), "" if int(ev["slip_weight"]) == 1 else "s"])
	spec_lines.append("  Annual Hull Upkeep: [color=#ff9a76]-%d Cr/yr[/color]" % int(ev["upkeep_cr"]))
	specs_box.text = "\n".join(spec_lines)

	grid_preview.set_rows(ShipDesignerType.generate_hit_location_rows(d))
	var ok := bool(ev["valid"])
	err_lbl.visible = not ok
	err_lbl.text = str(ev["error"])
	save_btn.disabled = not ok
	save_btn.add_theme_stylebox_override("normal", CicThemeType.make_button_style("normal", ok))
	GameSettingsType.apply_scale_to_tree(self)


func _on_save_pressed() -> void:
	if state == null:
		return
	working_design["name"] = name_edit.text
	working_design["faction"] = state.player_faction
	var res := state.register_custom_design(working_design)
	if bool(res.get("ok", false)):
		working_design = (res["design"] as Dictionary).duplicate(true)
		_refresh_saved_list()
		_refresh_editor()
	design_saved.emit(str(res.get("msg", "")))
