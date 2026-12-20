extends ColorRect

signal battle_started(selected_units: Array[String])
signal back_to_menu

const MAX_LOADOUT: int = 6
const SPICE_UNITS = ["gung_am", "que_hoi"]
const CH2_MAX_SPICES: int = 1

const UNIT_META: Dictionary = {
	"chum_u_men": {"cost": 50, "cd": 4.5, "sprite": "res://assets/sprites/chum_u_men.png", "ch": 1},
	"ruou_so_khai": {"cost": 100, "cd": 5.5, "sprite": "res://assets/sprites/ruou_so_khai.png", "ch": 1},
	"lu_dat_nung": {"cost": 50, "cd": 11.0, "sprite": "res://assets/sprites/lu_dat_nung.png", "ch": 1},
	"binh_ruou_vo": {"cost": 75, "cd": 15.0, "sprite": "res://assets/sprites/binh_ruou_vo.png", "ch": 1},
	"gung_am": {"cost": 40, "cd": 10.0, "sprite": "res://assets/sprites/gung_am.png", "ch": 1},
	"que_hoi": {"cost": 60, "cd": 15.0, "sprite": "res://assets/sprites/que_hoi.png", "ch": 1},
	"binh_ruou_tran_men": {"cost": 75, "cd": 14.0, "sprite": "res://assets/sprites/binh_ruou_vo.png", "ch": 1, "tint": Color(0.68, 0.96, 1.0, 1.0)},
	"ruou_u_dat": {"cost": 60, "cd": 14.0, "sprite": "res://assets/sprites/ruou_u_dat.png", "ch": 2},
	"binh_thanh_loc": {"cost": 70, "cd": 12.0, "sprite": "res://assets/sprites/binh_thanh_loc.png", "ch": 2},
	"ruou_le_nghi": {"cost": 85, "cd": 14.0, "sprite": "res://assets/sprites/ruou_le_nghi.png", "ch": 2},
}

const ENEMY_META: Dictionary = {
	"zombie_co_dai": {"sprite": "res://assets/sprites/zombie_co_dai_sheet.png", "sheet": "1x4"},
	"zombie_vac_go": {"sprite": "res://assets/sprites/zombie_vac_go.png", "sheet": "1x4"},
	"zombie_cung_thu": {"sprite": "res://assets/sprites/zombie_cung_thu.png", "sheet": "1x4"},
	"zombie_xe_thang": {"sprite": "res://assets/sprites/zombie_xe_thang.png", "sheet": "1x4"},
	"zombie_cam_khien": {"sprite": "res://assets/sprites/zombie_cam_khien.png", "sheet": "1x4"},
	"zombie_ky_binh": {"sprite": "res://assets/sprites/zombie_ky_binh.png", "sheet": "1x4"},
	"zombie_may_ban_da": {"sprite": "res://assets/sprites/zombie_may_ban_da.png", "sheet": "1x4"},
	"zombie_ton_tu": {"sprite": "res://assets/sprites/zombie_ton_tu.png", "sheet": "1x4"},
	"zombie_ba_tu": {"sprite": "res://assets/sprites/zombie_ba_tu.png", "sheet": "multi4"},
	"zombie_cam_giao": {"sprite": "res://assets/sprites/zombie_cam_giao.png", "sheet": "multi4"},
	"zombie_tuong_chi_huy": {"sprite": "res://assets/sprites/zombie_tuong_chi_huy.png", "sheet": "multi4"},
	"zombie_cuoi_voi": {"sprite": "res://assets/sprites/zombie_cuoi_voi.png", "sheet": "multi4"},
	"zombie_cuong_loan": {"sprite": "res://assets/sprites/zombie_cuong_loan.png", "sheet": "multi4"},
	"vua_darius": {"sprite": "res://assets/sprites/vua_darius.png", "sheet": "multi4"},
	"zombie_ba_tu_phalanx": {"sprite": "res://assets/sprites/zombie_ba_tu.png", "sheet": "multi4"},
	"zombie_tuong_ba_tu": {"sprite": "res://assets/sprites/vua_darius.png", "sheet": "multi4"},
}

var _is_open: bool = false
var _chapter_num: int = 1
var _level_num: int = 1
var _stage_title_fallback: String = ""
var _stage_sub_fallback: String = ""
var _unlocked_units: Array[String] = []
var _recommended_units: Array[String] = []
var _selected_units: Array[String] = []
var _enemy_types: Array[String] = []
var _hovered_unit_id: String = ""
var _icon_cache: Dictionary = {}

