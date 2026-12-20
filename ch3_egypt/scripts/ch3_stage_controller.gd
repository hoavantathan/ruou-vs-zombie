extends Node2D

# Vòng lặp chính hoàn chỉnh & độc lập cho Chương 3 (9 màn Ai Cập hậu Alexander - Boss Pháp Sư Imhotep).
# Tách biệt tuyệt đối khỏi Chương 1-2 và docs/index.pck:
# - Vai trò khắc chế ưu tiên mục tiêu: Rượu Hoa Sen (Tư Tế/Chiến Xa/Kỵ Binh/Ảo giác) & Tửu Lựu (Lính Giáo/Cự Thạch/Tướng).
# - Hương liệu nâng cấp: que_infusion (Hoa Sen) & gung_infusion (Tửu Lựu), không cần thêm sprite mới.
# - 2 nguyên liệu mới: ruou_u_dat (vũng bùn làm chậm mạnh + tăng hồi chiêu địch + hồi HP Cọc Đá) & zombie_cuoi_voi (từ Màn 3).
# - Kinh tế nhặt tay: token Chà Là rơi/nảy có thời hạn hết hạn (Mạch Nha chỉ auto-collect khi đạt Cấp 3!),
#   giảm trần cộng dồn cấp 2-3 cho Mạch Nha & Tửu Lựu, cooldown pha chế 14s, đóng băng toàn bộ khi mở Pause/Popup Nâng Cấp.
# - Tỷ lệ sprite chuẩn hóa: lính thường 1.0-1.25 ô lưới; Voi Chiến/Tiểu Trùm/Imhotep 1.48-1.78 ô lưới + bóng chân bám đất.
# - Thanh chọn Màn 1-9 đặt gọn ở dải dưới cùng, không đè lên sân đấu.

const MENU_SCENE_PATH: String = "res://ui/menu_chon_man.tscn"
const CH3_PREFS_PATH: String = "user://ch3_prefs.cfg"
const TOKEN_LIFETIME: float = 16.0
const TOKEN_BLINK_WARNING: float = 3.0
const TOKEN_CLICK_RADIUS: float = 38.0
const ENEMY_DISPLAY_SCALE_MULT: float = 1.34
const JAR_DISPLAY_SCALE_MULT: float = 1.30
const MALT_DROP_SCALE_MULT: float = 1.32
const BAO_CAT_PATH: String = "res://ch3_egypt/sprites/bao_cat.png"
const BINH_RUOU_VO_PATH: String = "res://ch3_egypt/sprites/binh_ruou_vo.png"
const LINH_SPARTA_PATH: String = "res://ch3_egypt/sprites/linh_sparta.png"
const RUOU_U_DAT_PATH: String = "res://ch3_egypt/sprites/ruou_u_dat.png"
const BINH_NGUNG_DONG_PATH: String = "res://ch3_egypt/sprites/binh_ngung_dong.png"
const SHOVEL_ICON_PATH: String = "res://assets/sprites/xeng.png"
const SHOVEL_REFUND_RATIO: float = 0.35
const MAX_LOADOUT_SLOTS: int = 6

var _locale: Ch3Locale = null
var _registry: Ch3DataRegistry = null
var _atlas: Ch3SpriteAtlas = null
var _audio: Ch3AudioController = null

# Một nguồn tọa độ lưới duy nhất cho cả nền Nile và nền Mê Cung
var _grid_origin := Vector2(244.0, 256.0)
var _cell_size := Vector2(88.0, 68.0)
var _cols: int = 9
var _rows: int = 5
var _river_cols: Array[int] = []
var _stepping_stone_rows: Array[int] = []

var _current_stage_num: int = 1
var _stage_cfg: Dictionary = {}
var _bg_texture: Texture2D = null

var _currency: int = 175
var _selected_bev: String = ""
var _shovel_mode: bool = false
var _selected_loadout: Array[String] = []
var _loadout_buttons: Dictionary = {}
var _global_stasis_timer: float = 0.0
var _global_stasis_slow_mult: float = 0.52
var _global_stasis_atk_mult: float = 1.70
var _global_stasis_boss_slow_mult: float = 0.68
var _global_stasis_boss_atk_mult: float = 1.38
var _stasis_casts: Array[Dictionary] = []
var _inspected_cell: Vector2i = Vector2i(-1, -1)
var _cooldowns: Dictionary = {}
var _craft_cooldown_timer: float = 0.0
var _units: Array[Dictionary] = []
var _spartan_guards: Array[Dictionary] = []
var _enemies: Array[Dictionary] = []
var _dying_enemies: Array[Dictionary] = []
var _projectiles: Array[Dictionary] = []
var _enemy_shots: Array[Dictionary] = []
var _burn_zones: Array[Dictionary] = []
var _mud_zones: Array[Dictionary] = []
var _earth_mines: Array[Dictionary] = []
var _broken_jar_zones: Array[Dictionary] = []
var _sandstorm_summons: Array[Dictionary] = []
var _sandstorm_veils: Array[Dictionary] = []
var _corridor_sweeps: Array[Dictionary] = []
var _catapult_boulders: Array[Dictionary] = []
var _malt_drops: Array[Dictionary] = []
var _malt_impacts: Array[Dictionary] = []
var _date_tokens: Array[Dictionary] = []
var _malt_bursts: Array[Dictionary] = []
var _hit_sparks: Array[Dictionary] = []
var _malt_impact_counter: int = 0
var _malt_atlas_tex: AtlasTexture = null
var _auto_collect_buff_timer: float = 0.0
var _pulses: Array[Dictionary] = []
var _float_texts: Array[Dictionary] = []

# Chỉ dừng đồng hồ trận đấu khi người chơi chủ động Tạm dừng (Esc/P/nút Pause) hoặc mở Hướng dẫn (tutorial_modal).
var _pause_reasons: Dictionary = {
	"manual_pause": false,
	"tutorial_modal": false,
}
var _is_paused: bool = false
var _guide_opened_from_pause: bool = false
var _inspector_refresh_acc: float = 0.0

var _active_weather: Dictionary = {"type": "clear", "weather_mult": 1.0}
var _weather_events: Array = []
var _triggered_weather_indices: Dictionary = {}
var _weather_end_time: float = -1.0
var _stage_elapsed: float = 0.0

var _maze_wall_cells: Array[Vector2i] = []
var _maze_corridor_cells: Array[Vector2i] = []
var _maze_buildable_cells: Array[Vector2i] = []
var _maze_entry_cells: Array[Vector2i] = []
var _maze_exit_cells: Array[Vector2i] = []
var _maze_wall_set: Dictionary = {}
var _maze_corridor_set: Dictionary = {}
var _maze_buildable_set: Dictionary = {}
var _pending_maze_cells: Array[Vector2i] = []
var _maze_shift_telegraph_timer: float = 0.0
var _maze_phase_b_active: bool = false
var _showing_maze_guide: bool = false

var _boss_seal_mult: float = 1.0
var _obelisk: Dictionary = {}

var _waves: Array = []
var _wave_idx: int = -1
var _spawn_queue: Array[Dictionary] = []
var _wave_timer: float = 0.0
var _wave_rest_default: float = 10.5
var _sky_date_timer: float = 4.5
var _total_enemies: int = 0
var _defeated_enemies: int = 0
var _game_ended: bool = false
var _hover_cell: Vector2i = Vector2i(-1, -1)
var _time_acc: float = 0.0
var _banner_timer: float = 0.0
var _screen_tint_flash: Color = Color(0.0, 0.0, 0.0, 0.0)
var _frame_audit_warnings: Array[String] = []
var _pending_miniboss_warn: Dictionary = {}

@onready var lbl_currency: Label = $HudLayer/Root/TopBar/HBox/CurrencyBox/VBox/CurrencyValue
@onready var lbl_currency_title: Label = $HudLayer/Root/TopBar/HBox/CurrencyBox/VBox/CurrencyTitle
@onready var cards_row: HBoxContainer = $HudLayer/Root/TopBar/HBox/CardsRow
@onready var btn_shovel: Button = $HudLayer/Root/TopBar/HBox/BtnShovel
@onready var support_bar: PanelContainer = $HudLayer/Root/SupportBar
@onready var support_title_label: Label = $HudLayer/Root/SupportBar/Margin/HBox/SupportTitleLabel
@onready var support_cards_row: HBoxContainer = $HudLayer/Root/SupportBar/Margin/HBox/SupportCardsRow
@onready var lbl_stage_info: Label = $HudLayer/Root/TopBar/HBox/InfoCol/StageTitleLabel
@onready var lbl_wave_info: Label = $HudLayer/Root/TopBar/HBox/InfoCol/WaveStatusLabel
@onready var stage_nav_row: HBoxContainer = $HudLayer/Root/StageNavBar/Margin/StageNavRow
@onready var lbl_weather_badge: Label = $HudLayer/Root/WeatherBadge/Margin/WeatherBadgeLabel
@onready var btn_guide: Button = $HudLayer/Root/TopBar/HBox/BtnGuide
@onready var btn_lang: Button = $HudLayer/Root/TopBar/HBox/BtnLang
@onready var btn_mute: Button = $HudLayer/Root/TopBar/HBox/BtnMute
@onready var btn_vol: Button = $HudLayer/Root/TopBar/HBox/BtnVol
@onready var btn_pause: Button = $HudLayer/Root/TopBar/HBox/BtnPause
@onready var btn_restart: Button = $HudLayer/Root/TopBar/HBox/BtnRestart
@onready var btn_menu: Button = $HudLayer/Root/TopBar/HBox/BtnMenu
@onready var boss_bar_panel: PanelContainer = $HudLayer/Root/BossBarPanel
@onready var boss_name_label: Label = $HudLayer/Root/BossBarPanel/Margin/VBox/BossNameLabel
@onready var boss_hp_bar: ProgressBar = $HudLayer/Root/BossBarPanel/Margin/VBox/BossHpBar
@onready var inspector_panel: PanelContainer = $HudLayer/Root/InspectorPanel
@onready var inspector_title: Label = $HudLayer/Root/InspectorPanel/Margin/VBox/InspectorTitle
@onready var btn_upgrade: Button = $HudLayer/Root/InspectorPanel/Margin/VBox/BtnUpgrade
@onready var btn_inspector_close: Button = $HudLayer/Root/InspectorPanel/Margin/VBox/BtnInspectorClose
@onready var volume_popover: PanelContainer = $HudLayer/Root/VolumePopover
@onready var vol_title: Label = $HudLayer/Root/VolumePopover/Margin/VBox/VolTitle
@onready var vol_bgm_label: Label = $HudLayer/Root/VolumePopover/Margin/VBox/BgmLabel
@onready var vol_bgm_slider: HSlider = $HudLayer/Root/VolumePopover/Margin/VBox/BgmSlider
@onready var vol_sfx_label: Label = $HudLayer/Root/VolumePopover/Margin/VBox/SfxLabel
@onready var vol_sfx_slider: HSlider = $HudLayer/Root/VolumePopover/Margin/VBox/SfxSlider
@onready var btn_vol_mute: Button = $HudLayer/Root/VolumePopover/Margin/VBox/BtnVolMute
@onready var banner_label: Label = $HudLayer/Root/BannerLabel
@onready var hint_label: Label = $HudLayer/Root/HintBar/Margin/HintLabel
@onready var pause_overlay: ColorRect = $HudLayer/Root/PauseOverlay
@onready var pause_title: Label = $HudLayer/Root/PauseOverlay/PauseBox/Margin/VBox/PauseTitle
@onready var pause_sub: Label = $HudLayer/Root/PauseOverlay/PauseBox/Margin/VBox/PauseSub
@onready var btn_pause_resume: Button = $HudLayer/Root/PauseOverlay/PauseBox/Margin/VBox/BtnPauseResume
@onready var btn_pause_restart: Button = $HudLayer/Root/PauseOverlay/PauseBox/Margin/VBox/BtnPauseRestart
@onready var btn_pause_guide: Button = $HudLayer/Root/PauseOverlay/PauseBox/Margin/VBox/BtnPauseGuide
@onready var btn_pause_menu: Button = $HudLayer/Root/PauseOverlay/PauseBox/Margin/VBox/BtnPauseMenu
@onready var loadout_overlay: ColorRect = $HudLayer/Root/LoadoutOverlay
@onready var loadout_title: Label = $HudLayer/Root/LoadoutOverlay/LoadoutBox/Margin/VBox/LoadoutTitle
@onready var loadout_tip_label: Label = $HudLayer/Root/LoadoutOverlay/LoadoutBox/Margin/VBox/LoadoutTipBox/Margin/LoadoutTipLabel
@onready var loadout_enemies_hdr: Label = $HudLayer/Root/LoadoutOverlay/LoadoutBox/Margin/VBox/LoadoutEnemiesHeader
@onready var loadout_enemies_row: HFlowContainer = $HudLayer/Root/LoadoutOverlay/LoadoutBox/Margin/VBox/LoadoutEnemiesRow
@onready var loadout_pool_hdr: Label = $HudLayer/Root/LoadoutOverlay/LoadoutBox/Margin/VBox/LoadoutPoolHeader
@onready var loadout_grid: GridContainer = $HudLayer/Root/LoadoutOverlay/LoadoutBox/Margin/VBox/LoadoutGridScroll/LoadoutGrid
@onready var loadout_hover_tip: Label = $HudLayer/Root/LoadoutOverlay/LoadoutBox/Margin/VBox/LoadoutHoverTip
@onready var loadout_sparta_note: Label = $HudLayer/Root/LoadoutOverlay/LoadoutBox/Margin/VBox/LoadoutSpartaNote
@onready var btn_loadout_reset: Button = $HudLayer/Root/LoadoutOverlay/LoadoutBox/Margin/VBox/LoadoutBtnRow/BtnLoadoutReset
@onready var btn_loadout_start: Button = $HudLayer/Root/LoadoutOverlay/LoadoutBox/Margin/VBox/LoadoutBtnRow/BtnLoadoutStart
@onready var btn_loadout_menu: Button = $HudLayer/Root/LoadoutOverlay/LoadoutBox/Margin/VBox/LoadoutBtnRow/BtnLoadoutMenu
@onready var guide_overlay: ColorRect = $HudLayer/Root/GuideOverlay
@onready var guide_title: Label = $HudLayer/Root/GuideOverlay/GuideBox/Margin/VBox/GuideTitle
@onready var guide_line_1: Label = $HudLayer/Root/GuideOverlay/GuideBox/Margin/VBox/GuideLine1
@onready var guide_line_2: Label = $HudLayer/Root/GuideOverlay/GuideBox/Margin/VBox/GuideLine2
@onready var guide_line_3: Label = $HudLayer/Root/GuideOverlay/GuideBox/Margin/VBox/GuideLine3
@onready var guide_line_4: Label = $HudLayer/Root/GuideOverlay/GuideBox/Margin/VBox/GuideLine4
@onready var guide_recipes: Label = $HudLayer/Root/GuideOverlay/GuideBox/Margin/VBox/GuideRecipesBox/Margin/GuideRecipes
@onready var btn_guide_ok: Button = $HudLayer/Root/GuideOverlay/GuideBox/Margin/VBox/BtnGuideOk
@onready var end_overlay: ColorRect = $HudLayer/Root/EndOverlay
@onready var end_title_label: Label = $HudLayer/Root/EndOverlay/EndBox/Margin/VBox/EndTitle
@onready var end_desc_label: Label = $HudLayer/Root/EndOverlay/EndBox/Margin/VBox/EndDesc
@onready var btn_end_next: Button = $HudLayer/Root/EndOverlay/EndBox/Margin/VBox/Row/BtnEndNext
@onready var btn_end_restart: Button = $HudLayer/Root/EndOverlay/EndBox/Margin/VBox/Row/BtnEndRestart
@onready var btn_end_menu: Button = $HudLayer/Root/EndOverlay/EndBox/Margin/VBox/Row/BtnEndMenu

var _card_buttons: Dictionary = {}
var _stage_buttons: Array[Button] = []
var _stage_nav_prefix_lbl: Label = null


func _ready() -> void:
	randomize()
	get_tree().paused = false
	_is_paused = false

	_locale = Ch3Locale.new()
	_registry = Ch3DataRegistry.new()
	_atlas = Ch3SpriteAtlas.new()

	_audio = Ch3AudioController.new()
	_audio.name = "Ch3AudioController"
	add_child(_audio)

	_frame_audit_warnings = _atlas.audit_sprite_frames(
		_registry.beverages,
		_registry.enemies,
		_registry.mini_bosses,
		_registry.boss_imhotep
	)
	for w in _frame_audit_warnings:
		print("[Ch3SpriteAtlas Audit] %s" % w)

	btn_guide.pressed.connect(func() -> void: _open_guide_overlay(false))
	btn_shovel.pressed.connect(_toggle_shovel_mode)
	if ResourceLoader.exists(SHOVEL_ICON_PATH):
		var sh_tex: Texture2D = _atlas.get_single_sprite(SHOVEL_ICON_PATH, "white", 22)
		if sh_tex != null:
			btn_shovel.icon = sh_tex
			btn_shovel.expand_icon = true
	btn_lang.pressed.connect(_on_lang_pressed)
	btn_mute.pressed.connect(_on_mute_pressed)
	btn_vol.pressed.connect(_toggle_volume_popover)
	vol_bgm_slider.value_changed.connect(_on_bgm_slider_changed)
	vol_bgm_slider.drag_ended.connect(_on_volume_slider_drag_ended)
	vol_sfx_slider.value_changed.connect(_on_sfx_slider_changed)
	vol_sfx_slider.drag_ended.connect(_on_volume_slider_drag_ended)
	btn_vol_mute.pressed.connect(_on_mute_pressed)
	btn_pause.pressed.connect(_toggle_pause_menu)
	btn_restart.pressed.connect(_on_restart_pressed)
	btn_menu.pressed.connect(_on_menu_pressed)
	btn_upgrade.pressed.connect(_on_inspector_upgrade_pressed)
	btn_inspector_close.pressed.connect(_close_inspector)
	btn_pause_resume.pressed.connect(_close_pause_menu)
	btn_pause_restart.pressed.connect(_on_restart_pressed)
	btn_pause_guide.pressed.connect(func() -> void: _open_guide_overlay(true))
	btn_pause_menu.pressed.connect(_on_menu_pressed)
	btn_loadout_reset.pressed.connect(_on_loadout_reset_pressed)
	btn_loadout_start.pressed.connect(_on_loadout_start_pressed)
	btn_loadout_menu.pressed.connect(_on_menu_pressed)
	btn_guide_ok.pressed.connect(_close_guide_overlay)
	btn_end_next.pressed.connect(_on_next_stage_pressed)
	btn_end_restart.pressed.connect(_on_restart_pressed)
	btn_end_menu.pressed.connect(_on_menu_pressed)

	if LocaleManager != null:
		LocaleManager.language_changed.connect(_on_language_changed)
	if AudioManager != null:
		AudioManager.mute_changed.connect(_on_mute_changed)
		if AudioManager.has_method("stop_bgm"):
			AudioManager.call("stop_bgm")

	_build_stage_nav_buttons()
	_load_stage(Ch3Progress.get_selected_stage())
	_apply_locale()


func _exit_tree() -> void:
	get_tree().paused = false
	if _audio != null:
		_audio.stop_all()
	if LocaleManager != null and LocaleManager.language_changed.is_connected(_on_language_changed):
		LocaleManager.language_changed.disconnect(_on_language_changed)
	if AudioManager != null and AudioManager.mute_changed.is_connected(_on_mute_changed):
		AudioManager.mute_changed.disconnect(_on_mute_changed)


func _is_ch3_guide_seen() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(CH3_PREFS_PATH) != OK:
		return false
	return bool(cfg.get_value("ch3", "guide_seen", false))


func _mark_ch3_guide_seen() -> void:
	var cfg := ConfigFile.new()
	cfg.load(CH3_PREFS_PATH)
	cfg.set_value("ch3", "guide_seen", true)
	cfg.save(CH3_PREFS_PATH)


func _is_ch3_maze_guide_seen() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(CH3_PREFS_PATH) != OK:
		return false
	return bool(cfg.get_value("ch3", "maze_guide_seen", false))


func _mark_ch3_maze_guide_seen() -> void:
	var cfg := ConfigFile.new()
	cfg.load(CH3_PREFS_PATH)
	cfg.set_value("ch3", "maze_guide_seen", true)
	cfg.save(CH3_PREFS_PATH)


func _set_pause_reason(reason: String, active: bool) -> void:
	_pause_reasons[reason] = active
	_sync_pause_state()


func _is_hard_paused() -> bool:
	if _game_ended:
		return true
	if bool(_pause_reasons.get("manual_pause", false)):
		return true
	if bool(_pause_reasons.get("tutorial_modal", false)):
		return true
	if bool(_pause_reasons.get("loadout_modal", false)):
		return true
	return false


func _sync_pause_state() -> void:
	var should_pause: bool = _is_hard_paused()
	_is_paused = should_pause
	get_tree().paused = should_pause


func _toggle_pause_menu() -> void:
	if _game_ended or guide_overlay.visible or loadout_overlay.visible:
		return
	if pause_overlay.visible:
		_close_pause_menu()
	else:
		_open_pause_menu()


func _open_pause_menu() -> void:
	if _game_ended or loadout_overlay.visible:
		return
	_close_inspector()
	_close_volume_popover()
	_selected_bev = ""
	_shovel_mode = false
	pause_overlay.visible = true
	_set_pause_reason("manual_pause", true)
	_sync_hud()


func _close_pause_menu() -> void:
	pause_overlay.visible = false
	_set_pause_reason("manual_pause", false)
	_sync_hud()


func _refresh_guide_overlay_texts() -> void:
	var recipes_box: Control = guide_recipes.get_parent().get_parent() as Control
	if _showing_maze_guide:
		guide_title.text = _locale.t("maze_guide_title")
		guide_line_1.text = _locale.t("maze_guide_line_1")
		guide_line_2.text = _locale.t("maze_guide_line_2")
		guide_line_3.visible = false
		guide_line_4.visible = false
		if recipes_box != null:
			recipes_box.visible = false
	else:
		guide_title.text = _locale.t("guide_title")
		guide_line_1.text = _locale.t("guide_line_1")
		guide_line_2.text = _locale.t("guide_line_2")
		guide_line_3.text = _locale.t("guide_line_3")
		guide_line_4.text = _locale.t("guide_line_4")
		guide_recipes.text = _locale.t("guide_recipes")
		guide_line_3.visible = true
		guide_line_4.visible = true
		if recipes_box != null:
			recipes_box.visible = true
	btn_guide_ok.text = _locale.t("guide_ok")


func _open_guide_overlay(from_pause: bool, force_maze_mode: bool = false) -> void:
	_guide_opened_from_pause = from_pause
	_showing_maze_guide = force_maze_mode or _is_maze_stage()
	_refresh_guide_overlay_texts()
	_close_inspector()
	_close_volume_popover()
	pause_overlay.visible = false
	_pause_reasons["manual_pause"] = false
	guide_overlay.visible = true
	_set_pause_reason("tutorial_modal", true)


func _close_guide_overlay() -> void:
	guide_overlay.visible = false
	_pause_reasons["tutorial_modal"] = false
	if _showing_maze_guide:
		_mark_ch3_maze_guide_seen()
	else:
		_mark_ch3_guide_seen()
	if _guide_opened_from_pause and not _game_ended:
		_guide_opened_from_pause = false
		pause_overlay.visible = true
		_pause_reasons["manual_pause"] = true
	else:
		_guide_opened_from_pause = false
	_sync_pause_state()


# ==============================================================================
# NGUỒN TỌA ĐỘ LƯỚI DUY NHẤT (SINGLE SOURCE OF TRUTH)
# ==============================================================================

func _configure_grid_for_stage() -> void:
	var layout_name: String = str(_stage_cfg.get("map_layout", "nile"))
	var lcfg: Dictionary = _registry.get_grid_layout(layout_name)
	if lcfg.is_empty():
		if layout_name == "maze":
			_grid_origin = Vector2(236.0, 218.0)
			_cell_size = Vector2(90.0, 74.0)
			_cols = 9
			_rows = 5
			_river_cols.clear()
			_stepping_stone_rows.clear()
		else:
			_grid_origin = Vector2(244.0, 256.0)
			_cell_size = Vector2(88.0, 68.0)
			_cols = 9
			_rows = 5
			_river_cols.assign([4])
			_stepping_stone_rows.assign([1, 2, 3])
		return

	var orig: Array = lcfg.get("origin", [244.0, 256.0]) as Array
	var csz: Array = lcfg.get("cell_size", [88.0, 68.0]) as Array
	_grid_origin = Vector2(float(orig[0]), float(orig[1]))
	_cell_size = Vector2(float(csz[0]), float(csz[1]))
	_cols = int(lcfg.get("cols", 9))
	_rows = int(lcfg.get("rows", 5))

	_river_cols.clear()
	var raw_rc: Variant = lcfg.get("river_cols", [])
	if raw_rc is Array:
		for c_val in (raw_rc as Array):
			_river_cols.append(int(c_val))

	_stepping_stone_rows.clear()
	var raw_sr: Variant = lcfg.get("stepping_stone_rows", [])
	if raw_sr is Array:
		for r_val in (raw_sr as Array):
			_stepping_stone_rows.append(int(r_val))


func _grid_rect() -> Rect2:
	return Rect2(_grid_origin, Vector2(float(_cols) * _cell_size.x, float(_rows) * _cell_size.y))


func _cell_rect(col: int, row: int) -> Rect2:
	return Rect2(_grid_origin + Vector2(float(col) * _cell_size.x, float(row) * _cell_size.y), _cell_size)


func _cell_center(col: int, row: int) -> Vector2:
	return _grid_origin + Vector2((float(col) + 0.5) * _cell_size.x, (float(row) + 0.5) * _cell_size.y)


func _cell_foot_anchor(col: int, row: int) -> Vector2:
	return _cell_center(col, row) + Vector2(0.0, _cell_size.y * 0.36)


func _world_to_cell(local_pos: Vector2) -> Vector2i:
	var rel: Vector2 = local_pos - _grid_origin
	if rel.x < 0.0 or rel.y < 0.0:
		return Vector2i(-1, -1)
	var col: int = int(floor(rel.x / _cell_size.x))
	var row: int = int(floor(rel.y / _cell_size.y))
	if col < 0 or col >= _cols or row < 0 or row >= _rows:
		return Vector2i(-1, -1)
	return Vector2i(col, row)


func _world_to_cell_clamped(local_pos: Vector2) -> Vector2i:
	var rel: Vector2 = local_pos - _grid_origin
	var col: int = clampi(int(floor(rel.x / _cell_size.x)), 0, _cols - 1)
	var row: int = clampi(int(floor(rel.y / _cell_size.y)), 0, _rows - 1)
	return Vector2i(col, row)


func _is_maze_stage() -> bool:
	return not _maze_corridor_cells.is_empty() or not _maze_wall_cells.is_empty() or _stage_cfg.get("maze_preset", null) != null


func _is_maze_corridor(col: int, row: int) -> bool:
	return _maze_corridor_set.has(Vector2i(col, row))


func _is_maze_entry_or_exit(col: int, row: int) -> bool:
	var c := Vector2i(col, row)
	return _maze_entry_cells.has(c) or _maze_exit_cells.has(c)


func _is_maze_mine_edge_col(col: int) -> bool:
	# Cấm đặt mìn Rượu Ủ Đất ở các cột cuối thoát khỏi mê cung trước hàng Lính Sparta (cột 0, 1) và cột spawn mép phải (cột cuối)
	return col <= 1 or col >= _cols - 1


func _count_placed_units_of_id(bev_id: String) -> int:
	var cnt: int = 0
	for u in _units:
		if str(u.get("id", "")) == bev_id:
			cnt += 1
	return cnt


func _is_maze_buildable(col: int, row: int) -> bool:
	if not _maze_buildable_set.is_empty():
		return _maze_buildable_set.has(Vector2i(col, row))
	return not _is_maze_wall(col, row) and not _is_maze_corridor(col, row)


func _find_nearest_corridor_cell(origin: Vector2i) -> Vector2i:
	var start := Vector2i(clampi(origin.x, 0, _cols - 1), clampi(origin.y, 0, _rows - 1))
	if _maze_corridor_cells.is_empty():
		return start
	if _is_maze_corridor(start.x, start.y):
		return start
	var best: Vector2i = _maze_corridor_cells[0]
	var best_d: float = 999999.0
	var sp: Vector2 = _cell_center(start.x, start.y)
	for c in _maze_corridor_cells:
		var d: float = sp.distance_squared_to(_cell_center(c.x, c.y))
		if d < best_d:
			best_d = d
			best = c
	return best


func _find_nearest_entry_cell(preferred_row: int) -> Vector2i:
	var pref_r: int = clampi(preferred_row, 0, _rows - 1)
	if not _maze_entry_cells.is_empty():
		var best: Vector2i = _maze_entry_cells[0]
		var best_diff: int = 999
		for c in _maze_entry_cells:
			var diff: int = absi(c.y - pref_r)
			if diff < best_diff:
				best_diff = diff
				best = c
		return best
	return _find_nearest_corridor_cell(Vector2i(_cols - 1, pref_r))


func _compute_maze_path(start_cell: Vector2i, preferred_exit_row: int) -> Array[Vector2i]:
	# Bộ điều hướng A* bám ĐỘC LẬP 100% theo lưới hành lang mê cung (_maze_corridor_set) —
	# tuyệt đối KHÔNG đọc hay né các ô đặt bình (_units)!
	var s: Vector2i = _find_nearest_corridor_cell(start_cell)
	var pref_r: int = clampi(preferred_exit_row, 0, _rows - 1)
	var open_list: Array[Vector2i] = []
	open_list.append(s)
	var closed: Dictionary = {}
	var came_from: Dictionary = {}
	var g_score: Dictionary = {s: 0.0}
	var f_score: Dictionary = {s: float(s.x) * 10.0 + float(absi(s.y - pref_r)) * 1.4}
	var dirs: Array[Vector2i] = []
	dirs.assign([Vector2i(-1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, 0)])
	var goal_cell: Vector2i = Vector2i(-1, -1)

	while not open_list.is_empty():
		var best_idx: int = 0
		var best_f: float = float(f_score.get(open_list[0], 999999.0))
		for i in range(1, open_list.size()):
			var cf: float = float(f_score.get(open_list[i], 999999.0))
			if cf < best_f:
				best_f = cf
				best_idx = i
		var cur: Vector2i = open_list[best_idx]
		open_list.remove_at(best_idx)
		var is_exit: bool = _maze_exit_cells.has(cur) if not _maze_exit_cells.is_empty() else (cur.x <= 1)
		if is_exit:
			goal_cell = cur
			break
		closed[cur] = true
		var cur_g: float = float(g_score.get(cur, 999999.0))
		for d in dirs:
			var nxt: Vector2i = cur + d
			if nxt.x < 0 or nxt.x >= _cols or nxt.y < 0 or nxt.y >= _rows:
				continue
			if closed.has(nxt):
				continue
			if not _maze_corridor_set.is_empty():
				if not _is_maze_corridor(nxt.x, nxt.y):
					continue
			elif _is_maze_wall(nxt.x, nxt.y):
				continue
			var step_cost: float = 10.0
			if d.x > 0:
				step_cost = 12.2
			elif d.y != 0:
				step_cost = 10.4
			var cand_g: float = cur_g + step_cost
			if cand_g < float(g_score.get(nxt, 999999.0)):
				came_from[nxt] = cur
				g_score[nxt] = cand_g
				f_score[nxt] = cand_g + float(maxi(0, nxt.x - 1)) * 10.0 + float(absi(nxt.y - pref_r)) * 1.4
				if not open_list.has(nxt):
					open_list.append(nxt)

	var rev: Array[Vector2i] = []
	if goal_cell.x < 0:
		rev.append(s)
		return rev
	var trace: Vector2i = goal_cell
	rev.append(trace)
	while came_from.has(trace):
		trace = came_from[trace] as Vector2i
		rev.append(trace)
	rev.reverse()
	return rev


func _recalculate_all_enemy_maze_paths() -> void:
	if not _is_maze_stage():
		return
	for e in _enemies:
		if bool(e.get("stationary_commander", false)):
			continue
		var cur_pos: Vector2 = e["pos"] as Vector2
		var cur_cell: Vector2i = _world_to_cell_clamped(cur_pos)
		# Nếu đã thoát khỏi mê cung (đang ở cột 0 sát trước Lính Sparta), đi thẳng về phía cổng
		if cur_pos.x <= _cell_center(1, cur_cell.y).x:
			var empty_p: Array[Vector2i] = []
			e["maze_path"] = empty_p
			e["maze_wp_idx"] = 0
			continue
		# Tính lại lộ trình hành lang mới từ vị trí hiện tại (giữ nguyên e["pos"], không làm văng/dịch chuyển quân!)
		var new_path: Array[Vector2i] = _compute_maze_path(cur_cell, int(e["row"]))
		var start_idx: int = 0
		if new_path.size() > 1 and cur_pos.distance_to(_cell_center(new_path[0].x, new_path[0].y)) <= _cell_size.x * 0.45:
			start_idx = 1
		e["maze_path"] = new_path
		e["maze_wp_idx"] = start_idx


func _spawn_x() -> float:
	return minf(1205.0, _grid_rect().end.x + 110.0)


func _breach_x() -> float:
	return maxf(88.0, _grid_origin.x - 88.0)


func _spartan_gate_x() -> float:
	return maxf(132.0, _grid_origin.x - 46.0)


