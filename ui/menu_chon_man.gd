extends Control

const MAIN_GAME_SCENE: String = "res://scenes/main.tscn"
const BG_CH1_PATH: String = "res://assets/sprites/bg_chuong_1.png"
const BG_CH2_PATH: String = "res://assets/sprites/bg_chuong_2.png"
const CH3_BG_PATH: String = "res://ch3_egypt/sprites/bg_ch3_nile_day.png"
const CH3_AUDIO_SCRIPT: String = "res://ch3_egypt/scripts/ch3_audio_controller.gd"
const CH3_PROGRESS_SCRIPT: String = "res://ch3_egypt/scripts/ch3_progress.gd"
const CH3_LOCALE_SCRIPT: String = "res://ch3_egypt/scripts/ch3_locale.gd"
const CH3_REGISTRY_SCRIPT: String = "res://ch3_egypt/scripts/ch3_data_registry.gd"
const CH3_ENTRY_SCENE: String = "res://ch3_egypt/scenes/ch3_stage.tscn"

var _confirm_reset: bool = false
var _selected_chapter: int = 1
var _pending_start_chapter: int = 0
var _pending_start_level: int = 0
var _pending_enter_ch3: bool = false
var _ch3_menu_audio: Node = null
var _ch3_locale_cache: RefCounted = null
var _ch3_registry_cache: RefCounted = null
var _ch3_story_overlay: ColorRect = null

@onready var background_rect: TextureRect = $Background
@onready var title_label: Label = $MainFrame/Margin/VBox/HeaderRow/TitleCol/TitleLabel
@onready var subtitle_label: Label = $MainFrame/Margin/VBox/HeaderRow/TitleCol/SubtitleLabel
@onready var btn_chapter_1: Button = $MainFrame/Margin/VBox/ChapterRow/BtnChapter1
@onready var btn_chapter_2: Button = $MainFrame/Margin/VBox/ChapterRow/BtnChapter2
@onready var btn_chapter_3: Button = $MainFrame/Margin/VBox/ChapterRow/BtnChapter3
@onready var btn_chapter_story: Button = $MainFrame/Margin/VBox/ChapterRow/BtnChapterStory
@onready var chapter_note_label: Label = $MainFrame/Margin/VBox/ChapterRow/ChapterNoteLabel
@onready var level_grid: GridContainer = $MainFrame/Margin/VBox/LevelGrid
@onready var ch3_panel: PanelContainer = $MainFrame/Margin/VBox/Chapter3Panel
@onready var ch3_header_label: Label = $MainFrame/Margin/VBox/Chapter3Panel/Margin/VBox/Ch3HeaderLabel
@onready var ch3_summary_label: Label = $MainFrame/Margin/VBox/Chapter3Panel/Margin/VBox/Ch3SummaryLabel
@onready var ch3_status_label: Label = $MainFrame/Margin/VBox/Chapter3Panel/Margin/VBox/Ch3StatusLabel
@onready var ch3_progress_bar: ProgressBar = $MainFrame/Margin/VBox/Chapter3Panel/Margin/VBox/Ch3ProgressBar
@onready var btn_enter_ch3: Button = $MainFrame/Margin/VBox/Chapter3Panel/Margin/VBox/BtnEnterCh3
@onready var progress_label: Label = $MainFrame/Margin/VBox/FooterRow/ProgressLabel
@onready var btn_intro: Button = $MainFrame/Margin/VBox/HeaderRow/BtnIntro
@onready var btn_lang: Button = $MainFrame/Margin/VBox/HeaderRow/BtnLang
@onready var btn_mute: Button = $MainFrame/Margin/VBox/HeaderRow/BtnMute
@onready var btn_reset: Button = $MainFrame/Margin/VBox/FooterRow/BtnReset

@onready var intro_overlay: ColorRect = $IntroOverlay
@onready var intro_box: PanelContainer = $IntroOverlay/IntroBox
@onready var intro_badge_label: Label = $IntroOverlay/IntroBox/Margin/VBox/IntroHeaderRow/BadgeLabel
@onready var btn_intro_lang: Button = $IntroOverlay/IntroBox/Margin/VBox/IntroHeaderRow/BtnIntroLang
@onready var intro_title_label: Label = $IntroOverlay/IntroBox/Margin/VBox/IntroTitle
@onready var intro_scroll: ScrollContainer = $IntroOverlay/IntroBox/Margin/VBox/ContentScroll
@onready var quote_label: Label = $IntroOverlay/IntroBox/Margin/VBox/ContentScroll/ContentMargin/ContentVBox/QuoteBox/QuoteMargin/QuoteLabel
@onready var story_label: RichTextLabel = $IntroOverlay/IntroBox/Margin/VBox/ContentScroll/ContentMargin/ContentVBox/StoryLabel
@onready var core_message_label: RichTextLabel = $IntroOverlay/IntroBox/Margin/VBox/ContentScroll/ContentMargin/ContentVBox/CoreMessageLabel
@onready var closing_label: Label = $IntroOverlay/IntroBox/Margin/VBox/ContentScroll/ContentMargin/ContentVBox/ClosingLabel
@onready var disclaimer_label: RichTextLabel = $IntroOverlay/IntroBox/Margin/VBox/ContentScroll/ContentMargin/ContentVBox/DisclaimerBox/DisclaimerMargin/DisclaimerLabel
@onready var privacy_label: RichTextLabel = $IntroOverlay/IntroBox/Margin/VBox/ContentScroll/ContentMargin/ContentVBox/PrivacyBox/PrivacyMargin/PrivacyLabel
@onready var btn_intro_continue: Button = $IntroOverlay/IntroBox/Margin/VBox/BtnIntroContinue
@onready var story_intro_overlay: ColorRect = $StoryIntroOverlay


