extends ColorRect

signal story_finished(chapter_num: int)

var _chapter_num: int = 1
var _is_open: bool = false

@onready var box_panel: PanelContainer = $StoryBox
@onready var badge_label: Label = $StoryBox/Margin/VBox/HeaderRow/BadgeLabel
@onready var btn_lang: Button = $StoryBox/Margin/VBox/HeaderRow/BtnLang
@onready var title_label: Label = $StoryBox/Margin/VBox/TitleLabel
@onready var quote_label: Label = $StoryBox/Margin/VBox/QuoteBox/QuoteMargin/QuoteLabel
@onready var scroll_box: ScrollContainer = $StoryBox/Margin/VBox/StoryScroll
@onready var body_label: RichTextLabel = $StoryBox/Margin/VBox/StoryScroll/BodyMargin/BodyLabel
@onready var theme_label: Label = $StoryBox/Margin/VBox/ThemeBox/ThemeMargin/ThemeLabel
@onready var btn_skip: Button = $StoryBox/Margin/VBox/FooterRow/BtnSkip
@onready var btn_continue: Button = $StoryBox/Margin/VBox/FooterRow/BtnContinue


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	btn_lang.pressed.connect(_on_lang_pressed)
	btn_skip.pressed.connect(_on_finish_pressed)
	btn_continue.pressed.connect(_on_finish_pressed)
	if LocaleManager != null:
		LocaleManager.language_changed.connect(_on_language_changed)


func _exit_tree() -> void:
	if LocaleManager != null and LocaleManager.language_changed.is_connected(_on_language_changed):
		LocaleManager.language_changed.disconnect(_on_language_changed)


func _unhandled_key_input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_ESCAPE:
			_on_finish_pressed()
			get_viewport().set_input_as_handled()


func is_open() -> bool:
	return _is_open


func open_for_chapter(chapter_num: int) -> void:
	_chapter_num = clampi(chapter_num, 1, 2)
	_is_open = true
	visible = true
	if scroll_box != null:
		scroll_box.scroll_vertical = 0
	_apply_locale()

	box_panel.scale = Vector2(0.90, 0.90)
	box_panel.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(box_panel, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(box_panel, "modulate:a", 1.0, 0.18)


func _on_lang_pressed() -> void:
	if LocaleManager != null:
		LocaleManager.toggle_language()


func _on_language_changed(_new_lang: String) -> void:
	if _is_open:
		_apply_locale()


func _apply_locale() -> void:
	if LocaleManager == null:
		return
	var prefix: String = "story.ch%d" % _chapter_num
	badge_label.text = LocaleManager.t("%s.badge" % prefix)
	title_label.text = LocaleManager.t("%s.title" % prefix)
	quote_label.text = LocaleManager.t("%s.quote" % prefix)
	body_label.text = LocaleManager.t("%s.body" % prefix)
	theme_label.text = LocaleManager.t("%s.theme" % prefix)
	btn_skip.text = LocaleManager.t("story.skip_btn")
	btn_continue.text = LocaleManager.t("story.continue_btn")
	btn_lang.text = LocaleManager.get_toggle_button_text()
	btn_lang.tooltip_text = LocaleManager.t("ui.lang_tooltip")

	if _chapter_num == 2:
		badge_label.add_theme_color_override("font_color", Color(0.62, 0.88, 1.0, 1.0))
		title_label.add_theme_color_override("font_color", Color(0.96, 0.88, 0.48, 1.0))
	else:
		badge_label.add_theme_color_override("font_color", Color(0.62, 0.96, 0.58, 1.0))
		title_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36, 1.0))


func _on_finish_pressed() -> void:
	if not _is_open:
		return
	_is_open = false
	visible = false
	GameProgress.mark_chapter_story_seen(_chapter_num)
	story_finished.emit(_chapter_num)