func _spawn_spartan_gate_guards() -> void:
	_spartan_guards.clear()
	var bcfg: Dictionary = _registry.get_beverage("barricade")
	var max_hp: int = int(bcfg.get("max_hp", 650))
	var lunge_dur: float = float(bcfg.get("lunge_duration", 0.22))
	var respawn_t: float = float(bcfg.get("respawn_time", 26.0))
	var gx: float = _spartan_gate_x()
	for r in range(_rows):
		_spartan_guards.append({
			"id": "barricade",
			"is_gate_guard": true,
			"col": -1,
			"row": r,
			"pos": Vector2(gx, _cell_center(0, r).y),
			"hp": max_hp,
			"max_hp": max_hp,
			"state": "idle",
			"atk_timer": 0.25,
			"lunge_timer": 0.0,
			"lunge_duration": lunge_dur,
			"attack_target_pos": Vector2.ZERO,
			"respawn_timer": 0.0,
			"max_respawn_time": respawn_t,
			"shield_flash": 0.0,
			"hit_flash": 0.0,
			"hex_timer": 0.0,
			"cfg": bcfg.duplicate(true),
		})


func _is_river_cell(col: int, _row: int) -> bool:
	return _river_cols.has(col)


func _is_stepping_stone_cell(col: int, row: int) -> bool:
	return _river_cols.has(col) and _stepping_stone_rows.has(row)


func _can_place_card_on_cell(bev_id: String, col: int, row: int) -> bool:
	if col < 0 or col >= _cols or row < 0 or row >= _rows:
		return false
	if bev_id == "ruou_ngung_dong":
		# Vật phẩm kích hoạt tức thì (tự biến mất ngay, không chiếm ô): kích hoạt trên mọi ô không phải tường đá!
		return not _is_maze_wall(col, row)
	if _is_maze_stage():
		if _is_maze_wall(col, row):
			return false
		if bev_id == "ruou_u_dat":
			return _is_maze_corridor(col, row) and not _is_maze_entry_or_exit(col, row) and not _is_maze_mine_edge_col(col)
		if bev_id == "binh_ruou_vo":
			return _is_maze_corridor(col, row)
		return _is_maze_buildable(col, row)
	if _is_river_cell(col, row):
		return (bev_id == "binh_ruou_vo" or bev_id == "ruou_u_dat") and _is_stepping_stone_cell(col, row)
	return true


# ==============================================================================
# KHỞI TẠO MÀN CHƠI & UI THẺ BÌNH
# ==============================================================================

func _build_stage_nav_buttons() -> void:
	for child in stage_nav_row.get_children():
		child.queue_free()
	_stage_buttons.clear()

	_stage_nav_prefix_lbl = Label.new()
	_stage_nav_prefix_lbl.text = "Màn:"
	_stage_nav_prefix_lbl.add_theme_font_size_override("font_size", 11)
	_stage_nav_prefix_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45, 1.0))
	stage_nav_row.add_child(_stage_nav_prefix_lbl)

	var total_stages: int = maxi(1, _registry.get_stage_count())
	for s_num in range(1, total_stages + 1):
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(30.0, 22.0)
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.text = "%d" % s_num
		btn.add_theme_font_size_override("font_size", 11)
		var captured_num: int = s_num
		btn.pressed.connect(func() -> void: _load_stage(captured_num))
		stage_nav_row.add_child(btn)
		_stage_buttons.append(btn)


func _load_stage(level_num: int) -> void:
	_current_stage_num = clampi(level_num, 1, maxi(1, _registry.get_stage_count()))
	_stage_cfg = _registry.get_stage(_current_stage_num)
	_configure_grid_for_stage()

	_currency = int(_stage_cfg.get("starting_currency", 175))
	_selected_bev = ""
	_shovel_mode = false
	_global_stasis_timer = 0.0
	_stasis_casts.clear()
	_inspected_cell = Vector2i(-1, -1)
	inspector_panel.visible = false
	volume_popover.visible = false
	_units.clear()
	_enemies.clear()
	_dying_enemies.clear()
	_projectiles.clear()
	_enemy_shots.clear()
	_burn_zones.clear()
	_mud_zones.clear()
	_earth_mines.clear()
	_broken_jar_zones.clear()
	_sandstorm_summons.clear()
	_sandstorm_veils.clear()
	_corridor_sweeps.clear()
	_catapult_boulders.clear()
	_malt_drops.clear()
	_malt_impacts.clear()
	_date_tokens.clear()
	_malt_bursts.clear()
	_hit_sparks.clear()
	_malt_impact_counter = 0
	_auto_collect_buff_timer = 0.0
	_pulses.clear()
	_float_texts.clear()
	_spawn_queue.clear()
	_cooldowns.clear()
	_craft_cooldown_timer = 0.0
	_pending_miniboss_warn.clear()
	_spawn_spartan_gate_guards()
	_malt_atlas_tex = _get_malt_atlas_texture()

	_game_ended = false
	pause_overlay.visible = false
	end_overlay.visible = false
	_pause_reasons["manual_pause"] = false
	_sync_pause_state()

	_defeated_enemies = 0
	_total_enemies = 0
	_wave_idx = -1
	_stage_elapsed = 0.0
	_wave_rest_default = float(_stage_cfg.get("wave_rest", 10.5))
	_wave_timer = maxf(3.0, float(_stage_cfg.get("startup_delay", 11.0)))
	_sky_date_timer = 4.5

	_active_weather = {"type": "clear", "weather_mult": 1.0}
	_weather_events = []
	_triggered_weather_indices.clear()
	_weather_end_time = -1.0
	var raw_wev: Variant = _stage_cfg.get("weather_events", [])
	if raw_wev is Array:
		_weather_events = (raw_wev as Array).duplicate(true)

	_maze_phase_b_active = false
	_maze_shift_telegraph_timer = 0.0
	_pending_maze_cells.clear()
	_apply_maze_preset(_stage_cfg.get("maze_preset", null), false)

	_boss_seal_mult = 1.0
	_obelisk = {}

	boss_bar_panel.visible = false
	banner_label.visible = false

	_bg_texture = _atlas.get_background_texture(str(_stage_cfg.get("background", "")))

	_waves = []
	var raw_waves: Variant = _stage_cfg.get("waves", [])
	if raw_waves is Array:
		_waves = _sanitize_waves_miniboss_rule(raw_waves as Array)
		for w in _waves:
			if w is Dictionary and w.get("enemies") is Array:
				_total_enemies += (w["enemies"] as Array).size()

	var is_muted: bool = AudioManager != null and AudioManager.is_muted
	if _audio != null:
		_audio.start_stage_music(_current_stage_num, is_muted)

	_selected_loadout = _get_default_loadout_for_stage()
	_build_beverage_cards()
	_apply_locale()
	_open_loadout_overlay()
	queue_redraw()


func _sanitize_waves_miniboss_rule(raw_waves: Array) -> Array:
	var cleaned: Array = []
	for w in raw_waves:
		if w is Dictionary:
			cleaned.append((w as Dictionary).duplicate(true))
	if cleaned.size() <= 1:
		return cleaned

	var deferred: Array = []
	var w0: Dictionary = cleaned[0] as Dictionary
	if w0.get("enemies") is Array:
		var kept: Array = []
		for item in (w0["enemies"] as Array):
			if item is Dictionary and _registry.is_mini_boss_id(str((item as Dictionary).get("type", ""))):
				deferred.append(item)
			else:
				kept.append(item)
		w0["enemies"] = kept

	if not deferred.is_empty():
		var target_idx: int = maxi(1, cleaned.size() - 2)
		var tw: Dictionary = cleaned[target_idx] as Dictionary
		var arr: Array = (tw.get("enemies", []) as Array).duplicate(true)
		for d in deferred:
			arr.append(d)
		tw["enemies"] = arr
	return cleaned


func _apply_maze_preset(preset_id: Variant, _preserve_existing_units: bool) -> void:
	_maze_wall_cells.clear()
	_maze_corridor_cells.clear()
	_maze_buildable_cells.clear()
	_maze_entry_cells.clear()
	_maze_exit_cells.clear()
	_maze_wall_set.clear()
	_maze_corridor_set.clear()
	_maze_buildable_set.clear()

	var preset: Dictionary = _registry.get_maze_preset(preset_id)
	if preset.is_empty():
		return

	var raw_walls: Variant = preset.get("wall_cells", [])
	if raw_walls is Array:
		for item in (raw_walls as Array):
			if item is Array and (item as Array).size() >= 2:
				var cell := Vector2i(int((item as Array)[0]), int((item as Array)[1]))
				_maze_wall_cells.append(cell)
				_maze_wall_set[cell] = true

	var raw_corr: Variant = preset.get("corridor_cells", [])
	if raw_corr is Array:
		for item in (raw_corr as Array):
			if item is Array and (item as Array).size() >= 2:
				var cell := Vector2i(int((item as Array)[0]), int((item as Array)[1]))
				_maze_corridor_cells.append(cell)
				_maze_corridor_set[cell] = true

	var raw_build: Variant = preset.get("buildable_cells", [])
	if raw_build is Array:
		for item in (raw_build as Array):
			if item is Array and (item as Array).size() >= 2:
				var cell := Vector2i(int((item as Array)[0]), int((item as Array)[1]))
				_maze_buildable_cells.append(cell)
				_maze_buildable_set[cell] = true

	var raw_entries: Variant = preset.get("entry_cells", [])
	if raw_entries is Array:
		for item in (raw_entries as Array):
			if item is Array and (item as Array).size() >= 2:
				_maze_entry_cells.append(Vector2i(int((item as Array)[0]), int((item as Array)[1])))

	var raw_exits: Variant = preset.get("exit_cells", [])
	if raw_exits is Array:
		for item in (raw_exits as Array):
			if item is Array and (item as Array).size() >= 2:
				_maze_exit_cells.append(Vector2i(int((item as Array)[0]), int((item as Array)[1])))


func _get_stage_beverage_pool() -> Array[String]:
	var pool: Array[String] = []
	var bev_list: Variant = _stage_cfg.get("beverages", ["nile_date_ale", "blue_lotus_wine", "pomegranate_frankincense_brew", "ruou_u_dat", "ruou_ngung_dong", "binh_ruou_vo", "que_hoi", "gung_am"])
	if bev_list is Array:
		for raw_id in (bev_list as Array):
			var bid: String = str(raw_id)
			if bid != "" and bid != "barricade" and not pool.has(bid) and not _registry.get_beverage(bid).is_empty():
				pool.append(bid)
	return pool


func _get_default_loadout_for_stage() -> Array[String]:
	var pool: Array[String] = _get_stage_beverage_pool()
	var pref: Array[String] = []
	if _current_stage_num >= 9:
		pref.assign(["nile_date_ale", "blue_lotus_wine", "pomegranate_frankincense_brew", "ruou_u_dat", "ruou_ngung_dong", "que_hoi"])
	elif _is_maze_stage():
		pref.assign(["nile_date_ale", "blue_lotus_wine", "pomegranate_frankincense_brew", "ruou_u_dat", "ruou_ngung_dong", "gung_am"])
	elif _current_stage_num >= 3:
		pref.assign(["nile_date_ale", "blue_lotus_wine", "pomegranate_frankincense_brew", "ruou_u_dat", "binh_ruou_vo", "que_hoi"])
	else:
		pref.assign(["nile_date_ale", "blue_lotus_wine", "pomegranate_frankincense_brew", "ruou_u_dat", "binh_ruou_vo", "ruou_ngung_dong"])
	var out: Array[String] = []
	for id in pref:
		if pool.has(id) and out.size() < MAX_LOADOUT_SLOTS:
			out.append(id)
	for id in pool:
		if not out.has(id) and out.size() < MAX_LOADOUT_SLOTS:
			out.append(id)
	return out


func _get_stage_enemy_ids() -> Array[String]:
	var ids: Array[String] = []
	for w in _waves:
		if w is Dictionary and w.get("enemies") is Array:
			for item in (w["enemies"] as Array):
				if item is Dictionary:
					var eid: String = str((item as Dictionary).get("type", ""))
					if eid != "" and not ids.has(eid):
						ids.append(eid)
	return ids


func _open_loadout_overlay() -> void:
	_close_inspector()
	_selected_bev = ""
	_shovel_mode = false
	pause_overlay.visible = false
	guide_overlay.visible = false
	_pause_reasons["manual_pause"] = false
	_pause_reasons["tutorial_modal"] = false
	if _selected_loadout.is_empty():
		_selected_loadout = _get_default_loadout_for_stage()
	_rebuild_loadout_overlay_contents()
	loadout_overlay.visible = true
	_set_pause_reason("loadout_modal", true)
	_sync_hud()


func _rebuild_loadout_overlay_contents() -> void:
	for child in loadout_enemies_row.get_children():
		child.queue_free()
	for child in loadout_grid.get_children():
		child.queue_free()
	_loadout_buttons.clear()

	# 1. Xem trước quân địch trong màn
	var eids: Array[String] = _get_stage_enemy_ids()
	for eid in eids:
		var ecfg: Dictionary = _registry.get_enemy(eid)
		var pill := PanelContainer.new()
		var pst := StyleBoxFlat.new()
		pst.bg_color = Color(0.20, 0.14, 0.09, 0.92)
		pst.border_width_left = 1
		pst.border_width_top = 1
		pst.border_width_right = 1
		pst.border_width_bottom = 1
		pst.border_color = Color(0.76, 0.58, 0.30, 0.85)
		pst.corner_radius_top_left = 6
		pst.corner_radius_top_right = 6
		pst.corner_radius_bottom_right = 6
		pst.corner_radius_bottom_left = 6
		pill.add_theme_stylebox_override("panel", pst)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 4)
		var m := MarginContainer.new()
		m.add_theme_constant_override("margin_left", 5)
		m.add_theme_constant_override("margin_right", 6)
		m.add_theme_constant_override("margin_top", 2)
		m.add_theme_constant_override("margin_bottom", 2)
		m.add_child(hb)
		pill.add_child(m)

		var sp: String = str(ecfg.get("sprite_path", ""))
		if sp != "" and ResourceLoader.exists(sp):
			var tex: Texture2D = _atlas.get_sheet_frame(
				sp,
				int(ecfg.get("h_frames", 4)),
				int(ecfg.get("v_frames", 4)),
				0,
				0,
				str(ecfg.get("chroma_key", "green")),
				34
			)
			if tex != null:
				var tr := TextureRect.new()
				tr.texture = tex
				tr.custom_minimum_size = Vector2(24.0, 26.0)
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				hb.add_child(tr)

		var lbl := Label.new()
		lbl.text = _locale.t("enemies.%s" % eid)
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.76, 1.0))
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hb.add_child(lbl)
		loadout_enemies_row.add_child(pill)

	# 2. Lưới 3 cột thẻ thức uống / xúc tác Chương 3 (co giãn đều, autowrap gọn không lẹm chữ cột 3!)
	var pool: Array[String] = _get_stage_beverage_pool()
	for bev_id in pool:
		var cfg: Dictionary = _registry.get_beverage(bev_id)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0.0, 60.0)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.clip_text = false
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_font_size_override("font_size", 12)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var sp: String = str(cfg.get("sprite_path", ""))
		if sp != "" and ResourceLoader.exists(sp):
			var itex: Texture2D = _atlas.get_single_sprite(sp, str(cfg.get("chroma_key", "green")), 38)
			if itex != null:
				btn.icon = itex
				btn.expand_icon = true
		var captured_id: String = bev_id
		btn.pressed.connect(func() -> void: _toggle_loadout_card(captured_id))
		btn.mouse_entered.connect(func() -> void: loadout_hover_tip.text = "%s — %s" % [_locale.t("beverages.%s.name" % captured_id), _locale.t("beverages.%s.tip" % captured_id)])
		loadout_grid.add_child(btn)
		_loadout_buttons[bev_id] = btn

	_refresh_loadout_overlay_ui()


func _refresh_loadout_overlay_ui() -> void:
	if loadout_overlay == null:
		return
	loadout_title.text = "%s — %s" % [_locale.t("loadout_title"), _locale.t("stages.%d" % _current_stage_num)]
	if _current_stage_num >= 9:
		loadout_tip_label.text = _locale.t("loadout_sub_boss")
	elif _is_maze_stage():
		loadout_tip_label.text = _locale.t("loadout_sub_maze")
	else:
		loadout_tip_label.text = _locale.t("loadout_sub_nile")
	loadout_enemies_hdr.text = _locale.t("loadout_enemies_hdr")
	loadout_pool_hdr.text = _locale.t("loadout_pool_hdr", {"cur": _selected_loadout.size(), "max": MAX_LOADOUT_SLOTS})
	loadout_sparta_note.text = _locale.t("loadout_sparta_note")
	btn_loadout_start.text = _locale.t("loadout_btn_start")
	btn_loadout_reset.text = _locale.t("loadout_btn_reset")
	btn_loadout_menu.text = _locale.t("btn_menu")

	for bev_id in _loadout_buttons.keys():
		var btn: Button = _loadout_buttons[bev_id] as Button
		var cfg: Dictionary = _registry.get_beverage(bev_id)
		var cost: int = int(cfg.get("cost", 50))
		var is_sel: bool = _selected_loadout.has(bev_id)
		var prefix: String = "✓ " if is_sel else "+ "
		btn.text = "%s%s\n%d %s" % [prefix, _locale.t("beverages.%s.name" % bev_id), cost, _locale.t("currency_name")]
		btn.tooltip_text = _locale.t("beverages.%s.tip" % bev_id)

		var accent := Color.from_string(str(cfg.get("accent_color", "#E8B14A")), Color(0.91, 0.69, 0.29))
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.26, 0.20, 0.11, 0.98) if is_sel else Color(0.14, 0.10, 0.07, 0.90)
		st.border_width_left = 2
		st.border_width_top = 2
		st.border_width_right = 2
		st.border_width_bottom = 2
		st.border_color = Color(0.56, 0.98, 0.68, 1.0) if is_sel else Color(accent.r * 0.55, accent.g * 0.55, accent.b * 0.55, 0.72)
		st.corner_radius_top_left = 8
		st.corner_radius_top_right = 8
		st.corner_radius_bottom_right = 8
		st.corner_radius_bottom_left = 8
		btn.add_theme_stylebox_override("normal", st)
		var st_h: StyleBoxFlat = st.duplicate() as StyleBoxFlat
		st_h.border_color = Color(1.0, 0.92, 0.56, 1.0)
		btn.add_theme_stylebox_override("hover", st_h)
		btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.82, 1.0) if is_sel else Color(0.76, 0.72, 0.66, 0.88))


func _toggle_loadout_card(bev_id: String) -> void:
	if _selected_loadout.has(bev_id):
		_selected_loadout.erase(bev_id)
		loadout_hover_tip.text = "%s — %s" % [_locale.t("beverages.%s.name" % bev_id), _locale.t("beverages.%s.tip" % bev_id)]
	else:
		if _selected_loadout.size() >= MAX_LOADOUT_SLOTS:
			loadout_hover_tip.text = _locale.t("loadout_max_slots", {"max": MAX_LOADOUT_SLOTS})
			return
		_selected_loadout.append(bev_id)
		loadout_hover_tip.text = "%s — %s" % [_locale.t("beverages.%s.name" % bev_id), _locale.t("beverages.%s.tip" % bev_id)]
	_refresh_loadout_overlay_ui()


func _on_loadout_reset_pressed() -> void:
	_selected_loadout = _get_default_loadout_for_stage()
	_refresh_loadout_overlay_ui()


func _on_loadout_start_pressed() -> void:
	if _selected_loadout.is_empty():
		loadout_hover_tip.text = _locale.t("loadout_need_one")
		return
	loadout_overlay.visible = false
	_pause_reasons["loadout_modal"] = false
	_build_beverage_cards()
	_sync_pause_state()
	if _is_maze_stage() and not _is_ch3_maze_guide_seen():
		_open_guide_overlay(false, true)
	elif not _is_ch3_guide_seen():
		_open_guide_overlay(false, false)
	_sync_hud()
	queue_redraw()


func _build_beverage_cards() -> void:
	for child in cards_row.get_children():
		child.queue_free()
	for child in support_cards_row.get_children():
		child.queue_free()
	_card_buttons.clear()

	# 1. Hàng trên cùng: tối đa 6 thẻ người chơi đã chọn ở màn chuẩn bị đội hình!
	var active_cards: Array[String] = []
	if not _selected_loadout.is_empty():
		active_cards.assign(_selected_loadout)
	else:
		active_cards.assign(_get_default_loadout_for_stage())
	for bev_id in active_cards:
		if bev_id == "barricade":
			continue
		_add_card_button(bev_id, cards_row, Vector2(76.0, 58.0))

	# 2. Thanh phụ bên trái: ẩn tự động khi không có thẻ (Lính Sparta đã trấn thủ trực tiếp trước cổng nhà!)
	var sup_list: Variant = _stage_cfg.get("supports", [])
	var sup_count: int = 0
	if sup_list is Array:
		for raw_sid in (sup_list as Array):
			var sid: String = str(raw_sid)
			if sid == "barricade":
				continue
			_add_card_button(sid, support_cards_row, Vector2(100.0, 52.0))
			sup_count += 1
	if support_bar != null:
		support_bar.visible = sup_count > 0


func _add_card_button(bev_id: String, target_container: HBoxContainer, min_sz: Vector2) -> void:
	var cfg: Dictionary = _registry.get_beverage(bev_id)
	if cfg.is_empty():
		return
	_cooldowns[bev_id] = 0.0

	var btn := Button.new()
	btn.custom_minimum_size = min_sz
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var accent := Color.from_string(str(cfg.get("accent_color", "#E8B14A")), Color(0.91, 0.69, 0.29))

	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.18, 0.13, 0.08, 0.96)
	st.border_width_left = 2
	st.border_width_top = 2
	st.border_width_right = 2
	st.border_width_bottom = 2
	st.border_color = accent
	st.corner_radius_top_left = 8
	st.corner_radius_top_right = 8
	st.corner_radius_bottom_right = 8
	st.corner_radius_bottom_left = 8
	btn.add_theme_stylebox_override("normal", st)

	var st_h: StyleBoxFlat = st.duplicate() as StyleBoxFlat
	st_h.bg_color = Color(0.28, 0.21, 0.12, 0.98)
	st_h.border_color = Color(1.0, 0.92, 0.56, 1.0)
	btn.add_theme_stylebox_override("hover", st_h)
	btn.add_theme_stylebox_override("pressed", st_h)

	var sp: String = str(cfg.get("sprite_path", ""))
	if sp != "" and ResourceLoader.exists(sp):
		var icon_tex: Texture2D = _atlas.get_single_sprite(sp, str(cfg.get("chroma_key", "green")), 34)
		if icon_tex != null:
			btn.icon = icon_tex
			btn.expand_icon = true

	var cost: int = int(cfg.get("cost", 50))
	btn.text = "%s\n%d" % [_locale.t("beverages.%s.short" % bev_id), cost]
	btn.tooltip_text = _locale.t("beverages.%s.tip" % bev_id)
	btn.add_theme_font_size_override("font_size", 9)
	btn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.82, 1.0))
	btn.pressed.connect(func() -> void: _on_card_pressed(bev_id))

	target_container.add_child(btn)
	_card_buttons[bev_id] = btn


func _on_mute_pressed() -> void:
	if AudioManager != null:
		AudioManager.toggle_mute()
	elif _audio != null:
		_audio.set_muted(not _audio._is_muted)
		_apply_locale()


func _on_mute_changed(is_muted: bool) -> void:
	if _audio != null:
		_audio.set_muted(is_muted)
	_apply_locale()


func _toggle_volume_popover() -> void:
	if volume_popover.visible:
		_close_volume_popover()
		return
	# TUYỆT ĐỐI không bật pause hay dừng đồng hồ trận khi mở/chỉnh âm lượng!
	_close_inspector()
	_sync_volume_popover_ui()
	var px: float = clampf(btn_vol.global_position.x + btn_vol.size.x - 240.0, 12.0, 1268.0 - 240.0)
	volume_popover.position = Vector2(px, 82.0)
	volume_popover.visible = true


func _close_volume_popover() -> void:
	if volume_popover != null and volume_popover.visible:
		volume_popover.visible = false
		if _audio != null:
			_audio.save_volume_settings()


func _sync_volume_popover_ui() -> void:
	if _audio == null or volume_popover == null:
		return
	var bgm_lin: float = _audio.get_bgm_volume_linear()
	var sfx_lin: float = _audio.get_sfx_volume_linear()
	vol_bgm_slider.set_value_no_signal(bgm_lin)
	vol_sfx_slider.set_value_no_signal(sfx_lin)
	vol_title.text = _locale.t("vol_title")
	vol_bgm_label.text = _locale.t("vol_bgm", {"pct": int(round(bgm_lin * 100.0))})
	vol_sfx_label.text = _locale.t("vol_sfx", {"pct": int(round(sfx_lin * 100.0))})
	var muted: bool = (AudioManager != null and AudioManager.is_muted) or _audio._is_muted
	btn_vol_mute.text = _locale.t("vol_mute_off") if muted else _locale.t("vol_mute_on")


func _on_bgm_slider_changed(value: float) -> void:
	if _audio == null:
		return
	_audio.set_bgm_volume_linear(value, false)
	vol_bgm_label.text = _locale.t("vol_bgm", {"pct": int(round(clampf(value, 0.0, 1.0) * 100.0))})


func _on_sfx_slider_changed(value: float) -> void:
	if _audio == null:
		return
	_audio.set_sfx_volume_linear(value, false)
	vol_sfx_label.text = _locale.t("vol_sfx", {"pct": int(round(clampf(value, 0.0, 1.0) * 100.0))})


func _on_volume_slider_drag_ended(_value_changed: bool) -> void:
	if _audio != null:
		_audio.save_volume_settings()


func _on_lang_pressed() -> void:
	if LocaleManager != null:
		LocaleManager.toggle_language()


func _on_language_changed(_new_lang: String) -> void:
	_apply_locale()


func _apply_locale() -> void:
	lbl_currency_title.text = _locale.t("currency_name")
	support_title_label.text = _locale.t("support_bar_title")
	lbl_stage_info.text = _locale.t("stages.%d" % _current_stage_num)
	hint_label.text = _locale.t("hint_bar")
	if _stage_nav_prefix_lbl != null:
		_stage_nav_prefix_lbl.text = _locale.t("stage_nav_label")
	btn_guide.text = _locale.t("btn_guide")
	btn_guide.tooltip_text = _locale.t("btn_guide_full")
	btn_shovel.text = _locale.t("btn_shovel")
	btn_shovel.tooltip_text = _locale.t("shovel_tip")
	btn_pause.text = _locale.t("btn_pause")
	btn_restart.text = _locale.t("btn_restart")
	btn_menu.text = _locale.t("btn_menu")
	btn_inspector_close.text = _locale.t("btn_close")
	btn_end_next.text = _locale.t("btn_next")
	btn_end_restart.text = _locale.t("btn_restart")
	btn_end_menu.text = _locale.t("btn_menu")

	pause_title.text = _locale.t("pause_title")
	pause_sub.text = _locale.t("pause_sub")
	btn_pause_resume.text = _locale.t("btn_resume")
	btn_pause_restart.text = _locale.t("btn_restart")
	btn_pause_guide.text = _locale.t("btn_guide_full")
	btn_pause_menu.text = _locale.t("btn_menu")

	_refresh_guide_overlay_texts()

	if LocaleManager != null:
		btn_lang.text = LocaleManager.get_toggle_button_text()
	var muted: bool = AudioManager != null and AudioManager.is_muted
	btn_mute.text = "%s: %s" % [_locale.t("btn_mute"), "OFF" if muted else "ON"]
	btn_vol.text = _locale.t("btn_vol")
	btn_vol.tooltip_text = _locale.t("vol_tip")
	_sync_volume_popover_ui()

	for i in range(_stage_buttons.size()):
		var sb: Button = _stage_buttons[i]
		var s_num: int = i + 1
		sb.tooltip_text = _locale.t("stages.%d" % s_num)
		sb.modulate = Color(1.35, 1.15, 0.55, 1.0) if s_num == _current_stage_num else Color(0.76, 0.72, 0.66, 0.88)

	if inspector_panel.visible and _inspected_cell.x >= 0:
		_refresh_inspector_for_cell(_inspected_cell)
	if loadout_overlay.visible:
		_rebuild_loadout_overlay_contents()
	_sync_hud()


func _toggle_shovel_mode() -> void:
	if _game_ended or pause_overlay.visible or guide_overlay.visible or loadout_overlay.visible:
		return
	_shovel_mode = not _shovel_mode
	if _shovel_mode:
		_selected_bev = ""
		_close_inspector()
		_show_banner(_locale.t("banner_shovel_mode"), Color(1.0, 0.84, 0.36))
	_sync_hud()
	queue_redraw()


func _compute_unit_refund(u: Dictionary) -> int:
	var uid: String = str(u.get("id", ""))
	var base_cost: int = int(_registry.get_beverage(uid).get("cost", 50))
	var lvl: int = int(u.get("level", 1))
	var invested: int = base_cost
	var costs_arr: Variant = _registry.upgrade_rules.get("costs", [80, 135])
	if costs_arr is Array:
		var ca: Array = costs_arr as Array
		if lvl >= 2 and ca.size() >= 1:
			invested += int(ca[0])
		if lvl >= 3 and ca.size() >= 2:
			invested += int(ca[1])
	return maxi(10, int(round(float(invested) * SHOVEL_REFUND_RATIO)))


func _try_shovel_at_pos(local_pos: Vector2) -> void:
	# Không áp dụng xẻng cho Lính Sparta trấn cổng
	for sg in _spartan_guards:
		if int(sg["hp"]) > 0 and (sg["pos"] as Vector2).distance_to(local_pos) <= 38.0:
			_show_banner(_locale.t("banner_shovel_no_sparta"), Color(1.0, 0.56, 0.36))
			return
	var cell: Vector2i = _world_to_cell(local_pos)
	if cell.x < 0:
		return
	var existing: Dictionary = _get_unit_at(cell.x, cell.y)
	if existing.is_empty() or str(existing.get("id", "")) == "barricade":
		return
	var upos: Vector2 = existing["pos"] as Vector2
	var refund: int = _compute_unit_refund(existing)
	_destroy_unit(existing, false)
	_currency += refund
	_shovel_mode = false
	_spawn_hit_sparks(upos, Color(0.86, 0.70, 0.42, 1.0), 8, 0.28, 0.90)
	_add_float_text(upos + Vector2(0.0, -24.0), "+%d" % refund, Color(1.0, 0.90, 0.36))
	_show_banner(_locale.t("banner_shovel_refund", {"amt": refund}), Color(0.95, 0.88, 0.44))
	_sync_hud()
	queue_redraw()


func _on_card_pressed(bev_id: String) -> void:
	if _game_ended or pause_overlay.visible or guide_overlay.visible or loadout_overlay.visible:
		return
	_shovel_mode = false
	if inspector_panel.visible:
		_close_inspector()
	if float(_cooldowns.get(bev_id, 0.0)) > 0.0:
		return
	var bcfg: Dictionary = _registry.get_beverage(bev_id)
	var max_p: int = int(bcfg.get("max_placed", 0))
	if max_p > 0 and _count_placed_units_of_id(bev_id) >= max_p:
		_show_banner(_locale.t("banner_max_placed", {"max": max_p}), Color(1.0, 0.74, 0.36))
		return
	var cost: int = int(bcfg.get("cost", 50))
	if _currency < cost:
		return
	_selected_bev = "" if _selected_bev == bev_id else bev_id
	_sync_hud()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_ESCAPE:
				if volume_popover.visible:
					_close_volume_popover()
					get_viewport().set_input_as_handled()
					return
				if loadout_overlay.visible:
					return
				if guide_overlay.visible:
					_close_guide_overlay()
					get_viewport().set_input_as_handled()
				elif inspector_panel.visible:
					_close_inspector()
					get_viewport().set_input_as_handled()
				elif _shovel_mode:
					_shovel_mode = false
					_sync_hud()
					queue_redraw()
					get_viewport().set_input_as_handled()
				elif _selected_bev != "":
					_selected_bev = ""
					_sync_hud()
					queue_redraw()
					get_viewport().set_input_as_handled()
				elif not _game_ended:
					_toggle_pause_menu()
					get_viewport().set_input_as_handled()
				return
			elif ke.keycode == KEY_X and not _game_ended and not pause_overlay.visible and not guide_overlay.visible and not loadout_overlay.visible:
				_toggle_shovel_mode()
				get_viewport().set_input_as_handled()
				return
			elif ke.keycode == KEY_P and not _game_ended and not guide_overlay.visible and not loadout_overlay.visible:
				_toggle_pause_menu()
				get_viewport().set_input_as_handled()
				return
			elif ke.keycode == KEY_M:
				_on_mute_pressed()
				get_viewport().set_input_as_handled()
				return

	if _game_ended or pause_overlay.visible or guide_overlay.visible or loadout_overlay.visible:
		return

	if event is InputEventMouseMotion:
		var cell: Vector2i = _world_to_cell(get_local_mouse_position())
		if cell != _hover_cell:
			_hover_cell = cell
			queue_redraw()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and volume_popover.visible:
			_close_volume_popover()
			return
		if mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
			_selected_bev = ""
			_shovel_mode = false
			_close_inspector()
			_sync_hud()
			queue_redraw()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var local_pos: Vector2 = get_local_mouse_position()
			if _shovel_mode:
				_try_shovel_at_pos(local_pos)
				return
			# Ưu tiên click nhặt token Chà Là (ngay cả khi đang mở menu nâng cấp trong trận!)
			if _try_collect_token_at(local_pos):
				return
			if inspector_panel.visible:
				_close_inspector()
				return
			var cell: Vector2i = _world_to_cell(local_pos)
			if cell.x < 0:
				return
			if _selected_bev != "":
				_handle_card_click_on_cell(_selected_bev, cell.x, cell.y)
			else:
				var existing: Dictionary = _get_unit_at(cell.x, cell.y)
				if not existing.is_empty() and str(existing["id"]) != "barricade":
					var max_lvl_chk: int = int(_registry.upgrade_rules.get("max_level", 3))
					if int(existing.get("level", 1)) >= max_lvl_chk:
						_close_inspector()
						_add_float_text((existing["pos"] as Vector2) + Vector2(0.0, -30.0), _locale.t("toast_max_level"), Color(1.0, 0.90, 0.42))
					else:
						_open_inspector_for_cell(cell)