func _ready() -> void:
	get_tree().paused = false
	_selected_chapter = clampi(GameProgress.current_chapter, 1, 2)
	if _is_ch3_pack_ready() and _ch3_consume_return_flag():
		_selected_chapter = 3
	btn_chapter_1.pressed.connect(func() -> void: _select_chapter(1))
	btn_chapter_2.pressed.connect(func() -> void: _select_chapter(2))
	btn_chapter_3.pressed.connect(func() -> void: _select_chapter(3))
	btn_enter_ch3.pressed.connect(_on_enter_ch3_pressed)
	btn_chapter_story.pressed.connect(_on_chapter_story_pressed)
	btn_intro.pressed.connect(_open_intro_overlay)
	btn_lang.pressed.connect(_on_lang_pressed)
	btn_intro_lang.pressed.connect(_on_lang_pressed)
	btn_mute.pressed.connect(_on_mute_pressed)
	btn_reset.pressed.connect(_on_reset_pressed)
	btn_intro_continue.pressed.connect(_close_intro_overlay)
	story_intro_overlay.story_finished.connect(_on_story_intro_finished)

	if AudioManager != null:
		AudioManager.mute_changed.connect(_on_audio_mute_changed)
		if _selected_chapter == 3 and _is_ch3_pack_ready():
			if AudioManager.has_method("stop_bgm"):
				AudioManager.call("stop_bgm")
			_start_ch3_menu_bgm()
		else:
			AudioManager.play_chapter_bgm(clampi(_selected_chapter, 1, 2))
	if LocaleManager != null:
		LocaleManager.language_changed.connect(_on_language_changed)
	if ChapterPackLoader != null:
		ChapterPackLoader.pack_status_changed.connect(_on_ch3_pack_status_changed)
		ChapterPackLoader.pack_ready.connect(_on_ch3_pack_ready)
		ChapterPackLoader.pack_failed.connect(_on_ch3_pack_failed)

	_apply_locale()
	if not GameProgress.intro_seen:
		_open_intro_overlay()
	else:
		intro_overlay.visible = false


func _exit_tree() -> void:
	_stop_ch3_menu_bgm()
	if AudioManager != null and AudioManager.mute_changed.is_connected(_on_audio_mute_changed):
		AudioManager.mute_changed.disconnect(_on_audio_mute_changed)
	if LocaleManager != null and LocaleManager.language_changed.is_connected(_on_language_changed):
		LocaleManager.language_changed.disconnect(_on_language_changed)
	if ChapterPackLoader != null:
		if ChapterPackLoader.pack_status_changed.is_connected(_on_ch3_pack_status_changed):
			ChapterPackLoader.pack_status_changed.disconnect(_on_ch3_pack_status_changed)
		if ChapterPackLoader.pack_ready.is_connected(_on_ch3_pack_ready):
			ChapterPackLoader.pack_ready.disconnect(_on_ch3_pack_ready)
		if ChapterPackLoader.pack_failed.is_connected(_on_ch3_pack_failed):
			ChapterPackLoader.pack_failed.disconnect(_on_ch3_pack_failed)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if _ch3_story_overlay != null and _ch3_story_overlay.visible and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_ESCAPE):
			_ch3_story_overlay.visible = false
			get_viewport().set_input_as_handled()
		elif intro_overlay.visible and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_ESCAPE):
			_close_intro_overlay()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_M:
			_on_mute_pressed()


func _on_lang_pressed() -> void:
	if LocaleManager != null:
		LocaleManager.toggle_language()


func _on_language_changed(_new_lang: String) -> void:
	_apply_locale()


func _select_chapter(chapter_num: int) -> void:
	var target: int = clampi(chapter_num, 1, 3)
	if target == _selected_chapter:
		return
	_selected_chapter = target
	_confirm_reset = false
	_pending_enter_ch3 = false
	if _selected_chapter == 3:
		if _is_ch3_pack_ready():
			if AudioManager != null and AudioManager.has_method("stop_bgm"):
				AudioManager.call("stop_bgm")
			_start_ch3_menu_bgm()
	else:
		_stop_ch3_menu_bgm()
		if AudioManager != null:
			AudioManager.play_chapter_bgm(_selected_chapter)
	_apply_locale()


