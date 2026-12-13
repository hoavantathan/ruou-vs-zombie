extends Control

const MAIN_GAME_SCENE: String = "res://scenes/main.tscn"

var _confirm_reset: bool = false

@onready var level_grid: GridContainer = $MainFrame/Margin/VBox/LevelGrid
@onready var progress_label: Label = $MainFrame/Margin/VBox/FooterRow/ProgressLabel
@onready var btn_intro: Button = $MainFrame/Margin/VBox/HeaderRow/BtnIntro
@onready var btn_mute: Button = $MainFrame/Margin/VBox/HeaderRow/BtnMute
@onready var btn_reset: Button = $MainFrame/Margin/VBox/FooterRow/BtnReset
@onready var intro_overlay: ColorRect = $IntroOverlay
@onready var intro_box: PanelContainer = $IntroOverlay/IntroBox
@onready var intro_scroll: ScrollContainer = $IntroOverlay/IntroBox/Margin/VBox/ContentScroll
@onready var btn_intro_continue: Button = $IntroOverlay/IntroBox/Margin/VBox/BtnIntroContinue


func _ready() -> void:
	get_tree().paused = false
	btn_intro.pressed.connect(_open_intro_overlay)
	btn_mute.pressed.connect(_on_mute_pressed)
	btn_reset.pressed.connect(_on_reset_pressed)
	btn_intro_continue.pressed.connect(_close_intro_overlay)

	if AudioManager != null:
		AudioManager.play_chapter_bgm(1)
		AudioManager.mute_changed.connect(_on_audio_mute_changed)
		_update_mute_button(AudioManager.is_muted)

	_rebuild_level_cards()
	if not GameProgress.intro_seen:
		_open_intro_overlay()
	else:
		intro_overlay.visible = false


func _exit_tree() -> void:
	if AudioManager != null and AudioManager.mute_changed.is_connected(_on_audio_mute_changed):
		AudioManager.mute_changed.disconnect(_on_audio_mute_changed)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if intro_overlay.visible and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_ESCAPE):
			_close_intro_overlay()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_M:
			_on_mute_pressed()