func _try_collect_token_at(local_pos: Vector2) -> bool:
	for i in range(_date_tokens.size() - 1, -1, -1):
		var tok: Dictionary = _date_tokens[i]
		if (tok["pos"] as Vector2).distance_to(local_pos) <= TOKEN_CLICK_RADIUS:
			_collect_token_at_index(i)
			return true
	return false


func _collect_token_at_index(idx: int) -> void:
	if idx < 0 or idx >= _date_tokens.size():
		return
	var tok: Dictionary = _date_tokens[idx]
	var amt: int = int(tok["amount"])
	var pos: Vector2 = tok["pos"] as Vector2
	_date_tokens.remove_at(idx)
	_currency += amt
	_add_float_text(pos + Vector2(0.0, -14.0), "+%d" % amt, Color(1.0, 0.90, 0.34))
	_pulses.append({"pos": pos, "radius": 8.0, "max_radius": 28.0, "alpha": 0.75, "color": Color(1.0, 0.88, 0.36, 1.0)})
	_sync_hud()
	queue_redraw()


func _spawn_date_token(origin_pos: Vector2, target_pos: Vector2, amount: int, arc_height: float = 0.0, from_malt: bool = false) -> void:
	var life_t: float = TOKEN_LIFETIME
	if _current_stage_num >= 9 and (str(_active_weather.get("type", "clear")) == "sandstorm" or not _sandstorm_veils.is_empty()):
		life_t = 11.5
	_date_tokens.append({
		"start_pos": origin_pos,
		"pos": origin_pos,
		"target_pos": target_pos,
		"arc_t": 0.0,
		"arc_duration": 0.62 if arc_height > 0.0 else 0.0,
		"arc_height": arc_height,
		"from_malt": from_malt,
		"amount": amount,
		"age": 0.0,
		"lifetime": life_t,
	})


func _spawn_hit_sparks(impact_pos: Vector2, base_col: Color, count: int = 6, duration: float = 0.24, speed_scale: float = 1.0) -> void:
	for i in range(count):
		var a: float = (TAU / float(maxi(1, count))) * float(i) + randf_range(-0.35, 0.35)
		var spd: float = randf_range(58.0, 128.0) * speed_scale
		_hit_sparks.append({
			"pos": impact_pos + Vector2(randf_range(-4.0, 4.0), randf_range(-4.0, 4.0)),
			"vel": Vector2(cos(a) * spd, sin(a) * spd * 0.65 - randf_range(24.0, 68.0) * speed_scale),
			"life": duration * randf_range(0.75, 1.15),
			"max_life": duration,
			"color": base_col,
			"size": randf_range(2.2, 4.2) * clampf(speed_scale, 0.8, 1.6),
		})


func _spawn_malt_burst(impact_pos: Vector2) -> void:
	var grain_count: int = 10
	for i in range(grain_count):
		var angle: float = (TAU / float(grain_count)) * float(i) + randf_range(-0.22, 0.22)
		var spd: float = randf_range(48.0, 118.0)
		var vel := Vector2(cos(angle) * spd, sin(angle) * spd * 0.55 - randf_range(65.0, 125.0))
		_malt_bursts.append({
			"pos": impact_pos + Vector2(randf_range(-6.0, 6.0), randf_range(-4.0, 4.0)),
			"vel": vel,
			"life": randf_range(0.45, 0.68),
			"max_life": 0.68,
			"size": randf_range(3.2, 5.6),
			"is_foam": (i % 3 == 0),
		})


func _is_maze_wall(col: int, row: int) -> bool:
	return _maze_wall_set.has(Vector2i(col, row))


func _has_unit_at(col: int, row: int) -> bool:
	for u in _units:
		if int(u["col"]) == col and int(u["row"]) == row:
			return true
	return false


func _get_unit_at(col: int, row: int) -> Dictionary:
	for u in _units:
		if int(u["col"]) == col and int(u["row"]) == row:
			return u
	return {}


func _has_earth_mine_at(col: int, row: int) -> bool:
	for m in _earth_mines:
		if int(m["col"]) == col and int(m["row"]) == row:
			return true
	return false


func _is_spice_card(card_id: String) -> bool:
	return card_id == "que_hoi" or card_id == "gung_am"


func _can_apply_spice_card_to_unit(card_id: String, u: Dictionary) -> bool:
	if u.is_empty() or str(u.get("infusion_id", "")) != "":
		return false
	var card_cfg: Dictionary = _registry.get_beverage(card_id)
	var target_inf_id: String = str(card_cfg.get("infusion_id", ""))
	if target_inf_id == "":
		return false
	var avail: Array[Dictionary] = _registry.get_infusions_for_unit(str(u["id"]), str(u.get("fusion_id", "")))
	for icfg in avail:
		if str(icfg.get("id", "")) == target_inf_id:
			return true
	return false


func _handle_card_click_on_cell(bev_id: String, col: int, row: int) -> void:
	if inspector_panel.visible:
		_close_inspector()

	# Thẻ phối trộn Quế Hồi / Gừng Ấm nằm trên thanh chọn (dùng chung quy tắc chi phí & cooldown!)
	if _is_spice_card(bev_id):
		var target_u: Dictionary = _get_unit_at(col, row)
		if not _can_apply_spice_card_to_unit(bev_id, target_u):
			return
		var scfg: Dictionary = _registry.get_beverage(bev_id)
		var scost: int = int(scfg.get("cost", 55))
		if _currency < scost or float(_cooldowns.get(bev_id, 0.0)) > 0.0:
			return
		var iid: String = str(scfg.get("infusion_id", ""))
		var icfg: Dictionary = _registry.get_infusion(iid)
		if icfg.is_empty():
			return
		_cooldowns[bev_id] = float(scfg.get("cooldown", 10.0))
		_selected_bev = ""
		_try_apply_infusion(target_u, icfg, scost)
		return

	# Bình Ngưng Đọng (binh_ngung_dong): vật phẩm kích hoạt tức thì rồi tự biến mất (KHÔNG đứng chiếm ô trên sân!)
	# Đảm bảo bắt buộc effect_duration < cooldown_duration (mặc định 6.0s hiệu ứng < 18.0s hồi chiêu)
	if bev_id == "ruou_ngung_dong":
		if not _can_place_card_on_cell(bev_id, col, row):
			if _is_maze_wall(col, row):
				_show_banner(_locale.t("banner_wall_block"), Color(1.0, 0.72, 0.34))
			return
		var st_cfg: Dictionary = _registry.get_beverage(bev_id)
		var st_cost: int = int(st_cfg.get("cost", 125))
		if _currency < st_cost or float(_cooldowns.get(bev_id, 0.0)) > 0.0:
			return
		var eff_dur: float = float(st_cfg.get("stasis_duration", 6.0))
		var cd_dur: float = maxf(eff_dur + 4.0, float(st_cfg.get("cooldown", 18.0)))
		_currency -= st_cost
		_cooldowns[bev_id] = cd_dur
		_selected_bev = ""
		_global_stasis_timer = maxf(_global_stasis_timer, eff_dur)
		_global_stasis_slow_mult = float(st_cfg.get("global_slow_multiplier", 0.48))
		_global_stasis_atk_mult = float(st_cfg.get("global_atk_cd_mult", 1.75))
		_global_stasis_boss_slow_mult = float(st_cfg.get("boss_slow_multiplier", 0.68))
		_global_stasis_boss_atk_mult = float(st_cfg.get("boss_atk_cd_mult", 1.38))
		var cast_pos: Vector2 = _cell_center(col, row)
		_stasis_casts.append({"pos": cast_pos, "timer": 0.72, "max_timer": 0.72})
		_spawn_hit_sparks(cast_pos, Color(0.48, 0.92, 1.0, 1.0), 14, 0.44, 1.35)
		_screen_tint_flash = Color(0.30, 0.78, 0.98, 0.22)
		_show_banner(_locale.t("banner_stasis_wave", {"sec": "%.1f" % eff_dur}), Color(0.56, 0.92, 1.0))
		_sync_hud()
		queue_redraw()
		return

	# Rượu Ủ Đất: bẫy/mìn nổ khi địch đi vào (giống Chương 2 — KHÔNG chiếm slot tường chắn cứng & KHÔNG bắn tầm xa!)
	if bev_id == "ruou_u_dat":
		if _has_earth_mine_at(col, row) or _has_unit_at(col, row) or not _can_place_card_on_cell(bev_id, col, row):
			if _is_maze_wall(col, row):
				_show_banner(_locale.t("banner_wall_block"), Color(1.0, 0.72, 0.34))
			elif _is_maze_stage() and (_is_maze_entry_or_exit(col, row) or _is_maze_mine_edge_col(col)):
				_show_banner(_locale.t("banner_mine_spawn_exit_block"), Color(1.0, 0.76, 0.34))
			elif _is_maze_stage() and not _is_maze_corridor(col, row):
				_show_banner(_locale.t("banner_trap_corridor_only"), Color(1.0, 0.80, 0.36))
			elif _is_river_cell(col, row) and not _is_stepping_stone_cell(col, row):
				_show_banner(_locale.t("banner_river_block"), Color(0.54, 0.88, 1.0))
			return
		var mcfg: Dictionary = _registry.get_beverage(bev_id)
		var mcost: int = int(mcfg.get("cost", 75))
		if _currency < mcost or float(_cooldowns.get(bev_id, 0.0)) > 0.0:
			return
		_currency -= mcost
		_cooldowns[bev_id] = float(mcfg.get("cooldown", 13.0))
		_selected_bev = ""
		_earth_mines.append({
			"col": col,
			"row": row,
			"pos": _cell_center(col, row),
			"arm_timer": float(mcfg.get("arm_delay", 0.10)),
			"trigger_radius": float(mcfg.get("trigger_radius", 54.0)),
			"explosion_radius": float(mcfg.get("explosion_radius", 102.0)),
			"damage": int(mcfg.get("damage", 380)),
			"heavy_mult": float(mcfg.get("heavy_mult", 2.2)),
			"bonus_vs_elephant_mult": float(mcfg.get("bonus_vs_elephant_mult", 3.6)),
			"armor_shred_bonus": float(mcfg.get("armor_shred_bonus", 0.35)),
			"armor_shred_duration": float(mcfg.get("armor_shred_duration", 5.0)),
			"slow_duration": float(mcfg.get("slow_duration", 5.5)),
			"mud_zone_radius": float(mcfg.get("mud_zone_radius", 92.0)),
			"mud_zone_duration": float(mcfg.get("mud_zone_duration", 7.5)),
			"mud_slow_multiplier": float(mcfg.get("mud_slow_multiplier", 0.44)),
			"mud_enemy_cd_mult": float(mcfg.get("mud_enemy_cd_mult", 1.50)),
			"mud_sparta_heal": int(mcfg.get("mud_sparta_heal", 55)),
		})
		_spawn_hit_sparks(_cell_center(col, row), Color(0.86, 0.62, 0.34, 1.0), 6, 0.24, 0.85)
		_sync_hud()
		queue_redraw()
		return

	# Bình Rượu Vỡ: đập vỡ trực tiếp xuống ô để tạo vùng xúc tác làm chậm địch (18s)
	if bev_id == "binh_ruou_vo":
		if not _can_place_card_on_cell(bev_id, col, row):
			if _is_maze_wall(col, row):
				_show_banner(_locale.t("banner_wall_block"), Color(1.0, 0.72, 0.34))
			elif _is_maze_stage() and not _is_maze_corridor(col, row):
				_show_banner(_locale.t("banner_trap_corridor_only"), Color(1.0, 0.80, 0.36))
			elif _is_river_cell(col, row):
				_show_banner(_locale.t("banner_river_block"), Color(0.54, 0.88, 1.0))
			return
		var bcfg: Dictionary = _registry.get_beverage(bev_id)
		var bcost: int = int(bcfg.get("cost", 65))
		if _currency < bcost or float(_cooldowns.get(bev_id, 0.0)) > 0.0:
			return
		_currency -= bcost
		_cooldowns[bev_id] = float(bcfg.get("cooldown", 14.0))
		_selected_bev = ""
		_spawn_broken_jar_zone(
			_cell_center(col, row),
			float(bcfg.get("zone_radius", 72.0)),
			float(bcfg.get("zone_duration", 18.0)),
			float(bcfg.get("slow_multiplier", 0.45)),
			float(bcfg.get("catalyst_dmg_bonus", 0.22))
		)
		_show_banner(_locale.t("banner_broken_jar"), Color(1.0, 0.84, 0.36))
		_sync_hud()
		queue_redraw()
		return

	var existing: Dictionary = _get_unit_at(col, row)
	if not existing.is_empty():
		if str(existing.get("fusion_id", "")) == "" and str(existing["id"]) != "barricade" and bev_id != "barricade" and bev_id != "ruou_u_dat":
			var recipe: Dictionary = _registry.find_fusion_recipe(str(existing["id"]), bev_id)
			if not recipe.is_empty():
				_try_apply_craft(existing, recipe, bev_id)
				return
		return

	if _has_earth_mine_at(col, row) or not _can_place_card_on_cell(bev_id, col, row):
		if _is_maze_wall(col, row):
			_show_banner(_locale.t("banner_wall_block"), Color(1.0, 0.72, 0.34))
		elif _is_maze_stage() and _is_maze_corridor(col, row):
			_show_banner(_locale.t("banner_corridor_block"), Color(1.0, 0.78, 0.36))
		elif _is_river_cell(col, row):
			_show_banner(_locale.t("banner_river_block"), Color(0.54, 0.88, 1.0))
		return

	var cfg: Dictionary = _registry.get_beverage(bev_id)
	if cfg.is_empty():
		return
	var max_p_chk: int = int(cfg.get("max_placed", 0))
	if max_p_chk > 0 and _count_placed_units_of_id(bev_id) >= max_p_chk:
		_show_banner(_locale.t("banner_max_placed", {"max": max_p_chk}), Color(1.0, 0.74, 0.36))
		_selected_bev = ""
		_sync_hud()
		return
	var cost: int = int(cfg.get("cost", 50))
	if _currency < cost or float(_cooldowns.get(bev_id, 0.0)) > 0.0:
		return

	_currency -= cost
	_cooldowns[bev_id] = float(cfg.get("cooldown", 5.0))
	_selected_bev = ""

	var max_hp: int = int(cfg.get("max_hp", 165))
	_units.append({
		"id": bev_id,
		"fusion_id": "",
		"infusion_id": "",
		"level": 1,
		"col": col,
		"row": row,
		"pos": _cell_center(col, row),
		"hp": max_hp,
		"max_hp": max_hp,
		"fire_timer": 0.9,
		"rear_fire_timer": 1.2,
		"produce_timer": float(cfg.get("produce_interval", 8.5)) * 0.60,
		"reinforce_timer": float(cfg.get("reinforce_interval", 4.4)),
		"stasis_timer": float(cfg.get("initial_pulse_delay", 1.2)),
		"hex_timer": 0.0,
		"shield_flash": 0.0,
		"accent": Color.from_string(str(cfg.get("accent_color", "#E8B14A")), Color(0.9, 0.7, 0.3)),
		"cfg": cfg.duplicate(true),
	})
	_sync_hud()
	queue_redraw()


# ==============================================================================
# POPUP NÂNG CẤP CẤP ĐỘ (LV 1 -> 2 -> 3) — KHÔNG DỪNG TRẬN ĐẤU!
# ==============================================================================

func _open_inspector_for_cell(cell: Vector2i) -> void:
	var u_check: Dictionary = _get_unit_at(cell.x, cell.y)
	var max_lvl_chk: int = int(_registry.upgrade_rules.get("max_level", 3))
	if u_check.is_empty() or int(u_check.get("level", 1)) >= max_lvl_chk:
		_close_inspector()
		return
	_selected_bev = ""
	_inspected_cell = cell
	_refresh_inspector_for_cell(cell)
	var center: Vector2 = _cell_center(cell.x, cell.y)
	var px: float = clampf(center.x - 128.0, 14.0, 1266.0 - 256.0)
	var py: float = clampf(center.y - 134.0, 88.0, 668.0 - 130.0)
	inspector_panel.position = Vector2(px, py)
	inspector_panel.visible = true
	_sync_hud()


func _close_inspector() -> void:
	_inspected_cell = Vector2i(-1, -1)
	if inspector_panel != null:
		inspector_panel.visible = false
	if not _card_buttons.is_empty():
		_sync_hud()


func _get_upgrade_cost(current_level: int) -> int:
	var costs: Variant = _registry.upgrade_rules.get("costs", [80, 135])
	if costs is Array:
		var idx: int = current_level - 1
		if idx >= 0 and idx < (costs as Array).size():
			return int((costs as Array)[idx])
	return 80 if current_level == 1 else 135


func _refresh_inspector_for_cell(cell: Vector2i) -> void:
	var u: Dictionary = _get_unit_at(cell.x, cell.y)
	if u.is_empty():
		_close_inspector()
		return

	var uid: String = str(u["id"])
	var fid: String = str(u.get("fusion_id", ""))
	var lvl: int = int(u.get("level", 1))
	var max_lvl: int = int(_registry.upgrade_rules.get("max_level", 3))
	if lvl >= max_lvl:
		_close_inspector()
		return
	var display_name: String = _locale.t("fusions.%s.name" % fid) if fid != "" else _locale.t("beverages.%s.name" % uid)
	var cur_x: float = _get_unit_fire_rate_mult(uid, lvl)
	var next_x: float = _get_unit_fire_rate_mult(uid, lvl + 1)
	var cur_cd: float = _get_unit_fire_interval(u, false, lvl)
	var next_cd: float = _get_unit_fire_interval(u, false, lvl + 1)
	var rate_line: String = _locale.t("inspector_fire_rate", {
		"cur_x": "%.2f" % cur_x,
		"cur_cd": "%.2f" % cur_cd,
		"next_x": "%.2f" % next_x,
		"next_cd": "%.2f" % next_cd,
	})
	inspector_title.text = "%s — %s\n%s" % [display_name, _locale.t("inspector_lv", {"lvl": lvl}), rate_line]

	var up_cost: int = _get_upgrade_cost(lvl)
	btn_upgrade.text = _locale.t("inspector_upgrade", {"next": lvl + 1, "cost": up_cost})
	btn_upgrade.disabled = _currency < up_cost


func _on_inspector_upgrade_pressed() -> void:
	var u: Dictionary = _get_unit_at(_inspected_cell.x, _inspected_cell.y)
	if u.is_empty():
		_close_inspector()
		return
	var lvl: int = int(u.get("level", 1))
	var max_lvl: int = int(_registry.upgrade_rules.get("max_level", 3))
	if lvl >= max_lvl:
		_close_inspector()
		return
	var cost: int = _get_upgrade_cost(lvl)
	if _currency < cost:
		return

	_currency -= cost
	u["level"] = lvl + 1
	u["max_hp"] = int(u["max_hp"]) + 45
	u["hp"] = mini(int(u["max_hp"]), int(u["hp"]) + 75)
	u["fire_timer"] = minf(float(u["fire_timer"]), _get_unit_fire_interval(u, false))
	if _can_unit_shoot_rear(u):
		u["rear_fire_timer"] = minf(float(u.get("rear_fire_timer", 1.2)), _get_unit_fire_interval(u, true))
	_pulses.append({"pos": u["pos"], "radius": 12.0, "max_radius": 62.0, "alpha": 0.9, "color": Color(1.0, 0.88, 0.36, 1.0)})
	if int(u["level"]) >= max_lvl:
		_add_float_text((u["pos"] as Vector2) + Vector2(0.0, -32.0), "MAX!", Color(1.0, 0.92, 0.36))
		_show_banner(_locale.t("banner_upgraded", {"lvl": int(u["level"])}), Color(1.0, 0.88, 0.38))
		_close_inspector()
	else:
		_add_float_text((u["pos"] as Vector2) + Vector2(0.0, -30.0), "LV %d!" % int(u["level"]), Color(1.0, 0.92, 0.38))
		_show_banner(_locale.t("banner_upgraded", {"lvl": int(u["level"])}), Color(1.0, 0.88, 0.38))
		_refresh_inspector_for_cell(_inspected_cell)
	_sync_hud()
	queue_redraw()


func _try_apply_infusion(unit_dict: Dictionary, icfg: Dictionary, cost_override: int = -1) -> void:
	if str(unit_dict.get("infusion_id", "")) != "":
		return
	var icost: int = cost_override if cost_override >= 0 else int(icfg.get("cost", 55))
	if _currency < icost:
		return
	_currency -= icost
	var iid: String = str(icfg.get("id", ""))
	unit_dict["infusion_id"] = iid

	var cfg: Dictionary = (unit_dict["cfg"] as Dictionary).duplicate(true)
	if iid == "que_infusion":
		cfg["slow_duration"] = float(cfg.get("slow_duration", 3.4)) * float(icfg.get("slow_duration_mult", 1.55))
		cfg["slow_multiplier"] = maxf(0.36, float(cfg.get("slow_multiplier", 0.60)) - float(icfg.get("slow_strength_bonus", 0.10)))
		cfg["splash_radius"] = float(cfg.get("splash_radius", 78.0)) + float(icfg.get("dispel_radius_bonus", 34.0)) * 0.5
		cfg["dispel_hex"] = true
	elif iid == "gung_infusion":
		cfg["burn_dot_dps"] = maxf(10.0, float(cfg.get("burn_dot_dps", 8.5)) * float(icfg.get("burn_dps_mult", 1.60)))
		cfg["burn_dot_duration"] = maxf(3.2, float(cfg.get("burn_dot_duration", 2.8)))
		cfg["armor_shred_bonus"] = float(cfg.get("armor_shred_bonus", 0.16)) + float(icfg.get("armor_shred_extra", 0.12))
		cfg["armor_shred_duration"] = maxf(4.2, float(cfg.get("armor_shred_duration", 3.5)))
		cfg["bonus_vs_obelisk"] = float(cfg.get("bonus_vs_obelisk", 1.5)) + float(icfg.get("obelisk_bonus_extra", 0.25))
		cfg["pierce_curse_armor"] = true
	unit_dict["cfg"] = cfg

	var inf_col := Color.from_string(str(icfg.get("accent_color", "#FF9B3D")), Color(1.0, 0.72, 0.34))
	_pulses.append({"pos": unit_dict["pos"], "radius": 12.0, "max_radius": 70.0, "alpha": 0.92, "color": inf_col})
	_show_banner(_locale.t("banner_infused", {"name": _locale.t("infusions.%s.name" % iid)}), inf_col)
	if inspector_panel.visible and _inspected_cell.x >= 0:
		_refresh_inspector_for_cell(_inspected_cell)
	_sync_hud()
	queue_redraw()


func _try_apply_craft(unit_dict: Dictionary, recipe: Dictionary, consumed_card_id: String) -> void:
	if str(unit_dict.get("fusion_id", "")) != "":
		return
	if _craft_cooldown_timer > 0.0:
		_show_banner(_locale.t("banner_craft_cd", {"sec": "%.1f" % _craft_cooldown_timer}), Color(1.0, 0.72, 0.36))
		return
	var craft_cost: int = int(recipe.get("craft_cost", 80))
	if _currency < craft_cost:
		return

	_currency -= craft_cost
	_craft_cooldown_timer = _registry.craft_cooldown
	if consumed_card_id != "":
		var card_cfg: Dictionary = _registry.get_beverage(consumed_card_id)
		_cooldowns[consumed_card_id] = float(card_cfg.get("cooldown", 6.0))
		_selected_bev = ""

	var fid: String = str(recipe.get("id", ""))
	unit_dict["fusion_id"] = fid
	unit_dict["accent"] = Color.from_string(str(recipe.get("accent_color", "#5CE1E6")), Color(0.4, 0.9, 0.9))
	var merged_cfg: Dictionary = (unit_dict["cfg"] as Dictionary).duplicate(true)
	for k in recipe.keys():
		if k != "id" and k != "ingredients" and k != "craft_cost":
			merged_cfg[k] = recipe[k]
	unit_dict["cfg"] = merged_cfg
	unit_dict["max_hp"] = int(unit_dict["max_hp"]) + 60
	unit_dict["hp"] = int(unit_dict["max_hp"])

	_pulses.append({"pos": unit_dict["pos"], "radius": 16.0, "max_radius": 84.0, "alpha": 0.95, "color": unit_dict["accent"]})
	_show_banner(_locale.t("banner_crafted", {"name": _locale.t("fusions.%s.name" % fid)}), unit_dict["accent"] as Color)
	_close_inspector()
	_sync_hud()
	queue_redraw()


# ==============================================================================
# VÒNG LẶP CHIẾN ĐẤU (DỪNG SẠCH KHI PAUSE HOẶC MỞ POPUP NÂNG CẤP!)
# ==============================================================================

func _process(delta: float) -> void:
	if _is_paused or get_tree().paused:
		return

	_time_acc += delta
	if _banner_timer > 0.0:
		_banner_timer = maxf(0.0, _banner_timer - delta)
		if _banner_timer <= 0.0:
			banner_label.visible = false
	if _screen_tint_flash.a > 0.0:
		_screen_tint_flash.a = maxf(0.0, _screen_tint_flash.a - delta * 0.9)

	if _game_ended:
		queue_redraw()
		return

	_stage_elapsed += delta
	if _auto_collect_buff_timer > 0.0:
		_auto_collect_buff_timer = maxf(0.0, _auto_collect_buff_timer - delta)
	var hud_dirty: bool = false
	if _global_stasis_timer > 0.0:
		_global_stasis_timer = maxf(0.0, _global_stasis_timer - delta)
		hud_dirty = true
	_update_weather_events()
	_update_maze_telegraph(delta)
	_update_obelisk(delta)
	_update_miniboss_warning(delta)

	if _craft_cooldown_timer > 0.0:
		_craft_cooldown_timer = maxf(0.0, _craft_cooldown_timer - delta)
		hud_dirty = true
	for bev_id in _cooldowns.keys():
		var rem: float = float(_cooldowns[bev_id])
		if rem > 0.0:
			_cooldowns[bev_id] = maxf(0.0, rem - delta)
			hud_dirty = true

	# Tài nguyên Mạch Nha rơi từ trời — giảm nhẹ nhịp ở nửa sau Màn 9 & khi bão cát để tránh dư thừa Chà Là!
	_sky_date_timer -= delta
	if _sky_date_timer <= 0.0:
		var sky_int: float = 7.0
		if _current_stage_num >= 9:
			var storm_or_veil: bool = str(_active_weather.get("type", "clear")) == "sandstorm" or not _sandstorm_veils.is_empty() or not _obelisk.is_empty()
			if storm_or_veil:
				sky_int = 12.5
			elif _wave_idx >= 3:
				sky_int = 10.5
		_sky_date_timer = sky_int
		var gr: Rect2 = _grid_rect()
		var drop_x: float = gr.position.x + randf_range(36.0, gr.size.x - 36.0)
		var drop_y: float = gr.position.y + randf_range(28.0, gr.size.y - 24.0)
		_spawn_unified_mach_nha_drop(Vector2(drop_x, gr.position.y - 54.0), Vector2(drop_x, drop_y), 25, 22.0, 0.92)

	_update_malt_drops(delta)
	_update_date_tokens(delta)
	_update_sandstorm_summons(delta)
	if _update_sandstorm_veils(delta):
		hud_dirty = true
	_update_corridor_sweeps(delta)
	_update_waves(delta)
	_update_units(delta)
	_update_arc_projectiles(delta)
	_update_catapult_boulders(delta)
	_update_burn_zones(delta)
	_update_mud_zones(delta)
	_update_earth_mines(delta)
	_update_broken_jar_zones(delta)
	_update_enemy_shots(delta)
	_update_enemies(delta)
	_update_vfx(delta)

	# Cập nhật live nút trong InspectorPanel khi trận đấu vẫn đang chạy (không bị tạm dừng)!
	if inspector_panel.visible and _inspected_cell.x >= 0:
		_inspector_refresh_acc += delta
		if _inspector_refresh_acc >= 0.25:
			_inspector_refresh_acc = 0.0
			_refresh_inspector_for_cell(_inspected_cell)

	if hud_dirty:
		_sync_hud()
	queue_redraw()


func _get_malt_atlas_texture(max_px: int = 112) -> AtlasTexture:
	if _malt_atlas_tex != null:
		return _malt_atlas_tex
	var cfg: Dictionary = _registry.get_beverage("nile_date_ale")
	var sp: String = str(cfg.get("malt_sprite_path", "res://ch3_egypt/sprites/mach_nha.png"))
	var chroma: String = str(cfg.get("malt_chroma_key", "green"))
	var raw_rect: Variant = cfg.get("malt_crop_rect", [660, 1340, 800, 660])
	var rect := Rect2i(660, 1340, 800, 660)
	if raw_rect is Array and (raw_rect as Array).size() >= 4:
		var a: Array = raw_rect as Array
		rect = Rect2i(int(a[0]), int(a[1]), int(a[2]), int(a[3]))
	_malt_atlas_tex = _atlas.get_cropped_atlas_texture(sp, rect, chroma, max_px)
	return _malt_atlas_tex


func _spawn_malt_impact(impact_pos: Vector2) -> void:
	_malt_impacts.append({
		"pos": impact_pos,
		"timer": 0.44,
		"max_timer": 0.44,
	})
	_spawn_malt_burst(impact_pos)


func _spawn_unified_mach_nha_drop(
	origin_pos: Vector2,
	target_pos: Vector2,
	amount: int,
	arc_height: float = 112.0,
	flight_time: float = 0.84
) -> void:
	_malt_drops.append({
		"start_pos": origin_pos,
		"target_pos": target_pos,
		"t": 0.0,
		"flight_time": flight_time,
		"arc_height": arc_height,
		"amount": amount,
	})


func _launch_malt_drop(origin_pos: Vector2, target_pos: Vector2, amount: int) -> void:
	_spawn_unified_mach_nha_drop(origin_pos, target_pos, amount, 112.0, 0.84)


func _update_malt_drops(delta: float) -> void:
	for i in range(_malt_drops.size() - 1, -1, -1):
		var md: Dictionary = _malt_drops[i]
		md["t"] = float(md["t"]) + delta / maxf(0.15, float(md["flight_time"]))
		if float(md["t"]) >= 1.0:
			var land_pos: Vector2 = md["target_pos"] as Vector2
			_spawn_malt_impact(land_pos)
			_spawn_hit_sparks(land_pos, Color(1.0, 0.86, 0.32, 1.0), 5, 0.22, 0.75)
			_spawn_date_token(land_pos, land_pos, int(md["amount"]), 0.0, true)
			_malt_drops.remove_at(i)


func _update_earth_mines(delta: float) -> void:
	for i in range(_earth_mines.size() - 1, -1, -1):
		var mine: Dictionary = _earth_mines[i]
		if float(mine["arm_timer"]) > 0.0:
			mine["arm_timer"] = maxf(0.0, float(mine["arm_timer"]) - delta)
			continue
		var mpos: Vector2 = mine["pos"] as Vector2
		var mrow: int = int(mine["row"])
		var trig_r: float = float(mine["trigger_radius"])
		var triggered: bool = false
		for e in _enemies:
			var ep: Vector2 = e["pos"] as Vector2
			if (int(e["row"]) == mrow and absf(ep.x - mpos.x) <= trig_r + 10.0) or ep.distance_to(mpos) <= trig_r:
				triggered = true
				break
		if triggered:
			_earth_mines.remove_at(i)
			_detonate_earth_mine(mine)