@onready var main_panel: PanelContainer = $MainPanel
@onready var stage_title_label: Label = $MainPanel/Margin/VBox/HeaderRow/TitleCol/StageTitleLabel
@onready var stage_sub_label: Label = $MainPanel/Margin/VBox/HeaderRow/TitleCol/StageSubLabel
@onready var btn_lang: Button = $MainPanel/Margin/VBox/HeaderRow/BtnLang
@onready var btn_back_menu: Button = $MainPanel/Margin/VBox/HeaderRow/BtnBackMenu

@onready var enemy_header_label: Label = $MainPanel/Margin/VBox/EnemySection/EnemyMargin/EnemyVBox/EnemyHeaderLabel
@onready var enemy_list: HBoxContainer = $MainPanel/Margin/VBox/EnemySection/EnemyMargin/EnemyVBox/EnemyScroll/EnemyList

@onready var loadout_header_label: Label = $MainPanel/Margin/VBox/LoadoutSection/LoadoutMargin/LoadoutVBox/LoadoutHeaderRow/LoadoutHeaderLabel
@onready var loadout_count_label: Label = $MainPanel/Margin/VBox/LoadoutSection/LoadoutMargin/LoadoutVBox/LoadoutHeaderRow/LoadoutCountLabel
@onready var loadout_slots: HBoxContainer = $MainPanel/Margin/VBox/LoadoutSection/LoadoutMargin/LoadoutVBox/LoadoutSlots

@onready var vault_header_label: Label = $MainPanel/Margin/VBox/VaultSection/VaultMargin/VaultVBox/VaultHeaderRow/VaultHeaderLabel
@onready var spice_rule_label: Label = $MainPanel/Margin/VBox/VaultSection/VaultMargin/VaultVBox/VaultHeaderRow/SpiceRuleLabel
@onready var vault_grid: GridContainer = $MainPanel/Margin/VBox/VaultSection/VaultMargin/VaultVBox/VaultScroll/VaultGrid

@onready var footer_hint_label: Label = $MainPanel/Margin/VBox/FooterRow/FooterHintLabel
@onready var btn_reset_recommended: Button = $MainPanel/Margin/VBox/FooterRow/BtnRecommended
@onready var btn_start_battle: Button = $MainPanel/Margin/VBox/FooterRow/BtnStartBattle

@onready var hover_tooltip: PanelContainer = $HoverTooltip
@onready var tooltip_name_label: Label = $HoverTooltip/Margin/VBox/NameLabel
@onready var tooltip_stats_label: Label = $HoverTooltip/Margin/VBox/StatsLabel
@onready var tooltip_desc_label: RichTextLabel = $HoverTooltip/Margin/VBox/DescLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	hover_tooltip.visible = false
	btn_lang.pressed.connect(_on_lang_pressed)
	btn_back_menu.pressed.connect(_on_back_menu_pressed)
	btn_reset_recommended.pressed.connect(_on_reset_recommended_pressed)
	btn_start_battle.pressed.connect(_on_start_battle_pressed)
	if LocaleManager != null:
		LocaleManager.language_changed.connect(_on_language_changed)


func _exit_tree() -> void:
	if LocaleManager != null and LocaleManager.language_changed.is_connected(_on_language_changed):
		LocaleManager.language_changed.disconnect(_on_language_changed)


func _process(_delta: float) -> void:
	if _is_open and hover_tooltip.visible:
		_position_tooltip(get_viewport().get_mouse_position())


func _unhandled_key_input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			if not _selected_units.is_empty():
				_on_start_battle_pressed()
				get_viewport().set_input_as_handled()


func is_open() -> bool:
	return _is_open


