extends Control

signal all_closed

var _queue: Array[Dictionary] = []
var _is_showing: bool = false
var _has_spot: bool = false
var _spot_pos: Vector2 = Vector2.ZERO
var _pulse_time: float = 0.0
var _should_unpause_on_close: bool = true

@onready var spot_layer: Control = $SpotLayer
@onready var card_panel: PanelContainer = $CardPanel
@onready var category_label: Label = $CardPanel/Margin/VBox/CategoryLabel
@onready var artwork_rect: TextureRect = $CardPanel/Margin/VBox/ArtworkFrame/ArtMargin/ArtworkRect
@onready var title_label: Label = $CardPanel/Margin/VBox/TitleLabel
@onready var desc_label: Label = $CardPanel/Margin/VBox/DescLabel
@onready var tip_label: Label = $CardPanel/Margin/VBox/TipLabel
@onready var confirm_button: Button = $CardPanel/Margin/VBox/ConfirmButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	confirm_button.pressed.connect(_on_confirm_pressed)
	spot_layer.draw.connect(_on_spot_layer_draw)


func _exit_tree() -> void:
	if _is_showing and AudioManager != null:
		AudioManager.set_bgm_ducked(false)


func _process(delta: float) -> void:
	if _is_showing and _has_spot:
		_pulse_time += delta * 6.0
		spot_layer.queue_redraw()


func _unhandled_key_input(event: InputEvent) -> void:
	if not _is_showing:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			_on_confirm_pressed()
			get_viewport().set_input_as_handled()


func is_active() -> bool:
	return _is_showing


func enqueue_discovery(
	entry: Dictionary,
	has_spot: bool = false,
	spot_pos: Vector2 = Vector2.ZERO,
	confirm_text: String = ""
) -> void:
	if entry.is_empty():
		return
	var payload: Dictionary = {
		"entry": entry,
		"has_spot": has_spot,
		"spot_pos": spot_pos,
		"confirm_text": confirm_text,
	}
	_queue.append(payload)
	if not _is_showing:
		_show_next()


func force_close(unpause_tree: bool = false) -> void:
	_queue.clear()
	_is_showing = false
	_has_spot = false
	visible = false
	spot_layer.queue_redraw()
	if AudioManager != null:
		AudioManager.set_bgm_ducked(false)
	if unpause_tree:
		get_tree().paused = false


func _show_next() -> void:
	if _queue.is_empty():
		_finish_all()
		return

	var payload: Dictionary = _queue.pop_front()
	var entry: Dictionary = payload.get("entry", {})
	_has_spot = bool(payload.get("has_spot", false))
	_spot_pos = payload.get("spot_pos", Vector2.ZERO)
	_pulse_time = 0.0

	var cat: String = str(entry.get("category", "Khám phá mới"))
	var cat_type: String = str(entry.get("category_type", "unit"))
	if cat_type == "enemy" or cat_type == "boss":
		category_label.text = "⚠  %s  ⚠" % cat.to_upper()
		category_label.add_theme_color_override("font_color", Color(1.0, 0.42, 0.34, 1.0))
	else:
		category_label.text = "★  %s  ★" % cat.to_upper()
		category_label.add_theme_color_override("font_color", Color(0.56, 0.96, 0.58, 1.0))

	title_label.text = str(entry.get("name", ""))
	desc_label.text = str(entry.get("description", ""))
	var tip_text: String = str(entry.get("tip", ""))
	tip_label.text = tip_text
	tip_label.visible = tip_text != ""

	artwork_rect.texture = _load_entry_texture(entry)

	if not _is_showing:
		_is_showing = true
		_should_unpause_on_close = not get_tree().paused
		visible = true
		get_tree().paused = true
		if AudioManager != null:
			AudioManager.set_bgm_ducked(true)

	var final_btn_text: String = str(payload.get("confirm_text", ""))
	if final_btn_text == "":
		final_btn_text = "Đã hiểu / Tiếp tục"
	confirm_button.text = final_btn_text if _queue.is_empty() else "Tiếp theo (%d còn lại)" % _queue.size()
	spot_layer.queue_redraw()

	# Hiệu ứng bật thẻ bài mượt mà (Tween tuân theo pause_mode của node khi tạo với set_pause_mode)
	card_panel.scale = Vector2(0.86, 0.86)
	card_panel.modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_parallel(true)
	tween.tween_property(card_panel, "scale", Vector2(1.0, 1.0), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(card_panel, "modulate:a", 1.0, 0.18)


func _load_entry_texture(entry: Dictionary) -> Texture2D:
	var sprite_path: String = str(entry.get("sprite", ""))
	if sprite_path == "" or not ResourceLoader.exists(sprite_path):
		return null
	var tex: Texture2D = ResourceLoader.load(sprite_path) as Texture2D
	if tex == null:
		return null
	var is_sheet: bool = bool(entry.get("is_sheet", false))
	if is_sheet:
		var frames: Array[Texture2D] = SpriteUtils.extract_sheet_frames(tex, 4, 1, 300)
		if not frames.is_empty():
			return frames[0]
	return SpriteUtils.get_cutout_texture(tex, 256)


func _on_confirm_pressed() -> void:
	if not _is_showing:
		return
	if not _queue.is_empty():
		_show_next()
	else:
		_finish_all()


func _finish_all() -> void:
	_is_showing = false
	_has_spot = false
	visible = false
	spot_layer.queue_redraw()
	if AudioManager != null:
		AudioManager.set_bgm_ducked(false)
	if _should_unpause_on_close:
		get_tree().paused = false
	all_closed.emit()


func _on_spot_layer_draw() -> void:
	if not _is_showing or not _has_spot:
		return
	# Vẽ vòng sáng nhấp nháy + mũi tên chỉ vào vị trí Zombie mới vừa xuất hiện ở mép phải sân đấu
	var pulse: float = 0.5 + 0.5 * sin(_pulse_time)
	var radius: float = 42.0 + pulse * 10.0
	spot_layer.draw_circle(_spot_pos, radius, Color(1.0, 0.85, 0.28, 0.14 + 0.10 * pulse))
	spot_layer.draw_arc(_spot_pos, radius, 0.0, TAU, 40, Color(1.0, 0.34, 0.24, 0.95), 4.0)
	spot_layer.draw_arc(_spot_pos, radius + 7.0, 0.0, TAU, 40, Color(1.0, 0.9, 0.38, 0.65 + 0.3 * pulse), 2.5)

	var bob: float = sin(_pulse_time * 1.2) * 6.0
	var tip := Vector2(_spot_pos.x, _spot_pos.y - radius - 8.0 + bob)
	var arrow_pts := PackedVector2Array([
		tip,
		tip + Vector2(-14.0, -16.0),
		tip + Vector2(-6.0, -16.0),
		tip + Vector2(-6.0, -34.0),
		tip + Vector2(6.0, -34.0),
		tip + Vector2(6.0, -16.0),
		tip + Vector2(14.0, -16.0),
	])
	spot_layer.draw_colored_polygon(arrow_pts, Color(1.0, 0.88, 0.24, 0.98))
	spot_layer.draw_polyline(
		PackedVector2Array([
			arrow_pts[0], arrow_pts[1], arrow_pts[2], arrow_pts[3],
			arrow_pts[4], arrow_pts[5], arrow_pts[6], arrow_pts[0]
		]),
		Color(0.32, 0.12, 0.04, 1.0),
		2.0
	)