func _detonate_earth_mine(mine: Dictionary) -> void:
	var impact: Vector2 = mine["pos"] as Vector2
	var exp_r: float = float(mine["explosion_radius"])
	var base_dmg: float = float(mine["damage"])
	var heavy_mult: float = float(mine.get("heavy_mult", 2.2))
	var ele_mult: float = float(mine.get("bonus_vs_elephant_mult", 3.6))
	var shred_bonus: float = float(mine.get("armor_shred_bonus", 0.35))
	var shred_dur: float = float(mine.get("armor_shred_duration", 5.0))
	var slow_dur: float = float(mine.get("slow_duration", 5.5))

	_spawn_hit_sparks(impact, Color(1.0, 0.66, 0.22, 1.0), 16, 0.44, 1.45)
	_spawn_hit_sparks(impact, Color(0.72, 0.42, 0.18, 1.0), 10, 0.48, 1.15)
	_screen_tint_flash = Color(1.0, 0.74, 0.28, 0.14)
	_add_float_text(impact + Vector2(0.0, -24.0), "BOOM!", Color(1.0, 0.78, 0.30))

	# 1. Tạo vũng bùn làm chậm mạnh + tăng thời gian hồi chiêu địch
	_mud_zones.append({
		"pos": impact,
		"radius": float(mine["mud_zone_radius"]),
		"timer": float(mine["mud_zone_duration"]),
		"slow_mult": float(mine["mud_slow_multiplier"]),
		"cd_mult": float(mine["mud_enemy_cd_mult"]),
	})

	# 2. Hồi nhẹ/gia cố cho Lính Sparta trấn cổng gần đó (cùng/kề hàng nếu bẫy ở nửa trái hoặc trong tầm)
	var sparta_heal: int = int(mine.get("mud_sparta_heal", 55))
	var mrow: int = int(mine["row"])
	var mcol: int = int(mine["col"])
	if sparta_heal > 0:
		for sg in _spartan_guards:
			if int(sg["hp"]) <= 0 or int(sg["hp"]) >= int(sg["max_hp"]):
				continue
			var close_gate: bool = mcol <= 3 and absi(int(sg["row"]) - mrow) <= 1
			var in_dist: bool = (sg["pos"] as Vector2).distance_to(impact) <= exp_r + 140.0
			if close_gate or in_dist:
				sg["hp"] = mini(int(sg["max_hp"]), int(sg["hp"]) + sparta_heal)
				sg["shield_flash"] = 0.70
				_add_float_text((sg["pos"] as Vector2) + Vector2(0.0, -28.0), "+%d HP" % sparta_heal, Color(0.96, 0.80, 0.40))

	# 3. Sát thương nổ vùng xuyên giáp tuyệt đối + phá giáp +35% (5s) + làm chậm (5.5s)
	#    Đặc trị Voi Chiến x3.6, Hạng nặng / Tiểu Trùm / Boss / Pháo công thành x2.2!
	for j in range(_enemies.size() - 1, -1, -1):
		var e: Dictionary = _enemies[j]
		if (e["pos"] as Vector2).distance_to(impact) > exp_r + 24.0:
			continue
		var eid: String = str(e["id"])
		var is_ele: bool = eid == "zombie_cuoi_voi"
		var is_heavy: bool = bool(e["is_mini_boss"]) or bool(e["is_boss"]) or eid == "zombie_may_ban_da" or eid == "chien_xa_cung"
		e["shred_timer"] = maxf(float(e["shred_timer"]), shred_dur)
		e["shred_bonus"] = maxf(float(e["shred_bonus"]), shred_bonus)
		var cc_res: float = clampf(float(e.get("cc_resist", 0.0)), 0.0, 0.85)
		e["slow_mult"] = minf(float(e["slow_mult"]), lerpf(float(mine["mud_slow_multiplier"]), 1.0, cc_res * 0.25))
		e["slow_timer"] = maxf(float(e["slow_timer"]), slow_dur)
		e["mud_slow_mult"] = minf(float(e["mud_slow_mult"]), float(mine["mud_slow_multiplier"]))
		e["mud_cd_mult"] = maxf(float(e["mud_cd_mult"]), float(mine["mud_enemy_cd_mult"]))
		if is_ele:
			e["stagger_timer"] = maxf(float(e["stagger_timer"]), 1.55)
		elif is_heavy:
			e["stagger_timer"] = maxf(float(e["stagger_timer"]), 0.95 * (1.0 - cc_res * 0.35))
		else:
			e["stagger_timer"] = maxf(float(e["stagger_timer"]), 0.75 * (1.0 - cc_res * 0.5))
		var mult: float = ele_mult if is_ele else (heavy_mult if is_heavy else 1.0)
		var dmg_deal: float = base_dmg * mult
		var hit_pos: Vector2 = e["pos"] as Vector2
		# pierce=true & ignore_single_resist=true: đảm bảo KHÔNG bị trừ giáp / resist hai lần!
		var dealt: int = _damage_enemy_at_index(j, dmg_deal, true, false, true)
		if is_ele or is_heavy:
			_add_float_text(hit_pos + Vector2(0.0, -40.0), "-%d!" % dealt, Color(1.0, 0.84, 0.28))


func _spawn_broken_jar_zone(pos: Vector2, radius: float, duration: float, slow_mult: float, dmg_bonus: float) -> void:
	_broken_jar_zones.append({
		"pos": pos,
		"radius": radius,
		"timer": duration,
		"max_timer": duration,
		"slow_mult": slow_mult,
		"dmg_bonus": dmg_bonus,
	})
	_spawn_hit_sparks(pos, Color(0.96, 0.74, 0.28, 1.0), 8, 0.26, 0.95)


func _update_broken_jar_zones(delta: float) -> void:
	for e in _enemies:
		e["broken_slow_mult"] = 1.0
		e["broken_dmg_bonus"] = 0.0
	for i in range(_broken_jar_zones.size() - 1, -1, -1):
		var bj: Dictionary = _broken_jar_zones[i]
		bj["timer"] = float(bj["timer"]) - delta
		if float(bj["timer"]) <= 0.0:
			_broken_jar_zones.remove_at(i)
			continue
		var bpos: Vector2 = bj["pos"] as Vector2
		var brad: float = float(bj["radius"]) + 24.0
		for e in _enemies:
			if (e["pos"] as Vector2).distance_to(bpos) <= brad:
				var cc_res: float = clampf(float(e.get("cc_resist", 0.0)), 0.0, 0.85)
				var eff_slow: float = lerpf(float(bj["slow_mult"]), 1.0, cc_res * 0.30)
				e["broken_slow_mult"] = minf(float(e["broken_slow_mult"]), eff_slow)
				e["broken_dmg_bonus"] = maxf(float(e["broken_dmg_bonus"]), float(bj["dmg_bonus"]))


func _count_active_boss_summons() -> int:
	var cnt: int = 0
	for e in _enemies:
		if bool(e.get("is_boss_summon", false)):
			cnt += 1
	for ss in _sandstorm_summons:
		if not bool(ss.get("spawned", false)) and bool(ss.get("is_boss_summon", false)):
			cnt += 1
	return cnt


func _queue_sandstorm_summon(enemy_id: String, col: int, row: int, is_boss_summon: bool = false, extra_delay: float = 0.0) -> void:
	var c: int = clampi(col, 4, _cols - 1)
	var r: int = clampi(row, 0, _rows - 1)
	if _is_maze_stage():
		var safe_cell: Vector2i = _find_nearest_corridor_cell(Vector2i(c, r))
		c = safe_cell.x
		r = safe_cell.y
	var pos: Vector2 = _cell_center(c, r)
	_sandstorm_summons.append({
		"enemy_id": enemy_id,
		"col": c,
		"row": r,
		"pos": pos,
		"delay": maxf(0.0, extra_delay),
		"elapsed": 0.0,
		"telegraph": 1.05,
		"total_dur": 1.45,
		"spawned": false,
		"is_boss_summon": is_boss_summon,
	})
	if extra_delay <= 0.01:
		_show_banner(_locale.t("banner_sandstorm_summon"), Color(0.98, 0.78, 0.36))


func _update_sandstorm_summons(delta: float) -> void:
	for i in range(_sandstorm_summons.size() - 1, -1, -1):
		var ss: Dictionary = _sandstorm_summons[i]
		if float(ss.get("delay", 0.0)) > 0.0:
			ss["delay"] = maxf(0.0, float(ss["delay"]) - delta)
			continue
		ss["elapsed"] = float(ss["elapsed"]) + delta
		if not bool(ss["spawned"]) and float(ss["elapsed"]) >= float(ss["telegraph"]):
			ss["spawned"] = true
			var s_pos: Vector2 = ss["pos"] as Vector2
			_spawn_enemy_at_pos(str(ss["enemy_id"]), int(ss["row"]), s_pos.x, -1, true, bool(ss.get("is_boss_summon", false)))
			_spawn_hit_sparks(s_pos, Color(0.95, 0.76, 0.34, 1.0), 8, 0.30, 1.0)
			_sync_hud()
		if float(ss["elapsed"]) >= float(ss["total_dur"]):
			_sandstorm_summons.remove_at(i)


func _update_sandstorm_veils(delta: float) -> bool:
	var any_active: bool = false
	for i in range(_sandstorm_veils.size() - 1, -1, -1):
		var v: Dictionary = _sandstorm_veils[i]
		if float(v["telegraph"]) > 0.0:
			v["telegraph"] = maxf(0.0, float(v["telegraph"]) - delta)
			any_active = true
		else:
			v["timer"] = float(v["timer"]) - delta
			any_active = true
			if float(v["timer"]) <= 0.0:
				_sandstorm_veils.remove_at(i)
	return any_active


func _update_catapult_boulders(delta: float) -> void:
	for i in range(_catapult_boulders.size() - 1, -1, -1):
		var cb: Dictionary = _catapult_boulders[i]
		cb["t"] = float(cb["t"]) + delta / maxf(0.20, float(cb["flight_time"]))
		if float(cb["t"]) >= 1.0:
			var impact: Vector2 = cb["target_pos"] as Vector2
			var rad: float = float(cb["splash_radius"])
			var dmg: int = int(cb["dmg"])
			_spawn_hit_sparks(impact, Color(0.95, 0.42, 0.24, 1.0), 10, 0.30, 1.1)
			for u_i in range(_units.size() - 1, -1, -1):
				var u: Dictionary = _units[u_i]
				if (u["pos"] as Vector2).distance_to(impact) <= rad + 18.0:
					u["hp"] = int(u["hp"]) - dmg
					_add_float_text((u["pos"] as Vector2) + Vector2(0.0, -24.0), "-%d" % dmg, Color(1.0, 0.45, 0.30))
					if int(u["hp"]) <= 0:
						_destroy_unit(u, true)
			for sg in _spartan_guards:
				if int(sg["hp"]) > 0 and str(sg["state"]) != "fallen" and (sg["pos"] as Vector2).distance_to(impact) <= rad + 18.0:
					sg["hp"] = int(sg["hp"]) - dmg
					sg["hit_flash"] = 0.22
					_add_float_text((sg["pos"] as Vector2) + Vector2(0.0, -32.0), "-%d" % dmg, Color(1.0, 0.45, 0.30))
					if int(sg["hp"]) <= 0:
						_destroy_unit(sg, false)
			_catapult_boulders.remove_at(i)


func _destroy_unit(u: Dictionary, leave_broken_jar: bool = true) -> void:
	if bool(u.get("is_gate_guard", false)):
		u["hp"] = 0
		u["state"] = "fallen"
		u["lunge_timer"] = 0.0
		var bcfg: Dictionary = u.get("cfg", {}) as Dictionary
		var r_time: float = float(bcfg.get("respawn_time", 26.0))
		u["respawn_timer"] = r_time
		u["max_respawn_time"] = r_time
		_add_float_text((u["pos"] as Vector2) + Vector2(0.0, -34.0), "FALLEN", Color(1.0, 0.44, 0.32))
		return
	var uid: String = str(u.get("id", ""))
	var ucell := Vector2i(int(u.get("col", -1)), int(u.get("row", -1)))
	var upos: Vector2 = u["pos"] as Vector2
	if _inspected_cell == ucell:
		_close_inspector()
	_units.erase(u)
	if leave_broken_jar and uid != "barricade" and uid != "":
		_spawn_broken_jar_zone(upos, 66.0, 15.0, 0.48, 0.20)


func _update_date_tokens(delta: float) -> void:
	for i in range(_date_tokens.size() - 1, -1, -1):
		var tok: Dictionary = _date_tokens[i]
		tok["age"] = float(tok["age"]) + delta
		var arc_h: float = float(tok.get("arc_height", 0.0))
		var arc_dur: float = float(tok.get("arc_duration", 0.0))
		if arc_h > 0.0 and arc_dur > 0.0 and float(tok.get("arc_t", 1.0)) < 1.0:
			var next_t: float = minf(1.0, float(tok["arc_t"]) + delta / arc_dur)
			tok["arc_t"] = next_t
			tok["pos"] = Ch3CombatMath.compute_arc_point(
				tok["start_pos"] as Vector2,
				tok["target_pos"] as Vector2,
				next_t,
				arc_h
			)
		else:
			var cur_p: Vector2 = tok["pos"] as Vector2
			var tgt_p: Vector2 = tok["target_pos"] as Vector2
			if cur_p.distance_to(tgt_p) > 2.0:
				tok["pos"] = cur_p.move_toward(tgt_p, 145.0 * delta)

		# Tắt hẳn tự nhặt mặc định: chỉ tự gom khi đang bật buff đặc biệt có thời hạn (_auto_collect_buff_timer > 0.0)!
		if _auto_collect_buff_timer > 0.0 and float(tok["age"]) >= 0.8:
			_collect_token_at_index(i)
			continue

		# Khi hết hạn (16s), token tan rã/biến mất sạch sẽ — tuyệt đối KHÔNG tự cộng Chà Là!
		if float(tok["age"]) >= float(tok["lifetime"]):
			_pulses.append({"pos": tok["pos"], "radius": 8.0, "max_radius": 24.0, "alpha": 0.45, "color": Color(0.86, 0.72, 0.42, 1.0)})
			_date_tokens.remove_at(i)


func _update_weather_events() -> void:
	if _weather_end_time > 0.0 and _stage_elapsed >= _weather_end_time:
		_weather_end_time = -1.0
		_active_weather = {"type": "clear", "weather_mult": 1.0}
		_sync_hud()

	for i in range(_weather_events.size()):
		if _triggered_weather_indices.has(i):
			continue
		var ev: Dictionary = _weather_events[i] as Dictionary
		if _stage_elapsed >= float(ev.get("start_time", 30.0)):
			_triggered_weather_indices[i] = true
			var w_type: String = str(ev.get("type", "wind"))
			var w_mult: float = float(ev.get("weather_mult", 0.85))
			var w_dur: float = float(ev.get("duration", 20.0))
			_active_weather = {"type": w_type, "weather_mult": w_mult}
			_weather_end_time = _stage_elapsed + w_dur
			if w_type == "sandstorm":
				_show_banner(_locale.t("banner_sandstorm"), Color(1.0, 0.68, 0.28))
			else:
				_show_banner(_locale.t("banner_wind"), Color(1.0, 0.88, 0.42))
			_sync_hud()


func _update_maze_telegraph(delta: float) -> void:
	if _maze_shift_telegraph_timer <= 0.0:
		return
	_maze_shift_telegraph_timer -= delta
	if _maze_shift_telegraph_timer <= 0.0:
		_maze_phase_b_active = true
		_pending_maze_cells.clear()
		if bool(_stage_cfg.get("phase_b_open_map", false)):
			_transition_to_open_battlefield()
		else:
			_apply_maze_preset(_stage_cfg.get("maze_preset_b", "maze_preset_b"), true)
			_recalculate_all_enemy_maze_paths()
		var bg_b: String = str(_stage_cfg.get("background_phase_b", ""))
		if bg_b != "":
			var loaded_b: Texture2D = _atlas.get_background_texture(bg_b)
			if loaded_b != null:
				_bg_texture = loaded_b
		_screen_tint_flash = Color(0.95, 0.72, 0.30, 0.35)
		_show_banner(_locale.t("banner_maze_shifted"), Color(1.0, 0.78, 0.36))
		if _audio != null:
			_audio.trigger_boss_phase_two()
		_sync_hud()


func _transition_to_open_battlefield() -> void:
	# Phá bỏ hoàn toàn mê cung, chuyển sang bản đồ mở 5x9 (giữ nguyên mọi bình, mìn, Chà Là & Lính Sparta!)
	_apply_maze_preset(null, true)
	_stage_cfg["map_layout"] = str(_stage_cfg.get("map_layout_phase_b", "nile"))
	_stage_cfg["maze_preset"] = null
	_stage_cfg["stage_maze_mult"] = 1.0
	_configure_grid_for_stage()
	# Bản đồ mở sa mạc khô ráo không chặn cột sông để mọi bình đã đặt đều hợp lệ 100%
	_river_cols.clear()
	_stepping_stone_rows.clear()

	for u in _units:
		u["pos"] = _cell_center(int(u["col"]), int(u["row"]))
	for m in _earth_mines:
		m["pos"] = _cell_center(int(m["col"]), int(m["row"]))
	var gx: float = _spartan_gate_x()
	for sg in _spartan_guards:
		sg["pos"] = Vector2(gx, _cell_center(0, int(sg["row"])).y)

	var gr: Rect2 = _grid_rect()
	for e in _enemies:
		var erow: int = clampi(int(e["row"]), 0, _rows - 1)
		e["row"] = erow
		var empty_p: Array[Vector2i] = []
		e["maze_path"] = empty_p
		e["maze_wp_idx"] = 0
		if bool(e["is_boss"]):
			var new_hold_x: float = minf(float((e["cfg"] as Dictionary).get("hold_x", 960.0)), gr.end.x - 36.0)
			e["hold_x"] = new_hold_x
			var throne_pos := Vector2(new_hold_x, _cell_center(0, 2).y)
			e["row"] = 2
			if str(e.get("blink_state", "none")) == "none":
				e["pos"] = throne_pos
			else:
				e["blink_origin"] = throne_pos
		else:
			var cur_x: float = clampf((e["pos"] as Vector2).x, _breach_x() + 18.0, _spawn_x())
			e["pos"] = Vector2(cur_x, _cell_center(0, erow).y)

	if not _obelisk.is_empty():
		var oc: Vector2i = _world_to_cell_clamped(_obelisk["pos"] as Vector2)
		_obelisk["pos"] = _cell_center(oc.x, oc.y)
	for ss in _sandstorm_summons:
		ss["pos"] = _cell_center(int(ss["col"]), int(ss["row"]))
	for v in _sandstorm_veils:
		var vc: Vector2i = _world_to_cell_clamped(v["pos"] as Vector2)
		v["pos"] = _cell_center(vc.x, vc.y)


func _update_obelisk(delta: float) -> void:
	if _obelisk.is_empty():
		_boss_seal_mult = 1.0
		return
	_obelisk["timer"] = float(_obelisk["timer"]) - delta
	if float(_obelisk["timer"]) <= 0.0 or int(_obelisk["hp"]) <= 0:
		_pulses.append({"pos": _obelisk["pos"], "radius": 18.0, "max_radius": 92.0, "alpha": 0.9, "color": Color(0.96, 0.42, 0.72, 1.0)})
		_obelisk = {}
		_boss_seal_mult = 1.0
		_sync_hud()
	else:
		_boss_seal_mult = float(_obelisk.get("seal_mult", 0.72))


func _update_miniboss_warning(delta: float) -> void:
	if _pending_miniboss_warn.is_empty():
		return
	_pending_miniboss_warn["timer"] = float(_pending_miniboss_warn["timer"]) - delta
	if float(_pending_miniboss_warn["timer"]) <= 0.0:
		var item: Dictionary = _pending_miniboss_warn["item"] as Dictionary
		_pending_miniboss_warn.clear()
		_spawn_enemy(str(item.get("type", "dai_tu_te")), int(item.get("row", 2)), int(item.get("hp_override", -1)), false)


func _update_waves(delta: float) -> void:
	if not _spawn_queue.is_empty():
		_wave_timer -= delta
		if _wave_timer <= 0.0:
			var next_e: Dictionary = _spawn_queue.pop_front()
			var e_type: String = str(next_e.get("type", "linh_ai_cap"))
			if _registry.is_mini_boss_id(e_type):
				_pending_miniboss_warn = {"timer": 2.8, "item": next_e}
				_show_banner(_locale.t("banner_miniboss_warn", {"name": _locale.t("enemies.%s" % e_type)}), Color(1.0, 0.72, 0.28))
			else:
				_spawn_enemy(e_type, int(next_e.get("row", randi_range(0, _rows - 1))), int(next_e.get("hp_override", -1)), false)
			if not _spawn_queue.is_empty():
				_wave_timer = float(_spawn_queue[0].get("delay", 3.6))
			else:
				_wave_timer = _wave_rest_default
		return

	if _wave_idx + 1 < _waves.size():
		_wave_timer -= delta
		if _wave_timer <= 0.0:
			_wave_idx += 1
			var w: Dictionary = _waves[_wave_idx] as Dictionary
			var interval: float = float(w.get("spawn_interval", 4.0))
			if bool(w.get("is_final", false)):
				_show_banner(_locale.t("banner_final_wave"), Color(1.0, 0.44, 0.32))
			var raw_list: Variant = w.get("enemies", [])
			if raw_list is Array:
				for i in range((raw_list as Array).size()):
					var e_item: Dictionary = ((raw_list as Array)[i] as Dictionary).duplicate()
					e_item["delay"] = 0.7 if i == 0 else interval
					_spawn_queue.append(e_item)
			_wave_timer = 0.7
			_sync_hud()


func _spawn_enemy(enemy_id: String, row: int, hp_override: int = -1, is_summon: bool = false) -> void:
	var sx: float = _spawn_x() if not is_summon else (_grid_rect().end.x - 18.0)
	_spawn_enemy_at_pos(enemy_id, row, sx, hp_override, is_summon)


func _spawn_enemy_at_pos(enemy_id: String, row: int, spawn_x_pos: float, hp_override: int = -1, is_summon: bool = false, is_boss_summon: bool = false) -> void:
	var cfg: Dictionary = _registry.get_enemy(enemy_id)
	if cfg.is_empty():
		return
	var clamped_row: int = clampi(row, 0, _rows - 1)
	var max_hp: int = hp_override if hp_override > 0 else int(cfg.get("max_hp", 190))
	if hp_override <= 0:
		var stage_step: float = float(cfg.get("stage_hp_step_mult", 0.0))
		if stage_step > 0.0:
			var base_lvl: int = int(cfg.get("stage_hp_base_level", 3))
			var extra_lvls: int = maxi(0, _current_stage_num - base_lvl)
			max_hp = int(round(float(max_hp) * (1.0 + float(extra_lvls) * stage_step)))
	var tier: String = str(cfg.get("tier", "infantry"))
	var is_boss: bool = (tier == "boss")
	var is_mini: bool = (tier == "mini_boss")
	var seal_grace_init: float = float(_stage_cfg.get("boss_initial_seal_delay", cfg.get("initial_seal_delay", 32.0))) if is_boss else 0.0
	var blink_cd_init: float = float(cfg.get("blink_initial_delay", cfg.get("blink_destroy_cooldown", 90.0))) if is_boss else 0.0
	var skill_init: float = 4.0 if is_boss else float(cfg.get("skill_interval", 11.0))
	var summon_int: float = float(cfg.get("summon_interval", 0.0))

	var init_pos := Vector2(spawn_x_pos, _cell_center(0, clamped_row).y)
	var init_maze_path: Array[Vector2i] = []
	if _is_maze_stage():
		var entry_c: Vector2i = _find_nearest_entry_cell(clamped_row) if not is_summon else _find_nearest_corridor_cell(_world_to_cell_clamped(init_pos))
		if not is_summon:
			init_pos = Vector2(spawn_x_pos, _cell_center(entry_c.x, entry_c.y).y)
			clamped_row = entry_c.y
		init_maze_path = _compute_maze_path(entry_c, clamped_row)

	var enemy := {
		"id": enemy_id,
		"row": clamped_row,
		"pos": init_pos,
		"maze_path": init_maze_path,
		"maze_wp_idx": 0,
		"hp": max_hp,
		"max_hp": max_hp,
		"speed": float(cfg.get("move_speed", 17.0)),
		"dmg": int(cfg.get("attack_damage", 18)),
		"atk_cd": float(cfg.get("attack_interval", 1.15)),
		"atk_timer": 0.4,
		"curse_armor": float(cfg.get("curse_armor", 0.0)),
		"cc_resist": float(cfg.get("cc_resist", 0.0)),
		"kb_resist": float(cfg.get("knockback_resist", 0.0)),
		"ranged_dist": float(cfg.get("ranged_distance_px", 0.0)),
		"reach_px": float(cfg.get("attack_reach_px", 52.0)),
		"inflicts_hex": bool(cfg.get("inflicts_hex", false)),
		"slow_timer": 0.0,
		"slow_mult": 1.0,
		"mud_slow_mult": 1.0,
		"mud_cd_mult": 1.0,
		"broken_slow_mult": 1.0,
		"broken_dmg_bonus": 0.0,
		"stagger_timer": 0.0,
		"kb_cd": 0.0,
		"shred_timer": 0.0,
		"shred_bonus": 0.0,
		"is_boss": is_boss,
		"is_mini_boss": is_mini,
		"is_boss_summon": is_boss_summon,
		"stationary_commander": bool(cfg.get("stationary_commander", false)),
		"hold_x": minf(float(cfg.get("hold_x", 960.0)), _grid_rect().end.x - 36.0) if is_boss else -1.0,
		"seal_grace_timer": seal_grace_init,
		"skill_timer": skill_init,
		"skill_cycle": 0,
		"boss_summon_timer": float(cfg.get("boss_summon_initial_delay", 18.0)) if is_boss else 0.0,
		"veil_timer": float(cfg.get("sandstorm_veil_initial_delay", 15.0)) if is_boss else 0.0,
		"sweep_timer": float(cfg.get("sweep_phase2_initial_delay", 25.0)) if is_boss else 0.0,
		"enrage_done": false,
		"summon_timer": summon_int * 0.7 if summon_int > 0.0 else 0.0,
		"blink_cd": blink_cd_init,
		"blink_state": "none",
		"blink_timer": 0.0,
		"blink_origin": Vector2.ZERO,
		"blink_target_pos": Vector2.ZERO,
		"blink_target_cell": Vector2i(-1, -1),
		"phase2_done": false,
		"anim_state": "walk",
		"anim_time": randf() * 4.0,
		"hurt_flash": 0.0,
		"accent": Color.from_string(str(cfg.get("accent_color", "#C9B78C")), Color(0.8, 0.72, 0.55)),
		"cfg": cfg,
	}
	_enemies.append(enemy)
	if is_summon:
		_total_enemies += 1

	if is_boss:
		boss_bar_panel.visible = true
		boss_name_label.text = "%s — %d / %d" % [_locale.t("boss_name"), max_hp, max_hp]
		boss_hp_bar.max_value = max_hp
		boss_hp_bar.value = max_hp
	elif is_mini:
		_show_banner(_locale.t("banner_miniboss", {"name": _locale.t("enemies.%s" % enemy_id)}), Color(1.0, 0.78, 0.34))


func _update_spartan_guards(delta: float) -> void:
	for sg in _spartan_guards:
		if float(sg["shield_flash"]) > 0.0:
			sg["shield_flash"] = maxf(0.0, float(sg["shield_flash"]) - delta)
		if float(sg["hit_flash"]) > 0.0:
			sg["hit_flash"] = maxf(0.0, float(sg["hit_flash"]) - delta)
		if float(sg.get("lunge_timer", 0.0)) > 0.0:
			sg["lunge_timer"] = maxf(0.0, float(sg["lunge_timer"]) - delta)

		var bcfg: Dictionary = sg.get("cfg", {}) as Dictionary
		if int(sg["hp"]) <= 0 or str(sg["state"]) == "fallen":
			var r_timer: float = float(sg.get("respawn_timer", 0.0)) - delta
			sg["respawn_timer"] = maxf(0.0, r_timer)
			if r_timer <= 0.0:
				var revive_ratio: float = clampf(float(bcfg.get("respawn_hp_ratio", 0.60)), 0.25, 1.0)
				sg["hp"] = maxi(1, int(round(float(sg["max_hp"]) * revive_ratio)))
				sg["state"] = "idle"
				sg["atk_timer"] = 0.25
				sg["shield_flash"] = 0.45
				_add_float_text((sg["pos"] as Vector2) + Vector2(0.0, -36.0), "RALLY!", Color(0.98, 0.86, 0.36))
			continue

		if float(sg.get("atk_timer", 0.0)) > 0.0:
			sg["atk_timer"] = maxf(0.0, float(sg["atk_timer"]) - delta)

		var sg_pos: Vector2 = sg["pos"] as Vector2
		var sg_row: int = int(sg["row"])
		var melee_range: float = float(bcfg.get("melee_range_px", 96.0))
		var best_idx: int = -1
		var best_dist: float = 999999.0

		for ei in range(_enemies.size()):
			var e: Dictionary = _enemies[ei]
			if int(e["hp"]) <= 0:
				continue
			var epos: Vector2 = e["pos"] as Vector2
			var dx: float = epos.x - sg_pos.x
			if dx < -22.0 or dx > melee_range:
				continue
			var same_lane: bool = (int(e["row"]) == sg_row) or (absf(epos.y - sg_pos.y) <= _cell_size.y * 0.62)
			if not same_lane:
				continue
			var d_score: float = absf(dx)
			if d_score < best_dist:
				best_dist = d_score
				best_idx = ei

		if best_idx >= 0:
			if float(sg.get("atk_timer", 0.0)) <= 0.0:
				var target_e: Dictionary = _enemies[best_idx]
				var target_pos: Vector2 = target_e["pos"] as Vector2
				var melee_dmg: int = int(bcfg.get("melee_damage", 48))
				var atk_cd: float = float(bcfg.get("attack_interval", 1.15))
				var lunge_dur: float = float(bcfg.get("lunge_duration", 0.22))
				sg["atk_timer"] = atk_cd
				sg["lunge_timer"] = lunge_dur
				sg["lunge_duration"] = lunge_dur
				sg["shield_flash"] = 0.22
				sg["attack_target_pos"] = target_pos
				sg["state"] = "attacking"

				var dealt: int = _damage_enemy_at_index(best_idx, float(melee_dmg), false, false)
				if dealt > 0:
					_add_float_text(target_pos + Vector2(0.0, -34.0), "-%d" % dealt, Color(1.0, 0.86, 0.36))

				# Đẩy lùi & khựng nhẹ nếu mục tiêu còn sống và đã hết hồi chống đẩy lùi
				if int(target_e["hp"]) > 0 and best_idx < _enemies.size() and _enemies[best_idx] == target_e:
					if float(target_e.get("kb_cd", 0.0)) <= 0.0:
						var kb_factor: float = 1.0 - clampf(float(target_e.get("kb_resist", 0.0)), 0.0, 0.92)
						var kb_px: float = float(bcfg.get("knockback_px", 20.0)) * kb_factor
						var stag: float = float(bcfg.get("stagger_duration", 0.34)) * kb_factor
						var cur_ep: Vector2 = target_e["pos"] as Vector2
						var pushed_pos := Vector2(minf(_spawn_x(), cur_ep.x + kb_px), cur_ep.y)
						var pushed_cell: Vector2i = _world_to_cell(pushed_pos)
						if pushed_cell.x < 0 or (not _is_maze_stage()) or _is_maze_corridor(pushed_cell.x, pushed_cell.y):
							target_e["pos"] = pushed_pos
						if stag > 0.06:
							target_e["stagger_timer"] = maxf(float(target_e.get("stagger_timer", 0.0)), stag)
						target_e["kb_cd"] = float(bcfg.get("knockback_cooldown", 2.6))
			else:
				sg["state"] = "attacking" if float(sg.get("lunge_timer", 0.0)) > 0.0 else "fighting"
		else:
			sg["state"] = "blocking" if float(sg["shield_flash"]) > 0.0 else "idle"