func _apply_locale() -> void:
	var is_en: bool = LocaleManager != null and LocaleManager.get_language() == "en"
	if _selected_chapter == 3:
		title_label.text = _ch3_tr("title", "CHAPTER 3: POST-ALEXANDER EGYPT" if is_en else "CHƯƠNG 3: AI CẬP HẬU ALEXANDER")
		subtitle_label.text = _ch3_tr("menu_subtitle", "Arc-lob brews, sandstorms, shifting mazes & Boss Sorcerer Imhotep" if is_en else "Đạn vòng cung, bão cát, mê cung dịch chuyển & Boss Pháp Sư Imhotep")
	else:
		var ch_key: String = "ch%d" % _selected_chapter
		title_label.text = LocaleManager.t("%s.chapter_title" % ch_key)
		subtitle_label.text = LocaleManager.t_or("%s.menu_subtitle" % ch_key, LocaleManager.t("ui.menu.subtitle"))

	btn_chapter_1.text = LocaleManager.t("ui.menu.chapter_1_tab")
	btn_chapter_2.text = LocaleManager.t("ui.menu.chapter_2_tab")
	var ch3_tag: String = ("★ " if GameProgress.chapter_3_unlocked else "")
	btn_chapter_3.text = ("%sCh. 3: Egypt (Pack)" % ch3_tag) if is_en else ("%sChương 3: Ai Cập (Pack)" % ch3_tag)
	btn_chapter_story.visible = _selected_chapter <= 2 or _is_ch3_pack_ready()
	btn_chapter_story.text = LocaleManager.t("ui.menu.story_btn")
	btn_chapter_story.tooltip_text = LocaleManager.t("ui.menu.story_tooltip")
	_update_chapter_tab_styles()
	_update_chapter_background()
	if _selected_chapter == 2:
		chapter_note_label.text = LocaleManager.t("ch2.menu_arc_note")
	elif _selected_chapter == 3:
		chapter_note_label.text = _ch3_tr("menu_arc_note", "New: Nile Malt, Blue Lotus, Pomegranate, Clay Jar, Spartan Guard & Cinnamon/Ginger infusions" if is_en else "Mới: Bia Mạch Nha, Hoa Sen, Tửu Lựu, Rượu Ủ Đất, Lính Sparta & hương liệu Quế/Gừng")
	else:
		chapter_note_label.text = ""

	btn_intro.text = LocaleManager.t("ui.menu.intro_btn")
	btn_intro.tooltip_text = LocaleManager.t("ui.menu.intro_tooltip")

	var lang_text: String = LocaleManager.get_toggle_button_text()
	var lang_tip: String = LocaleManager.t("ui.lang_tooltip")
	btn_lang.text = lang_text
	btn_lang.tooltip_text = lang_tip
	btn_intro_lang.text = lang_text
	btn_intro_lang.tooltip_text = lang_tip

	btn_mute.tooltip_text = LocaleManager.t("ui.menu.mute_tooltip")
	_update_mute_button(AudioManager.is_muted if AudioManager != null else false)

	btn_reset.text = LocaleManager.t("ui.menu.reset_confirm") if _confirm_reset else LocaleManager.t("ui.menu.reset_btn")

	# Cập nhật hộp thoại Giới thiệu / Thông điệp cốt lõi / Miễn trách nhiệm / Quyền riêng tư
	intro_badge_label.text = LocaleManager.t("info.badge")
	intro_title_label.text = LocaleManager.t("info.title")
	quote_label.text = LocaleManager.t("info.quote")
	story_label.text = LocaleManager.t("info.story")
	core_message_label.text = LocaleManager.t("info.core_message")
	closing_label.text = LocaleManager.t("info.closing")
	disclaimer_label.text = LocaleManager.t("info.disclaimer")
	privacy_label.text = LocaleManager.t("info.privacy")
	btn_intro_continue.text = LocaleManager.t("info.continue_btn")

	_rebuild_level_cards()
	if _ch3_story_overlay != null and _ch3_story_overlay.visible:
		_refresh_ch3_story_texts()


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


func _update_chapter_tab_styles() -> void:
	btn_chapter_1.modulate = Color(1.18, 1.12, 0.88, 1.0) if _selected_chapter == 1 else Color(0.76, 0.74, 0.72, 0.88)
	btn_chapter_2.modulate = Color(0.92, 1.12, 1.24, 1.0) if _selected_chapter == 2 else Color(0.76, 0.78, 0.82, 0.88)
	btn_chapter_3.modulate = Color(1.24, 1.04, 0.62, 1.0) if _selected_chapter == 3 else Color(0.80, 0.76, 0.68, 0.88)


func _update_chapter_background() -> void:
	if background_rect == null:
		return
	var target_path: String = BG_CH1_PATH
	if _selected_chapter == 2:
		target_path = BG_CH2_PATH
	elif _selected_chapter == 3:
		target_path = CH3_BG_PATH if ResourceLoader.exists(CH3_BG_PATH) else BG_CH2_PATH
	if ResourceLoader.exists(target_path):
		var tex: Texture2D = ResourceLoader.load(target_path) as Texture2D
		if tex != null:
			background_rect.texture = tex