func open_selection(
	chapter_num: int,
	level_num: int,
	stage_title: String,
	stage_subtitle: String,
	unlocked_units: Array[String],
	recommended_units: Array[String],
	enemy_types: Array[String]
) -> void:
	_chapter_num = chapter_num
	_level_num = level_num
	_stage_title_fallback = stage_title
	_stage_sub_fallback = stage_subtitle

	_unlocked_units = []
	for uid in unlocked_units:
		if UNIT_META.has(uid) and not _unlocked_units.has(uid):
			_unlocked_units.append(uid)

	_recommended_units = []
	var rec_spices: int = 0
	for uid in recommended_units:
		if _unlocked_units.has(uid) and not _recommended_units.has(uid):
			if _chapter_num == 2 and SPICE_UNITS.has(uid):
				if rec_spices >= CH2_MAX_SPICES:
					continue
				rec_spices += 1
			_recommended_units.append(uid)
		if _recommended_units.size() >= MAX_LOADOUT:
			break
	if _recommended_units.is_empty():
		for uid in _unlocked_units:
			if _chapter_num == 2 and SPICE_UNITS.has(uid):
				if rec_spices >= CH2_MAX_SPICES:
					continue
				rec_spices += 1
			_recommended_units.append(uid)
			if _recommended_units.size() >= MAX_LOADOUT:
				break

	_selected_units = []
	for uid in _recommended_units:
		_selected_units.append(uid)

	_enemy_types = []
	for eid in enemy_types:
		if eid != "" and not _enemy_types.has(eid):
			_enemy_types.append(eid)

	_hovered_unit_id = ""
	hover_tooltip.visible = false
	_is_open = true
	visible = true
	_refresh_all()

	main_panel.scale = Vector2(0.94, 0.94)
	main_panel.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(main_panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(main_panel, "modulate:a", 1.0, 0.16)


func force_close() -> void:
	_is_open = false
	_hovered_unit_id = ""
	hover_tooltip.visible = false
	visible = false


func _on_lang_pressed() -> void:
	if LocaleManager != null:
		LocaleManager.toggle_language()


func _on_language_changed(_new_lang: String) -> void:
	if _is_open:
		_refresh_all()


func _refresh_all() -> void:
	var title_key: String = "ch%d.levels.%d.title" % [_chapter_num, _level_num]
	var sub_key: String = "ch%d.levels.%d.subtitle" % [_chapter_num, _level_num]
	var loc_title: String = LocaleManager.t_or(title_key, _stage_title_fallback)
	var loc_sub: String = LocaleManager.t_or(sub_key, _stage_sub_fallback)

	stage_title_label.text = LocaleManager.t("ui.select.stage_header", {
		"chapter": _chapter_num,
		"level": _level_num,
		"title": loc_title,
	})
	stage_sub_label.text = loc_sub
	btn_lang.text = LocaleManager.get_toggle_button_text()
	btn_lang.tooltip_text = LocaleManager.t("ui.lang_tooltip")
	btn_back_menu.text = LocaleManager.t("ui.select.back_menu")

	enemy_header_label.text = LocaleManager.t("ui.select.enemies_header")
	loadout_header_label.text = LocaleManager.t("ui.select.loadout_header")
	loadout_count_label.text = LocaleManager.t("ui.select.loadout_count", {
		"count": _selected_units.size(),
		"max": MAX_LOADOUT,
	})
	vault_header_label.text = LocaleManager.t("ui.select.vault_header")
	if _chapter_num == 2:
		var used_spices: int = _count_selected_spices()
		spice_rule_label.visible = true
		spice_rule_label.text = LocaleManager.t("ui.select.ch2_spice_rule", {
			"used": used_spices,
			"max": CH2_MAX_SPICES,
		})
		spice_rule_label.add_theme_color_override(
			"font_color",
			Color(1.0, 0.54, 0.36, 1.0) if used_spices >= CH2_MAX_SPICES else Color(1.0, 0.84, 0.42, 1.0)
		)
	else:
		spice_rule_label.visible = false
	footer_hint_label.text = LocaleManager.t("ui.select.hover_hint_ch2") if _chapter_num == 2 else LocaleManager.t("ui.select.hover_hint")
	btn_reset_recommended.text = LocaleManager.t("ui.select.recommended_btn")
	btn_start_battle.text = LocaleManager.t("ui.select.start_btn")
	btn_start_battle.disabled = _selected_units.is_empty()

	_rebuild_enemy_preview()
	_rebuild_loadout_slots()
	_rebuild_vault_grid()

	if _hovered_unit_id != "":
		_show_tooltip(_hovered_unit_id)


func _rebuild_enemy_preview() -> void:
	for child in enemy_list.get_children():
		child.queue_free()

	for eid in _enemy_types:
		var chip := PanelContainer.new()
		chip.custom_minimum_size = Vector2(142, 64)
		chip.add_theme_stylebox_override("panel", _make_chip_style(Color(0.24, 0.13, 0.11, 0.95), Color(0.84, 0.42, 0.32, 0.9)))

		var margin := MarginContainer.new()
		margin.add_theme_constant_override("margin_left", 8)
		margin.add_theme_constant_override("margin_top", 4)
		margin.add_theme_constant_override("margin_right", 8)
		margin.add_theme_constant_override("margin_bottom", 4)
		chip.add_child(margin)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 6)
		margin.add_child(hbox)

		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(46, 50)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture = _get_enemy_icon(eid)
		hbox.add_child(icon)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.text = _get_enemy_display_name(eid)
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.80, 1.0))
		hbox.add_child(lbl)

		enemy_list.add_child(chip)