func _update_units(delta: float) -> void:
	_update_spartan_guards(delta)

	for u in _units:
		if float(u["hex_timer"]) > 0.0:
			u["hex_timer"] = maxf(0.0, float(u["hex_timer"]) - delta)
		if float(u["shield_flash"]) > 0.0:
			u["shield_flash"] = maxf(0.0, float(u["shield_flash"]) - delta)

		var uid: String = str(u["id"])
		if uid == "barricade":
			continue

		var fid: String = str(u.get("fusion_id", ""))
		var lvl: int = int(u.get("level", 1))
		var cfg: Dictionary = u["cfg"] as Dictionary

		var speed_scale: float = 0.52 if float(u["hex_timer"]) > 0.0 else 1.0
		speed_scale *= (1.0 + _get_adjacent_speed_aura(int(u["col"]), int(u["row"])))

		# Bão Cát của Imhotep hãm mạnh tốc độ ra đòn & thu hoạch của bình trong vùng cát! (mìn ruou_u_dat không bị ảnh hưởng)
		var upos_chk: Vector2 = u["pos"] as Vector2
		for v in _sandstorm_veils:
			if float(v["telegraph"]) <= 0.0 and upos_chk.distance_to(v["pos"] as Vector2) <= float(v["radius"]) + 24.0:
				speed_scale *= float(v.get("jar_slow_mult", 0.45))
				break
		# Obelisk Phong Ấn làm suy giảm tốc độ ra đòn của các bình chưa pha chế trên toàn sân — buộc phải dồn hỏa lực phá cột!
		if not _obelisk.is_empty() and fid == "":
			speed_scale *= float(_obelisk.get("fire_slow_mult", 0.68))

		# Sinh token Chà Là (nửa sau Màn 9 & khi bão cát giảm nhẹ tốc sinh để tránh dư thừa Chà Là)
		if int(cfg.get("produce_amount", 0)) > 0:
			var econ_mult: float = 1.0
			if _current_stage_num >= 9:
				if str(_active_weather.get("type", "clear")) == "sandstorm" or not _sandstorm_veils.is_empty():
					econ_mult *= 0.68
				elif _wave_idx >= 3:
					econ_mult *= 0.80
			var prod_int: float = float(cfg.get("produce_interval", 8.5)) * _registry.get_upgrade_multiplier(uid, "interval_mult_per_level", lvl)
			u["produce_timer"] = float(u["produce_timer"]) - delta * speed_scale * econ_mult
			if float(u["produce_timer"]) <= 0.0:
				var bonus_arr: Variant = _registry.upgrade_rules.get("produce_bonus_per_level", [0, 5, 10])
				var lvl_bonus: int = int((bonus_arr as Array)[clampi(lvl - 1, 0, (bonus_arr as Array).size() - 1)]) if bonus_arr is Array else 0
				var amt: int = int(cfg.get("produce_amount", 25)) + lvl_bonus
				u["produce_timer"] = prod_int
				var upos: Vector2 = u["pos"] as Vector2
				var gr_m: Rect2 = _grid_rect()
				var land_p := Vector2(
					clampf(upos.x + randf_range(-44.0, 44.0), gr_m.position.x + 24.0, gr_m.end.x - 24.0),
					clampf(upos.y + randf_range(10.0, 32.0), gr_m.position.y + 24.0, gr_m.end.y - 16.0)
				)
				_launch_malt_drop(upos + Vector2(0.0, -22.0), land_p, amt)

		# Rượu Ủ Đất & Tửu Lựu gia cố hồi HP cho Cọc Đá gần đó
		var reinforce_amt: int = int(cfg.get("reinforce_barricade_heal", 0))
		if reinforce_amt > 0:
			u["reinforce_timer"] = float(u["reinforce_timer"]) - delta
			if float(u["reinforce_timer"]) <= 0.0:
				u["reinforce_timer"] = float(cfg.get("reinforce_interval", 4.4))
				_reinforce_nearby_barricades(u, reinforce_amt + (lvl - 1) * 6)

		# Bắn đạn vòng cung 2 chiều: tăng tốc độ bắn theo cấp Lv 1 -> 2 -> 3 đồng bộ cho cả hướng trước & hướng sau (có clamp min cooldown!)
		var fire_int: float = _get_unit_fire_interval(u, false)
		var can_rear: bool = _can_unit_shoot_rear(u)
		var eff_range_cached: float = -1.0

		u["fire_timer"] = float(u["fire_timer"]) - delta * speed_scale
		if float(u["fire_timer"]) <= 0.0:
			eff_range_cached = Ch3CombatMath.get_effective_range(
				float(cfg.get("base_range", 360.0)),
				_stage_cfg,
				_active_weather,
				_boss_seal_mult,
				cfg
			)
			var target_pos: Vector2 = _pick_lob_target(u["pos"] as Vector2, eff_range_cached, uid, fid, cfg, "front")
			if target_pos != Vector2.ZERO:
				u["fire_timer"] = fire_int
				if can_rear:
					u["rear_fire_timer"] = maxf(float(u.get("rear_fire_timer", 0.0)), 0.35)
				_spawn_unit_lob_projectile(u, target_pos, false)
			else:
				u["fire_timer"] = 0.22

		if can_rear:
			var rear_int: float = _get_unit_fire_interval(u, true)
			u["rear_fire_timer"] = float(u.get("rear_fire_timer", 0.9)) - delta * speed_scale
			if float(u["rear_fire_timer"]) <= 0.0:
				if eff_range_cached < 0.0:
					eff_range_cached = Ch3CombatMath.get_effective_range(
						float(cfg.get("base_range", 360.0)),
						_stage_cfg,
						_active_weather,
						_boss_seal_mult,
						cfg
					)
				var rear_range: float = eff_range_cached * float(cfg.get("rear_range_mult", 0.90))
				var rear_target_pos: Vector2 = _pick_lob_target(u["pos"] as Vector2, rear_range, uid, fid, cfg, "rear")
				if rear_target_pos != Vector2.ZERO:
					u["rear_fire_timer"] = rear_int
					u["fire_timer"] = maxf(float(u["fire_timer"]), 0.35)
					_spawn_unit_lob_projectile(u, rear_target_pos, true)
				else:
					u["rear_fire_timer"] = 0.25


func _get_unit_fire_rate_mult(uid: String, level: int) -> float:
	return maxf(0.5, _registry.get_upgrade_multiplier(uid, "fire_rate_mult_per_level", level))


func _get_unit_fire_interval(u: Dictionary, is_rear: bool = false, level_override: int = -1) -> float:
	var uid: String = str(u.get("id", ""))
	var cfg: Dictionary = u.get("cfg", {}) as Dictionary
	var lvl: int = level_override if level_override > 0 else int(u.get("level", 1))
	var rate_mult: float = _get_unit_fire_rate_mult(uid, lvl)
	if is_rear:
		var base_rear: float = float(cfg.get("rear_attack_cooldown", float(cfg.get("fire_interval", 2.0)) * 1.40))
		var min_rear: float = float(_registry.upgrade_rules.get("min_rear_fire_interval", 0.95))
		return maxf(min_rear, base_rear / rate_mult)
	var base_front: float = float(cfg.get("fire_interval", 2.0))
	var min_front: float = float(_registry.upgrade_rules.get("min_fire_interval", 0.65))
	return maxf(min_front, base_front / rate_mult)


func _can_unit_shoot_rear(u: Dictionary) -> bool:
	var uid: String = str(u.get("id", ""))
	if uid != "blue_lotus_wine" and uid != "pomegranate_frankincense_brew":
		return false
	if not bool(_stage_cfg.get("allow_rear_fire", true)):
		return false
	var cfg: Dictionary = u.get("cfg", {}) as Dictionary
	var min_lvl: int = int(cfg.get("rear_unlock_level", 1))
	return bool(cfg.get("can_shoot_rear", false)) and int(u.get("level", 1)) >= min_lvl


func _spawn_unit_lob_projectile(u: Dictionary, target_pos: Vector2, is_rear: bool) -> void:
	var uid: String = str(u["id"])
	var fid: String = str(u.get("fusion_id", ""))
	var lvl: int = int(u.get("level", 1))
	var cfg: Dictionary = u["cfg"] as Dictionary
	var final_target: Vector2 = target_pos
	if float(u["hex_timer"]) > 0.0:
		final_target += Vector2(randf_range(-24.0, 24.0), randf_range(-14.0, 14.0))
	var rear_dmg_mult: float = float(cfg.get("rear_damage_mult", 0.80)) if is_rear else 1.0
	var dmg_val: int = maxi(1, int(round(float(cfg.get("damage", 24)) * _registry.get_upgrade_multiplier(uid, "dmg_mult_per_level", lvl) * rear_dmg_mult)))
	var rad_val: float = float(cfg.get("splash_radius", 60.0)) * _registry.get_upgrade_multiplier(uid, "radius_mult_per_level", lvl)
	var launch_offset := Vector2(-6.0, -16.0) if is_rear else Vector2(6.0, -16.0)
	_projectiles.append({
		"bev_id": uid,
		"fusion_id": fid,
		"start_pos": (u["pos"] as Vector2) + launch_offset,
		"target_pos": final_target,
		"t": 0.0,
		"flight_time": float(cfg.get("flight_time", 0.76)),
		"arc_height": float(cfg.get("arc_height", 130.0)),
		"dmg": dmg_val,
		"splash_radius": rad_val,
		"pierce": bool(cfg.get("pierce_curse_armor", false)),
		"dispel_hex": bool(cfg.get("dispel_hex", false)),
		"slow_mult": float(cfg.get("slow_multiplier", 1.0)),
		"slow_dur": float(cfg.get("slow_duration", 0.0)),
		"heal_allies": int(cfg.get("heal_allies", 0)),
		"bonus_vs_obelisk": float(cfg.get("bonus_vs_obelisk", 1.0)),
		"burn_dot_dps": float(cfg.get("burn_dot_dps", 0.0)),
		"burn_dot_duration": float(cfg.get("burn_dot_duration", 0.0)),
		"armor_shred_bonus": float(cfg.get("armor_shred_bonus", 0.0)),
		"armor_shred_duration": float(cfg.get("armor_shred_duration", 0.0)),
		"priority_targets": cfg.get("priority_targets", []),
		"priority_dmg_mult": float(cfg.get("priority_dmg_mult", 1.0)),
		"malt_burst_style": bool(cfg.get("malt_burst_style", false)),
		"color": u["accent"],
	})


func _get_adjacent_speed_aura(col: int, row: int) -> float:
	var best: float = 0.0
	for u in _units:
		if int(u["col"]) == col and int(u["row"]) == row:
			continue
		if absi(int(u["col"]) - col) <= 1 and absi(int(u["row"]) - row) <= 1:
			var bonus: float = float((u["cfg"] as Dictionary).get("attack_speed_bonus", 0.0))
			if bonus > best:
				best = bonus
	return best


func _reinforce_nearby_barricades(source_u: Dictionary, heal_amt: int) -> void:
	var sc: int = int(source_u["col"])
	var sr: int = int(source_u["row"])
	for ally in _units:
		if str(ally["id"]) != "barricade":
			continue
		if absi(int(ally["col"]) - sc) <= 2 and absi(int(ally["row"]) - sr) <= 1:
			if int(ally["hp"]) < int(ally["max_hp"]):
				ally["hp"] = mini(int(ally["max_hp"]), int(ally["hp"]) + heal_amt)
				ally["shield_flash"] = 0.65
				_add_float_text((ally["pos"] as Vector2) + Vector2(0.0, -26.0), "+%d HP" % heal_amt, Color(1.0, 0.82, 0.42))
	# Gia cố hồi HP cho Lính Sparta trấn cổng khi bình ở cột gần cổng (cột 0-2)
	if sc <= 2:
		for sg in _spartan_guards:
			if int(sg["hp"]) > 0 and int(sg["hp"]) < int(sg["max_hp"]) and absi(int(sg["row"]) - sr) <= 1:
				sg["hp"] = mini(int(sg["max_hp"]), int(sg["hp"]) + heal_amt)
				sg["shield_flash"] = 0.65
				_add_float_text((sg["pos"] as Vector2) + Vector2(0.0, -28.0), "+%d HP" % heal_amt, Color(1.0, 0.84, 0.42))


func _pick_lob_target(origin: Vector2, eff_range: float, bev_id: String, fusion_id: String, cfg: Dictionary, dir_mode: String = "front") -> Vector2:
	var is_rear: bool = (dir_mode == "rear")
	if not _obelisk.is_empty():
		var ob_pos: Vector2 = _obelisk["pos"] as Vector2
		var ob_dir_ok: bool = (ob_pos.x < origin.x - 18.0) if is_rear else (ob_pos.x >= origin.x - 18.0)
		if ob_dir_ok and origin.distance_to(ob_pos) <= eff_range and (bev_id == "pomegranate_frankincense_brew" or fusion_id == "hoa_tuu_nghi_le" or fusion_id == "men_thanh_tay_me"):
			return ob_pos

	var prio_list: Array = cfg.get("priority_targets", []) as Array
	var best_prio_pos := Vector2.ZERO
	var best_prio_score: float = -999999.0
	var best_any_pos := Vector2.ZERO
	var best_any_x: float = 99999.0

	for e in _enemies:
		var ep: Vector2 = e["pos"] as Vector2
		if is_rear:
			if ep.x >= origin.x - 18.0:
				continue
		else:
			if ep.x < origin.x - 18.0:
				continue
		if origin.distance_to(ep) > eff_range:
			continue
		var eid: String = str(e["id"])
		if ep.x < best_any_x:
			best_any_x = ep.x
			best_any_pos = ep
		if prio_list.has(eid):
			# Ưu tiên mục tiêu khắc chế + gần phòng tuyến hơn (Tửu Lựu ưu tiên thêm cụm đông địch!)
			var score: float = 1400.0 - ep.x
			if bev_id == "pomegranate_frankincense_brew" or fusion_id == "hoa_tuu_nghi_le":
				var cluster_cnt: int = 0
				for other in _enemies:
					if (other["pos"] as Vector2).distance_to(ep) <= 75.0:
						cluster_cnt += 1
				score += float(cluster_cnt) * 65.0
				if eid == "zombie_may_ban_da" and _is_maze_stage():
					score += 260.0
			if score > best_prio_score:
				best_prio_score = score
				best_prio_pos = ep

	if best_prio_pos != Vector2.ZERO:
		return best_prio_pos
	if best_any_pos != Vector2.ZERO:
		return best_any_pos
	if not _obelisk.is_empty():
		var ob_p: Vector2 = _obelisk["pos"] as Vector2
		var ob_p_dir_ok: bool = (ob_p.x < origin.x - 18.0) if is_rear else (ob_p.x >= origin.x - 18.0)
		if ob_p_dir_ok and origin.distance_to(ob_p) <= eff_range:
			return ob_p
	return Vector2.ZERO


func _update_arc_projectiles(delta: float) -> void:
	for i in range(_projectiles.size() - 1, -1, -1):
		var p: Dictionary = _projectiles[i]
		p["t"] = float(p["t"]) + delta / maxf(0.15, float(p["flight_time"]))
		var t_val: float = float(p["t"])

		# Phép Bão Cát chắn đạn của Imhotep: làm lệch hướng (scatter) hoặc nuốt/tiêu hủy đạn cầu vồng!
		# (Bẫy mìn ruou_u_dat đặt sẵn trên hành lang & Bình Ngưng Đọng không bị ảnh hưởng!)
		if not _sandstorm_veils.is_empty() and not bool(p.get("veil_checked", false)) and t_val >= 0.25 and t_val <= 0.96:
			var air_p: Vector2 = Ch3CombatMath.compute_arc_point(
				p["start_pos"] as Vector2,
				p["target_pos"] as Vector2,
				t_val,
				float(p["arc_height"])
			)
			var tp_chk: Vector2 = p["target_pos"] as Vector2
			var intercepted: bool = false
			var destroyed: bool = false
			for v in _sandstorm_veils:
				if float(v["telegraph"]) > 0.0:
					continue
				var vp: Vector2 = v["pos"] as Vector2
				var vr: float = float(v["radius"])
				if air_p.distance_to(vp) <= vr or tp_chk.distance_to(vp) <= vr * 0.85:
					intercepted = true
					p["veil_checked"] = true
					if randf() < float(v.get("destroy_chance", 0.60)):
						destroyed = true
						_spawn_hit_sparks(air_p, Color(0.96, 0.78, 0.36, 1.0), 8, 0.30, 1.0)
						_add_float_text(air_p + Vector2(0.0, -14.0), _locale.t("toast_swallowed"), Color(1.0, 0.80, 0.36))
					else:
						var scatter_ang: float = randf() * TAU
						var scatter_dist: float = randf_range(75.0, 135.0)
						var gr_v: Rect2 = _grid_rect()
						var new_tp := tp_chk + Vector2(cos(scatter_ang) * scatter_dist, sin(scatter_ang) * scatter_dist * 0.72)
						new_tp.x = clampf(new_tp.x, gr_v.position.x + 16.0, gr_v.end.x - 16.0)
						new_tp.y = clampf(new_tp.y, gr_v.position.y + 16.0, gr_v.end.y - 16.0)
						p["target_pos"] = new_tp
						_spawn_hit_sparks(air_p, Color(1.0, 0.86, 0.44, 1.0), 5, 0.24, 0.85)
						_add_float_text(air_p + Vector2(0.0, -14.0), _locale.t("toast_scattered"), Color(1.0, 0.86, 0.46))
					break
			if intercepted and destroyed:
				_projectiles.remove_at(i)
				continue

		if t_val >= 1.0:
			_detonate_arc_projectile(p)
			_projectiles.remove_at(i)


func _detonate_arc_projectile(p: Dictionary) -> void:
	var impact: Vector2 = p["target_pos"] as Vector2
	var radius: float = float(p["splash_radius"])
	var col: Color = p["color"] as Color
	# Vệt tia va chạm gọn sạch thay vì vẽ vòng tròn lớn quanh zombie khi trúng đạn!
	_spawn_hit_sparks(impact, col, 6, 0.22, 0.90)

	# Hiệu ứng bung vại mạch nha AtlasTexture & sinh drop đồng nhất khi Bia Mạch Nha chạm đích!
	if bool(p.get("malt_burst_style", false)):
		_spawn_malt_impact(impact)
		_malt_impact_counter += 1
		if _malt_impact_counter % 2 == 0 and _date_tokens.size() < 8:
			var gr: Rect2 = _grid_rect()
			var land_p := Vector2(
				clampf(impact.x + randf_range(-34.0, 26.0), gr.position.x + 22.0, gr.end.x - 22.0),
				clampf(impact.y + randf_range(-12.0, 22.0), gr.position.y + 22.0, gr.end.y - 16.0)
			)
			_spawn_unified_mach_nha_drop(impact + Vector2(0.0, -8.0), land_p, 10, 58.0, 0.68)

	# Vùng đốt DoT (Tửu Lựu & Men Thanh Tẩy Mê & Hỏa Tửu Nghi Lễ)
	if float(p["burn_dot_dps"]) > 0.0 and float(p["burn_dot_duration"]) > 0.0:
		_burn_zones.append({
			"pos": impact,
			"radius": radius * 0.90,
			"dps": float(p["burn_dot_dps"]),
			"timer": float(p["burn_dot_duration"]),
			"tick": 0.45,
			"color": col,
		})

	if not _obelisk.is_empty():
		if (_obelisk["pos"] as Vector2).distance_to(impact) <= radius + 24.0:
			var ob_dmg: int = maxi(1, int(round(float(p["dmg"]) * float(p["bonus_vs_obelisk"]))))
			_obelisk["hp"] = int(_obelisk["hp"]) - ob_dmg
			_add_float_text((_obelisk["pos"] as Vector2) + Vector2(0.0, -32.0), "-%d" % ob_dmg, Color(1.0, 0.54, 0.72))

	if bool(p["dispel_hex"]):
		var heal_amt: int = int(p["heal_allies"])
		for ally in _units:
			if (ally["pos"] as Vector2).distance_to(impact) <= radius + 42.0:
				ally["hp"] = mini(int(ally["max_hp"]), int(ally["hp"]) + heal_amt)
				if float(ally["hex_timer"]) > 0.0:
					ally["hex_timer"] = 0.0
					_add_float_text((ally["pos"] as Vector2) + Vector2(0.0, -30.0), "PURIFY", Color(0.55, 0.92, 1.0))

	var prio_list: Array = p.get("priority_targets", []) as Array
	var prio_mult: float = float(p.get("priority_dmg_mult", 1.0))

	for j in range(_enemies.size() - 1, -1, -1):
		var e: Dictionary = _enemies[j]
		if (e["pos"] as Vector2).distance_to(impact) > radius + 24.0:
			continue
		var cc_res: float = clampf(float(e.get("cc_resist", 0.0)), 0.0, 0.85)
		if float(p["armor_shred_duration"]) > 0.0:
			var shred_dur: float = float(p["armor_shred_duration"]) * (1.0 - cc_res * 0.45)
			e["shred_timer"] = maxf(float(e["shred_timer"]), shred_dur)
			e["shred_bonus"] = maxf(float(e["shred_bonus"]), float(p["armor_shred_bonus"]))
		if float(p["slow_dur"]) > 0.0:
			var eff_slow_dur: float = float(p["slow_dur"]) * (1.0 - cc_res * 0.5)
			var eff_slow_mult: float = lerpf(float(p["slow_mult"]), 1.0, cc_res * 0.45)
			e["slow_mult"] = minf(float(e["slow_mult"]), eff_slow_mult)
			e["slow_timer"] = maxf(float(e["slow_timer"]), eff_slow_dur)
		var dmg_applied: float = float(p["dmg"])
		if prio_list.has(str(e["id"])):
			dmg_applied *= prio_mult
		_damage_enemy_at_index(j, dmg_applied, bool(p["pierce"]))


func _update_burn_zones(delta: float) -> void:
	for i in range(_burn_zones.size() - 1, -1, -1):
		var bz: Dictionary = _burn_zones[i]
		bz["timer"] = float(bz["timer"]) - delta
		bz["tick"] = float(bz["tick"]) - delta
		if float(bz["tick"]) <= 0.0:
			bz["tick"] = 0.5
			var dmg_tick: float = float(bz["dps"]) * 0.5
			for j in range(_enemies.size() - 1, -1, -1):
				if (_enemies[j]["pos"] as Vector2).distance_to(bz["pos"] as Vector2) <= float(bz["radius"]) + 16.0:
					_damage_enemy_at_index(j, dmg_tick, true, true)
		if float(bz["timer"]) <= 0.0:
			_burn_zones.remove_at(i)


func _update_mud_zones(delta: float) -> void:
	for e in _enemies:
		e["mud_slow_mult"] = 1.0
		e["mud_cd_mult"] = 1.0

	for i in range(_mud_zones.size() - 1, -1, -1):
		var mz: Dictionary = _mud_zones[i]
		mz["timer"] = float(mz["timer"]) - delta
		if float(mz["timer"]) <= 0.0:
			_mud_zones.remove_at(i)
			continue
		var mpos: Vector2 = mz["pos"] as Vector2
		var mrad: float = float(mz["radius"]) + 16.0
		for e in _enemies:
			if (e["pos"] as Vector2).distance_to(mpos) <= mrad:
				var cc_res: float = clampf(float(e.get("cc_resist", 0.0)), 0.0, 0.85)
				var eff_slow: float = lerpf(float(mz["slow_mult"]), 1.0, cc_res * 0.35)
				var eff_cd: float = lerpf(float(mz["cd_mult"]), 1.0, cc_res * 0.35)
				e["mud_slow_mult"] = minf(float(e["mud_slow_mult"]), eff_slow)
				e["mud_cd_mult"] = maxf(float(e["mud_cd_mult"]), eff_cd)


func _count_active_synergy_debuffs(e: Dictionary) -> int:
	var cnt: int = 0
	if float(e.get("mud_slow_mult", 1.0)) < 0.99 or float(e.get("broken_slow_mult", 1.0)) < 0.99:
		cnt += 1
	if float(e.get("slow_timer", 0.0)) > 0.0:
		cnt += 1
	if float(e.get("shred_timer", 0.0)) > 0.0:
		cnt += 1
	return cnt


func _damage_enemy_at_index(
	idx: int,
	raw_dmg: float,
	pierce: bool,
	is_dot: bool = false,
	ignore_single_resist: bool = false
) -> int:
	if idx < 0 or idx >= _enemies.size():
		return 0
	var e: Dictionary = _enemies[idx]
	var ecfg: Dictionary = e["cfg"] as Dictionary
	var dmg: float = raw_dmg
	var shredded: bool = float(e["shred_timer"]) > 0.0
	# Chỉ trừ curse_armor 1 lần duy nhất nếu KHÔNG xuyên giáp và KHÔNG đang bị phá giáp
	if not pierce and not shredded:
		dmg *= (1.0 - clampf(float(e["curse_armor"]), 0.0, 0.75))
	if shredded:
		dmg *= (1.0 + float(e["shred_bonus"]))
	var broken_bonus: float = float(e.get("broken_dmg_bonus", 0.0))
	if broken_bonus > 0.0:
		dmg *= (1.0 + broken_bonus)
	# Giáp phối hợp của Voi Chiến: bỏ qua khi đòn đánh là mìn nổ xuyên giáp (ignore_single_resist=true) hoặc đã dính >= 2 hiệu ứng!
	if not ignore_single_resist:
		var single_mult: float = float(ecfg.get("single_effect_dmg_mult", 1.0))
		if single_mult < 0.99 and _count_active_synergy_debuffs(e) < 2:
			dmg *= single_mult
	# Boss Imhotep: khi còn Obelisk đứng trên sân giảm 25% sát thương nhận vào; khi vào Cuồng Nộ (≤40% HP) tăng kháng nếu chưa bị phá giáp!
	if bool(e["is_boss"]):
		if not _obelisk.is_empty():
			dmg *= float(ecfg.get("obelisk_boss_dmg_mult", 0.75))
		if bool(e.get("enrage_done", false)) and not shredded:
			dmg *= float(ecfg.get("enrage_dmg_mult", 0.80))
	var final_dmg: int = maxi(1, int(round(dmg)))
	e["hp"] = int(e["hp"]) - final_dmg
	# Tắt hoàn toàn nhấp nháy khi di chuyển đối với zombie_cuoi_voi (và không flash khi nhận tick DoT!)
	if bool(ecfg.get("no_walk_flash", false)):
		if not is_dot and str(e.get("anim_state", "walk")) != "walk":
			e["hurt_flash"] = 0.06
		else:
			e["hurt_flash"] = 0.0
	elif not is_dot:
		e["hurt_flash"] = 0.16

	if bool(e["is_boss"]):
		var cur_hp: int = maxi(0, int(e["hp"]))
		var max_hp: int = maxi(1, int(e["max_hp"]))
		boss_hp_bar.value = cur_hp
		boss_name_label.text = "%s — %d / %d" % [_locale.t("boss_name"), cur_hp, max_hp]
		var hp_frac: float = float(cur_hp) / float(max_hp)
		if not bool(e["phase2_done"]) and hp_frac <= float(ecfg.get("phase2_hp_ratio", 0.5)):
			_trigger_imhotep_phase_two(e)
		if not bool(e.get("enrage_done", false)) and hp_frac <= float(ecfg.get("enrage_hp_ratio", 0.40)):
			_trigger_imhotep_enrage(e)

	if int(e["hp"]) <= 0:
		if bool(e["is_boss"]):
			boss_bar_panel.visible = false
			_obelisk = {}
			_sandstorm_veils.clear()
			_corridor_sweeps.clear()
			_boss_seal_mult = 1.0
		_dying_enemies.append({
			"pos": e["pos"],
			"row": e["row"],
			"cfg": e["cfg"],
			"timer": 0.65,
			"max_timer": 0.65,
		})
		_enemies.remove_at(idx)
		_defeated_enemies += 1
		_sync_hud()
		_check_victory()
	return final_dmg


func _trigger_imhotep_phase_two(boss: Dictionary) -> void:
	boss["phase2_done"] = true
	var bcfg: Dictionary = boss["cfg"] as Dictionary
	boss["curse_armor"] = maxf(float(boss["curse_armor"]), float(bcfg.get("phase2_curse_armor", 0.44)))
	# Khóa cooldown khi đổi pha: KHÔNG reset hay rút ngắn bất kỳ timer kỹ năng nào!
	# Quét hàng khởi động sau delay 25s (lane_wipe_cooldown = 90s); triệu hồi & bão cát chỉ giữ đệm tối thiểu để không dội lính khi mở bản đồ!
	boss["sweep_timer"] = float(bcfg.get("sweep_phase2_initial_delay", 25.0))
	boss["boss_summon_timer"] = maxf(float(boss.get("boss_summon_timer", 24.0)), 12.0)
	boss["veil_timer"] = maxf(float(boss.get("veil_timer", 20.0)), 10.0)
	var telegraph: float = float(_stage_cfg.get("maze_shift_telegraph", 3.5))
	_maze_shift_telegraph_timer = telegraph
	_pending_maze_cells.clear()
	if bool(_stage_cfg.get("phase_b_open_map", false)):
		for wc in _maze_wall_cells:
			_pending_maze_cells.append(wc)
	else:
		var preset_b: Dictionary = _registry.get_maze_preset(_stage_cfg.get("maze_preset_b", "maze_preset_b"))
		var raw_corr_b: Variant = preset_b.get("corridor_cells", [])
		if raw_corr_b is Array:
			for item in (raw_corr_b as Array):
				if item is Array and (item as Array).size() >= 2:
					var cell := Vector2i(int((item as Array)[0]), int((item as Array)[1]))
					if not _is_maze_corridor(cell.x, cell.y):
						_pending_maze_cells.append(cell)
	_show_banner(_locale.t("banner_maze_telegraph"), Color(1.0, 0.78, 0.34))
	_screen_tint_flash = Color(0.68, 0.34, 0.96, 0.28)


func _trigger_imhotep_enrage(boss: Dictionary) -> void:
	boss["enrage_done"] = true
	# Giữ nguyên toàn bộ timer kỹ năng (KHÔNG rút ngắn hay reset khi vào Cuồng Nộ!)
	_screen_tint_flash = Color(0.95, 0.28, 0.24, 0.30)
	_show_banner(_locale.t("banner_imhotep_enrage"), Color(1.0, 0.42, 0.28))
	_spawn_hit_sparks(boss["pos"] as Vector2, Color(1.0, 0.38, 0.24, 1.0), 16, 0.45, 1.4)


func _update_enemy_shots(delta: float) -> void:
	for i in range(_enemy_shots.size() - 1, -1, -1):
		var s: Dictionary = _enemy_shots[i]
		var target_pos: Vector2 = s["target_pos"] as Vector2
		var cur_pos: Vector2 = (s["pos"] as Vector2).move_toward(target_pos, 260.0 * delta)
		s["pos"] = cur_pos
		if cur_pos.distance_to(target_pos) <= 10.0:
			var hit_any: bool = false
			for u in _units:
				if (u["pos"] as Vector2).distance_to(target_pos) <= 34.0:
					u["hp"] = int(u["hp"]) - int(s["dmg"])
					if bool(s["hex"]) and str(u["id"]) != "barricade":
						u["hex_timer"] = maxf(float(u["hex_timer"]), 5.5)
						_add_float_text((u["pos"] as Vector2) + Vector2(0.0, -28.0), "HEX!", Color(0.84, 0.48, 1.0))
					if int(u["hp"]) <= 0:
						_destroy_unit(u, true)
					hit_any = true
					break
			if not hit_any:
				for sg in _spartan_guards:
					if int(sg["hp"]) > 0 and (sg["pos"] as Vector2).distance_to(target_pos) <= 36.0:
						sg["hp"] = int(sg["hp"]) - int(s["dmg"])
						sg["hit_flash"] = 0.20
						if int(sg["hp"]) <= 0:
							_destroy_unit(sg, false)
						break
			_enemy_shots.remove_at(i)