func _on_chapter_story_pressed() -> void:
	_pending_start_chapter = 0
	_pending_start_level = 0
	if _selected_chapter == 3:
		_open_ch3_story_overlay()
		return
	story_intro_overlay.open_for_chapter(_selected_chapter)


func _on_story_intro_finished(_chapter_num: int) -> void:
	if _pending_start_chapter > 0 and _pending_start_level > 0:
		var ch: int = _pending_start_chapter
		var lv: int = _pending_start_level
		_pending_start_chapter = 0
		_pending_start_level = 0
		GameProgress.select_level(ch, lv)
		get_tree().change_scene_to_file(MAIN_GAME_SCENE)


func _rebuild_level_cards() -> void:
	if _selected_chapter == 3:
		if _is_ch3_pack_ready():
			_rebuild_ch3_level_cards()
		else:
			level_grid.visible = false
			ch3_panel.visible = true
			_refresh_ch3_panel()
		return

	ch3_panel.visible = false
	level_grid.visible = true
	for child in level_grid.get_children():
		child.queue_free()

	var total_levels: int = GameProgress.get_chapter_level_count(_selected_chapter)
	for level_num in range(1, total_levels + 1):
		var data: Dictionary = GameProgress.load_level_data(_selected_chapter, level_num)
		var card: Button = _create_level_card(_selected_chapter, level_num, data)
		level_grid.add_child(card)

	var done_count: int = GameProgress.get_completed_count(_selected_chapter)
	var ch_suffix: String = ""
	if _selected_chapter == 1 and GameProgress.chapter_2_unlocked:
		ch_suffix = LocaleManager.t("ui.menu.chapter_2_unlocked")
	elif _selected_chapter == 2 and GameProgress.chapter_3_unlocked:
		ch_suffix = LocaleManager.t("ui.menu.chapter_3_unlocked")
	progress_label.text = LocaleManager.t("ui.menu.progress_chapter", {
		"chapter": _selected_chapter,
		"done": done_count,
		"total": total_levels,
		"max": GameProgress.get_unlocked_max_level(_selected_chapter),
		"suffix": ch_suffix,
	})


func _create_level_card(chapter_num: int, level_num: int, data: Dictionary) -> Button:
	var is_unlocked: bool = GameProgress.is_level_unlocked(level_num, chapter_num)
	var is_completed: bool = GameProgress.is_level_completed(level_num, chapter_num)
	var is_tutorial: bool = bool(data.get("is_tutorial", false))

	var title_key: String = "ch%d.levels.%d.title" % [chapter_num, level_num]
	var sub_key: String = "ch%d.levels.%d.subtitle" % [chapter_num, level_num]
	var title_text: String = LocaleManager.t_or(title_key, str(data.get("title", "Màn %d" % level_num)))
	var subtitle_text: String = LocaleManager.t_or(sub_key, str(data.get("subtitle", "")))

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
	var tut_tag: String = LocaleManager.t("ui.menu.tutorial_tag") if is_tutorial else ""
	lbl_num.text = LocaleManager.t("ui.menu.level_label", {"num": level_num, "tag": tut_tag})
	lbl_num.add_theme_font_size_override("font_size", 16)
	lbl_num.add_theme_color_override("font_color", Color(1.0, 0.87, 0.38, 1.0) if is_unlocked else Color(0.62, 0.58, 0.52, 1.0))
	top_row.add_child(lbl_num)

	var lbl_badge := Label.new()
	lbl_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_badge.add_theme_font_size_override("font_size", 12)
	if is_completed:
		lbl_badge.text = LocaleManager.t("ui.menu.status_completed")
		lbl_badge.add_theme_color_override("font_color", Color(0.45, 0.92, 0.48, 1.0))
	elif is_unlocked:
		lbl_badge.text = LocaleManager.t("ui.menu.status_ready")
		lbl_badge.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34, 1.0))
	else:
		lbl_badge.text = LocaleManager.t("ui.menu.status_locked")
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
	lbl_sub.text = subtitle_text if is_unlocked else LocaleManager.t("ui.menu.locked_hint", {"prev": level_num - 1})
	lbl_sub.add_theme_font_size_override("font_size", 12)
	lbl_sub.add_theme_color_override("font_color", Color(0.84, 0.79, 0.69, 0.95) if is_unlocked else Color(0.52, 0.49, 0.46, 0.8))
	vbox.add_child(lbl_sub)

	# Thông tin đợt zombie
	var lbl_meta := Label.new()
	lbl_meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_meta.text = LocaleManager.t("ui.menu.level_meta", {"waves": wave_count, "zombies": zombie_count})
	lbl_meta.add_theme_font_size_override("font_size", 11)
	lbl_meta.add_theme_color_override("font_color", Color(0.95, 0.78, 0.42, 0.92) if is_unlocked else Color(0.48, 0.46, 0.44, 0.75))
	vbox.add_child(lbl_meta)

	if is_unlocked:
		btn.pressed.connect(func() -> void: _start_level(chapter_num, level_num))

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