func _rebuild_loadout_slots() -> void:
	for child in loadout_slots.get_children():
		child.queue_free()

	for i in range(MAX_LOADOUT):
		if i < _selected_units.size():
			var uid: String = _selected_units[i]
			var card: Button = _create_unit_card(uid, true, true)
			loadout_slots.add_child(card)
		else:
			var empty_slot := PanelContainer.new()
			empty_slot.custom_minimum_size = Vector2(150, 74)
			empty_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			empty_slot.add_theme_stylebox_override("panel", _make_chip_style(Color(0.13, 0.10, 0.08, 0.72), Color(0.45, 0.37, 0.25, 0.65)))
			var lbl := Label.new()
			lbl.text = LocaleManager.t("ui.select.empty_slot", {"num": i + 1})
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lbl.add_theme_font_size_override("font_size", 12)
			lbl.add_theme_color_override("font_color", Color(0.65, 0.58, 0.48, 0.7))
			empty_slot.add_child(lbl)
			loadout_slots.add_child(empty_slot)


func _rebuild_vault_grid() -> void:
	for child in vault_grid.get_children():
		child.queue_free()

	for uid in _unlocked_units:
		var is_picked: bool = _selected_units.has(uid)
		var card: Button = _create_unit_card(uid, is_picked, false)
		vault_grid.add_child(card)


func _count_selected_spices() -> int:
	var count: int = 0
	for uid in _selected_units:
		if SPICE_UNITS.has(uid):
			count += 1
	return count


func _is_spice_blocked(unit_id: String, in_loadout: bool, is_selected: bool) -> bool:
	if in_loadout or is_selected or _chapter_num != 2:
		return false
	return SPICE_UNITS.has(unit_id) and _count_selected_spices() >= CH2_MAX_SPICES