func _open_intro_overlay() -> void:
	intro_overlay.visible = true
	if intro_scroll != null:
		intro_scroll.scroll_vertical = 0
	intro_box.scale = Vector2(0.90, 0.90)
	intro_box.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(intro_box, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(intro_box, "modulate:a", 1.0, 0.18)


func _close_intro_overlay() -> void:
	intro_overlay.visible = false
	GameProgress.mark_intro_seen()


func _rebuild_level_cards() -> void:
	for child in level_grid.get_children():
		child.queue_free()

	for level_num in range(1, GameProgress.CHAPTER_1_LEVEL_COUNT + 1):
		var data: Dictionary = GameProgress.load_level_data(1, level_num)
		var card: Button = _create_level_card(level_num, data)
		level_grid.add_child(card)

	var done_count: int = GameProgress.get_completed_count()
	var ch2_suffix: String = "  |  ★ CHƯƠNG 2 ĐÃ MỞ KHÓA!" if GameProgress.chapter_2_unlocked else ""
	progress_label.text = "Tiến độ Chương 1: %d / %d màn đã hoàn thành  |  Mở khóa đến Màn %d%s" % [
		done_count,
		GameProgress.CHAPTER_1_LEVEL_COUNT,
		GameProgress.unlocked_max_level,
		ch2_suffix,
	]


func _create_level_card(level_num: int, data: Dictionary) -> Button:
	var is_unlocked: bool = GameProgress.is_level_unlocked(level_num)
	var is_completed: bool = GameProgress.is_level_completed(level_num)
	var is_tutorial: bool = bool(data.get("is_tutorial", false))

	var title_text: String = str(data.get("title", "Màn %d" % level_num))
	var subtitle_text: String = str(data.get("subtitle", ""))
	var wave_count: int = 0
	var zombie_count: int = 0
	var raw_waves: Variant = data.get("waves", [])
	if raw_waves is Array:
		wave_count = raw_waves.size()
		for w in raw_waves:
			if w is Dictionary and w.has("zombies") and w["zombies"] is Array:
				zombie_count += (w["zombies"] as Array).size()

	var btn := Button.new()
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_NONE
	btn.disabled = not is_unlocked
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if is_unlocked else Control.CURSOR_ARROW

	var normal_style := _make_card_style(is_unlocked, is_completed, false)
	var hover_style := _make_card_style(is_unlocked, is_completed, true)
	btn.add_theme_stylebox_override("normal", normal_style)
	btn.add_theme_stylebox_override("hover", hover_style)
	btn.add_theme_stylebox_override("pressed", hover_style)
	btn.add_theme_stylebox_override("disabled", normal_style)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 10)
	btn.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 4)
	margin.add_child(vbox)

	# Dòng đầu: Số màn + trạng thái mở khóa/hoàn thành
	var top_row := HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(top_row)

	var lbl_num := Label.new()
	lbl_num.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_num.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_num.text = "MÀN %d%s" % [level_num, " (HƯỚNG DẪN)" if is_tutorial else ""]
	lbl_num.add_theme_font_size_override("font_size", 16)
	lbl_num.add_theme_color_override("font_color", Color(1.0, 0.87, 0.38, 1.0) if is_unlocked else Color(0.62, 0.58, 0.52, 1.0))
	top_row.add_child(lbl_num)

	var lbl_badge := Label.new()
	lbl_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_badge.add_theme_font_size_override("font_size", 12)
	if is_completed:
		lbl_badge.text = "★ ĐÃ QUA"
		lbl_badge.add_theme_color_override("font_color", Color(0.45, 0.92, 0.48, 1.0))
	elif is_unlocked:
		lbl_badge.text = "▶ SẴN SÀNG"
		lbl_badge.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34, 1.0))
	else:
		lbl_badge.text = "KHÓA"
		lbl_badge.add_theme_color_override("font_color", Color(0.75, 0.54, 0.48, 0.9))
	top_row.add_child(lbl_badge)

	# Tên màn
	var lbl_title := Label.new()
	lbl_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_title.text = title_text
	lbl_title.add_theme_font_size_override("font_size", 15)
	lbl_title.add_theme_color_override("font_color", Color(0.98, 0.95, 0.88, 1.0) if is_unlocked else Color(0.58, 0.55, 0.5, 0.85))
	vbox.add_child(lbl_title)

	# Mô tả ngắn
	var lbl_sub := Label.new()
	lbl_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_sub.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lbl_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_sub.text = subtitle_text if is_unlocked else "Hoàn thành Màn %d để mở khóa màn chơi này." % (level_num - 1)
	lbl_sub.add_theme_font_size_override("font_size", 12)
	lbl_sub.add_theme_color_override("font_color", Color(0.84, 0.79, 0.69, 0.95) if is_unlocked else Color(0.52, 0.49, 0.46, 0.8))
	vbox.add_child(lbl_sub)

	# Thông tin đợt zombie
	var lbl_meta := Label.new()
	lbl_meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_meta.text = "%d đợt  •  %d Zombie" % [wave_count, zombie_count]
	lbl_meta.add_theme_font_size_override("font_size", 11)
	lbl_meta.add_theme_color_override("font_color", Color(0.95, 0.78, 0.42, 0.92) if is_unlocked else Color(0.48, 0.46, 0.44, 0.75))
	vbox.add_child(lbl_meta)

	if is_unlocked:
		btn.pressed.connect(func() -> void: _start_level(level_num))

	return btn


func _make_card_style(is_unlocked: bool, is_completed: bool, is_hover: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_right = 10
	style.corner_radius_bottom_left = 10
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2

	if not is_unlocked:
		style.bg_color = Color(0.14, 0.12, 0.11, 0.75)
		style.border_color = Color(0.34, 0.30, 0.27, 0.7)
	elif is_completed:
		style.bg_color = Color(0.20, 0.24, 0.15, 0.96) if not is_hover else Color(0.26, 0.32, 0.19, 0.98)
		style.border_color = Color(0.55, 0.86, 0.44, 1.0) if not is_hover else Color(0.84, 1.0, 0.56, 1.0)
	else:
		style.bg_color = Color(0.25, 0.17, 0.11, 0.96) if not is_hover else Color(0.35, 0.25, 0.15, 0.98)
		style.border_color = Color(0.88, 0.68, 0.32, 1.0) if not is_hover else Color(1.0, 0.90, 0.46, 1.0)

	return style


func _start_level(level_num: int) -> void:
	GameProgress.select_level(1, level_num)
	get_tree().change_scene_to_file(MAIN_GAME_SCENE)


func _on_mute_pressed() -> void:
	if AudioManager != null:
		AudioManager.toggle_mute()


func _on_audio_mute_changed(muted: bool) -> void:
	_update_mute_button(muted)


func _update_mute_button(muted: bool) -> void:
	if btn_mute == null:
		return
	if muted:
		btn_mute.text = "Âm: TẮT"
		btn_mute.modulate = Color(0.82, 0.55, 0.52, 0.95)
	else:
		btn_mute.text = "Âm: BẬT"
		btn_mute.modulate = Color(1.0, 1.0, 1.0, 1.0)


func _on_reset_pressed() -> void:
	if not _confirm_reset:
		_confirm_reset = true
		btn_reset.text = "Bấm lại để xác nhận"
		return
	_confirm_reset = false
	btn_reset.text = "Đặt lại tiến độ"
	GameProgress.reset_progress()
	_rebuild_level_cards()