func _start_level(chapter_num: int, level_num: int) -> void:
	if not GameProgress.is_chapter_story_seen(chapter_num):
		_pending_start_chapter = chapter_num
		_pending_start_level = level_num
		story_intro_overlay.open_for_chapter(chapter_num)
		return
	GameProgress.select_level(chapter_num, level_num)
	get_tree().change_scene_to_file(MAIN_GAME_SCENE)


func _on_mute_pressed() -> void:
	if AudioManager != null:
		AudioManager.toggle_mute()


func _on_audio_mute_changed(muted: bool) -> void:
	_update_mute_button(muted)
	if _ch3_menu_audio != null and _ch3_menu_audio.has_method("set_muted"):
		_ch3_menu_audio.call("set_muted", muted)


func _update_mute_button(muted: bool) -> void:
	if btn_mute == null:
		return
	if muted:
		btn_mute.text = LocaleManager.t("ui.menu.mute_off")
		btn_mute.modulate = Color(0.82, 0.55, 0.52, 0.95)
	else:
		btn_mute.text = LocaleManager.t("ui.menu.mute_on")
		btn_mute.modulate = Color(1.0, 1.0, 1.0, 1.0)


func _on_reset_pressed() -> void:
	if not _confirm_reset:
		_confirm_reset = true
		btn_reset.text = LocaleManager.t("ui.menu.reset_confirm")
		return
	_confirm_reset = false
	btn_reset.text = LocaleManager.t("ui.menu.reset_btn")
	if _selected_chapter == 3 and _is_ch3_pack_ready():
		_ch3_reset_progress()
	else:
		GameProgress.reset_progress()
	_rebuild_level_cards()
	if _ch3_story_overlay != null and _ch3_story_overlay.visible:
		_refresh_ch3_story_texts()


func _refresh_ch3_panel() -> void:
	var is_en: bool = LocaleManager != null and LocaleManager.get_language() == "en"
	ch3_header_label.text = "POST-ALEXANDER EGYPT — BOSS SORCERER IMHOTEP" if is_en else "AI CẬP HẬU ALEXANDER — BOSS PHÁP SƯ IMHOTEP"
	ch3_summary_label.text = (
		"Egyptian Brews: Nile Date Ale • Blue Lotus Wine • Pomegranate-Frankincense Brew\nCorrupted Sands & Boss Imhotep — Loaded dynamically via chapter3.pck without reloading Ch. 1–2."
		if is_en
		else "Thức uống Ai Cập: Bia Chà Là Nile • Rượu Sen Xanh • Rượu Lựu Nhũ Hương\nXác ướp tha hóa & Boss Imhotep — Nạp động qua chapter3.pck, tách biệt hoàn toàn Chương 1–2."
	)
	var state: int = ChapterPackLoader.get_state(3) if ChapterPackLoader != null else 0
	var status_msg: String = ChapterPackLoader.get_status_message(3) if ChapterPackLoader != null else ""
	var prog: float = ChapterPackLoader.get_progress(3) if ChapterPackLoader != null else 0.0
	_update_ch3_status_ui(state, status_msg, prog)

	var unlock_text: String = (
		("Chapter 3 Unlocked" if is_en else "Chương 3 đã mở khóa")
		if GameProgress.chapter_3_unlocked
		else ("Chapter 3 Pack Preview Ready" if is_en else "Chương 3 sẵn sàng nạp thử nghiệm")
	)
	progress_label.text = "%s  •  res://ch3_egypt/" % unlock_text


func _update_ch3_status_ui(state: int, message: String, progress: float) -> void:
	var is_en: bool = LocaleManager != null and LocaleManager.get_language() == "en"
	ch3_status_label.text = message
	var is_busy: bool = state == ChapterPackLoader.PackState.CHECKING or state == ChapterPackLoader.PackState.DOWNLOADING or state == ChapterPackLoader.PackState.MOUNTING
	ch3_progress_bar.visible = is_busy
	ch3_progress_bar.value = clampf(progress * 100.0, 0.0, 100.0)
	btn_enter_ch3.disabled = is_busy

	if state == ChapterPackLoader.PackState.READY:
		ch3_status_label.modulate = Color(0.58, 0.96, 0.68, 1.0)
		btn_enter_ch3.text = "Enter Chapter 3 — Egypt" if is_en else "Vào Chương 3 — Ai Cập"
	elif state == ChapterPackLoader.PackState.FAILED:
		ch3_status_label.modulate = Color(1.0, 0.54, 0.48, 1.0)
		btn_enter_ch3.text = "Retry Loading chapter3.pck" if is_en else "Thử nạp lại chapter3.pck"
	elif is_busy:
		ch3_status_label.modulate = Color(1.0, 0.90, 0.52, 1.0)
		btn_enter_ch3.text = "Loading chapter3.pck..." if is_en else "Đang nạp chapter3.pck..."
	else:
		ch3_status_label.modulate = Color(0.88, 0.86, 0.78, 1.0)
		btn_enter_ch3.text = "Load Pack & Enter Chapter 3" if is_en else "Nạp gói & Vào Chương 3"