func _update_enemies(delta: float) -> void:
	var breach_limit: float = _breach_x()
	for e in _enemies:
		e["anim_time"] = float(e["anim_time"]) + delta
		if float(e["hurt_flash"]) > 0.0:
			e["hurt_flash"] = maxf(0.0, float(e["hurt_flash"]) - delta)
		if float(e["kb_cd"]) > 0.0:
			e["kb_cd"] = maxf(0.0, float(e["kb_cd"]) - delta)
		if float(e["shred_timer"]) > 0.0:
			e["shred_timer"] = maxf(0.0, float(e["shred_timer"]) - delta)
			if float(e["shred_timer"]) <= 0.0:
				e["shred_bonus"] = 0.0
		if float(e["slow_timer"]) > 0.0:
			e["slow_timer"] = maxf(0.0, float(e["slow_timer"]) - delta)
			if float(e["slow_timer"]) <= 0.0:
				e["slow_mult"] = 1.0
		if float(e["stagger_timer"]) > 0.0:
			e["stagger_timer"] = maxf(0.0, float(e["stagger_timer"]) - delta)
			e["anim_state"] = "hurt"
			continue

		# Vũng đất của Rượu Ủ Đất & Hồ Lô Ngưng Đọng làm tăng thời gian hồi chiêu/tốc ra đòn của địch
		var is_boss_or_mini_st: bool = bool(e["is_boss"]) or bool(e["is_mini_boss"])
		var stasis_cd_mult: float = (_global_stasis_boss_atk_mult if is_boss_or_mini_st else _global_stasis_atk_mult) if _global_stasis_timer > 0.0 else 1.0
		var cd_tick: float = delta / (maxf(1.0, float(e["mud_cd_mult"])) * stasis_cd_mult)

		# Thời gian ân hạn đầu trận của Boss Imhotep: trì hoãn hoàn toàn phép Phong Ấn (Obelisk/Cuộn Giấy) và Dịch Chuyển phá bình!
		var boss_in_seal_grace: bool = false
		if bool(e["is_boss"]) and float(e.get("seal_grace_timer", 0.0)) > 0.0:
			e["seal_grace_timer"] = maxf(0.0, float(e["seal_grace_timer"]) - delta)
			boss_in_seal_grace = float(e["seal_grace_timer"]) > 0.0

		# Phép Dịch Chuyển Phá Bình riêng của Boss Imhotep (chỉ chạy sau khi hết initial_seal_delay!)
		if bool(e["is_boss"]) and not boss_in_seal_grace and _update_imhotep_blink(e, delta):
			continue

		# Tư Tế định kỳ dựng Bão Cát 1 ô triệu hồi quân Ai Cập
		if str(e["id"]) == "tu_te" and float(e.get("summon_timer", 0.0)) > 0.0:
			e["summon_timer"] = float(e["summon_timer"]) - cd_tick
			if float(e["summon_timer"]) <= 0.0:
				var s_cfg: Dictionary = e["cfg"] as Dictionary
				e["summon_timer"] = float(s_cfg.get("summon_interval", 13.0))
				var e_col: int = clampi(_world_to_cell(e["pos"] as Vector2).x, 4, _cols - 1)
				_queue_sandstorm_summon(str(s_cfg.get("summon_unit", "linh_ai_cap")), maxi(4, e_col - 1), int(e["row"]))

		if (bool(e["is_boss"]) and not boss_in_seal_grace) or bool(e["is_mini_boss"]):
			e["skill_timer"] = float(e["skill_timer"]) - cd_tick
			if float(e["skill_timer"]) <= 0.0:
				var sk_cfg: Dictionary = e["cfg"] as Dictionary
				if bool(e["is_boss"]):
					e["skill_timer"] = float(sk_cfg.get("seal_cooldown", sk_cfg.get("skill_interval", 60.0)))
					_cast_imhotep_skill(e)
				else:
					e["skill_timer"] = float(sk_cfg.get("skill_interval", 11.0))
					_cast_miniboss_skill(e)

		# Bộ đếm riêng cho Boss Imhotep: Triệu hồi (45s P1 / 32s P2 / 28s Enrage), Bão Cát & Quét Hành Lang (90s)
		if bool(e["is_boss"]):
			var b_cfg_t: Dictionary = e["cfg"] as Dictionary
			e["boss_summon_timer"] = float(e.get("boss_summon_timer", 24.0)) - cd_tick
			if float(e["boss_summon_timer"]) <= 0.0:
				var base_sum_cd: float = float(b_cfg_t.get("summon_cooldown", b_cfg_t.get("boss_summon_interval", 45.0)))
				var p2_sum_cd: float = float(b_cfg_t.get("boss_summon_interval_phase2", base_sum_cd * float(b_cfg_t.get("summon_cooldown_phase2_mult", 0.72))))
				var enr_sum_cd: float = float(b_cfg_t.get("boss_summon_interval_enrage", 28.0))
				var sum_int: float = enr_sum_cd if bool(e.get("enrage_done", false)) else (p2_sum_cd if bool(e["phase2_done"]) else base_sum_cd)
				e["boss_summon_timer"] = sum_int
				_cast_imhotep_summon_retinue(e)

			e["veil_timer"] = float(e.get("veil_timer", 20.0)) - cd_tick
			if float(e["veil_timer"]) <= 0.0:
				var v_cd: float = float(b_cfg_t.get("sandstorm_veil_cooldown_enrage", 20.0)) if bool(e.get("enrage_done", false)) else (float(b_cfg_t.get("sandstorm_veil_cooldown_phase2", 22.0)) if bool(e["phase2_done"]) else float(b_cfg_t.get("sandstorm_veil_cooldown", 24.0)))
				e["veil_timer"] = v_cd
				_cast_imhotep_sandstorm_veil(e)

			if bool(e["phase2_done"]) or bool(e.get("enrage_done", false)):
				e["sweep_timer"] = float(e.get("sweep_timer", 25.0)) - cd_tick
				if float(e["sweep_timer"]) <= 0.0:
					var base_lw_cd: float = float(b_cfg_t.get("lane_wipe_cooldown", b_cfg_t.get("sweep_cooldown", 90.0)))
					var sw_cd: float = float(b_cfg_t.get("sweep_cooldown_enrage", base_lw_cd)) if bool(e.get("enrage_done", false)) else base_lw_cd
					e["sweep_timer"] = sw_cd
					_cast_imhotep_corridor_sweep(e)

		var target_unit: Dictionary = _find_target_unit_for_enemy(e)
		if not target_unit.is_empty():
			var epos_cur: Vector2 = e["pos"] as Vector2
			var upos_cur: Vector2 = target_unit["pos"] as Vector2
			var dist_to_u: float = epos_cur.distance_to(upos_cur) if _is_maze_stage() else absf(epos_cur.x - upos_cur.x)

			e["anim_state"] = "attack"
			e["atk_timer"] = float(e["atk_timer"]) - cd_tick
			if float(e["atk_timer"]) <= 0.0:
				e["atk_timer"] = float(e["atk_cd"])
				if str(e["id"]) == "zombie_may_ban_da":
					var siege_cfg: Dictionary = e["cfg"] as Dictionary
					_catapult_boulders.append({
						"start_pos": (e["pos"] as Vector2) + Vector2(-24.0, -34.0),
						"target_pos": target_unit["pos"],
						"t": 0.0,
						"flight_time": float(siege_cfg.get("siege_telegraph_time", 1.25)),
						"arc_height": 168.0,
						"dmg": int(e["dmg"]),
						"splash_radius": float(siege_cfg.get("siege_splash_radius", 58.0)),
					})
					if _banner_timer <= 0.0:
						_show_banner(_locale.t("banner_catapult_warn"), Color(1.0, 0.56, 0.28))
				elif float(e["ranged_dist"]) > 0.0 and dist_to_u > float(e["reach_px"]) + 4.0:
					_enemy_shots.append({
						"pos": (e["pos"] as Vector2) + Vector2(-18.0, -10.0),
						"target_pos": target_unit["pos"],
						"dmg": int(e["dmg"]),
						"hex": bool(e["inflicts_hex"]),
						"color": Color(0.76, 0.42, 1.0) if bool(e["inflicts_hex"]) else Color(1.0, 0.82, 0.36),
					})
				else:
					var dmg_dealt_u: int = int(e["dmg"])
					target_unit["hp"] = int(target_unit["hp"]) - dmg_dealt_u
					var is_guard_tgt: bool = bool(target_unit.get("is_gate_guard", false))
					if is_guard_tgt:
						target_unit["hit_flash"] = 0.20
						_add_float_text((target_unit["pos"] as Vector2) + Vector2(-6.0, -34.0), "-%d" % dmg_dealt_u, Color(1.0, 0.48, 0.36))
					elif bool(e["inflicts_hex"]) and str(target_unit["id"]) != "barricade":
						target_unit["hex_timer"] = maxf(float(target_unit["hex_timer"]), 5.0)
					if int(target_unit["hp"]) <= 0:
						_destroy_unit(target_unit, not is_guard_tgt)
		else:
			e["anim_state"] = "walk"
			if bool((e["cfg"] as Dictionary).get("no_walk_flash", false)):
				e["hurt_flash"] = 0.0
			var combined_slow: float = minf(minf(float(e["slow_mult"]), float(e["mud_slow_mult"])), float(e.get("broken_slow_mult", 1.0)))
			if _global_stasis_timer > 0.0:
				var stasis_spd: float = _global_stasis_boss_slow_mult if is_boss_or_mini_st else _global_stasis_slow_mult
				combined_slow = minf(combined_slow, stasis_spd)
			var move_spd: float = float(e["speed"]) * combined_slow
			var cur_pos: Vector2 = e["pos"] as Vector2
			var new_pos: Vector2 = cur_pos
			if _is_maze_stage():
				var m_path: Array = e.get("maze_path", []) as Array
				var wp_idx: int = int(e.get("maze_wp_idx", 0))
				if wp_idx < m_path.size():
					var wp_cell: Vector2i = m_path[wp_idx] as Vector2i
					var wp_world: Vector2 = _cell_center(wp_cell.x, wp_cell.y)
					new_pos = cur_pos.move_toward(wp_world, move_spd * delta)
					if new_pos.distance_to(wp_world) <= 3.0:
						e["maze_wp_idx"] = wp_idx + 1
				else:
					new_pos = cur_pos - Vector2(move_spd * delta, 0.0)
				if bool(e["is_boss"]) and _is_boss_anchored(e) and float(e["hold_x"]) > 0.0 and new_pos.x < float(e["hold_x"]):
					new_pos = cur_pos
				e["pos"] = new_pos
				e["row"] = clampi(_world_to_cell_clamped(new_pos).y, 0, _rows - 1)
			else:
				new_pos = cur_pos - Vector2(move_spd * delta, 0.0)
				if bool(e["is_boss"]) and _is_boss_anchored(e) and float(e["hold_x"]) > 0.0 and new_pos.x < float(e["hold_x"]):
					new_pos.x = float(e["hold_x"])
				e["pos"] = new_pos
			if new_pos.x <= breach_limit:
				_end_stage(false)
				return


func _is_boss_anchored(boss: Dictionary) -> bool:
	if not bool(boss.get("is_boss", false)):
		return false
	# Imhotep tọa trấn điều binh tại bệ chỉ huy đầu bản đồ xuyên suốt trận (chỉ rời đi ngắn khi dùng phép Dịch Chuyển 60s!)
	if bool(boss.get("stationary_commander", false)):
		return true
	if bool(boss.get("phase2_done", false)):
		return false
	var cfg: Dictionary = boss["cfg"] as Dictionary
	var anchor_w: int = int(_stage_cfg.get("boss_anchor_waves", cfg.get("anchor_waves", 3)))
	return (_wave_idx + 1) <= anchor_w


func _update_imhotep_blink(boss: Dictionary, delta: float) -> bool:
	var cfg: Dictionary = boss["cfg"] as Dictionary
	var b_state: String = str(boss.get("blink_state", "none"))
	var base_cd: float = float(cfg.get("blink_destroy_cooldown_phase2", 90.0)) if bool(boss["phase2_done"]) else float(cfg.get("blink_destroy_cooldown", 90.0))
	var unlock_wave: int = int(cfg.get("blink_unlock_wave", 2))

	if b_state == "none":
		# Không đếm hoặc kích hoạt Dịch Chuyển Phá Bình khi còn trong giai đoạn ân hạn mở màn (initial_seal_delay)
		if float(boss.get("seal_grace_timer", 0.0)) > 0.0:
			return false
		# Chỉ đếm lùi khi trận đang chạy (không pause); khóa lần dùng đầu ở giai đoạn mở màn để người chơi dựng kinh tế
		boss["blink_cd"] = float(boss.get("blink_cd", base_cd)) - delta
		if float(boss["blink_cd"]) > 0.0 or (_wave_idx + 1) < unlock_wave:
			return false
		# Tìm một bình rượu hợp lệ trên sân (không phá chốt chặn Sparta); nếu không còn bình thì chờ ngắn
		var jars: Array[Dictionary] = []
		for u in _units:
			if str(u["id"]) != "barricade":
				jars.append(u)
		if jars.is_empty():
			boss["blink_cd"] = 6.0
			return false
		# Ưu tiên nhắm bình kinh tế / hỏa lực cấp cao hoặc đã pha chế thay vì ngẫu nhiên toàn bộ!
		var target_u: Dictionary = jars[0]
		var best_j_score: float = -999.0
		for ju in jars:
			var jid: String = str(ju["id"])
			var jscore: float = float(int(ju.get("level", 1))) * 120.0 + randf_range(0.0, 45.0)
			if str(ju.get("fusion_id", "")) != "":
				jscore += 130.0
			if jid == "pomegranate_frankincense_brew" or jid == "nile_date_ale":
				jscore += 75.0
			if jscore > best_j_score:
				best_j_score = jscore
				target_u = ju
		boss["blink_state"] = "telegraph"
		boss["blink_timer"] = float(cfg.get("blink_telegraph_duration", 1.35))
		boss["blink_origin"] = boss["pos"]
		boss["blink_target_pos"] = target_u["pos"]
		boss["blink_target_cell"] = Vector2i(int(target_u["col"]), int(target_u["row"]))
		boss["anim_state"] = "attack"
		if bool(boss["phase2_done"]):
			_show_banner(_locale.t("banner_imhotep_blink_p2"), Color(1.0, 0.44, 0.88))
		else:
			_show_banner(_locale.t("banner_imhotep_blink"), Color(0.92, 0.52, 1.0))
		_spawn_hit_sparks(boss["pos"] as Vector2, Color(0.84, 0.44, 1.0, 1.0), 8, 0.35, 1.0)
		return true

	if b_state == "telegraph":
		boss["blink_timer"] = float(boss["blink_timer"]) - delta
		boss["anim_state"] = "attack"
		if float(boss["blink_timer"]) <= 0.0:
			# Dịch chuyển tức thời tới bình mục tiêu và giáng đòn phá bình!
			var tgt_pos: Vector2 = boss["blink_target_pos"] as Vector2
			var tgt_cell: Vector2i = boss["blink_target_cell"] as Vector2i
			boss["pos"] = tgt_pos + Vector2(28.0, 0.0)
			_spawn_hit_sparks(tgt_pos, Color(1.0, 0.44, 0.32, 1.0), 14, 0.40, 1.3)
			var u: Dictionary = _get_unit_at(tgt_cell.x, tgt_cell.y)
			if not u.is_empty():
				var bdmg: int = int(cfg.get("blink_damage", 310))
				u["hp"] = int(u["hp"]) - bdmg
				_add_float_text((u["pos"] as Vector2) + Vector2(0.0, -34.0), "-%d!" % bdmg, Color(1.0, 0.36, 0.42))
				if int(u["hp"]) <= 0:
					_destroy_unit(u, true)
				else:
					u["hex_timer"] = maxf(float(u["hex_timer"]), 5.5)

			# Ở Pha 2 (≤50% HP): kèm sóng chấn động phá/vô hiệu tạm thời 1–2 bình gần nhau & làm choáng/đẩy nhẹ Lính Sparta sát mục tiêu!
			if bool(boss["phase2_done"]):
				var shock_r: float = float(cfg.get("blink_shockwave_radius", 128.0))
				var shock_dmg: int = int(cfg.get("blink_shockwave_damage", 145))
				var shock_hex: float = float(cfg.get("blink_shockwave_hex", 6.5))
				var splash_hits: int = 0
				for u_i in range(_units.size() - 1, -1, -1):
					if splash_hits >= 2:
						break
					var nu: Dictionary = _units[u_i]
					if int(nu["col"]) == tgt_cell.x and int(nu["row"]) == tgt_cell.y:
						continue
					if (nu["pos"] as Vector2).distance_to(tgt_pos) <= shock_r:
						splash_hits += 1
						nu["hp"] = int(nu["hp"]) - shock_dmg
						nu["hex_timer"] = maxf(float(nu["hex_timer"]), shock_hex)
						_add_float_text((nu["pos"] as Vector2) + Vector2(0.0, -28.0), "-%d HEX!" % shock_dmg, Color(0.95, 0.44, 1.0))
						_spawn_hit_sparks(nu["pos"] as Vector2, Color(0.86, 0.42, 1.0, 1.0), 8, 0.32, 1.0)
						if int(nu["hp"]) <= 0:
							_destroy_unit(nu, true)
				# Chấn động Lính Sparta sát mục tiêu nếu blink đánh gần cổng trái
				if tgt_cell.x <= 2:
					var sp_dmg: int = int(cfg.get("blink_sparta_damage", 75))
					for sg in _spartan_guards:
						if int(sg["hp"]) > 0 and absi(int(sg["row"]) - tgt_cell.y) <= 1:
							sg["hp"] = int(sg["hp"]) - sp_dmg
							sg["shield_flash"] = 0.70
							sg["hit_flash"] = 0.45
							_add_float_text((sg["pos"] as Vector2) + Vector2(0.0, -28.0), "-%d!" % sp_dmg, Color(1.0, 0.56, 0.36))
							if int(sg["hp"]) <= 0:
								_destroy_unit(sg, false)
			boss["blink_state"] = "strike"
			boss["blink_timer"] = float(cfg.get("blink_return_delay", 0.48))
		return true

	if b_state == "strike":
		boss["blink_timer"] = float(boss["blink_timer"]) - delta
		boss["anim_state"] = "attack"
		if float(boss["blink_timer"]) <= 0.0:
			# Dịch chuyển quay về vị trí đứng ban đầu, đặt lại cooldown đủ 60 giây!
			var orig_pos: Vector2 = boss["blink_origin"] as Vector2
			boss["pos"] = orig_pos
			_spawn_hit_sparks(orig_pos, Color(0.88, 0.56, 1.0, 1.0), 8, 0.32, 1.0)
			boss["blink_state"] = "none"
			boss["blink_cd"] = base_cd
			boss["blink_target_cell"] = Vector2i(-1, -1)
		return true

	boss["blink_state"] = "none"
	boss["blink_cd"] = base_cd
	return false


func _cast_imhotep_summon_retinue(boss: Dictionary) -> void:
	var cfg: Dictionary = boss["cfg"] as Dictionary
	var is_p2: bool = bool(boss["phase2_done"])
	var is_enraged: bool = bool(boss.get("enrage_done", false))
	var max_sum: int = int(cfg.get("max_active_summons_enrage", 6)) if is_enraged else (int(cfg.get("max_active_summons_phase2", 5)) if is_p2 else int(cfg.get("max_active_summons", 2)))
	var cur_sum: int = _count_active_boss_summons()
	var slots_avail: int = max_sum - cur_sum
	if slots_avail <= 0:
		return
	var anchor_w: int = int(_stage_cfg.get("boss_anchor_waves", cfg.get("anchor_waves", 3)))
	var early_shield_phase: bool = (_wave_idx + 1) <= anchor_w and not is_p2
	var pool_v: Variant = cfg.get("shield_pool", ["linh_giao_ai_cap", "linh_ai_cap"]) if early_shield_phase else (cfg.get("enrage_retinue_pool", ["linh_giao_ai_cap", "ky_binh_ai_cap", "tu_te", "zombie_may_ban_da", "zombie_cuoi_voi", "chien_xa_cung"]) if is_enraged else (cfg.get("phase2_retinue_pool", ["linh_giao_ai_cap", "cung_thu_ai_cap", "tu_te", "zombie_may_ban_da", "zombie_cuoi_voi"]) if is_p2 else cfg.get("retinue_pool", ["linh_giao_ai_cap", "cung_thu_ai_cap", "tu_te", "zombie_may_ban_da"])))
	if not (pool_v is Array) or (pool_v as Array).is_empty():
		return
	var pool: Array = pool_v as Array
	var b_cell: Vector2i = _world_to_cell_clamped(boss["pos"] as Vector2)
	var front_col: int = clampi(b_cell.x - 1, 5, 7)
	var want_count: int = int(cfg.get("boss_summon_count_enrage", 2)) if is_enraged else (int(cfg.get("boss_summon_count_phase2", 2)) if is_p2 else int(cfg.get("boss_summon_count_phase1", 1)))
	var spawn_rows: Array[int] = []
	if want_count <= 1:
		var r_pick: int = clampi(b_cell.y + (-1 if randf() < 0.5 else 1), 0, _rows - 1)
		spawn_rows.append(r_pick)
	else:
		spawn_rows.assign([clampi(b_cell.y - 1, 0, _rows - 1), clampi(b_cell.y + 1, 0, _rows - 1)])
		if is_p2 or is_enraged:
			spawn_rows.append(b_cell.y)
			if is_enraged:
				spawn_rows.append(0 if randf() < 0.5 else (_rows - 1))
	var to_spawn: int = mini(mini(slots_avail, want_count), spawn_rows.size())
	var stagger_sec: float = float(cfg.get("boss_summon_stagger_sec", 1.15))
	var spawned_catapult: bool = false
	var spawned_elephant: bool = false
	for idx_s in range(to_spawn):
		var pick: String = str(pool[randi() % pool.size()])
		if pick == "zombie_may_ban_da" and spawned_catapult:
			pick = "cung_thu_ai_cap"
		elif pick == "zombie_cuoi_voi" and spawned_elephant:
			pick = "linh_giao_ai_cap"
		if pick == "zombie_may_ban_da":
			spawned_catapult = true
		elif pick == "zombie_cuoi_voi":
			spawned_elephant = true
		_queue_sandstorm_summon(pick, front_col, spawn_rows[idx_s], true, float(idx_s) * stagger_sec)
	_show_banner(_locale.t("banner_retinue"), Color(1.0, 0.78, 0.34))


func _cast_imhotep_sandstorm_veil(boss: Dictionary) -> void:
	var cfg: Dictionary = boss["cfg"] as Dictionary
	var is_p2: bool = bool(boss["phase2_done"])
	var max_veils: int = int(cfg.get("sandstorm_veil_max_active", 3))
	if _sandstorm_veils.size() >= max_veils:
		return
	var want_count: int = int(cfg.get("sandstorm_veil_count_phase2", 2)) if is_p2 else 1
	var count_to_spawn: int = mini(want_count, max_veils - _sandstorm_veils.size())
	var rad: float = float(cfg.get("sandstorm_veil_radius_phase2", 132.0)) if is_p2 else float(cfg.get("sandstorm_veil_radius", 118.0))
	var row_choices: Array[int] = []
	if count_to_spawn >= 2:
		row_choices.assign([1, 3])
	else:
		row_choices.assign([randi_range(1, 3)])
	for vi in range(count_to_spawn):
		var r_pick: int = row_choices[vi % row_choices.size()]
		var c_pick: int = randi_range(3, 6) if is_p2 else randi_range(4, 6)
		var target_c := Vector2i(c_pick, r_pick)
		if _is_maze_stage():
			target_c = _find_nearest_corridor_cell(target_c)
		var vpos: Vector2 = _cell_center(target_c.x, target_c.y)
		_sandstorm_veils.append({
			"pos": vpos,
			"row": target_c.y,
			"telegraph": float(cfg.get("sandstorm_veil_telegraph", 1.00)),
			"max_telegraph": float(cfg.get("sandstorm_veil_telegraph", 1.00)),
			"timer": float(cfg.get("sandstorm_veil_duration", 7.0)),
			"max_timer": float(cfg.get("sandstorm_veil_duration", 7.0)),
			"radius": rad,
			"destroy_chance": float(cfg.get("sandstorm_veil_destroy_chance", 0.60)),
			"jar_slow_mult": float(cfg.get("sandstorm_veil_jar_slow_mult", 0.55)),
		})
	_screen_tint_flash = Color(0.92, 0.68, 0.28, 0.18)
	_show_banner(_locale.t("banner_imhotep_sandstorm_veil"), Color(1.0, 0.74, 0.28))
	_sync_hud()


func _cast_imhotep_corridor_sweep(boss: Dictionary) -> void:
	var cfg: Dictionary = boss["cfg"] as Dictionary
	# Chọn hàng có nhiều bình rượu của người chơi nhất để tạo áp lực chiến thuật rõ rệt!
	var best_row: int = randi_range(0, _rows - 1)
	var best_cnt: int = -1
	for r in range(_rows):
		var c_row: int = 0
		for u in _units:
			if int(u["row"]) == r:
				c_row += 1
		if c_row > best_cnt or (c_row == best_cnt and randf() < 0.45):
			best_cnt = c_row
			best_row = r
	var tele: float = float(cfg.get("sweep_telegraph", 1.85))
	_corridor_sweeps.append({
		"row": best_row,
		"telegraph": tele,
		"max_telegraph": tele,
		"beam_timer": 0.0,
		"beam_max": 0.55,
		"fired": false,
		"jar_dmg": int(cfg.get("sweep_jar_damage", 155)),
		"hits_sparta": bool(cfg.get("sweep_hits_sparta", false)),
		"sparta_dmg": int(cfg.get("sweep_sparta_damage", 0)),
	})
	_show_banner(_locale.t("banner_imhotep_sweep", {"row": best_row + 1}), Color(1.0, 0.42, 0.52))


func _update_corridor_sweeps(delta: float) -> void:
	for i in range(_corridor_sweeps.size() - 1, -1, -1):
		var sw: Dictionary = _corridor_sweeps[i]
		if not bool(sw["fired"]):
			# Khi Bình Ngưng Đọng đang kích hoạt: đòn quét tụ lực chậm đi 2.2x và giảm 50% sát thương!
			var tick_scale: float = 0.45 if _global_stasis_timer > 0.0 else 1.0
			sw["telegraph"] = float(sw["telegraph"]) - delta * tick_scale
			if float(sw["telegraph"]) <= 0.0:
				sw["fired"] = true
				sw["beam_timer"] = float(sw["beam_max"])
				var target_r: int = int(sw["row"])
				var mitigated: bool = _global_stasis_timer > 0.0
				var dmg_mult: float = 0.50 if mitigated else 1.0
				var j_dmg: int = maxi(1, int(round(float(sw["jar_dmg"]) * dmg_mult)))
				var hits_sparta: bool = bool(sw.get("hits_sparta", false))
				var s_dmg: int = int(round(float(sw.get("sparta_dmg", 0)) * dmg_mult)) if hits_sparta else 0
				var row_y: float = _cell_center(0, target_r).y
				if mitigated:
					_add_float_text(Vector2(640.0, row_y - 22.0), _locale.t("toast_stasis_mitigated"), Color(0.54, 0.94, 1.0))
				for u_i in range(_units.size() - 1, -1, -1):
					var u: Dictionary = _units[u_i]
					if int(u["row"]) == target_r:
						u["hp"] = int(u["hp"]) - j_dmg
						u["hex_timer"] = maxf(float(u["hex_timer"]), 4.0)
						_add_float_text((u["pos"] as Vector2) + Vector2(0.0, -26.0), "-%d!" % j_dmg, Color(1.0, 0.36, 0.50))
						_spawn_hit_sparks(u["pos"] as Vector2, Color(0.95, 0.36, 0.72, 1.0), 8, 0.32, 1.0)
						if int(u["hp"]) <= 0:
							_destroy_unit(u, true)
				if hits_sparta and s_dmg > 0 and target_r >= 0 and target_r < _spartan_guards.size():
					var sg: Dictionary = _spartan_guards[target_r]
					if int(sg["hp"]) > 0 and str(sg["state"]) != "fallen":
						sg["hp"] = int(sg["hp"]) - s_dmg
						sg["shield_flash"] = 0.65
						sg["hit_flash"] = 0.40
						_add_float_text((sg["pos"] as Vector2) + Vector2(0.0, -26.0), "-%d!" % s_dmg, Color(1.0, 0.48, 0.42))
						if int(sg["hp"]) <= 0:
							_destroy_unit(sg, false)
				_screen_tint_flash = Color(0.86, 0.24, 0.48, 0.20)
		else:
			sw["beam_timer"] = float(sw["beam_timer"]) - delta
			if float(sw["beam_timer"]) <= 0.0:
				_corridor_sweeps.remove_at(i)


func _cast_imhotep_skill(boss: Dictionary) -> void:
	var raw_cycle: int = int(boss["skill_cycle"])
	boss["skill_cycle"] = raw_cycle + 1
	var cfg: Dictionary = boss["cfg"] as Dictionary
	var action: String = "obelisk" if (raw_cycle % 2 == 0) else "scroll"

	if action == "obelisk":
		var ob_cell := Vector2i(clampi(randi_range(5, 7), 0, _cols - 1), clampi(randi_range(1, 3), 0, _rows - 1))
		if _is_maze_stage():
			ob_cell = _find_nearest_corridor_cell(ob_cell)
		var ob_pos: Vector2 = _cell_center(ob_cell.x, ob_cell.y)
		_obelisk = {
			"pos": ob_pos,
			"hp": int(cfg.get("obelisk_hp", 560)),
			"max_hp": int(cfg.get("obelisk_hp", 560)),
			"timer": float(cfg.get("obelisk_seal_duration", 14.0)),
			"seal_mult": float(cfg.get("obelisk_seal_mult", _stage_cfg.get("boss_seal_mult", 0.64))),
			"fire_slow_mult": float(cfg.get("obelisk_fire_slow_mult", 0.68)),
		}
		_boss_seal_mult = float(_obelisk["seal_mult"])
		_show_banner(_locale.t("banner_obelisk"), Color(0.96, 0.42, 0.78))
		_spawn_hit_sparks(ob_pos, Color(0.92, 0.34, 0.74, 1.0), 10, 0.36, 1.15)
		_sync_hud()
	else:
		_show_banner(_locale.t("banner_scroll"), Color(0.84, 0.56, 1.0))
		_screen_tint_flash = Color(0.58, 0.28, 0.82, 0.24)
		var jars: Array[Dictionary] = []
		for u in _units:
			if str(u["id"]) != "barricade":
				jars.append(u)
		var count: int = mini(2, jars.size())
		for k in range(count):
			var target_u: Dictionary = jars[randi() % jars.size()]
			target_u["hex_timer"] = 7.0
			_add_float_text((target_u["pos"] as Vector2) + Vector2(0.0, -32.0), "SCROLL HEX!", Color(0.86, 0.48, 1.0))


func _cast_miniboss_skill(mb: Dictionary) -> void:
	var stype: String = str((mb["cfg"] as Dictionary).get("skill_type", ""))
	if stype == "sandstorm_summon" or stype == "plague_hex":
		var mb_col: int = clampi(_world_to_cell(mb["pos"] as Vector2).x, 5, _cols - 1)
		var summon_id: String = str((mb["cfg"] as Dictionary).get("summon_unit", "linh_giao_ai_cap"))
		_queue_sandstorm_summon(summon_id, maxi(4, mb_col - 1), clampi(int(mb["row"]) + (1 if randf() < 0.5 else -1), 0, _rows - 1))
		if not _units.is_empty():
			var target_u: Dictionary = _units[randi() % _units.size()]
			if str(target_u["id"]) != "barricade":
				target_u["hex_timer"] = 5.5
				_add_float_text((target_u["pos"] as Vector2) + Vector2(0.0, -30.0), "HEX!", Color(0.82, 0.48, 1.0))
	elif stype == "stone_quake":
		_pulses.append({"pos": mb["pos"], "radius": 20.0, "max_radius": 135.0, "alpha": 0.85, "color": Color(0.92, 0.72, 0.34, 1.0)})
		for u in _units:
			if (u["pos"] as Vector2).distance_to(mb["pos"] as Vector2) <= 135.0:
				u["hp"] = int(u["hp"]) - 22
				if int(u["hp"]) <= 0:
					_destroy_unit(u, true)
					break
	elif stype == "rally_summon":
		_queue_sandstorm_summon("linh_giao_ai_cap", randi_range(6, _cols - 1), clampi(int(mb["row"]) + (1 if randf() < 0.5 else -1), 0, _rows - 1))


func _find_target_unit_for_enemy(e: Dictionary) -> Dictionary:
	var row: int = int(e["row"])
	var epos: Vector2 = e["pos"] as Vector2
	var ex: float = epos.x
	var reach_px: float = float(e["reach_px"])
	var ranged_dist: float = float(e["ranged_dist"])
	var max_dist: float = maxf(reach_px, ranged_dist)
	var best_u: Dictionary = {}
	var best_dx: float = 99999.0

	# Zombie Máy Bắn Đá ưu tiên nhắm các bình rượu / công trình trong tầm công thành (kể cả hàng kề nếu hàng mình trống!)
	if str(e["id"]) == "zombie_may_ban_da":
		var best_score: float = -99999.0
		for u in _units:
			var dx: float = ex - (u["pos"] as Vector2).x
			if dx < 20.0 or dx > max_dist:
				continue
			var row_diff: int = absi(int(u["row"]) - row)
			if row_diff > 1:
				continue
			var is_jar: bool = str(u["id"]) != "barricade"
			var score: float = (300.0 if is_jar else 80.0) - float(row_diff) * 140.0 + (dx * 0.15)
			if score > best_score:
				best_score = score
				best_u = u
		return best_u

	if _is_maze_stage():
		for u in _units:
			var upos: Vector2 = u["pos"] as Vector2
			var dist: float = epos.distance_to(upos)
			var in_melee: bool = dist <= reach_px + 4.0
			var in_ranged: bool = ranged_dist > 0.0 and dist <= ranged_dist and upos.x <= ex + 28.0
			if (in_melee or in_ranged) and dist < best_dx:
				best_dx = dist
				best_u = u
	else:
		for u in _units:
			if int(u["row"]) != row:
				continue
			var dx: float = ex - (u["pos"] as Vector2).x
			if dx >= 6.0 and dx <= max_dist and dx < best_dx:
				best_dx = dx
				best_u = u

	# Nếu phía trước không còn bình chắn, kiểm tra Lính Sparta trấn thủ trước cửa nhà của hàng đó!
	if row >= 0 and row < _spartan_guards.size():
		var sg: Dictionary = _spartan_guards[row]
		if int(sg["hp"]) > 0 and str(sg["state"]) != "fallen":
			var sg_pos: Vector2 = sg["pos"] as Vector2
			var s_dx: float = ex - sg_pos.x
			var s_ok_y: bool = (not _is_maze_stage()) or absf(epos.y - sg_pos.y) <= _cell_size.y * 0.65
			if s_ok_y and s_dx >= -20.0 and s_dx <= max_dist + 12.0 and absf(s_dx) < best_dx:
				best_u = sg

	return best_u


func _update_vfx(delta: float) -> void:
	for i in range(_dying_enemies.size() - 1, -1, -1):
		_dying_enemies[i]["timer"] = float(_dying_enemies[i]["timer"]) - delta
		if float(_dying_enemies[i]["timer"]) <= 0.0:
			_dying_enemies.remove_at(i)
	for i in range(_pulses.size() - 1, -1, -1):
		var p: Dictionary = _pulses[i]
		p["radius"] = float(p["radius"]) + (float(p["max_radius"]) - float(p["radius"])) * minf(1.0, delta * 5.8)
		p["alpha"] = float(p["alpha"]) - delta * 2.1
		if float(p["alpha"]) <= 0.02:
			_pulses.remove_at(i)
	for i in range(_hit_sparks.size() - 1, -1, -1):
		var spk: Dictionary = _hit_sparks[i]
		var sv: Vector2 = (spk["vel"] as Vector2) + Vector2(0.0, 260.0 * delta)
		spk["vel"] = sv
		spk["pos"] = (spk["pos"] as Vector2) + sv * delta
		spk["life"] = float(spk["life"]) - delta
		if float(spk["life"]) <= 0.0:
			_hit_sparks.remove_at(i)
	for i in range(_float_texts.size() - 1, -1, -1):
		var ft: Dictionary = _float_texts[i]
		ft["pos"] = (ft["pos"] as Vector2) + Vector2(0.0, -34.0 * delta)
		ft["life"] = float(ft["life"]) - delta
		if float(ft["life"]) <= 0.0:
			_float_texts.remove_at(i)
	for i in range(_malt_bursts.size() - 1, -1, -1):
		var mb: Dictionary = _malt_bursts[i]
		var vel: Vector2 = (mb["vel"] as Vector2) + Vector2(0.0, 320.0 * delta)
		mb["vel"] = vel
		mb["pos"] = (mb["pos"] as Vector2) + vel * delta
		mb["life"] = float(mb["life"]) - delta
		if float(mb["life"]) <= 0.0:
			_malt_bursts.remove_at(i)
	for i in range(_malt_impacts.size() - 1, -1, -1):
		_malt_impacts[i]["timer"] = float(_malt_impacts[i]["timer"]) - delta
		if float(_malt_impacts[i]["timer"]) <= 0.0:
			_malt_impacts.remove_at(i)
	for i in range(_stasis_casts.size() - 1, -1, -1):
		_stasis_casts[i]["timer"] = float(_stasis_casts[i]["timer"]) - delta
		if float(_stasis_casts[i]["timer"]) <= 0.0:
			_stasis_casts.remove_at(i)