func _create_unit_card(unit_id: String, is_selected: bool, in_loadout: bool) -> Button:
	var meta: Dictionary = UNIT_META.get(unit_id, {})
	var cost: int = int(meta.get("cost", 50))
	var ch_num: int = int(meta.get("ch", 1))
	var spice_blocked: bool = _is_spice_blocked(unit_id, in_loadout, is_selected)
	var is_full_unpicked: bool = (not in_loadout) and (not is_selected) and (_selected_units.size() >= MAX_LOADOUT)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(150, 74) if in_loadout else Vector2(174, 78)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN if spice_blocked else Control.CURSOR_POINTING_HAND

	var bg_col: Color
	var border_col: Color
	if spice_blocked:
		bg_col = Color(0.20, 0.12, 0.11, 0.86)
		border_col = Color(0.76, 0.34, 0.28, 0.85)
	elif is_selected:
		bg_col = Color(0.24, 0.30, 0.16, 0.96)
		border_col = Color(0.98, 0.88, 0.36, 1.0)
	elif ch_num == 1:
		bg_col = Color(0.22, 0.17, 0.12, 0.95)
		border_col = Color(0.76, 0.60, 0.34, 0.95)
	else:
		bg_col = Color(0.17, 0.22, 0.28, 0.95)
		border_col = Color(0.54, 0.80, 0.96, 0.95)
	var normal_sb := _make_chip_style(bg_col, border_col)
	var hover_sb := _make_chip_style(bg_col if spice_blocked else bg_col.lightened(0.12), border_col if spice_blocked else Color(1.0, 0.94, 0.56, 1.0))
	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", hover_sb)
	if spice_blocked:
		btn.modulate = Color(0.62, 0.56, 0.54, 0.78)
	elif is_full_unpicked:
		btn.modulate = Color(0.62, 0.60, 0.58, 0.82)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 5)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_bottom", 5)
	btn.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 7)
	margin.add_child(hbox)

	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(46, 52)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = _get_unit_icon(unit_id)
	if meta.has("tint"):
		icon.modulate = meta["tint"]
	hbox.add_child(icon)

	var vcol := VBoxContainer.new()
	vcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vcol.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vcol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vcol.add_theme_constant_override("separation", 2)
	hbox.add_child(vcol)

	var name_lbl := Label.new()
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.text = _get_unit_display_name(unit_id)
	name_lbl.add_theme_font_size_override("font_size", 12)
	name_lbl.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88, 1.0))
	vcol.add_child(name_lbl)

	var meta_lbl := Label.new()
	meta_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if spice_blocked:
		meta_lbl.text = "%d  %s" % [cost, LocaleManager.t("ui.select.spice_locked_tag")]
		meta_lbl.add_theme_color_override("font_color", Color(1.0, 0.54, 0.44, 0.95))
	else:
		var status_tag: String = " ✓" if (is_selected and not in_loadout) else (" ✕" if in_loadout else "")
		meta_lbl.text = "%d%s" % [cost, status_tag]
		meta_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34, 1.0))
	meta_lbl.add_theme_font_size_override("font_size", 11 if spice_blocked else 12)
	vcol.add_child(meta_lbl)

	btn.pressed.connect(func() -> void: _on_unit_card_clicked(unit_id, in_loadout))
	btn.mouse_entered.connect(func() -> void: _show_tooltip(unit_id))
	btn.mouse_exited.connect(func() -> void: _hide_tooltip(unit_id))
	return btn


func _on_unit_card_clicked(unit_id: String, in_loadout: bool) -> void:
	if in_loadout or _selected_units.has(unit_id):
		_selected_units.erase(unit_id)
	else:
		if _selected_units.size() >= MAX_LOADOUT:
			return
		if _chapter_num == 2 and SPICE_UNITS.has(unit_id) and _count_selected_spices() >= CH2_MAX_SPICES:
			return
		_selected_units.append(unit_id)
	_refresh_all()


func _on_reset_recommended_pressed() -> void:
	_selected_units = []
	for uid in _recommended_units:
		_selected_units.append(uid)
	_refresh_all()


func _on_start_battle_pressed() -> void:
	if _selected_units.is_empty():
		return
	var chosen: Array[String] = []
	var spice_used: int = 0
	for uid in _selected_units:
		if _chapter_num == 2 and SPICE_UNITS.has(uid):
			if spice_used >= CH2_MAX_SPICES:
				continue
			spice_used += 1
		chosen.append(uid)
	if chosen.is_empty():
		return
	_is_open = false
	_hovered_unit_id = ""
	hover_tooltip.visible = false
	visible = false
	battle_started.emit(chosen)


func _on_back_menu_pressed() -> void:
	force_close()
	back_to_menu.emit()


func _show_tooltip(unit_id: String) -> void:
	_hovered_unit_id = unit_id
	var meta: Dictionary = UNIT_META.get(unit_id, {})
	var cost: int = int(meta.get("cost", 50))
	var cd: float = float(meta.get("cd", 5.0))
	var unit_name: String = _get_unit_display_name(unit_id)
	var detail_text: String = _get_unit_detail_text(unit_id)

	tooltip_name_label.text = unit_name
	tooltip_stats_label.text = LocaleManager.t("ui.select.tooltip_stats", {
		"cost": cost,
		"cd": "%.1f" % cd,
	})
	if _is_spice_blocked(unit_id, false, _selected_units.has(unit_id)):
		tooltip_desc_label.text = "[fill]%s\n[color=#ff9878]%s[/color][/fill]" % [detail_text, LocaleManager.t("ui.select.spice_blocked_tooltip")]
	else:
		tooltip_desc_label.text = "[fill]%s[/fill]" % detail_text
	hover_tooltip.visible = true
	_position_tooltip(get_viewport().get_mouse_position())


func _hide_tooltip(unit_id: String) -> void:
	if _hovered_unit_id == unit_id:
		_hovered_unit_id = ""
		hover_tooltip.visible = false