func _on_enter_ch3_pressed() -> void:
	if ChapterPackLoader == null:
		return
	_pending_enter_ch3 = true
	ChapterPackLoader.ensure_chapter_pack(3)


func _on_ch3_pack_status_changed(chapter_num: int, state: int, message: String, progress: float) -> void:
	if chapter_num != 3 or _selected_chapter != 3:
		return
	_update_ch3_status_ui(state, message, progress)


func _on_ch3_pack_ready(chapter_num: int, entry_scene_path: String) -> void:
	if chapter_num != 3:
		return
	_ch3_locale_cache = null
	_ch3_registry_cache = null
	if _selected_chapter == 3:
		if AudioManager != null and AudioManager.has_method("stop_bgm"):
			AudioManager.call("stop_bgm")
		_start_ch3_menu_bgm()
		_apply_locale()
	if _pending_enter_ch3 and entry_scene_path != "" and ResourceLoader.exists(entry_scene_path):
		_pending_enter_ch3 = false
		_start_ch3_stage(1)


func _on_ch3_pack_failed(chapter_num: int, reason: String) -> void:
	if chapter_num != 3:
		return
	_pending_enter_ch3 = false
	if _selected_chapter == 3:
		_update_ch3_status_ui(ChapterPackLoader.PackState.FAILED, reason, 0.0)


# ==============================================================================
# TÍCH HỢP CHƯƠNG 3 TRONG MENU (NẠP ĐỘNG AN TOÀN, ĐỒNG BỘ LƯỚI 3x3 & NHẠC NỀN NILE)
# ==============================================================================

func _is_ch3_pack_ready() -> bool:
	return ChapterPackLoader != null and ChapterPackLoader.is_pack_available(3)


func _get_ch3_locale() -> RefCounted:
	if _ch3_locale_cache == null and ResourceLoader.exists(CH3_LOCALE_SCRIPT):
		var sc: Variant = ResourceLoader.load(CH3_LOCALE_SCRIPT)
		if sc is GDScript:
			_ch3_locale_cache = (sc as GDScript).new() as RefCounted
	return _ch3_locale_cache


func _get_ch3_registry() -> RefCounted:
	if _ch3_registry_cache == null and ResourceLoader.exists(CH3_REGISTRY_SCRIPT):
		var sc: Variant = ResourceLoader.load(CH3_REGISTRY_SCRIPT)
		if sc is GDScript:
			_ch3_registry_cache = (sc as GDScript).new() as RefCounted
	return _ch3_registry_cache


func _ch3_tr(key: String, fallback: String) -> String:
	var loc: RefCounted = _get_ch3_locale()
	if loc != null and loc.has_method("t"):
		var res: String = str(loc.call("t", key))
		if res != "" and res != key:
			return res
	return fallback


func _ch3_consume_return_flag() -> bool:
	if not ResourceLoader.exists(CH3_PROGRESS_SCRIPT):
		return false
	var sc: Variant = ResourceLoader.load(CH3_PROGRESS_SCRIPT)
	if sc != null and sc.has_method("consume_return_to_ch3"):
		return bool(sc.call("consume_return_to_ch3"))
	return false


func _ch3_load_progress_state() -> Dictionary:
	if ResourceLoader.exists(CH3_PROGRESS_SCRIPT):
		var sc: Variant = ResourceLoader.load(CH3_PROGRESS_SCRIPT)
		if sc != null and sc.has_method("load_state"):
			return sc.call("load_state") as Dictionary
	return {"unlocked_max": 1, "completed": []}


func _ch3_reset_progress() -> void:
	if ResourceLoader.exists(CH3_PROGRESS_SCRIPT):
		var sc: Variant = ResourceLoader.load(CH3_PROGRESS_SCRIPT)
		if sc != null and sc.has_method("reset_progress"):
			sc.call("reset_progress")


func _start_ch3_stage(stage_num: int) -> void:
	if ResourceLoader.exists(CH3_PROGRESS_SCRIPT):
		var sc: Variant = ResourceLoader.load(CH3_PROGRESS_SCRIPT)
		if sc != null and sc.has_method("select_stage"):
			sc.call("select_stage", stage_num)
	_stop_ch3_menu_bgm()
	if ResourceLoader.exists(CH3_ENTRY_SCENE):
		get_tree().change_scene_to_file(CH3_ENTRY_SCENE)


func _start_ch3_menu_bgm() -> void:
	if not _is_ch3_pack_ready():
		return
	if _ch3_menu_audio == null and ResourceLoader.exists(CH3_AUDIO_SCRIPT):
		var sc: Variant = ResourceLoader.load(CH3_AUDIO_SCRIPT)
		if sc is GDScript:
			var inst: Variant = (sc as GDScript).new()
			if inst is Node:
				_ch3_menu_audio = inst as Node
				_ch3_menu_audio.name = "Ch3MenuAudio"
				add_child(_ch3_menu_audio)
	if _ch3_menu_audio != null and _ch3_menu_audio.has_method("start_menu_music"):
		var is_muted: bool = AudioManager != null and AudioManager.is_muted
		_ch3_menu_audio.call("start_menu_music", is_muted)