func _add_float_text(world_pos: Vector2, text: String, col: Color) -> void:
	_float_texts.append({"pos": world_pos, "text": text, "color": col, "life": 1.1})


func _show_banner(msg: String, tint: Color) -> void:
	banner_label.text = msg
	banner_label.modulate = tint
	banner_label.visible = true
	_banner_timer = 2.8


func _check_victory() -> void:
	if _game_ended:
		return
	var pending_summons: bool = false
	for ss in _sandstorm_summons:
		if not bool(ss.get("spawned", false)):
			pending_summons = true
			break
	if _spawn_queue.is_empty() and _pending_miniboss_warn.is_empty() and not pending_summons and _wave_idx + 1 >= _waves.size() and _enemies.is_empty() and _defeated_enemies >= _total_enemies:
		_end_stage(true)


func _end_stage(victory: bool) -> void:
	_game_ended = true
	if victory:
		Ch3Progress.mark_stage_completed(_current_stage_num)
	_close_inspector()
	_close_volume_popover()
	pause_overlay.visible = false
	end_overlay.visible = true
	_sync_pause_state()
	var has_next: bool = victory and _current_stage_num < _registry.get_stage_count()
	btn_end_next.visible = has_next
	if victory and not has_next:
		end_title_label.text = _locale.t("win_ch3_title")
		end_desc_label.text = _locale.t("win_ch3_desc")
		end_title_label.modulate = Color(1.0, 0.88, 0.36, 1.0)
	elif victory:
		end_title_label.text = _locale.t("win_title")
		end_desc_label.text = _locale.t("win_desc", {"lvl": _current_stage_num})
		end_title_label.modulate = Color(1.0, 0.88, 0.36, 1.0)
	else:
		end_title_label.text = _locale.t("lose_title")
		end_desc_label.text = _locale.t("lose_desc")
		end_title_label.modulate = Color(0.98, 0.36, 0.32, 1.0)


func _sync_hud() -> void:
	lbl_currency.text = "%d" % _currency
	var cur_w: int = clampi(_wave_idx + 1, 1, maxi(1, _waves.size()))
	var range_mult: float = Ch3CombatMath.get_range_multiplier(_stage_cfg, _active_weather, _boss_seal_mult)
	var range_pct: int = int(round(range_mult * 100.0))
	lbl_wave_info.text = "%s • %d/%d • %s" % [
		_locale.t("wave_label", {"cur": cur_w, "tot": maxi(1, _waves.size())}),
		_defeated_enemies,
		_total_enemies,
		_locale.t("range_hud", {"pct": range_pct}),
	]

	var w_type: String = str(_active_weather.get("type", "clear"))
	var badge_parts: Array[String] = []
	if _global_stasis_timer > 0.0:
		badge_parts.append("⏳ %s %.1fs" % [_locale.t("stasis_tag"), _global_stasis_timer])
	if not _sandstorm_veils.is_empty():
		var best_vt: float = 0.0
		for v in _sandstorm_veils:
			best_vt = maxf(best_vt, float(v["timer"]) + float(v["telegraph"]))
		if best_vt > 0.0:
			badge_parts.append(_locale.t("veil_active_badge", {"sec": "%.1f" % best_vt}))
	if not _obelisk.is_empty():
		badge_parts.append(_locale.t("seal_active_badge"))
	if w_type == "sandstorm":
		badge_parts.append(_locale.t("weather_sandstorm"))
	elif w_type == "wind":
		badge_parts.append(_locale.t("weather_wind"))
	elif float(_stage_cfg.get("stage_maze_mult", 1.0)) < 0.99:
		badge_parts.append(_locale.t("maze_badge", {"pct": int(round(float(_stage_cfg.get("stage_maze_mult", 1.0)) * 100.0))}))
	else:
		badge_parts.append(_locale.t("weather_clear"))
	lbl_weather_badge.text = " | ".join(badge_parts)
	lbl_weather_badge.modulate = Color(0.56, 0.92, 1.0, 1.0) if _global_stasis_timer > 0.0 else Ch3CombatMath.get_range_ring_color(range_mult, not _obelisk.is_empty())

	if btn_shovel != null:
		btn_shovel.modulate = Color(1.38, 0.88, 0.42, 1.0) if _shovel_mode else Color.WHITE

	for bev_id in _card_buttons.keys():
		var btn: Button = _card_buttons[bev_id] as Button
		var bcfg_s: Dictionary = _registry.get_beverage(bev_id)
		var cost: int = int(bcfg_s.get("cost", 50))
		var max_p_s: int = int(bcfg_s.get("max_placed", 0))
		var at_cap: bool = max_p_s > 0 and _count_placed_units_of_id(bev_id) >= max_p_s
		var rem: float = float(_cooldowns.get(bev_id, 0.0))
		var on_cd: bool = rem > 0.0
		btn.disabled = on_cd
		if on_cd:
			btn.text = "%s\n%.1fs" % [_locale.t("beverages.%s.short" % bev_id), rem]
			btn.modulate = Color(0.65, 0.65, 0.65, 0.85)
		elif at_cap:
			btn.text = "%s\nMAX %d" % [_locale.t("beverages.%s.short" % bev_id), max_p_s]
			btn.modulate = Color(0.58, 0.72, 0.78, 0.78)
		else:
			btn.text = "%s\n%d" % [_locale.t("beverages.%s.short" % bev_id), cost]
			if _selected_bev == bev_id:
				btn.modulate = Color(1.32, 1.22, 0.68, 1.0)
			elif _currency >= cost:
				btn.modulate = Color.WHITE
			else:
				btn.modulate = Color(0.56, 0.56, 0.56, 0.78)


# ==============================================================================
# VẼ SÂN ĐẤU, LƯỚI ĐỒNG BỘ, VŨNG ĐẤT, TOKEN CHÀ LÀ, BÌNH & QUÂN ĐỊCH TỶ LỆ CHUẨN
# ==============================================================================

func _draw() -> void:
	if _bg_texture != null:
		draw_texture_rect(_bg_texture, Rect2(Vector2.ZERO, Vector2(1280.0, 720.0)), false)
	else:
		draw_rect(Rect2(0.0, 0.0, 1280.0, 720.0), Color(0.45, 0.34, 0.22, 1.0))

	# 1. Lưới 5x9 đồng bộ tuyệt đối từ _cell_rect(c, r)
	# Trên màn Mê Cung (Màn 7-9): ẨN hoàn toàn lớp ô vẽ sẵn để lộ trọn kiến trúc maze_1 / maze_2,
	# chỉ hiện viền mảnh mờ tinh tế khi người chơi đang chọn thẻ để đặt hoặc hover chuột!
	var is_maze: bool = _is_maze_stage()
	for r in range(_rows):
		for c in range(_cols):
			var rect: Rect2 = _cell_rect(c, r)
			var is_river: bool = _is_river_cell(c, r)
			var is_stone_bridge: bool = _is_stepping_stone_cell(c, r)

			if not is_maze:
				if is_river:
					draw_rect(rect, Color(0.22, 0.64, 0.88, 0.14), true)
					if is_stone_bridge:
						var bcol: Color = Color(1.0, 0.88, 0.42, 0.74) if (_selected_bev == "binh_ruou_vo" or _selected_bev == "ruou_u_dat") else Color(0.86, 0.76, 0.52, 0.28)
						draw_rect(rect.grow(-6.0), bcol, false, 1.8)
				else:
					var checker: Color = Color(0.95, 0.84, 0.52, 0.08) if ((r + c) % 2 == 0) else Color(0.18, 0.12, 0.06, 0.08)
					draw_rect(rect, checker, true)
					draw_rect(rect, Color(0.95, 0.84, 0.52, 0.18), false, 1.0)
			else:
				# Telegraph chuyển pha mê cung của Imhotep (viền mảnh phát sáng nhẹ, không phủ đặc hộp!)
				if _maze_shift_telegraph_timer > 0.0 and _pending_maze_cells.has(Vector2i(c, r)):
					var pulse_a: float = 0.22 + 0.30 * absf(sin(_time_acc * 7.0))
					draw_rect(rect.grow(-4.0), Color(1.0, 0.84, 0.36, pulse_a), false, 1.8)

				# Khi đang cầm thẻ đặt trên màn mê cung: chỉ vẽ viền mảnh tinh tế trên các ô hợp lệ
				if _selected_bev != "" and not _is_spice_card(_selected_bev):
					var ex_m: Dictionary = _get_unit_at(c, r)
					var valid_slot: bool = (
						(_selected_bev == "binh_ruou_vo" or _selected_bev == "ruou_ngung_dong" or (ex_m.is_empty() and not _has_earth_mine_at(c, r)))
						and _can_place_card_on_cell(_selected_bev, c, r)
					)
					if valid_slot:
						var is_trap_card: bool = (_selected_bev == "ruou_u_dat" or _selected_bev == "binh_ruou_vo")
						var border_col: Color = Color(0.45, 0.92, 1.0, 0.36) if _selected_bev == "ruou_ngung_dong" else (Color(1.0, 0.84, 0.38, 0.38) if is_trap_card else Color(0.56, 0.96, 0.68, 0.36))
						draw_rect(rect.grow(-3.0), border_col, false, 1.4)
				elif _selected_bev == "" and _hover_cell == Vector2i(c, r):
					# Không cầm thẻ: chỉ hiện viền siêu mảnh khi rê chuột lên ô có bình hoặc ô bệ
					if _has_unit_at(c, r) or _is_maze_buildable(c, r):
						draw_rect(rect.grow(-3.0), Color(1.0, 0.92, 0.62, 0.24), false, 1.2)

			if _is_spice_card(_selected_bev):
				var sp_u: Dictionary = _get_unit_at(c, r)
				if _can_apply_spice_card_to_unit(_selected_bev, sp_u):
					var fp_s: float = 0.5 + 0.5 * sin(_time_acc * 6.5)
					var scol: Color = Color(0.42, 0.96, 0.88) if _selected_bev == "que_hoi" else Color(1.0, 0.66, 0.28)
					draw_rect(rect.grow(-3.0), Color(scol.r, scol.g, scol.b, 0.14 + 0.10 * fp_s), true)
					draw_rect(rect.grow(-3.0), Color(scol.r, scol.g, scol.b, 0.88), false, 2.0)
			elif _selected_bev != "" and _selected_bev != "barricade" and _selected_bev != "ruou_u_dat" and _selected_bev != "binh_ruou_vo" and _craft_cooldown_timer <= 0.0:
				var ex_u: Dictionary = _get_unit_at(c, r)
				if not ex_u.is_empty() and str(ex_u.get("fusion_id", "")) == "" and not _registry.find_fusion_recipe(str(ex_u["id"]), _selected_bev).is_empty():
					var fp: float = 0.5 + 0.5 * sin(_time_acc * 6.5)
					draw_rect(rect.grow(-3.0), Color(0.38, 0.96, 0.92, 0.14 + 0.10 * fp), true)
					draw_rect(rect.grow(-3.0), Color(0.46, 1.0, 0.96, 0.88), false, 2.0)

			if _selected_bev != "" and _hover_cell == Vector2i(c, r):
				var existing_u: Dictionary = _get_unit_at(c, r)
				var h_fill_a: float = 0.14 if is_maze else 0.30
				if _is_spice_card(_selected_bev):
					if _can_apply_spice_card_to_unit(_selected_bev, existing_u):
						draw_rect(rect.grow(-2.0), Color(0.42, 0.98, 0.86, h_fill_a), true)
						draw_rect(rect.grow(-2.0), Color(0.42, 0.98, 0.86, 0.85), false, 2.0)
					else:
						draw_rect(rect.grow(-2.0), Color(0.96, 0.28, 0.28, h_fill_a), true)
						draw_rect(rect.grow(-2.0), Color(0.96, 0.34, 0.34, 0.80), false, 1.8)
				else:
					var can_craft: bool = (
						_craft_cooldown_timer <= 0.0
						and not existing_u.is_empty()
						and str(existing_u.get("fusion_id", "")) == ""
						and _selected_bev != "barricade"
						and _selected_bev != "ruou_u_dat"
						and _selected_bev != "binh_ruou_vo"
						and not _registry.find_fusion_recipe(str(existing_u["id"]), _selected_bev).is_empty()
					)
					var can_place: bool = (
						(_selected_bev == "binh_ruou_vo" or _selected_bev == "ruou_ngung_dong" or (existing_u.is_empty() and not _has_earth_mine_at(c, r)))
						and _can_place_card_on_cell(_selected_bev, c, r)
					)
					if can_craft:
						draw_rect(rect.grow(-2.0), Color(0.36, 0.98, 0.94, h_fill_a), true)
						draw_rect(rect.grow(-2.0), Color(0.46, 1.0, 0.96, 0.90), false, 2.0)
					elif can_place:
						draw_rect(rect.grow(-2.0), Color(0.42, 0.95, 0.56, h_fill_a), true)
						draw_rect(rect.grow(-2.0), Color(0.52, 0.98, 0.66, 0.88), false, 2.0)
					else:
						draw_rect(rect.grow(-2.0), Color(0.96, 0.28, 0.28, h_fill_a), true)
						draw_rect(rect.grow(-2.0), Color(0.98, 0.36, 0.36, 0.78), false, 1.8)

			if _shovel_mode:
				var dig_u: Dictionary = _get_unit_at(c, r)
				if not dig_u.is_empty() and str(dig_u["id"]) != "barricade":
					var sh_p: float = 0.5 + 0.5 * sin(_time_acc * 7.5)
					var is_hov_dig: bool = _hover_cell == Vector2i(c, r)
					if is_hov_dig:
						draw_rect(rect.grow(-2.0), Color(1.0, 0.42, 0.24, 0.26), true)
						draw_rect(rect.grow(-2.0), Color(1.0, 0.58, 0.30, 0.95), false, 2.2)
					else:
						draw_rect(rect.grow(-3.0), Color(1.0, 0.62, 0.28, 0.36 + 0.26 * sh_p), false, 1.6)

	# 2. Vũng bùn làm chậm của Rượu Ủ Đất (vũng phẳng hữu cơ, KHÔNG vẽ vòng tròn quanh zombie!)
	for mz in _mud_zones:
		var mp: Vector2 = mz["pos"] as Vector2
		var mr: float = float(mz["radius"])
		var m_alpha: float = clampf(float(mz["timer"]) / 2.0, 0.25, 0.85)
		_draw_organic_splatter(mp + Vector2(0.0, 10.0), mr * 0.92, mr * 0.38, Color(0.36, 0.22, 0.11, 0.44 * m_alpha))

	# 2a. Bẫy mìn Rượu Ủ Đất đang chôn chờ kích nổ (không phải tường chắn cứng!)
	var mine_tex: Texture2D = _atlas.get_single_sprite(RUOU_U_DAT_PATH, "white", 128)
	for mine in _earth_mines:
		var mc: int = int(mine["col"])
		var mr_row: int = int(mine["row"])
		var mrect: Rect2 = _cell_rect(mc, mr_row)
		var mfoot := Vector2(mrect.position.x + mrect.size.x * 0.5, mrect.end.y - 5.0)
		var armed: bool = float(mine["arm_timer"]) <= 0.0
		_draw_ground_shadow(mfoot, 24.0, 7.0)
		if mine_tex != null and mine_tex.get_height() > 0:
			var m_max_w: float = minf(mrect.size.x - 6.0, (mrect.size.x - 14.0) * JAR_DISPLAY_SCALE_MULT)
			var m_max_h: float = (mrect.size.y - 10.0) * JAR_DISPLAY_SCALE_MULT
			var mfit: float = minf(m_max_w / float(mine_tex.get_width()), m_max_h / float(mine_tex.get_height()))
			var mw: float = float(mine_tex.get_width()) * mfit
			var mh: float = float(mine_tex.get_height()) * mfit
			var mtint: Color = Color(1.0, 1.0, 1.0, 0.96) if armed else Color(0.85, 0.85, 0.85, 0.75)
			draw_texture_rect(mine_tex, Rect2(Vector2(mfoot.x - mw * 0.5, mfoot.y - mh), Vector2(mw, mh)), false, mtint)

	# 2b. Vùng xúc tác Bình Rượu Vỡ (binh_ruou_vo.png) — vũng rượu đổ mềm, không vòng tròn gắt quanh địch
	var broken_tex: Texture2D = _atlas.get_single_sprite(BINH_RUOU_VO_PATH, "white", 112)
	for bj in _broken_jar_zones:
		var bjp: Vector2 = bj["pos"] as Vector2
		var bjr: float = float(bj["radius"])
		var bj_a: float = clampf(float(bj["timer"]) / 2.5, 0.25, 0.92)
		_draw_organic_splatter(bjp + Vector2(0.0, 10.0), bjr * 0.90, bjr * 0.36, Color(0.84, 0.58, 0.16, 0.30 * bj_a))
		if broken_tex != null and broken_tex.get_height() > 0:
			var bjh: float = _cell_size.y * 0.90
			var bjw: float = clampf(bjh * float(broken_tex.get_width()) / float(broken_tex.get_height()), 42.0, _cell_size.x * 0.96)
			draw_texture_rect(broken_tex, Rect2(Vector2(bjp.x - bjw * 0.5, bjp.y - bjh * 0.62), Vector2(bjw, bjh)), false, Color(1.0, 1.0, 1.0, bj_a))

	# 3. Vùng đốt DoT của Tửu Lựu / Men Thanh Tẩy Mê (đốm tàn lửa nhỏ lấp lánh, TẮT HẲN vòng tròn quanh zombie!)
	for bz in _burn_zones:
		var bp: Vector2 = bz["pos"] as Vector2
		var br: float = float(bz["radius"])
		var b_a: float = clampf(float(bz["timer"]) / 1.0, 0.25, 0.90)
		for em_i in range(6):
			var ang: float = float(em_i) * 1.047 + _time_acc * 1.6
			var dist_e: float = br * (0.28 + 0.42 * absf(sin(_time_acc * 3.0 + float(em_i) * 1.7)))
			var rise: float = fmod(_time_acc * 26.0 + float(em_i) * 9.0, 18.0)
			var ep_f := bp + Vector2(cos(ang) * dist_e, sin(ang) * dist_e * 0.35 - rise)
			draw_line(ep_f, ep_f + Vector2(0.0, -5.0), Color(1.0, 0.62, 0.20, 0.85 * b_a), 2.0)

	# 3b. Telegraph Bão Cát 1 ô triệu hồi quân (bao_cat.png 3x3, 8 frame 0..7)
	for ss in _sandstorm_summons:
		if float(ss.get("delay", 0.0)) > 0.0:
			continue
		var ssp: Vector2 = ss["pos"] as Vector2
		var el: float = float(ss["elapsed"])
		var tot: float = maxf(0.2, float(ss["total_dur"]))
		var frac: float = clampf(el / tot, 0.0, 0.999)
		var f_idx: int = clampi(int(floor(frac * 8.0)), 0, 7)
		var f_row: int = int(f_idx / 3)
		var f_col: int = f_idx % 3
		var pulse_ss: float = 24.0 + sin(_time_acc * 14.0) * 4.0
		draw_circle(ssp + Vector2(0.0, 10.0), pulse_ss, Color(0.95, 0.74, 0.30, 0.22))
		draw_arc(ssp + Vector2(0.0, 10.0), pulse_ss, 0.0, TAU, 24, Color(1.0, 0.84, 0.36, 0.86), 2.2)
		var btex: Texture2D = _atlas.get_sheet_frame(BAO_CAT_PATH, 3, 3, f_row, f_col, "green", 160)
		if btex != null and btex.get_height() > 0:
			var sh: float = _cell_size.y * 1.45
			var sw: float = clampf(sh * float(btex.get_width()) / float(btex.get_height()), 52.0, _cell_size.x * 1.35)
			var foot_ss := Vector2(ssp.x, _cell_foot_anchor(0, int(ss["row"])).y)
			draw_texture_rect(btex, Rect2(Vector2(foot_ss.x - sw * 0.5, foot_ss.y - sh), Vector2(sw, sh)), false)

	# 3c. Phép Bão Cát chắn đạn diện rộng của Boss Imhotep (bao_cat.png + dải cát cuốn mềm, không vẽ vòng tròn cứng quanh địch!)
	for v in _sandstorm_veils:
		var vp: Vector2 = v["pos"] as Vector2
		var vr: float = float(v["radius"])
		var is_tele: bool = float(v["telegraph"]) > 0.0
		var v_alpha: float = 0.45 + 0.25 * absf(sin(_time_acc * 10.0)) if is_tele else clampf(float(v["timer"]) / 1.2, 0.25, 0.92)
		_draw_organic_splatter(vp + Vector2(0.0, 14.0), vr * 0.92, vr * 0.42, Color(0.82, 0.62, 0.26, (0.16 if is_tele else 0.28) * v_alpha))
		var vf_idx: int = int(floor(fmod(_time_acc * 10.0, 8.0)))
		var v_tex: Texture2D = _atlas.get_sheet_frame(BAO_CAT_PATH, 3, 3, int(vf_idx / 3), vf_idx % 3, "green", 220)
		if v_tex != null and v_tex.get_height() > 0:
			var vh: float = vr * (1.20 if is_tele else 1.75)
			var vw: float = clampf(vh * float(v_tex.get_width()) / float(v_tex.get_height()), vr * 1.10, vr * 2.15)
			draw_texture_rect(v_tex, Rect2(Vector2(vp.x - vw * 0.5, vp.y - vh * 0.78), Vector2(vw, vh)), false, Color(1.0, 0.94, 0.78, (0.48 if is_tele else 0.86) * v_alpha))
		var streak_n: int = 5 if is_tele else 10
		for si in range(streak_n):
			var sa: float = _time_acc * (3.2 if is_tele else 5.8) + float(si) * (TAU / float(streak_n))
			var sr: float = vr * (0.32 + 0.54 * absf(sin(_time_acc * 2.4 + float(si))))
			var sp_a := vp + Vector2(cos(sa) * sr, sin(sa) * sr * 0.42 - float(si % 4) * 14.0)
			var sp_b := sp_a + Vector2(-sin(sa) * 18.0, cos(sa) * 7.0 - 4.0)
			draw_line(sp_a, sp_b, Color(1.0, 0.86, 0.48, (0.45 if is_tele else 0.78) * v_alpha), 2.2)

	# 3d. Telegraph & luồng quét hành lang của Boss Imhotep (Pha 2 — chỉ quét trên vùng lưới ô đặt bình, KHÔNG đè lên Lính Sparta trấn cổng!)
	var gr_sw: Rect2 = _grid_rect()
	for sw in _corridor_sweeps:
		var sw_r: int = int(sw["row"])
		var row_rect := Rect2(Vector2(gr_sw.position.x, _grid_origin.y + float(sw_r) * _cell_size.y + 4.0), Vector2(gr_sw.size.x, _cell_size.y - 8.0))
		if not bool(sw["fired"]):
			var frac_t: float = 1.0 - clampf(float(sw["telegraph"]) / maxf(0.1, float(sw["max_telegraph"])), 0.0, 1.0)
			var pulse_sw: float = 0.14 + 0.18 * absf(sin(_time_acc * (8.0 + frac_t * 10.0)))
			var sw_col: Color = Color(0.45, 0.88, 1.0, pulse_sw) if _global_stasis_timer > 0.0 else Color(0.98, 0.28, 0.44, pulse_sw)
			var sw_edge: Color = Color(0.55, 0.94, 1.0, 0.88) if _global_stasis_timer > 0.0 else Color(1.0, 0.46, 0.62, 0.92)
			draw_rect(row_rect, sw_col, true)
			draw_rect(row_rect, sw_edge, false, 2.0)
			# Thanh tiến độ tụ lực quét hành lang dọc theo mép trên hàng
			draw_rect(Rect2(row_rect.position, Vector2(row_rect.size.x * frac_t, 4.0)), sw_edge, true)
		else:
			var b_frac: float = clampf(float(sw["beam_timer"]) / maxf(0.05, float(sw["beam_max"])), 0.0, 1.0)
			draw_rect(row_rect, Color(0.98, 0.36, 0.68, 0.46 * b_frac), true)
			draw_rect(Rect2(Vector2(row_rect.position.x, row_rect.position.y + row_rect.size.y * 0.32), Vector2(row_rect.size.x, row_rect.size.y * 0.36)), Color(1.0, 0.88, 0.96, 0.72 * b_frac), true)

	# 4. Vòng tầm rơi trên mặt đất
	_draw_ground_range_rings()

	# 5. Obelisk phong ấn của Imhotep
	if not _obelisk.is_empty():
		var ob_p: Vector2 = _obelisk["pos"] as Vector2
		var pulse_r: float = 24.0 + sin(_time_acc * 5.0) * 5.0
		draw_arc(ob_p, pulse_r + 10.0, 0.0, TAU, 28, Color(0.96, 0.36, 0.72, 0.85), 2.6)
		draw_colored_polygon(PackedVector2Array([
			ob_p + Vector2(0, -42), ob_p + Vector2(13, -26),
			ob_p + Vector2(16, 24), ob_p + Vector2(-16, 24),
			ob_p + Vector2(-13, -26),
		]), Color(0.26, 0.14, 0.38, 0.96))
		draw_circle(ob_p + Vector2(0, -14), 6.5, Color(0.98, 0.46, 0.86, 0.95))
		var ob_ratio: float = clampf(float(_obelisk["hp"]) / maxf(1.0, float(_obelisk["max_hp"])), 0.0, 1.0)
		draw_rect(Rect2(ob_p + Vector2(-24, -50), Vector2(48, 5)), Color(0.12, 0.04, 0.14, 0.9))
		draw_rect(Rect2(ob_p + Vector2(-24, -50), Vector2(48.0 * ob_ratio, 5)), Color(0.96, 0.34, 0.74, 0.95))

	# 5b. Telegraph Dịch Chuyển Phá Bình của Boss Imhotep (vòng cát tím-vàng tại vị trí đứng & ô bình mục tiêu)
	for e_b in _enemies:
		if bool(e_b["is_boss"]) and str(e_b.get("blink_state", "none")) == "telegraph":
			var orig_p: Vector2 = e_b["blink_origin"] as Vector2
			var tgt_p: Vector2 = e_b["blink_target_pos"] as Vector2
			var pulse_bk: float = 26.0 + sin(_time_acc * 16.0) * 5.0
			draw_line(orig_p + Vector2(0.0, -24.0), tgt_p + Vector2(0.0, -12.0), Color(0.86, 0.44, 1.0, 0.76), 3.0)
			draw_circle(orig_p, pulse_bk, Color(0.74, 0.36, 1.0, 0.22))
			draw_arc(orig_p, pulse_bk, 0.0, TAU, 28, Color(0.92, 0.56, 1.0, 0.94), 2.8)
			draw_circle(tgt_p, pulse_bk, Color(1.0, 0.38, 0.28, 0.24))
			draw_arc(tgt_p, pulse_bk, 0.0, TAU, 28, Color(1.0, 0.56, 0.24, 0.96), 3.0)
			draw_arc(tgt_p, maxf(8.0, pulse_bk * 0.55), 0.0, TAU, 20, Color(1.0, 0.90, 0.44, 0.94), 2.0)

	# 6. Tắt hẳn vòng tròn xung nở quanh chiến trường (chỉ dùng tia lóe _hit_sparks gọn sạch!)
	_pulses.clear()

	# 6b. Hiệu ứng tan biến nhanh của Bình Ngưng Đọng sau khi kích hoạt tức thì (không giữ bình trên ô!)
	if not _stasis_casts.is_empty():
		var st_tex: Texture2D = _atlas.get_single_sprite(BINH_NGUNG_DONG_PATH, "none", 128)
		for sc in _stasis_casts:
			var sc_p: Vector2 = sc["pos"] as Vector2
			var sc_frac: float = clampf(1.0 - float(sc["timer"]) / maxf(0.05, float(sc["max_timer"])), 0.0, 1.0)
			var sc_alpha: float = clampf(1.0 - sc_frac, 0.0, 1.0)
			var lift_y: float = sc_frac * 28.0
			if st_tex != null and st_tex.get_height() > 0:
				var sc_h: float = lerpf(56.0, 74.0, sc_frac)
				var sc_w: float = sc_h * float(st_tex.get_width()) / float(st_tex.get_height())
				draw_texture_rect(st_tex, Rect2(Vector2(sc_p.x - sc_w * 0.5, sc_p.y - sc_h * 0.72 - lift_y), Vector2(sc_w, sc_h)), false, Color(0.75, 0.96, 1.0, sc_alpha))

	# 7. Lính Sparta trấn thủ trước cửa nhà bên trái + Đơn vị bình Ai Cập trên lưới
	_draw_spartan_guards()
	for u in _units:
		_draw_placed_unit(u)

	# 8. Đạn vòng cung (arc/lob) + 1 cụm mach_nha.png (AtlasTexture trực tiếp!) bay theo parabol
	var malt_tex: AtlasTexture = _get_malt_atlas_texture(112)
	for pr in _projectiles:
		var sp: Vector2 = pr["start_pos"] as Vector2
		var tp: Vector2 = pr["target_pos"] as Vector2
		var t_val: float = float(pr["t"])
		var arc_h: float = float(pr["arc_height"])
		var ground_p: Vector2 = sp.lerp(tp, clampf(t_val, 0.0, 1.0))
		var air_p: Vector2 = Ch3CombatMath.compute_arc_point(sp, tp, t_val, arc_h)
		var col: Color = pr["color"] as Color
		if bool(pr.get("malt_burst_style", false)):
			_draw_malt_parabolic_object(sp, tp, t_val, arc_h, malt_tex, 38.0 * MALT_DROP_SCALE_MULT)
		else:
			draw_circle(ground_p + Vector2(0.0, 14.0), 6.0, Color(0.0, 0.0, 0.0, 0.24))
			draw_circle(air_p, 8.8, col)
			draw_circle(air_p + Vector2(-2.0, -2.2), 3.6, Color(1.0, 0.94, 0.72, 0.95))

	# 8b. Vại mạch nha phóng parabol từ Bia Mạch Nha & rơi từ trời (+32% kích thước, dùng AtlasTexture trực tiếp!)
	for md in _malt_drops:
		_draw_malt_parabolic_object(
			md["start_pos"] as Vector2,
			md["target_pos"] as Vector2,
			float(md["t"]),
			float(md["arc_height"]),
			malt_tex,
			36.0 * MALT_DROP_SCALE_MULT
		)

	# 8b2. Hiệu ứng chạm đất dùng trực tiếp AtlasTexture mach_nha (+32% kích thước, nén-nảy trên mặt đất!)
	for mi in _malt_impacts:
		var mip: Vector2 = mi["pos"] as Vector2
		var mt: float = clampf(1.0 - float(mi["timer"]) / maxf(0.05, float(mi["max_timer"])), 0.0, 1.0)
		var alpha_mi: float = clampf(1.0 - mt * 0.85, 0.0, 1.0)
		if malt_tex != null and malt_tex.get_height() > 0:
			var asp_m: float = float(malt_tex.get_width()) / float(malt_tex.get_height())
			var sx: float = lerpf(1.28, 0.92, mt)
			var sy: float = lerpf(0.68, 1.06, mt)
			var base_s: float = 38.0 * MALT_DROP_SCALE_MULT
			var mw: float = base_s * asp_m * sx
			var mh: float = base_s * sy
			_draw_ground_shadow(mip + Vector2(0.0, 11.0), mw * 0.45, 8.0)
			draw_texture_rect(malt_tex, Rect2(Vector2(mip.x - mw * 0.5, mip.y - mh * 0.75), Vector2(mw, mh)), false, Color(1.0, 1.0, 1.0, alpha_mi))

	# 8c. Đá công thành của Zombie Máy Bắn Đá (kèm vòng cảnh báo đỏ-cam trên mục tiêu!)
	for cb in _catapult_boulders:
		var csp: Vector2 = cb["start_pos"] as Vector2
		var ctp: Vector2 = cb["target_pos"] as Vector2
		var ct: float = clampf(float(cb["t"]), 0.0, 1.0)
		var c_ground: Vector2 = csp.lerp(ctp, ct)
		var c_air: Vector2 = Ch3CombatMath.compute_arc_point(csp, ctp, ct, float(cb["arc_height"]))
		var warn_r: float = float(cb["splash_radius"])
		var pulse_c: float = 0.22 + 0.16 * absf(sin(_time_acc * 14.0))
		draw_circle(ctp, warn_r, Color(1.0, 0.28, 0.18, pulse_c))
		draw_arc(ctp, warn_r, 0.0, TAU, 28, Color(1.0, 0.48, 0.22, 0.92), 2.4)
		draw_arc(ctp, maxf(6.0, warn_r * (1.0 - ct * 0.85)), 0.0, TAU, 20, Color(1.0, 0.88, 0.42, 0.90), 1.8)
		_draw_ground_shadow(c_ground + Vector2(0.0, 12.0), lerpf(8.0, 18.0, ct), lerpf(3.0, 6.5, ct))
		draw_circle(c_air, 12.5, Color(0.46, 0.40, 0.34, 1.0))
		draw_arc(c_air, 12.5, 0.0, TAU, 16, Color(0.24, 0.19, 0.16, 1.0), 2.0)
		draw_circle(c_air + Vector2(-3.0, -3.5), 4.2, Color(0.72, 0.66, 0.58, 0.85))

	# Vệt tia va chạm gọn sạch (tự xóa khi hết hạn, không đọng vòng trên sân!)
	for spk in _hit_sparks:
		var spk_a: float = clampf(float(spk["life"]) / maxf(0.05, float(spk["max_life"])), 0.0, 1.0)
		var spk_col: Color = spk["color"] as Color
		spk_col.a = spk_a
		var spk_p: Vector2 = spk["pos"] as Vector2
		var spk_v: Vector2 = (spk["vel"] as Vector2).normalized()
		draw_line(spk_p, spk_p - spk_v * (6.0 + float(spk["size"])), spk_col, float(spk["size"]) * 0.75)

	# Hạt mạch nha & bọt vàng bung ra khi vại Bia Mạch Nha chạm đất
	for mb in _malt_bursts:
		var mb_a: float = clampf(float(mb["life"]) / maxf(0.1, float(mb["max_life"])), 0.0, 1.0)
		var mb_col: Color = Color(1.0, 0.96, 0.76, mb_a) if bool(mb["is_foam"]) else Color(0.96, 0.72, 0.20, mb_a)
		draw_circle(mb["pos"] as Vector2, float(mb["size"]), mb_col)

	for es in _enemy_shots:
		draw_circle(es["pos"] as Vector2, 5.2, es["color"] as Color)

	# 9. Quân địch ngã xuống & sống (tỷ lệ x2, sắp xếp theo hàng 0->4 để lớp tiền cảnh chuẩn!)
	for r_draw in range(_rows):
		for de in _dying_enemies:
			if int(de["row"]) != r_draw:
				continue
			var d_ratio: float = 1.0 - clampf(float(de["timer"]) / maxf(0.05, float(de["max_timer"])), 0.0, 1.0)
			_draw_enemy_sprite(de["pos"] as Vector2, int(de["row"]), de["cfg"] as Dictionary, "death", d_ratio, Color(1.0, 1.0, 1.0, 1.0 - d_ratio * 0.55))

		for e in _enemies:
			if int(e["row"]) != r_draw:
				continue
			var epos: Vector2 = e["pos"] as Vector2
			var erow: int = int(e["row"])
			var ecfg_d: Dictionary = e["cfg"] as Dictionary
			var no_w_flash: bool = bool(ecfg_d.get("no_walk_flash", false))
			var is_walking: bool = str(e["anim_state"]) == "walk"
			var anim_st: String = "walk" if (no_w_flash and is_walking) else ("hurt" if float(e["hurt_flash"]) > 0.0 else str(e["anim_state"]))
			var tint: Color = Color(1.0, 1.0, 1.0, 1.0)
			if not (no_w_flash and is_walking) and float(e["hurt_flash"]) > 0.0:
				tint = Color(1.30, 0.88, 0.88, 1.0)
			if bool(e["is_boss"]) and str(e.get("blink_state", "none")) != "none":
				tint = Color(1.22, 0.88, 1.40, 1.0)
			var phase: float = fmod(float(e["anim_time"]) * 1.45, 1.0)
			_draw_enemy_sprite(epos, erow, ecfg_d, anim_st, phase, tint)
			var e_ratio: float = clampf(float(e["hp"]) / maxf(1.0, float(e["max_hp"])), 0.0, 1.0)
			var h_rat: float = float((e["cfg"] as Dictionary).get("height_ratio", 1.06))
			var bar_w: float = 72.0 if bool(e["is_boss"]) else (60.0 if (bool(e["is_mini_boss"]) or str(e["id"]) == "zombie_cuoi_voi") else 42.0)
			var foot_y: float = epos.y + _cell_size.y * 0.36
			var bar_y: float = maxf(86.0, foot_y - (_cell_size.y * h_rat * ENEMY_DISPLAY_SCALE_MULT) - 8.0)
			draw_rect(Rect2(Vector2(epos.x - bar_w * 0.5, bar_y), Vector2(bar_w, 5.0)), Color(0.12, 0.05, 0.05, 0.88))
			draw_rect(Rect2(Vector2(epos.x - bar_w * 0.5, bar_y), Vector2(bar_w * e_ratio, 5.0)), Color(0.95, 0.25, 0.25, 0.95))

	# 10. Token Chà Là cần click nhặt + tooltip chữ ngắn khi hover bình đã đặt (không vẽ vòng tròn!)
	_draw_date_tokens()
	_draw_hovered_placed_unit_tooltip()

	_draw_weather_overlay()

	var font: Font = ThemeDB.fallback_font
	for ft in _float_texts:
		var fc: Color = ft["color"] as Color
		fc.a = clampf(float(ft["life"]), 0.0, 1.0)
		draw_string(font, ft["pos"] as Vector2, str(ft["text"]), HORIZONTAL_ALIGNMENT_CENTER, -1, 13, fc)

	if _screen_tint_flash.a > 0.0:
		draw_rect(Rect2(0.0, 0.0, 1280.0, 720.0), _screen_tint_flash)