func _position_tooltip(mouse_pos: Vector2) -> void:
	var tip_size: Vector2 = hover_tooltip.size
	if tip_size.x < 10.0:
		tip_size = Vector2(310.0, 150.0)
	var px: float = mouse_pos.x + 18.0
	var py: float = mouse_pos.y + 18.0
	if px + tip_size.x > 1266.0:
		px = mouse_pos.x - tip_size.x - 16.0
	if py + tip_size.y > 706.0:
		py = mouse_pos.y - tip_size.y - 14.0
	px = clampf(px, 14.0, 1266.0 - tip_size.x)
	py = clampf(py, 14.0, 706.0 - tip_size.y)
	hover_tooltip.position = Vector2(px, py)


func _get_unit_display_name(unit_id: String) -> String:
	if LocaleManager.has_key("ch2.units.%s.name" % unit_id):
		return LocaleManager.t("ch2.units.%s.name" % unit_id)
	return LocaleManager.t_or("ch1.units.%s.name" % unit_id, unit_id)


func _get_unit_detail_text(unit_id: String) -> String:
	if LocaleManager.has_key("ch2.units.%s.detail" % unit_id):
		return LocaleManager.t("ch2.units.%s.detail" % unit_id)
	if LocaleManager.has_key("ch1.units.%s.detail" % unit_id):
		return LocaleManager.t("ch1.units.%s.detail" % unit_id)
	if LocaleManager.has_key("ch2.units.%s.tooltip" % unit_id):
		return LocaleManager.t("ch2.units.%s.tooltip" % unit_id)
	return LocaleManager.t_or("ch1.units.%s.tooltip" % unit_id, unit_id)


func _get_enemy_display_name(enemy_id: String) -> String:
	if LocaleManager.has_key("ch2.enemies.%s" % enemy_id):
		return LocaleManager.t("ch2.enemies.%s" % enemy_id)
	if LocaleManager.has_key("ch1.enemies.%s" % enemy_id):
		return LocaleManager.t("ch1.enemies.%s" % enemy_id)
	if LocaleManager.has_key("ch2.encyclopedia.%s.name" % enemy_id):
		return LocaleManager.t("ch2.encyclopedia.%s.name" % enemy_id)
	if LocaleManager.has_key("ch1.encyclopedia.%s.name" % enemy_id):
		return LocaleManager.t("ch1.encyclopedia.%s.name" % enemy_id)
	return enemy_id


func _get_unit_icon(unit_id: String) -> Texture2D:
	var cache_key: String = "u_" + unit_id
	if _icon_cache.has(cache_key):
		return _icon_cache[cache_key]
	var meta: Dictionary = UNIT_META.get(unit_id, {})
	var path: String = str(meta.get("sprite", ""))
	if path != "" and ResourceLoader.exists(path):
		var raw: Texture2D = ResourceLoader.load(path) as Texture2D
		if raw != null:
			var cutout: Texture2D = SpriteUtils.get_cutout_texture(raw, 128)
			_icon_cache[cache_key] = cutout
			return cutout
	return null


func _get_enemy_icon(enemy_id: String) -> Texture2D:
	var cache_key: String = "e_" + enemy_id
	if _icon_cache.has(cache_key):
		return _icon_cache[cache_key]
	var meta: Dictionary = ENEMY_META.get(enemy_id, {})
	var path: String = str(meta.get("sprite", ""))
	var sheet_kind: String = str(meta.get("sheet", "1x4"))
	if path != "" and ResourceLoader.exists(path):
		var raw: Texture2D = ResourceLoader.load(path) as Texture2D
		if raw != null:
			var icon: Texture2D = null
			if sheet_kind == "multi4":
				var anims: Dictionary = SpriteUtils.extract_multi_row_animations(raw, ["walk", "attack", "hurt", "death"], 140)
				var walk_frames: Variant = anims.get("walk", [])
				if walk_frames is Array and not (walk_frames as Array).is_empty():
					icon = (walk_frames as Array)[0] as Texture2D
			else:
				var frames: Array[Texture2D] = SpriteUtils.extract_sheet_frames(raw, 4, 1, 160)
				if not frames.is_empty():
					icon = frames[0]
			if icon != null:
				_icon_cache[cache_key] = icon
				return icon
	return null


func _make_chip_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_right = 8
	sb.corner_radius_bottom_left = 8
	return sb