func _stop_ch3_menu_bgm() -> void:
	if _ch3_menu_audio != null and _ch3_menu_audio.has_method("stop_all"):
		_ch3_menu_audio.call("stop_all")


func _rebuild_ch3_level_cards() -> void:
	ch3_panel.visible = false
	level_grid.visible = true
	for child in level_grid.get_children():
		child.queue_free()

	var reg: RefCounted = _get_ch3_registry()
	var state: Dictionary = _ch3_load_progress_state()
	var unlocked_max: int = clampi(int(state.get("unlocked_max", 1)), 1, 9)
	var completed_arr: Array = state.get("completed", []) as Array
	var total_levels: int = int(reg.call("get_stage_count")) if (reg != null and reg.has_method("get_stage_count")) else 9
	total_levels = maxi(1, total_levels)

	for level_num in range(1, total_levels + 1):
		var st_cfg: Dictionary = reg.call("get_stage", level_num) as Dictionary if (reg != null and reg.has_method("get_stage")) else {}
		var is_unlocked: bool = level_num <= unlocked_max
		var is_completed: bool = completed_arr.has(level_num)
		var card: Button = _create_ch3_level_card(level_num, st_cfg, is_unlocked, is_completed)
		level_grid.add_child(card)

	var is_en: bool = LocaleManager != null and LocaleManager.get_language() == "en"
	var suffix: String = ""
	if completed_arr.size() >= total_levels:
		suffix = " • Chapter 3 Cleared!" if is_en else " • Đã hoàn thành Chương 3!"
	progress_label.text = LocaleManager.t("ui.menu.progress_chapter", {
		"chapter": 3,
		"done": completed_arr.size(),
		"total": total_levels,
		"max": unlocked_max,
		"suffix": suffix,
	})


func _create_ch3_level_card(level_num: int, st_cfg: Dictionary, is_unlocked: bool, is_completed: bool) -> Button:
	var full_stage_title: String = _ch3_tr("stages.%d" % level_num, "Màn %d" % level_num)
	var title_text: String = full_stage_title
	var colon_idx: int = full_stage_title.find(":")
	if colon_idx >= 0:
		title_text = full_stage_title.substr(colon_idx + 1).strip_edges()
	var subtitle_text: String = _ch3_tr("stage_subtitles.%d" % level_num, "")

	var wave_count: int = 0
	var enemy_count: int = 0
	var raw_waves: Variant = st_cfg.get("waves", [])
	if raw_waves is Array:
		wave_count = (raw_waves as Array).size()
		for w in (raw_waves as Array):
			if w is Dictionary and w.get("enemies") is Array:
				enemy_count += (w["enemies"] as Array).size()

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

	var top_row := HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(top_row)

	var lbl_num := Label.new()
	lbl_num.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_num.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_num.text = LocaleManager.t("ui.menu.level_label", {"num": level_num, "tag": ""})
	lbl_num.add_theme_font_size_override("font_size", 16)
	lbl_num.add_theme_color_override("font_color", Color(1.0, 0.87, 0.38, 1.0) if is_unlocked else Color(0.62, 0.58, 0.52, 1.0))
	top_row.add_child(lbl_num)

	var lbl_badge := Label.new()
	lbl_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_badge.add_theme_font_size_override("font_size", 12)
	if is_completed:
		lbl_badge.text = LocaleManager.t("ui.menu.status_completed")
		lbl_badge.add_theme_color_override("font_color", Color(0.45, 0.92, 0.48, 1.0))
	elif is_unlocked:
		lbl_badge.text = LocaleManager.t("ui.menu.status_ready")
		lbl_badge.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34, 1.0))
	else:
		lbl_badge.text = LocaleManager.t("ui.menu.status_locked")
		lbl_badge.add_theme_color_override("font_color", Color(0.75, 0.54, 0.48, 0.9))
	top_row.add_child(lbl_badge)

	var lbl_title := Label.new()
	lbl_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_title.text = title_text
	lbl_title.add_theme_font_size_override("font_size", 15)
	lbl_title.add_theme_color_override("font_color", Color(0.98, 0.95, 0.88, 1.0) if is_unlocked else Color(0.58, 0.55, 0.5, 0.85))
	vbox.add_child(lbl_title)

	var lbl_sub := Label.new()
	lbl_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_sub.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lbl_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_sub.text = subtitle_text if is_unlocked else LocaleManager.t("ui.menu.locked_hint", {"prev": level_num - 1})
	lbl_sub.add_theme_font_size_override("font_size", 12)
	lbl_sub.add_theme_color_override("font_color", Color(0.84, 0.79, 0.69, 0.95) if is_unlocked else Color(0.52, 0.49, 0.46, 0.8))
	vbox.add_child(lbl_sub)

	var lbl_meta := Label.new()
	lbl_meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_meta.text = LocaleManager.t("ui.menu.level_meta", {"waves": wave_count, "zombies": enemy_count})
	lbl_meta.add_theme_font_size_override("font_size", 11)
	lbl_meta.add_theme_color_override("font_color", Color(0.95, 0.78, 0.42, 0.92) if is_unlocked else Color(0.48, 0.46, 0.44, 0.75))
	vbox.add_child(lbl_meta)

	if is_unlocked:
		var captured_lvl: int = level_num
		btn.pressed.connect(func() -> void: _start_ch3_stage(captured_lvl))

	return btn