func _draw_date_tokens() -> void:
	var font: Font = ThemeDB.fallback_font
	var malt_tex: AtlasTexture = _get_malt_atlas_texture(112)
	for tok in _date_tokens:
		var pos: Vector2 = tok["pos"] as Vector2
		var tgt_p: Vector2 = tok["target_pos"] as Vector2
		var arc_h: float = float(tok.get("arc_height", 0.0))
		var arc_t: float = float(tok.get("arc_t", 1.0))
		if arc_h > 0.0 and arc_t < 1.0:
			var sh_r: float = lerpf(6.0, 13.0, clampf(arc_t, 0.0, 1.0))
			_draw_ground_shadow(tgt_p + Vector2(0.0, 8.0), sh_r, sh_r * 0.35)
		var age: float = float(tok["age"])
		var life: float = float(tok["lifetime"])
		var remain: float = maxf(0.0, life - age)
		var blink: float = 1.0
		if remain < TOKEN_BLINK_WARNING:
			blink = 0.25 + 0.75 * absf(sin(_time_acc * 13.0))
		var bob: float = 0.0 if (arc_h > 0.0 and arc_t < 1.0) else sin(_time_acc * 5.0 + pos.x * 0.05) * 3.0
		var draw_p := pos + Vector2(0.0, bob)
		# Đồng nhất 100%: mọi token rơi từ trời hoặc từ bình Bia Mạch Nha đều dùng duy nhất AtlasTexture mach_nha (+32% scale)!
		draw_circle(draw_p, 25.0, Color(1.0, 0.86, 0.26, 0.24 * blink))
		draw_arc(draw_p, 23.5, 0.0, TAU * clampf(remain / life, 0.0, 1.0), 24, Color(1.0, 0.94, 0.56, 0.95 * blink), 2.4)
		if malt_tex != null and malt_tex.get_height() > 0:
			var asp: float = float(malt_tex.get_width()) / float(malt_tex.get_height())
			var th: float = 28.0 * MALT_DROP_SCALE_MULT
			var tw: float = th * asp
			draw_texture_rect(malt_tex, Rect2(Vector2(draw_p.x - tw * 0.5, draw_p.y - th * 0.55), Vector2(tw, th)), false, Color(1.0, 1.0, 1.0, blink))
		draw_string(font, draw_p + Vector2(-13.0, 22.0), "+%d" % int(tok["amount"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.96, 0.68, blink))


func _draw_spartan_guards() -> void:
	var stex: Texture2D = _atlas.get_single_sprite(LINH_SPARTA_PATH, "white", 160)
	for sg in _spartan_guards:
		var r: int = int(sg["row"])
		var pos: Vector2 = sg["pos"] as Vector2
		var foot := Vector2(pos.x, _cell_foot_anchor(0, r).y)
		var alive: bool = int(sg["hp"]) > 0 and str(sg["state"]) != "fallen"
		if not alive:
			# Thanh hồi quân gọn nhẹ khi Lính Sparta của hàng đó đang gục (không vẽ vòng tròn thừa!)
			var max_rt: float = maxf(1.0, float(sg.get("max_respawn_time", 26.0)))
			var cur_rt: float = clampf(float(sg.get("respawn_timer", 0.0)), 0.0, max_rt)
			var rec_frac: float = clampf(1.0 - (cur_rt / max_rt), 0.0, 1.0)
			draw_line(foot + Vector2(-10.0, -10.0), foot + Vector2(10.0, -2.0), Color(0.75, 0.56, 0.30, 0.45), 2.0)
			draw_line(foot + Vector2(-10.0, -2.0), foot + Vector2(10.0, -10.0), Color(0.75, 0.56, 0.30, 0.45), 2.0)
			draw_rect(Rect2(foot + Vector2(-18.0, 3.0), Vector2(36.0, 4.0)), Color(0.10, 0.08, 0.06, 0.80))
			draw_rect(Rect2(foot + Vector2(-18.0, 3.0), Vector2(36.0 * rec_frac, 4.0)), Color(0.72, 0.62, 0.32, 0.82))
			continue

		var lunge_t: float = float(sg.get("lunge_timer", 0.0))
		var lunge_d: float = maxf(0.05, float(sg.get("lunge_duration", 0.22)))
		var lunge_x: float = 0.0
		if lunge_t > 0.0:
			var frac: float = clampf(lunge_t / lunge_d, 0.0, 1.0)
			lunge_x = sin(frac * PI) * 14.0

		var draw_foot := Vector2(foot.x + lunge_x, foot.y)
		_draw_ground_shadow(draw_foot, 22.0, 7.0)
		var bh: float = _cell_size.y * float((sg["cfg"] as Dictionary).get("height_ratio", 1.18))
		var btint: Color = Color.WHITE
		if float(sg["hit_flash"]) > 0.0:
			btint = Color(1.35, 0.68, 0.58, 1.0)
		elif lunge_t > 0.0 or float(sg["shield_flash"]) > 0.0:
			btint = Color(1.24, 1.12, 0.78, 1.0)
		if stex != null and stex.get_height() > 0:
			var basp: float = float(stex.get_width()) / float(stex.get_height())
			var bw: float = clampf(bh * basp, 38.0, 74.0)
			draw_texture_rect(stex, Rect2(Vector2(draw_foot.x - bw * 0.5, draw_foot.y - bh), Vector2(bw, bh)), false, btint)
		else:
			draw_rect(Rect2(Vector2(draw_foot.x - 16.0, draw_foot.y - bh), Vector2(32.0, bh)), Color(0.84, 0.64, 0.32, 1.0))

		# Vệt đâm giáo mảnh gọn khi đang tung đòn cận chiến (tuyệt đối không vẽ vòng tròn hiệu ứng quanh địch!)
		if lunge_t > 0.0:
			var alpha_s: float = clampf(lunge_t / lunge_d, 0.0, 1.0)
			var spear_from := Vector2(draw_foot.x + 12.0, draw_foot.y - bh * 0.52)
			var tgt_p: Vector2 = sg.get("attack_target_pos", spear_from + Vector2(54.0, 0.0)) as Vector2
			var spear_to := Vector2(clampf(tgt_p.x, spear_from.x + 22.0, spear_from.x + 76.0), lerpf(spear_from.y, tgt_p.y - 10.0, 0.55))
			draw_line(spear_from, spear_to, Color(0.98, 0.88, 0.52, 0.88 * alpha_s), 3.0)
			draw_line(spear_from + Vector2(6.0, 0.0), spear_to + Vector2(8.0, 0.0), Color(1.0, 0.98, 0.86, 0.92 * alpha_s), 1.6)

		var hp_r: float = clampf(float(sg["hp"]) / maxf(1.0, float(sg["max_hp"])), 0.0, 1.0)
		var bar_col: Color = Color(0.95, 0.78, 0.30, 0.96) if hp_r > 0.50 else (Color(0.96, 0.56, 0.24, 0.96) if hp_r > 0.25 else Color(0.94, 0.30, 0.24, 0.96))
		draw_rect(Rect2(foot + Vector2(-20.0, 3.0), Vector2(40.0, 4.5)), Color(0.10, 0.08, 0.06, 0.86))
		draw_rect(Rect2(foot + Vector2(-20.0, 3.0), Vector2(40.0 * hp_r, 4.5)), bar_col)


func _draw_placed_unit(u: Dictionary) -> void:
	var col: int = int(u["col"])
	var row: int = int(u["row"])
	var rect: Rect2 = _cell_rect(col, row)
	# Neo chuẩn đáy-giữa trong đúng 1 ô lưới (+30% scale hiển thị cho cả 4 bình, vẫn giữ gọn ngang trong ô!)
	var foot := Vector2(rect.position.x + rect.size.x * 0.5, rect.end.y - 5.0)
	var center: Vector2 = _cell_center(col, row)
	var uid: String = str(u["id"])
	var fid: String = str(u.get("fusion_id", ""))
	var inf_id: String = str(u.get("infusion_id", ""))
	var lvl: int = int(u.get("level", 1))
	var acc: Color = u["accent"] as Color
	var font: Font = ThemeDB.fallback_font

	_draw_ground_shadow(foot, minf(27.0, rect.size.x * 0.34), 7.5)

	var max_lvl_u: int = int(_registry.upgrade_rules.get("max_level", 3))
	var is_max_u: bool = lvl >= max_lvl_u
	if fid != "":
		draw_rect(Rect2(Vector2(foot.x - 18.0, rect.end.y - 8.0), Vector2(36.0, 2.5)), Color(acc.r, acc.g, acc.b, 0.90), true)

	var cfg: Dictionary = u["cfg"] as Dictionary
	var sp: String = str(cfg.get("sprite_path", ""))
	var tex: Texture2D = _atlas.get_single_sprite(sp, str(cfg.get("chroma_key", "green")), 144) if (sp != "" and ResourceLoader.exists(sp)) else null
	var base_box_w: float = rect.size.x - (18.0 if uid == "nile_date_ale" else (16.0 if uid == "ruou_ngung_dong" else 14.0))
	var base_box_h: float = rect.size.y - (12.0 if (uid == "nile_date_ale" or uid == "ruou_ngung_dong") else 10.0)
	var max_box_w: float = minf(rect.size.x - 4.0, base_box_w * JAR_DISPLAY_SCALE_MULT)
	var max_box_h: float = minf(rect.size.y - 2.0, base_box_h * JAR_DISPLAY_SCALE_MULT) if uid == "ruou_ngung_dong" else (base_box_h * JAR_DISPLAY_SCALE_MULT)
	var drawn_h: float = max_box_h
	if tex != null and tex.get_height() > 0 and tex.get_width() > 0:
		var fit_scale: float = minf(max_box_w / float(tex.get_width()), max_box_h / float(tex.get_height()))
		var target_w: float = float(tex.get_width()) * fit_scale
		var target_h: float = float(tex.get_height()) * fit_scale
		drawn_h = target_h
		var dst := Rect2(Vector2(foot.x - target_w * 0.5, foot.y - target_h), Vector2(target_w, target_h))
		draw_texture_rect(tex, dst, false)
	elif uid == "ruou_ngung_dong":
		# Fallback placeholder nếu thiếu file binh_ngung_dong.png
		drawn_h = 54.0
		var glow_a: float = 0.55 + 0.35 * sin(_time_acc * 4.5)
		draw_colored_polygon(PackedVector2Array([
			foot + Vector2(-17, -50), foot + Vector2(17, -50),
			foot + Vector2(7, -26), foot + Vector2(19, -4),
			foot + Vector2(-19, -4), foot + Vector2(-7, -26),
		]), Color(0.14, 0.38, 0.56, 0.96))
		draw_colored_polygon(PackedVector2Array([
			foot + Vector2(-11, -44), foot + Vector2(11, -44),
			foot + Vector2(0, -27),
		]), Color(0.52, 0.92, 1.0, glow_a))
		draw_colored_polygon(PackedVector2Array([
			foot + Vector2(0, -24), foot + Vector2(13, -7),
			foot + Vector2(-13, -7),
		]), Color(0.42, 0.88, 1.0, 0.88))
		draw_rect(Rect2(foot + Vector2(-21, -53), Vector2(42, 4)), Color(0.96, 0.82, 0.34, 0.98))
		draw_rect(Rect2(foot + Vector2(-21, -4), Vector2(42, 4)), Color(0.96, 0.82, 0.34, 0.98))
		var lbl_s: String = _locale.t("stasis_tag")
		var tag_w: float = maxf(46.0, float(lbl_s.length()) * 6.2)
		var tag_r := Rect2(Vector2(foot.x - tag_w * 0.5, foot.y - 31.0), Vector2(tag_w, 13.0))
		draw_rect(tag_r, Color(0.06, 0.16, 0.24, 0.90), true)
		draw_rect(tag_r, Color(0.50, 0.92, 1.0, 0.92), false, 1.2)
		draw_string(font, Vector2(tag_r.position.x + 4.0, tag_r.position.y + 10.0), lbl_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.84, 0.98, 1.0, 1.0))
	else:
		draw_colored_polygon(PackedVector2Array([
			foot + Vector2(-14, -44), foot + Vector2(14, -44),
			foot + Vector2(20, -20), foot + Vector2(14, 0),
			foot + Vector2(-14, 0), foot + Vector2(-20, -20),
		]), Color(0.62, 0.38, 0.22, 0.98))
		draw_string(font, foot + Vector2(-20, -18), _locale.t("clay_tag"), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.94, 0.78, 1.0))

	if uid == "ruou_ngung_dong":
		var p_ints_d: Variant = cfg.get("pulse_interval_per_level", [16.0, 14.0, 12.5])
		var max_st_cd: float = float((p_ints_d as Array)[clampi(lvl - 1, 0, (p_ints_d as Array).size() - 1)]) if p_ints_d is Array else 16.0
		var charge_r: float = 1.0 - clampf(float(u.get("stasis_timer", 0.0)) / maxf(1.0, max_st_cd), 0.0, 1.0)
		draw_rect(Rect2(Vector2(foot.x - 20.0, rect.end.y - 9.5), Vector2(40.0, 3.2)), Color(0.06, 0.12, 0.18, 0.86))
		draw_rect(Rect2(Vector2(foot.x - 20.0, rect.end.y - 9.5), Vector2(40.0 * charge_r, 3.2)), Color(0.45, 0.92, 1.0, 0.96))

	if inf_id != "":
		var icfg: Dictionary = _registry.get_infusion(inf_id)
		var isp: String = str(icfg.get("sprite_path", ""))
		if isp != "" and ResourceLoader.exists(isp):
			var itex: Texture2D = _atlas.get_single_sprite(isp, str(icfg.get("chroma_key", "white")), 36)
			if itex != null:
				var badge_pos := Vector2(rect.end.x - 24.0, rect.position.y + 3.0)
				draw_circle(badge_pos + Vector2(10.0, 10.0), 11.5, Color(0.14, 0.10, 0.06, 0.84))
				draw_texture_rect(itex, Rect2(badge_pos, Vector2(20.0, 20.0)), false)

	if is_max_u:
		var badge_y: float = maxf(rect.position.y + 1.0, foot.y - drawn_h - 9.0)
		var pill_rect := Rect2(Vector2(foot.x - 16.0, badge_y), Vector2(32.0, 13.0))
		draw_rect(pill_rect, Color(0.18, 0.12, 0.05, 0.92), true)
		draw_rect(pill_rect, Color(1.0, 0.86, 0.30, 0.98), false, 1.4)
		draw_string(font, Vector2(foot.x - 11.5, badge_y + 10.0), "MAX", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1.0, 0.92, 0.42, 1.0))
	else:
		for s_i in range(lvl):
			var sx: float = foot.x - float(lvl - 1) * 5.0 + float(s_i) * 10.0
			draw_circle(Vector2(sx, maxf(rect.position.y + 4.0, foot.y - drawn_h - 4.0)), 3.0, Color(1.0, 0.90, 0.34, 1.0))

	if float(u["hex_timer"]) > 0.0:
		var wob: float = sin(_time_acc * 12.0) * 2.5
		draw_arc(center + Vector2(wob, 0.0), 24.0, 0.0, TAU, 20, Color(0.80, 0.38, 1.0, 0.88), 2.4)

	var hp_ratio: float = clampf(float(u["hp"]) / maxf(1.0, float(u["max_hp"])), 0.0, 1.0)
	draw_rect(Rect2(Vector2(foot.x - 20.0, rect.end.y - 4.5), Vector2(40.0, 4.0)), Color(0.1, 0.08, 0.06, 0.84))
	draw_rect(Rect2(Vector2(foot.x - 20.0, rect.end.y - 4.5), Vector2(40.0 * hp_ratio, 4.0)), Color(0.42, 0.92, 0.45, 0.95))


func _draw_malt_parabolic_object(
	sp: Vector2,
	tp: Vector2,
	t_val: float,
	arc_h: float,
	malt_tex: AtlasTexture,
	draw_size: float
) -> void:
	var clamped_t: float = clampf(t_val, 0.0, 1.0)
	var ground_p: Vector2 = sp.lerp(tp, clamped_t)
	var air_p: Vector2 = Ch3CombatMath.compute_arc_point(sp, tp, clamped_t, arc_h)
	# Quỹ đạo chấm parabol vàng rõ ràng phía sau cụm mach_nha
	for step_i in range(1, 7):
		var prev_t: float = clamped_t - float(step_i) * 0.06
		if prev_t > 0.0:
			var tr_p: Vector2 = Ch3CombatMath.compute_arc_point(sp, tp, prev_t, arc_h)
			var tr_a: float = clampf(0.76 - float(step_i) * 0.11, 0.12, 0.76)
			draw_circle(tr_p, maxf(2.0, 4.4 - float(step_i) * 0.4), Color(1.0, 0.86, 0.34, tr_a))
	# Chỉ vẽ bóng mềm dưới cụm mach_nha bay (TẮT vòng tròn vàng trên điểm rơi quanh zombie!)
	var shadow_rx: float = lerpf(10.5, 22.0, clamped_t)
	_draw_ground_shadow(ground_p + Vector2(0.0, 12.0), shadow_rx, shadow_rx * 0.35)
	# Ép vẽ ĐÚNG 1 cụm AtlasTexture crop từ mach_nha.png xoay mượt theo parabol
	if malt_tex != null and malt_tex.get_height() > 0:
		var aspect: float = float(malt_tex.get_width()) / float(malt_tex.get_height())
		var w: float = draw_size * aspect
		var h: float = draw_size
		draw_set_transform(air_p, clamped_t * TAU * 0.85, Vector2.ONE)
		draw_texture_rect(malt_tex, Rect2(Vector2(-w * 0.5, -h * 0.5), Vector2(w, h)), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_ground_range_rings() -> void:
	var range_mult: float = Ch3CombatMath.get_range_multiplier(_stage_cfg, _active_weather, _boss_seal_mult)
	var ring_col: Color = Ch3CombatMath.get_range_ring_color(range_mult, not _obelisk.is_empty())

	if _is_spice_card(_selected_bev):
		return

	if _selected_bev == "ruou_u_dat" and _hover_cell.x >= 0:
		if not _can_place_card_on_cell(_selected_bev, _hover_cell.x, _hover_cell.y):
			return
		var mcfg: Dictionary = _registry.get_beverage("ruou_u_dat")
		var er: float = float(mcfg.get("explosion_radius", 96.0))
		var mcenter: Vector2 = _cell_center(_hover_cell.x, _hover_cell.y)
		draw_circle(mcenter, er, Color(0.92, 0.62, 0.26, 0.14))
		draw_arc(mcenter, er, 0.0, TAU, 36, Color(0.98, 0.72, 0.30, 0.90), 2.4, true)
		return

	if _selected_bev == "binh_ruou_vo" and _hover_cell.x >= 0:
		if not _can_place_card_on_cell(_selected_bev, _hover_cell.x, _hover_cell.y):
			return
		var bcfg: Dictionary = _registry.get_beverage("binh_ruou_vo")
		var zr: float = float(bcfg.get("zone_radius", 72.0))
		var bcenter: Vector2 = _cell_center(_hover_cell.x, _hover_cell.y)
		draw_circle(bcenter, zr, Color(1.0, 0.78, 0.24, 0.16))
		draw_arc(bcenter, zr, 0.0, TAU, 36, Color(1.0, 0.86, 0.34, 0.90), 2.4, true)
		return

	if _selected_bev != "" and _selected_bev != "barricade" and _selected_bev != "ruou_ngung_dong" and _hover_cell.x >= 0:
		var hover_u: Dictionary = _get_unit_at(_hover_cell.x, _hover_cell.y)
		var hover_can_craft: bool = (
			_craft_cooldown_timer <= 0.0
			and not hover_u.is_empty()
			and str(hover_u.get("fusion_id", "")) == ""
			and not _registry.find_fusion_recipe(str(hover_u["id"]), _selected_bev).is_empty()
		)
		if not hover_can_craft and not _can_place_card_on_cell(_selected_bev, _hover_cell.x, _hover_cell.y):
			return
		var cfg: Dictionary = _registry.get_beverage(_selected_bev)
		if not cfg.is_empty():
			var center: Vector2 = _cell_center(_hover_cell.x, _hover_cell.y)
			var base_r: float = float(cfg.get("base_range", 360.0))
			var eff_r: float = Ch3CombatMath.get_effective_range(base_r, _stage_cfg, _active_weather, _boss_seal_mult, cfg)
			if eff_r < base_r - 6.0:
				draw_arc(center, base_r, 0.0, TAU, 48, Color(0.95, 0.90, 0.72, 0.22), 1.5, true)
			draw_circle(center, eff_r, Color(ring_col.r, ring_col.g, ring_col.b, 0.08))
			draw_arc(center, eff_r, 0.0, TAU, 56, ring_col, 2.6, true)
		return

	# Đã tắt hoàn toàn vòng tròn tầm rơi / aura khi hover hoặc soi các bình rượu đã đặt trên sân!
	# Khi hover vào bình đã đặt, chỉ hiển thị viền ô mỏng + tooltip chữ ngắn gọn (_draw_hovered_placed_unit_tooltip).


func _draw_hovered_placed_unit_tooltip() -> void:
	if _selected_bev != "" or _hover_cell.x < 0 or _game_ended or pause_overlay.visible or guide_overlay.visible or loadout_overlay.visible or volume_popover.visible:
		return
	var font: Font = ThemeDB.fallback_font
	var tip_txt: String = ""
	var anchor_pos: Vector2 = _cell_center(_hover_cell.x, _hover_cell.y)
	var u: Dictionary = _get_unit_at(_hover_cell.x, _hover_cell.y)
	if not u.is_empty() and str(u["id"]) != "barricade":
		var uid: String = str(u["id"])
		var fid: String = str(u.get("fusion_id", ""))
		var lvl: int = int(u.get("level", 1))
		var max_lvl_t: int = int(_registry.upgrade_rules.get("max_level", 3))
		var title_s: String = _locale.t("fusions.%s.name" % fid) if fid != "" else _locale.t("beverages.%s.short" % uid)
		var lvl_s: String = "MAX" if lvl >= max_lvl_t else "Lv %d" % lvl
		var rate_x: float = _get_unit_fire_rate_mult(uid, lvl)
		var cd_s: float = _get_unit_fire_interval(u, false, lvl)
		tip_txt = _locale.t("tooltip_fire_rate", {
			"name": title_s,
			"lvl": lvl_s,
			"rate": "%.2f" % rate_x,
			"cd": "%.2f" % cd_s,
		})
		anchor_pos = Vector2((u["pos"] as Vector2).x, _cell_rect(_hover_cell.x, _hover_cell.y).position.y - 6.0)
	elif _has_earth_mine_at(_hover_cell.x, _hover_cell.y):
		tip_txt = _locale.t("beverages.ruou_u_dat.short")
		anchor_pos = Vector2(anchor_pos.x, _cell_rect(_hover_cell.x, _hover_cell.y).position.y - 6.0)
	if tip_txt == "":
		return
	var tw: float = maxf(88.0, font.get_string_size(tip_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 16.0)
	var th: float = 20.0
	var bx: float = clampf(anchor_pos.x - tw * 0.5, 8.0, 1272.0 - tw)
	var by: float = maxf(84.0, anchor_pos.y - th)
	var box := Rect2(Vector2(bx, by), Vector2(tw, th))
	draw_rect(box, Color(0.12, 0.08, 0.05, 0.90), true)
	draw_rect(box, Color(0.96, 0.82, 0.40, 0.86), false, 1.2)
	draw_string(font, Vector2(bx + 7.0, by + 14.0), tip_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.95, 0.80, 1.0))


func _draw_ground_shadow(foot_pos: Vector2, rx: float, ry: float) -> void:
	var pts := PackedVector2Array()
	for i in range(16):
		var a: float = (TAU / 16.0) * float(i)
		pts.append(foot_pos + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, Color(0.05, 0.03, 0.02, 0.42))


func _draw_organic_splatter(center_pos: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(12):
		var a: float = (TAU / 12.0) * float(i)
		var wobble: float = 0.84 + 0.16 * sin(float(i) * 2.7 + center_pos.x * 0.03)
		pts.append(center_pos + Vector2(cos(a) * rx * wobble, sin(a) * ry * wobble))
	draw_colored_polygon(pts, col)


func _draw_enemy_sprite(
	pos: Vector2,
	_row: int,
	cfg: Dictionary,
	anim_state: String,
	phase_01: float,
	tint: Color
) -> void:
	var h_f: int = int(cfg.get("h_frames", 4))
	var v_f: int = int(cfg.get("v_frames", 4))
	var row_map: Dictionary = cfg.get("row_map", {"walk": 0, "attack": 1, "hurt": 2, "death": 3}) as Dictionary
	var row_idx: int = int(row_map.get(anim_state, 0))
	var col_idx: int = clampi(int(floor(phase_01 * float(h_f))), 0, maxi(0, h_f - 1))
	var height_ratio: float = float(cfg.get("height_ratio", 1.06))
	var tier: String = str(cfg.get("tier", "infantry"))
	var is_giant: bool = (tier == "boss" or tier == "mini_boss" or tier == "heavy_elephant")
	var max_px: int = 220 if is_giant else 168

	var tex: Texture2D = _atlas.get_sheet_frame(
		str(cfg.get("sprite_path", "")),
		h_f,
		v_f,
		row_idx,
		col_idx,
		str(cfg.get("chroma_key", "green")),
		max_px
	)

	var foot_pos := Vector2(pos.x, pos.y + _cell_size.y * 0.36)
	var target_h: float = _cell_size.y * height_ratio * ENEMY_DISPLAY_SCALE_MULT
	var shadow_rx: float = 34.0 if is_giant else (26.0 if (tier == "chariot" or tier == "siege") else 20.0)
	_draw_ground_shadow(foot_pos, shadow_rx, shadow_rx * 0.29)

	if tex != null and tex.get_height() > 0:
		var aspect: float = float(tex.get_width()) / float(tex.get_height())
		var max_w: float = _cell_size.x * (2.10 if (is_giant or tier == "chariot" or tier == "siege") else 1.52)
		var target_w: float = clampf(target_h * aspect, target_h * 0.50, max_w)
		var dst := Rect2(Vector2(foot_pos.x - target_w * 0.5, foot_pos.y - target_h), Vector2(target_w, target_h))
		draw_texture_rect(tex, dst, false, tint)
	else:
		draw_circle(foot_pos - Vector2(0.0, target_h * 0.5), target_h * 0.36, Color.from_string(str(cfg.get("accent_color", "#C9B78C")), Color.SANDY_BROWN))


func _draw_weather_overlay() -> void:
	if _global_stasis_timer > 0.0:
		var st_a: float = clampf(_global_stasis_timer / 1.2, 0.25, 1.0)
		draw_rect(Rect2(0.0, 80.0, 1280.0, 640.0), Color(0.18, 0.56, 0.78, 0.11 * st_a))
		for m_i in range(18):
			var mx: float = fmod(float(m_i) * 79.0 + sin(_time_acc * 0.9 + float(m_i)) * 22.0, 1240.0) + 20.0
			var my: float = 100.0 + fmod(float(m_i) * 47.0 + _time_acc * 14.0, 560.0)
			draw_line(Vector2(mx, my), Vector2(mx, my + 6.0), Color(0.62, 0.95, 1.0, 0.42 * st_a), 2.0)
	var w_type: String = str(_active_weather.get("type", "clear"))
	if w_type == "clear":
		return
	var is_storm: bool = (w_type == "sandstorm")
	var haze_col: Color = Color(0.76, 0.54, 0.24, 0.24) if is_storm else Color(0.88, 0.74, 0.42, 0.11)
	draw_rect(Rect2(0.0, 80.0, 1280.0, 640.0), haze_col)
	var streak_count: int = 34 if is_storm else 16
	var speed_px: float = 460.0 if is_storm else 240.0
	for i in range(streak_count):
		var sx: float = 1280.0 - fmod(_time_acc * speed_px + float(i) * 97.0, 1360.0)
		var sy: float = 110.0 + fmod(float(i) * 53.0 + sin(_time_acc + float(i)) * 18.0, 540.0)
		var len_x: float = 68.0 if is_storm else 42.0
		draw_line(Vector2(sx, sy), Vector2(sx - len_x, sy + 8.0), Color(0.98, 0.86, 0.58, 0.44 if is_storm else 0.26), 2.0)


func _on_next_stage_pressed() -> void:
	_load_stage(_current_stage_num + 1)


func _on_restart_pressed() -> void:
	_load_stage(_current_stage_num)


func _on_menu_pressed() -> void:
	Ch3Progress.select_stage(_current_stage_num)
	get_tree().paused = false
	if _audio != null:
		_audio.stop_all()
	get_tree().change_scene_to_file(MENU_SCENE_PATH)