func _open_ch3_story_overlay() -> void:
	if _ch3_story_overlay == null:
		_ch3_story_overlay = ColorRect.new()
		_ch3_story_overlay.name = "Ch3StoryOverlay"
		_ch3_story_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
		_ch3_story_overlay.color = Color(0.05, 0.04, 0.03, 0.82)
		add_child(_ch3_story_overlay)

		var box := PanelContainer.new()
		box.name = "Box"
		box.set_anchors_preset(Control.PRESET_CENTER)
		box.offset_left = -330.0
		box.offset_top = -150.0
		box.offset_right = 330.0
		box.offset_bottom = 150.0
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.14, 0.10, 0.06, 0.98)
		st.border_width_left = 3
		st.border_width_top = 3
		st.border_width_right = 3
		st.border_width_bottom = 3
		st.border_color = Color(0.92, 0.74, 0.34, 1.0)
		st.corner_radius_top_left = 12
		st.corner_radius_top_right = 12
		st.corner_radius_bottom_right = 12
		st.corner_radius_bottom_left = 12
		box.add_theme_stylebox_override("panel", st)
		_ch3_story_overlay.add_child(box)

		var m := MarginContainer.new()
		m.name = "Margin"
		m.add_theme_constant_override("margin_left", 28)
		m.add_theme_constant_override("margin_top", 22)
		m.add_theme_constant_override("margin_right", 28)
		m.add_theme_constant_override("margin_bottom", 22)
		box.add_child(m)

		var vb := VBoxContainer.new()
		vb.name = "VBox"
		vb.add_theme_constant_override("separation", 12)
		m.add_child(vb)

		var lbl_badge := Label.new()
		lbl_badge.name = "Badge"
		lbl_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_badge.add_theme_font_size_override("font_size", 12)
		lbl_badge.add_theme_color_override("font_color", Color(0.95, 0.78, 0.36, 1.0))
		vb.add_child(lbl_badge)

		var lbl_title := Label.new()
		lbl_title.name = "Title"
		lbl_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_title.add_theme_font_size_override("font_size", 22)
		lbl_title.add_theme_color_override("font_color", Color(1.0, 0.94, 0.76, 1.0))
		vb.add_child(lbl_title)

		var lbl_body := Label.new()
		lbl_body.name = "Body"
		lbl_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
		lbl_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_body.add_theme_font_size_override("font_size", 15)
		lbl_body.add_theme_color_override("font_color", Color(0.94, 0.90, 0.80, 1.0))
		vb.add_child(lbl_body)

		var btn_ok := Button.new()
		btn_ok.name = "BtnOk"
		btn_ok.custom_minimum_size = Vector2(220.0, 42.0)
		btn_ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn_ok.focus_mode = Control.FOCUS_NONE
		btn_ok.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn_ok.pressed.connect(func() -> void: _ch3_story_overlay.visible = false)
		vb.add_child(btn_ok)

	_refresh_ch3_story_texts()
	_ch3_story_overlay.visible = true


func _refresh_ch3_story_texts() -> void:
	if _ch3_story_overlay == null:
		return
	var vb_ref: VBoxContainer = _ch3_story_overlay.get_node("Box/Margin/VBox") as VBoxContainer
	var is_en: bool = LocaleManager != null and LocaleManager.get_language() == "en"
	(vb_ref.get_node("Badge") as Label).text = _ch3_tr("story_badge", "CHAPTER 3 • POST-ALEXANDER EGYPT" if is_en else "CHƯƠNG 3 • AI CẬP HẬU ALEXANDER")
	(vb_ref.get_node("Title") as Label).text = _ch3_tr("story_title", "The Sands of Sobriety" if is_en else "Bờ Cát Tỉnh Táo")
	(vb_ref.get_node("Body") as Label).text = _ch3_tr("story_body", "Sorcerer Imhotep's cursed brews awaken the Nile sands. Hold the line with arc-lob brews and break the shifting maze!" if is_en else "Pháp sư Imhotep dùng tà men khuấy động bờ sông Nile. Hãy giữ tỉnh táo, tung bình đạn vòng cung và phá giải mê cung!")
	(vb_ref.get_node("BtnOk") as Button).text = _ch3_tr("guide_ok", "Got it" if is_en else "Đã hiểu")
