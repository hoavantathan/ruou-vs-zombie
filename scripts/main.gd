extends Node2D

const MENU_SCENE_PATH: String = "res://ui/menu_chon_man.tscn"
const MAIN_SCENE_PATH: String = "res://scenes/main.tscn"

const SCENE_CHUM_U_MEN: PackedScene = preload("res://scenes/unit_chum_u_men.tscn")
const SCENE_RUOU_SO_KHAI: PackedScene = preload("res://scenes/unit_ruou_so_khai.tscn")
const SCENE_LU_DAT_NUNG: PackedScene = preload("res://scenes/unit_lu_dat_nung.tscn")
const SCENE_BINH_RUOU_VO: PackedScene = preload("res://scenes/unit_binh_ruou_vo.tscn")
const SCENE_BINH_RUOU_TRAN_MEN: PackedScene = preload("res://scenes/unit_binh_ruou_tran_men.tscn")
const SCENE_BINH_MAT_ONG_HY_LAP: PackedScene = preload("res://scenes/unit_binh_mat_ong_hy_lap.tscn")
const SCENE_CO_SAO_MACEDONIA: PackedScene = preload("res://scenes/unit_co_sao_macedonia.tscn")
const SCENE_LINH_SPARTA: PackedScene = preload("res://scenes/unit_linh_sparta.tscn")
const SCENE_BINH_THANH_LOC: PackedScene = preload("res://scenes/unit_binh_thanh_loc.tscn")
const SCENE_RUOU_LE_NGHI: PackedScene = preload("res://scenes/unit_ruou_le_nghi.tscn")
const SCENE_RUOU_U_DAT: PackedScene = preload("res://scenes/unit_ruou_u_dat.tscn")
const SCENE_HAO_RUOU: PackedScene = preload("res://scenes/hao_ruou.tscn")

const SCENE_ZOMBIE: PackedScene = preload("res://scenes/zombie_co_dai.tscn")
const SCENE_ZOMBIE_VAC_GO: PackedScene = preload("res://scenes/zombie_vac_go.tscn")
const SCENE_ZOMBIE_CUNG_THU: PackedScene = preload("res://scenes/zombie_cung_thu.tscn")
const SCENE_ZOMBIE_XE_THANG: PackedScene = preload("res://scenes/zombie_xe_thang.tscn")
const SCENE_ZOMBIE_CAM_KHIEN: PackedScene = preload("res://scenes/zombie_cam_khien.tscn")
const SCENE_ZOMBIE_KY_BINH: PackedScene = preload("res://scenes/zombie_ky_binh.tscn")
const SCENE_ZOMBIE_MAY_BAN_DA: PackedScene = preload("res://scenes/zombie_may_ban_da.tscn")
const SCENE_ZOMBIE_TON_TU: PackedScene = preload("res://scenes/zombie_ton_tu.tscn")
const SCENE_ZOMBIE_BA_TU_DOI_HINH: PackedScene = preload("res://scenes/zombie_ba_tu_doi_hinh.tscn")
const SCENE_ZOMBIE_BAT_TU_BA_TU: PackedScene = preload("res://scenes/zombie_bat_tu_ba_tu.tscn")
const SCENE_ZOMBIE_TUONG_BA_TU: PackedScene = preload("res://scenes/zombie_tuong_ba_tu.tscn")
const SCENE_ZOMBIE_CUOI_VOI: PackedScene = preload("res://scenes/zombie_cuoi_voi.tscn")
const SCENE_ZOMBIE_BA_TU: PackedScene = preload("res://scenes/zombie_ba_tu.tscn")
const SCENE_ZOMBIE_CUONG_LOAN: PackedScene = preload("res://scenes/zombie_cuong_loan.tscn")
const SCENE_ZOMBIE_CAM_GIAO: PackedScene = preload("res://scenes/zombie_cam_giao.tscn")
const SCENE_ZOMBIE_TUONG_CHI_HUY: PackedScene = preload("res://scenes/zombie_tuong_chi_huy.tscn")
const SCENE_VUA_DARIUS: PackedScene = preload("res://scenes/vua_darius.tscn")

const SCENE_GIOT_RUOU: PackedScene = preload("res://scenes/giot_ruou.tscn")
const SCENE_MUI_TEN_ZOMBIE: PackedScene = preload("res://scenes/mui_ten_zombie.tscn")
const SCENE_DA_NEM_ZOMBIE: PackedScene = preload("res://scenes/da_nem_zombie.tscn")
const SCENE_NGU_COC: PackedScene = preload("res://scenes/ngu_coc.tscn")
const SCENE_XE_BAO_VE: PackedScene = preload("res://scenes/xe_bao_ve.tscn")

# Trạng thái màn hướng dẫn tương tác (chỉ dùng khi is_tutorial = true ở Màn 1)
enum TutorialStep {
	STEP_0_COLLECT_GRAIN = 0,
	STEP_1_PLACE_CHUM = 1,
	STEP_2_PLACE_RUOU = 2,
	STEP_3_LU_AND_CART = 3,
	STEP_4_FINAL_WAVE = 4,
	STEP_5_COMPLETED = 5,
}

const TUTORIAL_ROW: int = 2
const CHUM_TARGET_CELL: Vector2i = Vector2i(0, 2)
const RUOU_TARGET_CELL: Vector2i = Vector2i(1, 2)
const LU_SUGGEST_CELL: Vector2i = Vector2i(3, 2)

const UNIT_COSTS: Dictionary = {
	"chum_u_men": 50,
	"ruou_so_khai": 100,
	"lu_dat_nung": 50,
	"binh_ruou_vo": 75,
	"gung_am": 40,
	"que_hoi": 60,
	"binh_ruou_tran_men": 75,
	"binh_mat_ong_hy_lap": 65,
	"co_sao_macedonia": 85,
	"linh_sparta": 75,
	"binh_thanh_loc": 70,
	"ruou_u_dat": 60,
	"ruou_le_nghi": 85,
}

const UNIT_COOLDOWNS: Dictionary = {
	"chum_u_men": 4.5,
	"ruou_so_khai": 5.5,
	"lu_dat_nung": 11.0,
	"binh_ruou_vo": 15.0,
	"gung_am": 10.0,
	"que_hoi": 15.0,
	"binh_ruou_tran_men": 12.0,
	"binh_mat_ong_hy_lap": 13.0,
	"co_sao_macedonia": 14.0,
	"linh_sparta": 10.0,
	"binh_thanh_loc": 12.0,
	"ruou_u_dat": 14.0,
	"ruou_le_nghi": 14.0,
}

const FUSION_CARDS = ["gung_am", "que_hoi"]
const DISCOVERABLE_UNITS = [
	"binh_ruou_vo",
	"gung_am",
	"que_hoi",
	"binh_ruou_tran_men",
	"binh_mat_ong_hy_lap",
	"co_sao_macedonia",
	"linh_sparta",
	"binh_thanh_loc",
	"ruou_u_dat",
	"ruou_le_nghi",
]
const DISCOVERABLE_ZOMBIES = [
	"zombie_vac_go",
	"zombie_cung_thu",
	"zombie_xe_thang",
	"zombie_cam_khien",
	"zombie_ky_binh",
	"zombie_may_ban_da",
	"zombie_ton_tu",
	"zombie_ba_tu_doi_hinh",
	"zombie_bat_tu_ba_tu",
	"zombie_tuong_ba_tu",
	"zombie_ba_tu",
	"zombie_cam_giao",
	"zombie_tuong_chi_huy",
	"zombie_cuoi_voi",
	"zombie_cuong_loan",
	"vua_darius",
]
const MAX_BOSS_ESCORT_COUNT: int = 5
const MAX_COMMANDER_ESCORT_COUNT: int = 5
const MAX_ACTIVE_COMMANDERS: int = 2
const ZOMBIE_SPAWN_X: float = 1175.0
const MIN_SAME_LANE_SPAWN_GAP_X: float = 108.0
const MIN_SAME_LANE_SPAWN_CD_NORMAL: float = 3.2
const MIN_SAME_LANE_SPAWN_CD_FINAL: float = 2.0
const BOSS_TYPES = ["zombie_ton_tu", "vua_darius", "zombie_tuong_ba_tu"]

# Dữ liệu màn hiện tại tải từ data/chuong_X_man_Y.json
var current_chapter: int = 1
var current_level: int = 1
var level_data: Dictionary = {}
var level_title: String = ""
var is_tutorial_mode: bool = false
var enable_upgrade: bool = false
var enable_formation_synergy: bool = false
var stage_weather: String = ""
var stage_tactic: String = ""
var stage_stealth_swim: bool = false
var river_cols: Array[int] = []
var _current_weather_badge_key: String = ""
var _current_weather_accent: Color = Color(0.96, 0.92, 0.72, 1.0)
var startup_delay: float = 14.0
var sky_drop_interval: float = 6.0
var available_units: Array[String] = []
var feature_briefings: Array[String] = []
var total_zombies_in_level: int = 0

var tutorial_step: int = TutorialStep.STEP_0_COLLECT_GRAIN
var ngu_coc_points: int = 0
var selected_unit_id: String = ""
var is_shoveling_mode: bool = false
var is_game_ended: bool = false
var zombies_defeated: int = 0
var zombies_spawned: int = 0

var unlocked_units: Array[String] = []
var highlighted_unit_id: String = ""
var cooldown_remaining: Dictionary = {
	"chum_u_men": 0.0,
	"ruou_so_khai": 0.0,
	"lu_dat_nung": 0.0,
	"binh_ruou_vo": 0.0,
	"gung_am": 0.0,
	"que_hoi": 0.0,
	"binh_ruou_tran_men": 0.0,
	"binh_mat_ong_hy_lap": 0.0,
	"co_sao_macedonia": 0.0,
	"linh_sparta": 0.0,
	"binh_thanh_loc": 0.0,
	"ruou_u_dat": 0.0,
	"ruou_le_nghi": 0.0,
}

# Biến điều phối tutorial Màn 1
var _step3_zombie_triggered: bool = false
var _first_tutorial_zombie: Area2D = null
var _tutorial_initial_count: int = 3

# Biến điều phối đợt tấn công, nâng cấp và Boss
var _waves: Array = []
var _current_wave_index: int = -1
var _waiting_for_intro_dismiss: bool = false
var _waiting_for_briefing_confirm: bool = false
var _level_briefing_shown: bool = false
var _in_startup_grace: bool = false
var _grace_ui_tick: float = 0.0
var _waiting_for_next_wave: bool = false
var _pending_zombie_queue: Array[Dictionary] = []
var _last_random_row: int = -1
var _elapsed_battle_time: float = 0.0
var _lane_last_spawn_time: Array[float] = [-99.0, -99.0, -99.0, -99.0, -99.0]
var _lane_spawn_counts: Array[int] = [0, 0, 0, 0, 0]
var _recent_spawn_lanes: Array[int] = []
var _upgrade_target_unit: UnitBase = null
var _active_boss_hp: int = 0
var _active_boss_max_hp: int = 0
var _boss_bar_active: bool = false
var _active_supreme_darius: Area2D = null
var _last_dialogue_speaker_key: String = ""
var _last_dialogue_text_key: String = ""
var _last_dialogue_fallback_text: String = ""
var _last_dialogue_show_continue: bool = false
var _last_dialogue_is_alert: bool = false
var _scripted_retreat_cfg: Dictionary = {}
var _retreat_triggered: bool = false
var _waiting_retreat_confirm: bool = false

@onready var background_sprite: Sprite2D = $BackgroundSprite
@onready var grid_board: GridBoard = $GridBoard
@onready var puddles_layer: Node2D = $PuddlesLayer
@onready var units_layer: Node2D = $UnitsLayer
@onready var carts_layer: Node2D = $CartsLayer
@onready var zombies_layer: Node2D = $ZombiesLayer
@onready var projectiles_layer: Node2D = $ProjectilesLayer
@onready var collectibles_layer: Node2D = $CollectiblesLayer
@onready var weather_controller: WeatherController = $WeatherController
@onready var sky_ngu_coc_timer: Timer = $SkyNguCocTimer
@onready var wave_spawn_timer: Timer = $WaveSpawnTimer
@onready var hud: CanvasLayer = $Hud


func _ready() -> void:
	randomize()
	get_tree().paused = false

	grid_board.cell_clicked.connect(_on_grid_cell_clicked)
	grid_board.cancel_requested.connect(_on_cancel_selection)

	hud.unit_selected.connect(_on_hud_unit_selected)
	hud.shovel_toggled.connect(_on_hud_shovel_toggled)
	hud.cancel_requested.connect(_on_cancel_selection)
	hud.dialogue_continue_pressed.connect(_on_dialogue_continue_pressed)
	hud.restart_requested.connect(_on_restart_requested)
	hud.next_level_requested.connect(_on_next_level_requested)
	hud.menu_requested.connect(_on_menu_requested)
	hud.upgrade_confirmed.connect(_on_upgrade_confirmed)
	hud.upgrade_closed.connect(_close_upgrade_popup)
	hud.discovery_closed.connect(_on_discovery_closed)
	hud.pause_toggled.connect(_on_hud_pause_toggled)
	hud.unit_select_started.connect(_on_unit_select_started)
	if weather_controller != null:
		weather_controller.weather_state_changed.connect(_on_weather_state_changed)
	if LocaleManager != null:
		LocaleManager.language_changed.connect(_on_language_changed)

	sky_ngu_coc_timer.one_shot = true
	sky_ngu_coc_timer.timeout.connect(_on_sky_ngu_coc_timeout)

	wave_spawn_timer.one_shot = true
	wave_spawn_timer.timeout.connect(_on_wave_spawn_timeout)

	_load_active_level()
	_spawn_xe_bao_ve_all_rows()
	AudioManager.set_bgm_ducked(false)
	AudioManager.play_chapter_bgm(current_chapter)

	if is_tutorial_mode:
		_enter_tutorial_step(TutorialStep.STEP_0_COLLECT_GRAIN)
	else:
		_open_pre_battle_selection()


func _exit_tree() -> void:
	if LocaleManager != null and LocaleManager.language_changed.is_connected(_on_language_changed):
		LocaleManager.language_changed.disconnect(_on_language_changed)


func _on_language_changed(_new_lang: String) -> void:
	level_title = LocaleManager.t_or(
		"ch%d.levels.%d.title" % [current_chapter, current_level],
		str(level_data.get("title", "Màn %d" % current_level))
	)
	if _boss_bar_active:
		var boss_key: String = "ch2.boss_name" if current_chapter == 2 else "ch1.boss_name"
		hud.update_boss_bar(LocaleManager.t(boss_key), _active_boss_hp, _active_boss_max_hp)
	if _current_weather_badge_key != "":
		hud.show_weather_badge(LocaleManager.t(_current_weather_badge_key), _current_weather_accent)
	if _last_dialogue_text_key != "" and hud.dialogue_box.visible:
		var spk: String = LocaleManager.t(_last_dialogue_speaker_key)
		var txt: String = LocaleManager.t_or(_last_dialogue_text_key, _last_dialogue_fallback_text)
		hud.show_dialogue(spk, txt, _last_dialogue_show_continue, _last_dialogue_is_alert)
	if _upgrade_target_unit != null and is_instance_valid(_upgrade_target_unit) and hud.upgrade_panel.visible and _upgrade_target_unit.can_upgrade():
		var up_cost: int = _upgrade_target_unit.get_upgrade_cost()
		hud.show_upgrade_popup(
			_upgrade_target_unit.get_upgrade_title(),
			_upgrade_target_unit.get_upgrade_desc(),
			up_cost,
			ngu_coc_points >= up_cost,
			grid_board.cell_to_center(_upgrade_target_unit.col, _upgrade_target_unit.row)
		)
	_sync_ui()


func _show_localized_dialogue(
	speaker_key: String,
	text_key: String,
	fallback_text: String,
	show_continue: bool = false,
	is_alert: bool = false
) -> void:
	_last_dialogue_speaker_key = speaker_key
	_last_dialogue_text_key = text_key
	_last_dialogue_fallback_text = fallback_text
	_last_dialogue_show_continue = show_continue
	_last_dialogue_is_alert = is_alert
	var speaker_text: String = LocaleManager.t(speaker_key)
	var body_text: String = LocaleManager.t_or(text_key, fallback_text)
	hud.show_dialogue(speaker_text, body_text, show_continue, is_alert)


func _localize_wave_banner(raw_banner: String, is_final: bool) -> String:
	match raw_banner:
		"ĐỢT TẤN CÔNG CUỐI CÙNG!":
			return LocaleManager.t("ui.banners.final_wave")
		"ĐỢT TẤN CÔNG LỚN!":
			return LocaleManager.t("ui.banners.big_wave")
		"PHÁO THẠCH TẤN CÔNG!":
			return LocaleManager.t("ui.banners.stone_wave")
		"TỔNG CÔNG THÀNH 5 HÀNG!":
			return LocaleManager.t("ui.banners.siege_5_lanes")
		"TỔNG CÔNG KÍCH 5 HÀNG!":
			return LocaleManager.t("ui.banners.assault_5_lanes")
		"ĐỢT TẤN CÔNG CUỐI CÙNG! TÔN TỬ XUẤT TRẬN!":
			return LocaleManager.t("ui.banners.boss_final_wave")
		"ĐỘI HÌNH BA TƯ ÁP ĐẢO!":
			return LocaleManager.t("ch2.banners.persian_surge")
		"ĐỢT PHẢN CÔNG MACEDONIA!":
			return LocaleManager.t("ch2.banners.macedonian_push")
		"ĐẠI QUÂN BA TƯ TỔNG CÔNG KÍCH!":
			return LocaleManager.t("ch2.banners.persian_grand_assault")
		"ĐỘI QUÂN BẤT TỬ XUẤT TRẬN!":
			return LocaleManager.t("ch2.banners.immortals_march")
		"PHÁ VỠ TRẬN ĐỒ BA TƯ!":
			return LocaleManager.t("ch2.banners.break_formation")
		"VƯỢT SÔNG GRANICUS — TỔNG TIẾN CÔNG!":
			return LocaleManager.t("ch2.banners.granicus_assault")
		"ĐẠI TƯỚNG BA TƯ XUẤT TRẬN!":
			return LocaleManager.t("ch2.banners.ch2_boss_final")
		"TRẬN QUYẾT CHIẾN GAUGAMELA — VUA DARIUS III XUẤT TRẬN!":
			return LocaleManager.t("ch2.banners.darius_final")
		"VUA DARIUS III THÂN CHINH GIÁM TRẬN!":
			return LocaleManager.t("ch2.banners.darius_opening")
		"TƯỚNG CHỈ HUY TẬP HỢP ĐỘI HÌNH!":
			return LocaleManager.t("ch2.banners.commander_final")
		"VOI CHIẾN BA TƯ CÀN QUÉT!":
			return LocaleManager.t("ch2.banners.elephant_charge")
		"CƠN SÓNG CUỒNG LOẠN!":
			return LocaleManager.t("ch2.banners.frenzy_rush")
		"HOÀNG HÔN MƯA GIÔNG — VOI CHIẾN CÀN QUÉT!":
			return LocaleManager.t("ch2.banners.phase_dusk_storm")
		"ĐÊM TỐI BÃO TÁP — PHÁ VỠ TRẬN ĐỒ HOÀNG GIA!":
			return LocaleManager.t("ch2.banners.phase_night_tempest")
		_:
			if is_final and raw_banner != "":
				return LocaleManager.t("ui.banners.final_wave")
			return raw_banner


func _apply_chapter_visuals() -> void:
	if background_sprite == null:
		return
	var stage_bg: String = str(level_data.get("background", ""))
	if stage_bg != "" and ResourceLoader.exists(stage_bg):
		var stage_tex: Resource = ResourceLoader.load(stage_bg)
		if stage_tex is Texture2D:
			background_sprite.texture = stage_tex as Texture2D
			background_sprite.modulate = Color.WHITE
			return
	var custom_bg: String = "res://assets/sprites/bg_chuong_%d.png" % current_chapter
	if current_chapter != 1 and ResourceLoader.exists(custom_bg):
		var loaded_bg: Resource = ResourceLoader.load(custom_bg)
		if loaded_bg is Texture2D:
			background_sprite.texture = loaded_bg as Texture2D
			background_sprite.modulate = Color.WHITE
			return
	# Khi Chương 2 chưa có tranh nền riêng, phủ sắc xanh biển - cẩm thạch Hy Lạp nhẹ để phân biệt trực quan
	background_sprite.modulate = Color(0.88, 0.94, 1.08, 1.0) if current_chapter == 2 else Color.WHITE


func _on_weather_state_changed(state_id: String, badge_key: String) -> void:
	if stage_weather == "" or badge_key == "":
		_current_weather_badge_key = ""
		hud.hide_weather_badge()
		return
	_current_weather_badge_key = badge_key
	match state_id:
		"river_day":
			_current_weather_accent = Color(0.68, 0.94, 1.0, 1.0)
		"night_moon":
			_current_weather_accent = Color(0.76, 0.88, 1.0, 1.0)
		"rain_storm":
			_current_weather_accent = Color(0.74, 0.92, 1.0, 1.0)
		"night_fog":
			_current_weather_accent = Color(0.82, 0.84, 0.98, 1.0)
		"dusk_storm":
			_current_weather_accent = Color(1.0, 0.78, 0.48, 1.0)
		"night_tempest":
			_current_weather_accent = Color(1.0, 0.56, 0.52, 1.0)
		_:
			_current_weather_accent = Color(1.0, 0.92, 0.62, 1.0)
	hud.show_weather_badge(LocaleManager.t(badge_key), _current_weather_accent)


func _load_active_level() -> void:
	current_chapter = GameProgress.current_chapter
	current_level = GameProgress.current_level
	level_data = GameProgress.load_level_data(current_chapter, current_level)

	level_title = LocaleManager.t_or(
		"ch%d.levels.%d.title" % [current_chapter, current_level],
		str(level_data.get("title", "Màn %d" % current_level))
	)
	is_tutorial_mode = bool(level_data.get("is_tutorial", false))
	enable_upgrade = bool(level_data.get("enable_upgrade", current_chapter >= 2 or current_level >= 4))
	enable_formation_synergy = bool(level_data.get("enable_formation_synergy", current_chapter >= 2))
	_scripted_retreat_cfg = {}
	_retreat_triggered = false
	_waiting_retreat_confirm = false
	var raw_retreat: Variant = level_data.get("scripted_retreat", {})
	if raw_retreat is Dictionary and bool(raw_retreat.get("enabled", false)):
		_scripted_retreat_cfg = (raw_retreat as Dictionary).duplicate(true)
	grid_board.configure_for_chapter(current_chapter)
	river_cols = []
	var raw_river: Variant = level_data.get("river_cols", [])
	if raw_river is Array:
		for c_val in (raw_river as Array):
			river_cols.append(int(c_val))
	grid_board.set_river_cols(river_cols)

	stage_weather = str(level_data.get("weather", ""))
	stage_tactic = str(level_data.get("stage_tactic", ""))
	stage_stealth_swim = bool(level_data.get("stealth_swim", false))
	_current_weather_badge_key = ""

	if weather_controller != null:
		if not river_cols.is_empty():
			var bounds: Vector2 = grid_board.get_river_world_x_bounds()
			var rect: Rect2 = grid_board.get_grid_rect()
			weather_controller.configure_river_bounds(bounds.x, bounds.y, rect.position.y, rect.end.y)
		else:
			weather_controller.clear_river()
		if stage_weather == "dynamic_gaugamela":
			weather_controller.apply_weather("day", 0.0, false)
		elif stage_weather != "":
			weather_controller.apply_weather(stage_weather, 0.0, stage_stealth_swim)
		else:
			weather_controller.apply_weather("day", 0.0, false)
			hud.hide_weather_badge()
	_apply_chapter_visuals()
	startup_delay = float(level_data.get("startup_delay", level_data.get("initial_grace_time", 15.0)))
	ngu_coc_points = int(level_data.get("starting_ngu_coc", 0 if is_tutorial_mode else 100))
	sky_drop_interval = float(level_data.get("sky_drop_interval", 6.0))

	available_units = []
	var raw_units: Variant = level_data.get("available_units", ["chum_u_men", "ruou_so_khai", "lu_dat_nung"])
	if raw_units is Array:
		for u in raw_units:
			var uid: String = str(u)
			if not available_units.has(uid):
				available_units.append(uid)
	if available_units.is_empty():
		available_units = ["chum_u_men", "ruou_so_khai", "lu_dat_nung"]

	feature_briefings = []
	var raw_briefings: Variant = level_data.get("feature_briefings", [])
	if raw_briefings is Array:
		for item in raw_briefings:
			var bid: String = str(item)
			if bid != "" and not feature_briefings.has(bid):
				feature_briefings.append(bid)

	hud.set_available_units(available_units)

	_waves = []
	total_zombies_in_level = 0
	var raw_waves: Variant = level_data.get("waves", [])
	if raw_waves is Array:
		_waves = raw_waves
		for w in _waves:
			if w is Dictionary and w.has("zombies") and w["zombies"] is Array:
				total_zombies_in_level += (w["zombies"] as Array).size()

	if is_tutorial_mode and _waves.size() >= 1 and _waves[0] is Dictionary and _waves[0].get("zombies") is Array:
		_tutorial_initial_count = (_waves[0]["zombies"] as Array).size()
	else:
		_tutorial_initial_count = 3


func _open_pre_battle_selection() -> void:
	var enemy_types: Array[String] = _collect_level_enemy_types()
	var unlocked_pool: Array[String] = GameProgress.get_unlocked_units_for_stage(current_chapter, current_level, available_units)
	# Bất kỳ màn nào có Zombie Cưỡi Voi đều đảm bảo có sẵn Rượu Ủ Đất trong kho chuẩn bị
	if enemy_types.has("zombie_cuoi_voi") and not unlocked_pool.has("ruou_u_dat"):
		unlocked_pool.append("ruou_u_dat")
	var recommended: Array[String] = []
	for uid in available_units:
		if uid != "linh_sparta" and unlocked_pool.has(uid) and not recommended.has(uid):
			recommended.append(uid)
	if enemy_types.has("zombie_cuoi_voi") and not recommended.has("ruou_u_dat"):
		if recommended.size() >= 6:
			recommended[recommended.size() - 1] = "ruou_u_dat"
		else:
			recommended.append("ruou_u_dat")
	var sub_text: String = str(level_data.get("subtitle", ""))
	hud.open_unit_select(
		current_chapter,
		current_level,
		level_title,
		sub_text,
		unlocked_pool,
		recommended,
		enemy_types
	)
	_sync_ui()


func _on_unit_select_started(chosen_units: Array[String]) -> void:
	if not chosen_units.is_empty():
		available_units = []
		for uid in chosen_units:
			available_units.append(uid)
		hud.set_available_units(available_units)
	_start_standard_level()


func _collect_level_enemy_types() -> Array[String]:
	var types: Array[String] = []
	for w in _waves:
		if w is Dictionary and w.has("zombies") and w["zombies"] is Array:
			for z in (w["zombies"] as Array):
				if z is Dictionary:
					var zt: String = str(z.get("type", "zombie_co_dai"))
					if zt != "" and not types.has(zt):
						types.append(zt)
	return types


func _start_standard_level() -> void:
	# Màn 1-8 Chương 2 giữ nguyên the_spartan_march.mp3 (lặp); Màn 9 reset sạch từ đầu chuỗi 2 bài the_spartan_march -> the_lyre_s_last_stand
	var restart_bgm: bool = (current_chapter == 2 and current_level == 9)
	AudioManager.play_stage_bgm(current_chapter, current_level, restart_bgm)

	unlocked_units.assign(available_units)
	highlighted_unit_id = ""
	grid_board.clear_tutorial_cell_guide()

	_current_wave_index = -1
	_waiting_for_next_wave = false
	_in_startup_grace = false
	_waiting_for_intro_dismiss = false
	_waiting_for_briefing_confirm = false
	_level_briefing_shown = false

	var intro: Variant = level_data.get("intro_dialogue", {})
	var has_intro: bool = false
	if intro is Dictionary and bool(intro.get("enabled", false)):
		var speaker_raw: String = str(intro.get("speaker", "Thần Nông"))
		var text_raw: String = str(intro.get("text", ""))
		if text_raw != "":
			has_intro = true
			var is_alert_speaker: bool = speaker_raw == "CẢNH BÁO"
			var speaker_key: String = "ui.speakers.than_nong"
			if is_alert_speaker:
				speaker_key = "ui.speakers.alert"
			elif speaker_raw == "Alexander":
				speaker_key = "ui.speakers.alexander"
			var text_key: String = "ch%d.levels.%d.intro_text" % [current_chapter, current_level]
			_show_localized_dialogue(speaker_key, text_key, text_raw, true, is_alert_speaker)
	if not has_intro:
		hud.hide_dialogue()

	if not feature_briefings.is_empty():
		# Các màn giới thiệu cơ chế mới (Bình Rượu Vỡ / Nâng Cấp / Fusion / Trần Men):
		# giữ yên sân đấu cho đến khi người chơi đóng lời chào (nếu có) và xác nhận bảng hướng dẫn tạm dừng.
		if has_intro:
			_waiting_for_intro_dismiss = true
		else:
			_show_level_feature_briefings()
		_sync_ui()
		return

	var first_drop: float = float(level_data.get("sky_drop_first_delay", 2.5))
	sky_ngu_coc_timer.start(first_drop)

	if has_intro:
		# Chờ người chơi đóng hộp thoại giới thiệu (hoặc tự khởi động sau 6s nếu người chơi bắt tay vào đặt cây luôn)
		_waiting_for_intro_dismiss = true
		wave_spawn_timer.start(6.0)
	else:
		_begin_startup_grace()

	_sync_ui()


func _show_level_feature_briefings() -> void:
	if is_tutorial_mode or is_game_ended or _level_briefing_shown:
		return
	if hud.is_pause_menu_open() or hud.is_restart_confirm_open():
		return

	_level_briefing_shown = true
	_waiting_for_intro_dismiss = false

	var queued_any: bool = false
	for entry_id in feature_briefings:
		var entry: Dictionary = GameProgress.get_encyclopedia_entry(entry_id)
		if entry.is_empty():
			continue
		GameProgress.mark_discovered(entry_id)
		hud.show_discovery(entry, false, Vector2.ZERO, "ui.discovery.confirm_start")
		queued_any = true

	if queued_any:
		_waiting_for_briefing_confirm = true
		is_shoveling_mode = false
		selected_unit_id = ""
		_close_upgrade_popup()
		_sync_ui()
	else:
		_start_post_briefing_grace()


func _start_post_briefing_grace() -> void:
	if is_game_ended:
		return
	var first_drop: float = float(level_data.get("sky_drop_first_delay", 2.5))
	if sky_ngu_coc_timer.is_stopped():
		sky_ngu_coc_timer.start(first_drop)
	_begin_startup_grace()


func _begin_startup_grace() -> void:
	if is_game_ended or _in_startup_grace or _current_wave_index >= 0:
		return
	_waiting_for_intro_dismiss = false
	_in_startup_grace = true
	_waiting_for_next_wave = false
	var grace_seconds: float = maxf(4.0, startup_delay)
	wave_spawn_timer.start(grace_seconds)
	_sync_ui()
	_trigger_level_unlock_discoveries()


func _trigger_level_unlock_discoveries() -> void:
	# Tắt popup khám phá tự động ở Màn 1 (Tutorial) để không chồng chéo với hướng dẫn của Thần Nông
	if is_tutorial_mode or is_game_ended:
		return
	if hud.is_pause_menu_open() or hud.is_restart_confirm_open():
		return
	for uid in available_units:
		if DISCOVERABLE_UNITS.has(uid):
			_try_show_discovery(uid, false, Vector2.ZERO)
	if enable_upgrade:
		_try_show_discovery("nang_cap_ky_thuat", false, Vector2.ZERO)


func _try_show_discovery(entry_id: String, has_spot: bool = false, spot_pos: Vector2 = Vector2.ZERO) -> void:
	if is_tutorial_mode or is_game_ended:
		return
	if hud.is_pause_menu_open() or hud.is_restart_confirm_open():
		return
	if GameProgress.is_discovered(entry_id):
		return
	var entry: Dictionary = GameProgress.get_encyclopedia_entry(entry_id)
	if entry.is_empty():
		return
	GameProgress.mark_discovered(entry_id)
	is_shoveling_mode = false
	_close_upgrade_popup()
	_sync_ui()
	hud.show_discovery(entry, has_spot, spot_pos)


func _on_discovery_closed() -> void:
	if not is_game_ended and not hud.is_pause_menu_open() and not hud.is_restart_confirm_open():
		get_tree().paused = false
	if _waiting_for_briefing_confirm:
		_waiting_for_briefing_confirm = false
		_start_post_briefing_grace()


func _on_hud_pause_toggled(is_paused_now: bool) -> void:
	if is_paused_now:
		_close_upgrade_popup()
		is_shoveling_mode = false
		selected_unit_id = ""
		_sync_ui()


func _schedule_next_standard_wave() -> void:
	if is_game_ended:
		return
	var next_idx: int = _current_wave_index + 1
	if next_idx >= _waves.size():
		_waiting_for_next_wave = false
		return

	_current_wave_index = next_idx
	_waiting_for_next_wave = true
	var wave: Dictionary = _waves[_current_wave_index]
	var wait_time: float = maxf(2.0, float(wave.get("delay_before", 7.5)))
	wave_spawn_timer.start(wait_time)
	_sync_ui()


func _begin_current_standard_wave() -> void:
	_waiting_for_next_wave = false
	if _current_wave_index < 0 or _current_wave_index >= _waves.size():
		return

	var wave: Dictionary = _waves[_current_wave_index]
	var banner: String = str(wave.get("banner", ""))
	var is_final: bool = bool(wave.get("is_final", false))

	# Màn 9 Chương 2: chuyển pha thời tiết động theo diễn biến trận đánh (Ban ngày -> Hoàng hôn mưa giông -> Đêm tối bão táp)
	if stage_weather == "dynamic_gaugamela" and weather_controller != null:
		if _current_wave_index == 2:
			weather_controller.apply_weather("dusk_storm", 4.5, false)
			if banner == "":
				banner = LocaleManager.t("ch2.banners.phase_dusk_storm")
		elif _current_wave_index == 4:
			weather_controller.apply_weather("night_tempest", 4.5, false)
			if banner == "":
				banner = LocaleManager.t("ch2.banners.phase_night_tempest")

	if banner != "":
		var tint: Color = Color(1.0, 0.28, 0.22, 1.0) if is_final else Color(1.0, 0.82, 0.28, 1.0)
		hud.show_wave_banner(_localize_wave_banner(banner, is_final), tint)

	var min_wave_interval: float = 1.4 if is_final else (3.2 if _current_wave_index == 0 else 2.0)
	var default_interval: float = maxf(min_wave_interval, float(wave.get("spawn_interval", 3.0)))
	var raw_zombies: Variant = wave.get("zombies", [])
	if raw_zombies is Array:
		for i in range(raw_zombies.size()):
			var z: Variant = raw_zombies[i]
			if z is Dictionary:
				var entry: Dictionary = (z as Dictionary).duplicate()
				if not entry.has("delay"):
					entry["delay"] = 0.6 if i == 0 else default_interval
				else:
					entry["delay"] = maxf(0.6 if i == 0 else min_wave_interval, float(entry["delay"]))
				_pending_zombie_queue.append(entry)

	_sync_ui()
	if _active_supreme_darius != null and is_instance_valid(_active_supreme_darius) and not _active_supreme_darius.is_dead:
		if _current_wave_index >= 1 and _active_supreme_darius.has_method("trigger_wave_command"):
			_active_supreme_darius.trigger_wave_command(_current_wave_index, is_final)
	if not _pending_zombie_queue.is_empty():
		var first_delay: float = maxf(0.4, float(_pending_zombie_queue[0].get("delay", 0.6)))
		wave_spawn_timer.start(first_delay)
	else:
		_schedule_next_standard_wave()


func _spawn_xe_bao_ve_all_rows() -> void:
	for row in range(GridBoard.ROWS):
		var cart: Area2D = SCENE_XE_BAO_VE.instantiate()
		if current_chapter == 2 and cart.has_method("configure_as_spartan"):
			cart.configure_as_spartan()
		carts_layer.add_child(cart)
		cart.setup(row, grid_board.get_cart_pos(row))
		cart.activated.connect(_on_cart_activated)


func _process(delta: float) -> void:
	if is_game_ended:
		return
	_elapsed_battle_time += delta

	var any_active: bool = false
	var finished_units: Array[String] = []
	for unit_id in cooldown_remaining.keys():
		var rem: float = float(cooldown_remaining[unit_id])
		if rem > 0.0:
			any_active = true
			rem = maxf(0.0, rem - delta)
			cooldown_remaining[unit_id] = rem
			if rem <= 0.0:
				finished_units.append(unit_id)

	if any_active:
		hud.update_cooldowns(cooldown_remaining, UNIT_COOLDOWNS)
	if not finished_units.is_empty():
		_sync_ui()
		for finished_id in finished_units:
			hud.flash_card_ready(finished_id)

	if _in_startup_grace:
		_grace_ui_tick += delta
		if _grace_ui_tick >= 0.5:
			_grace_ui_tick = 0.0
			_sync_ui()


# ==============================================================================
# LUỒNG TUTORIAL MÀN 1 (is_tutorial = true)
# ==============================================================================

func _enter_tutorial_step(step: int) -> void:
	tutorial_step = step
	selected_unit_id = ""

	match tutorial_step:
		TutorialStep.STEP_0_COLLECT_GRAIN:
			unlocked_units = []
			highlighted_unit_id = ""
			grid_board.clear_tutorial_cell_guide()
			_show_localized_dialogue("ui.speakers.than_nong", "ch1.tutorial.step0_dialogue", "", false, false)
			_spawn_sky_ngu_coc(Vector2(510.0, 96.0), 310.0, false, true)
			_spawn_sky_ngu_coc(Vector2(760.0, 74.0), 390.0, false, true)

		TutorialStep.STEP_1_PLACE_CHUM:
			unlocked_units = ["chum_u_men"]
			highlighted_unit_id = "chum_u_men"
			grid_board.set_tutorial_cell_guide(CHUM_TARGET_CELL, true)
			_show_localized_dialogue("ui.speakers.than_nong", "ch1.tutorial.step1_dialogue", "", false, false)

		TutorialStep.STEP_2_PLACE_RUOU:
			_step3_zombie_triggered = false
			unlocked_units = []
			highlighted_unit_id = ""
			grid_board.clear_tutorial_cell_guide()
			sky_ngu_coc_timer.start(float(level_data.get("sky_drop_first_delay", 2.6)))
			if ngu_coc_points >= 100:
				_trigger_step3_zombie_alert()
			else:
				_show_localized_dialogue("ui.speakers.than_nong", "ch1.tutorial.step2_dialogue", "", false, false)

		TutorialStep.STEP_3_LU_AND_CART:
			unlocked_units.assign(available_units)
			highlighted_unit_id = "lu_dat_nung"
			grid_board.set_tutorial_cell_guide(LU_SUGGEST_CELL, false)
			_show_localized_dialogue("ui.speakers.than_nong", "ch1.tutorial.step3_dialogue", "", true, false)
			if ngu_coc_points < 50:
				_spawn_sky_ngu_coc(Vector2(620.0, 86.0), 275.0, true, false)
				_spawn_sky_ngu_coc(Vector2(740.0, 72.0), 430.0, true, false)

			var extra_zombies: Array[Dictionary] = _get_tutorial_wave_zombies(0, 1)
			if extra_zombies.is_empty():
				extra_zombies = [
					{"type": "zombie_co_dai", "row": TUTORIAL_ROW, "delay": 2.4, "speed": 18.5, "hp": 125},
					{"type": "zombie_co_dai", "row": TUTORIAL_ROW, "delay": 3.8, "speed": 19.5, "hp": 125},
				]
			_queue_wave_zombies(extra_zombies)

		TutorialStep.STEP_4_FINAL_WAVE:
			unlocked_units.assign(available_units)
			highlighted_unit_id = ""
			grid_board.clear_tutorial_cell_guide()
			hud.show_wave_banner(LocaleManager.t("ui.banners.final_wave"))
			_show_localized_dialogue("ui.speakers.than_nong", "ch1.tutorial.step4_dialogue", "", true, true)
			var final_zombies: Array[Dictionary] = _get_tutorial_wave_zombies(1, 0)
			if final_zombies.is_empty():
				final_zombies = [
					{"type": "zombie_co_dai", "row": 2, "delay": 2.5, "speed": 15.5, "hp": 125},
					{"type": "zombie_co_dai", "row": 0, "delay": 4.8, "speed": 16.0, "hp": 125},
					{"type": "zombie_co_dai", "row": 4, "delay": 5.2, "speed": 16.5, "hp": 125},
					{"type": "zombie_co_dai", "row": 1, "delay": 5.5, "speed": 17.0, "hp": 125},
					{"type": "zombie_co_dai", "row": 3, "delay": 5.8, "speed": 17.5, "hp": 125},
				]
			_queue_wave_zombies(final_zombies)

		TutorialStep.STEP_5_COMPLETED:
			_end_game(true)

	_sync_ui()


func _get_tutorial_wave_zombies(wave_idx: int, start_from: int) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if wave_idx >= _waves.size() or not (_waves[wave_idx] is Dictionary):
		return list
	var wave: Dictionary = _waves[wave_idx]
	var interval: float = float(wave.get("spawn_interval", 5.2))
	var delay_before: float = float(wave.get("delay_before", 2.5))
	var raw_z: Variant = wave.get("zombies", [])
	if raw_z is Array:
		for i in range(start_from, raw_z.size()):
			if raw_z[i] is Dictionary:
				var item: Dictionary = (raw_z[i] as Dictionary).duplicate()
				if not item.has("delay"):
					item["delay"] = maxf(1.8, delay_before) if i == start_from else interval
				list.append(item)
	return list


func _trigger_step3_zombie_alert() -> void:
	if _step3_zombie_triggered or tutorial_step != TutorialStep.STEP_2_PLACE_RUOU:
		return
	_step3_zombie_triggered = true
	unlocked_units = ["ruou_so_khai"]
	highlighted_unit_id = "ruou_so_khai"
	grid_board.set_tutorial_cell_guide(RUOU_TARGET_CELL, true)
	_show_localized_dialogue("ui.speakers.alert", "ch1.tutorial.step2_alert", "", false, true)
	_first_tutorial_zombie = _spawn_zombie(TUTORIAL_ROW, 15.0, 650.0, "zombie_co_dai", 125)
	_sync_ui()


# ==============================================================================
# SINH ZOMBIE, BOSS TÔN TỬ & ĐIỀU PHỐI ĐỢT TẤN CÔNG
# ==============================================================================

func _queue_wave_zombies(entries: Array[Dictionary]) -> void:
	for item in entries:
		_pending_zombie_queue.append(item)
	if wave_spawn_timer.is_stopped() and not _pending_zombie_queue.is_empty():
		var first_delay: float = float(_pending_zombie_queue[0].get("delay", 1.5))
		wave_spawn_timer.start(first_delay)


func _on_wave_spawn_timeout() -> void:
	if is_game_ended:
		return

	if not is_tutorial_mode:
		if _waiting_for_intro_dismiss:
			_begin_startup_grace()
			return
		if _in_startup_grace:
			_in_startup_grace = false
			_current_wave_index = 0
			_begin_current_standard_wave()
			return
		if _waiting_for_next_wave:
			_begin_current_standard_wave()
			return

	if _pending_zombie_queue.is_empty():
		return

	var next_item: Dictionary = _pending_zombie_queue.pop_front()
	var preferred_row: int = int(next_item.get("row", -1))
	var z_type: String = str(next_item.get("type", "zombie_co_dai"))
	var is_boss_type: bool = BOSS_TYPES.has(z_type)
	var is_standard_final: bool = (
		not is_tutorial_mode
		and _current_wave_index >= 0
		and _current_wave_index < _waves.size()
		and bool((_waves[_current_wave_index] as Dictionary).get("is_final", false))
	)
	var lock_row: bool = (
		is_boss_type
		or bool(next_item.get("lock_row", false))
		or (is_tutorial_mode and tutorial_step < TutorialStep.STEP_4_FINAL_WAVE)
	)

	var lane_row: int
	if is_tutorial_mode and tutorial_step == TutorialStep.STEP_4_FINAL_WAVE:
		lane_row = _pick_single_occupancy_lane(preferred_row)
	else:
		lane_row = _pick_controlled_random_lane(preferred_row, is_standard_final, lock_row, z_type)

	# Nếu mọi hàng đều vừa mới sinh zombie sát mép phải, tạm hoãn ngắn để tránh dồn cục chồng lên nhau
	if lane_row < 0:
		_pending_zombie_queue.push_front(next_item)
		wave_spawn_timer.start(1.15)
		return

	var spd: float = float(next_item.get("speed", 19.0))
	var z_hp: int = int(next_item.get("hp", -1))
	var spawned_z: Area2D = _spawn_zombie(lane_row, spd, -1.0, z_type, z_hp)
	if spawned_z != null:
		if next_item.has("command_types") and spawned_z.has_method("configure_command_roster"):
			var raw_roster: Variant = next_item.get("command_types", [])
			var cmd_cnt: int = int(next_item.get("command_count", 2))
			if raw_roster is Array:
				spawned_z.configure_command_roster(raw_roster as Array, cmd_cnt)
		if next_item.has("command_dmg_reduction") and spawned_z.has_method("configure_durability"):
			spawned_z.configure_durability(float(next_item.get("command_dmg_reduction", 0.0)))
		if z_type == "zombie_tuong_chi_huy":
			var default_bg: int = 2 if (current_chapter == 2 and current_level >= 4) else 0
			var bg_count: int = int(next_item.get("bodyguard_count", default_bg))
			if bg_count > 0:
				_spawn_commander_bodyguards(spawned_z, lane_row, bg_count)
		if bool(next_item.get("supreme_commander", false)) and spawned_z.has_method("enable_supreme_commander_mode"):
			var hold_pos_x: float = float(next_item.get("hold_x", 935.0))
			spawned_z.enable_supreme_commander_mode(hold_pos_x)
			_active_supreme_darius = spawned_z
	_record_lane_spawn(lane_row)

	if not _pending_zombie_queue.is_empty():
		var min_next_gap: float = 1.4 if is_standard_final else (3.0 if _current_wave_index == 0 else 1.8)
		var next_delay: float = maxf(min_next_gap, float(_pending_zombie_queue[0].get("delay", 4.0)))
		wave_spawn_timer.start(next_delay)
	elif not is_tutorial_mode:
		_schedule_next_standard_wave()


func _record_lane_spawn(lane_row: int) -> void:
	if lane_row < 0 or lane_row >= GridBoard.ROWS:
		return
	_lane_last_spawn_time[lane_row] = _elapsed_battle_time
	_lane_spawn_counts[lane_row] += 1
	_recent_spawn_lanes.append(lane_row)
	if _recent_spawn_lanes.size() > 4:
		_recent_spawn_lanes.pop_front()
	_last_random_row = lane_row


func _is_lane_spawn_clear(lane_row: int, is_final: bool) -> bool:
	if lane_row < 0 or lane_row >= GridBoard.ROWS:
		return false
	var min_cd: float = MIN_SAME_LANE_SPAWN_CD_FINAL if is_final else MIN_SAME_LANE_SPAWN_CD_NORMAL
	if (_elapsed_battle_time - _lane_last_spawn_time[lane_row]) < min_cd:
		return false
	var zombies: Array[Node] = get_tree().get_nodes_in_group("zombies")
	for zombie in zombies:
		if not is_instance_valid(zombie) or zombie.is_dead:
			continue
		if zombie.row == lane_row and zombie.global_position.x >= ZOMBIE_SPAWN_X - MIN_SAME_LANE_SPAWN_GAP_X:
			return false
	return true


func _count_player_units_by_row() -> Array[int]:
	var row_units: Array[int] = [0, 0, 0, 0, 0]
	for u in get_tree().get_nodes_in_group("units"):
		if not is_instance_valid(u):
			continue
		var r_val: Variant = u.get("row")
		if r_val != null:
			var r_idx: int = int(r_val)
			if r_idx >= 0 and r_idx < GridBoard.ROWS:
				row_units[r_idx] += 1
	return row_units


func _pick_controlled_random_lane(preferred_row: int, is_final: bool, lock_row: bool, z_type: String = "") -> int:
	if lock_row:
		var target: int = clampi(preferred_row if preferred_row >= 0 else 2, 0, GridBoard.ROWS - 1)
		if is_tutorial_mode or _is_lane_spawn_clear(target, true):
			return target
		return -1

	var clear_rows: Array[int] = []
	for r in range(GridBoard.ROWS):
		if _is_lane_spawn_clear(r, is_final):
			clear_rows.append(r)
	if clear_rows.is_empty():
		return -1

	var active_counts: Array[int] = [0, 0, 0, 0, 0]
	var spear_counts: Array[int] = [0, 0, 0, 0, 0]
	var zombies: Array[Node] = get_tree().get_nodes_in_group("zombies")
	for zombie in zombies:
		if not is_instance_valid(zombie) or zombie.is_dead:
			continue
		if zombie.row >= 0 and zombie.row < GridBoard.ROWS:
			active_counts[zombie.row] += 1
			if zombie.is_in_group("phalanx_spearmen"):
				spear_counts[zombie.row] += 1

	var player_units: Array[int] = _count_player_units_by_row()
	var min_hist: int = 99999
	for r in clear_rows:
		min_hist = mini(min_hist, _lane_spawn_counts[r])

	var last_lane: int = _recent_spawn_lanes[_recent_spawn_lanes.size() - 1] if not _recent_spawn_lanes.is_empty() else -1
	var prev_lane: int = _recent_spawn_lanes[_recent_spawn_lanes.size() - 2] if _recent_spawn_lanes.size() >= 2 else -1

	# Tính trọng số phân tán ngẫu nhiên có kiểm soát + chiến thuật thích ứng theo màn & thời tiết Chương 2
	var scored: Array[Dictionary] = []
	for r in clear_rows:
		var score: float = 100.0
		# Chống lặp liên tiếp cùng 1 hàng và chống dồn cục theo lịch sử gần đây
		if r == last_lane:
			score -= 42.0 if stage_tactic == "fog_ambush" else 55.0
		if r == prev_lane:
			score -= 14.0 if stage_tactic == "fog_ambush" else 22.0
		var recent_hits: int = 0
		for rl in _recent_spawn_lanes:
			if rl == r:
				recent_hits += 1
		score -= float(recent_hits) * (12.0 if stage_tactic == "fog_ambush" else 18.0)

		# Đợt đầu giữ nhịp thưa, tránh ra liên tiếp 2 hàng kề sát nhau
		if _current_wave_index == 0 and last_lane >= 0 and absi(r - last_lane) <= 1 and stage_tactic != "river_fords":
			score -= 10.0

		# Ưu tiên hàng ít zombie đang sống và cân bằng tổng lượt sinh giữa 5 hàng
		score -= float(active_counts[r]) * 16.0
		score -= float(_lane_spawn_counts[r] - min_hist) * 7.0

		# Chiến thuật thích ứng tự nhiên theo từng màn Chương 2 (Màn 5 -> Màn 9)
		match stage_tactic:
			"river_fords":
				# Màn 5 (Sông ban ngày): dồn quân qua 3 bến vượt / cầu gỗ & bậc đá nông (hàng 1, 2, 3)
				if r >= 1 and r <= 3:
					score += 28.0
				else:
					score -= 14.0
			"night_stealth_raid":
				# Màn 6 (Đêm trăng qua sông): Cuồng Loạn đột kích những hàng người chơi phòng thủ mỏng nhất
				if z_type == "zombie_cuong_loan":
					score -= float(player_units[r]) * 16.0
					if player_units[r] == 0:
						score += 18.0
			"storm_phalanx":
				# Màn 7 (Mưa giông qua sông): Giáo Dài & Ba Tư khép chặt phalanx ở các hàng kề nhau để áp sát bờ sông
				if z_type == "zombie_cam_giao" or z_type == "zombie_ba_tu":
					var adj_spears: int = spear_counts[r]
					if r > 0:
						adj_spears += spear_counts[r - 1]
					if r < GridBoard.ROWS - 1:
						adj_spears += spear_counts[r + 1]
					if adj_spears > 0:
						score += 16.0
			"fog_ambush":
				# Màn 8 (Đêm sương mù): đánh rải rác khó lường, tăng đột biến cho toán Cuồng Loạn
				if z_type == "zombie_cuong_loan":
					score += randf_range(0.0, 26.0)
			"gaugamela_dynamic":
				# Màn 9 (Động theo pha thời tiết): Ban ngày dàn phalanx, Hoàng hôn dồn voi/giáo, Đêm bão đánh sườn mỏng
				if weather_controller != null and weather_controller.is_night:
					if z_type == "zombie_cuong_loan":
						score -= float(player_units[r]) * 14.0
				elif weather_controller != null and weather_controller.is_raining:
					if z_type == "zombie_cam_giao" or z_type == "zombie_cuoi_voi":
						if r >= 1 and r <= 3:
							score += 14.0
				else:
					if z_type == "zombie_cam_giao" and spear_counts[r] > 0:
						score += 10.0

		# Nhiễu ngẫu nhiên để hướng tấn công luôn biến hóa, không tuyến tính dễ đoán
		var jitter_max: float = 36.0 if stage_tactic == "fog_ambush" else 22.0
		score += randf_range(0.0, jitter_max)
		scored.append({"row": r, "score": score})

	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) > float(b["score"]))

	# Chọn ngẫu nhiên có trọng số trong nhóm ứng viên tốt nhất (tối đa 3 hàng)
	var top_n: int = mini(3, scored.size())
	var best_score: float = float(scored[0]["score"])
	var weights: Array[float] = []
	var total_w: float = 0.0
	for i in range(top_n):
		var diff: float = best_score - float(scored[i]["score"])
		var w: float = maxf(0.15, 1.0 - diff / 45.0)
		weights.append(w)
		total_w += w

	var roll: float = randf() * total_w
	var acc: float = 0.0
	for i in range(top_n):
		acc += weights[i]
		if roll <= acc:
			return int(scored[i]["row"])
	return int(scored[0]["row"])


func _pick_least_crowded_lane() -> int:
	var row_counts: Array[int] = [0, 0, 0, 0, 0]
	var zombies: Array[Node] = get_tree().get_nodes_in_group("zombies")
	for zombie in zombies:
		if not is_instance_valid(zombie) or zombie.is_dead:
			continue
		if zombie.row >= 0 and zombie.row < GridBoard.ROWS:
			row_counts[zombie.row] += 1

	var min_count: int = 9999
	for r in range(GridBoard.ROWS):
		min_count = mini(min_count, row_counts[r])

	var best_rows: Array[int] = []
	for r in range(GridBoard.ROWS):
		if row_counts[r] == min_count:
			best_rows.append(r)

	if best_rows.size() > 1 and best_rows.has(_last_random_row):
		best_rows.erase(_last_random_row)

	var picked: int = best_rows[randi() % best_rows.size()] if not best_rows.is_empty() else _pick_random_lane()
	_last_random_row = picked
	return picked


func _has_living_zombie_in_row(target_row: int) -> bool:
	var zombies: Array[Node] = get_tree().get_nodes_in_group("zombies")
	for zombie in zombies:
		if not is_instance_valid(zombie) or zombie.is_dead:
			continue
		if zombie.row == target_row:
			return true
	return false


func _pick_single_occupancy_lane(preferred_row: int) -> int:
	if preferred_row >= 0 and preferred_row < GridBoard.ROWS and not _has_living_zombie_in_row(preferred_row):
		return preferred_row
	var free_rows: Array[int] = []
	for r in range(GridBoard.ROWS):
		if not _has_living_zombie_in_row(r):
			free_rows.append(r)
	if not free_rows.is_empty():
		return free_rows[randi() % free_rows.size()]
	if preferred_row >= 0 and preferred_row < GridBoard.ROWS:
		return preferred_row
	return _pick_random_lane()


func _pick_random_lane() -> int:
	var candidate: int = randi_range(0, GridBoard.ROWS - 1)
	if candidate == _last_random_row and GridBoard.ROWS > 1:
		candidate = (candidate + randi_range(1, GridBoard.ROWS - 1)) % GridBoard.ROWS
	_last_random_row = candidate
	return candidate


func _get_zombie_scene(variant_type: String) -> PackedScene:
	match variant_type:
		"zombie_vac_go":
			return SCENE_ZOMBIE_VAC_GO
		"zombie_cung_thu":
			return SCENE_ZOMBIE_CUNG_THU
		"zombie_xe_thang":
			return SCENE_ZOMBIE_XE_THANG
		"zombie_cam_khien":
			return SCENE_ZOMBIE_CAM_KHIEN
		"zombie_ky_binh":
			return SCENE_ZOMBIE_KY_BINH
		"zombie_may_ban_da":
			return SCENE_ZOMBIE_MAY_BAN_DA
		"zombie_ton_tu":
			return SCENE_ZOMBIE_TON_TU
		"zombie_ba_tu_doi_hinh":
			return SCENE_ZOMBIE_BA_TU_DOI_HINH
		"zombie_bat_tu_ba_tu":
			return SCENE_ZOMBIE_BAT_TU_BA_TU
		"zombie_tuong_ba_tu":
			return SCENE_ZOMBIE_TUONG_BA_TU
		"zombie_cuoi_voi":
			return SCENE_ZOMBIE_CUOI_VOI
		"zombie_ba_tu":
			return SCENE_ZOMBIE_BA_TU
		"zombie_cuong_loan":
			return SCENE_ZOMBIE_CUONG_LOAN
		"zombie_cam_giao":
			return SCENE_ZOMBIE_CAM_GIAO
		"zombie_tuong_chi_huy":
			return SCENE_ZOMBIE_TUONG_CHI_HUY
		"vua_darius":
			return SCENE_VUA_DARIUS
		_:
			return SCENE_ZOMBIE


func _spawn_zombie(
	lane_row: int,
	custom_speed: float = 19.0,
	hold_x: float = -1.0,
	variant_type: String = "zombie_co_dai",
	custom_hp: int = -1
) -> Area2D:
	var spawn_pos := Vector2(ZOMBIE_SPAWN_X, grid_board.get_row_center_y(lane_row))
	var z_scene: PackedScene = _get_zombie_scene(variant_type)
	var zombie: Area2D = z_scene.instantiate()
	zombies_layer.add_child(zombie)
	zombie.house_boundary_x = grid_board.get_house_breach_x(lane_row)
	zombie.setup(lane_row, spawn_pos, custom_speed, hold_x)
	if z_scene == SCENE_ZOMBIE and zombie.has_method("apply_variant"):
		zombie.apply_variant(variant_type, custom_hp)
	elif custom_hp > 0:
		zombie.max_hp = custom_hp
		zombie.current_hp = custom_hp
	if enable_formation_synergy and zombie.has_method("enable_formation_synergy"):
		zombie.enable_formation_synergy()
	if zombie.has_signal("fire_arrow"):
		zombie.fire_arrow.connect(_on_zombie_fire_arrow)
	if zombie.has_signal("launch_boulder"):
		zombie.launch_boulder.connect(_on_zombie_launch_boulder)
	if zombie.has_signal("ladder_deployed_spawn_zombie"):
		zombie.ladder_deployed_spawn_zombie.connect(_on_xe_thang_spawn_zombie)
	if zombie.has_signal("commander_formation_order"):
		zombie.commander_formation_order.connect(_on_commander_formation_order)
	if zombie.has_signal("boss_hp_changed"):
		_boss_bar_active = true
		_active_boss_hp = zombie.current_hp
		_active_boss_max_hp = zombie.max_hp
		var boss_name_key: String = "ch2.boss_name" if current_chapter == 2 else "ch1.boss_name"
		hud.show_boss_bar(LocaleManager.t(boss_name_key), zombie.current_hp, zombie.max_hp)
		zombie.boss_hp_changed.connect(_on_boss_hp_changed)
		if zombie.has_signal("boss_skill_bat_quai"):
			zombie.boss_skill_bat_quai.connect(_on_boss_skill_bat_quai)
		if zombie.has_signal("boss_skill_rally"):
			zombie.boss_skill_rally.connect(_on_boss_skill_rally)
		if zombie.has_signal("boss_summon_commander"):
			zombie.boss_summon_commander.connect(_on_darius_summon_commander)
		zombie.died.connect(_on_boss_died)
	zombie.died.connect(_on_zombie_died)
	zombie.reached_house.connect(_on_zombie_reached_house)
	zombies_spawned += 1

	# Khi gặp loại Zombie mới lần đầu (Màn 2-6), tạm dừng game + bật vòng sáng chỉ vào zombie
	if not is_tutorial_mode and DISCOVERABLE_ZOMBIES.has(variant_type):
		_try_show_discovery(variant_type, true, zombie.global_position)

	return zombie


func _on_zombie_fire_arrow(lane_row: int, spawn_pos: Vector2, damage: int, is_skewed: bool) -> void:
	if is_game_ended:
		return
	var arrow: Area2D = SCENE_MUI_TEN_ZOMBIE.instantiate()
	projectiles_layer.add_child(arrow)
	arrow.setup(lane_row, spawn_pos, damage, is_skewed)


func _on_zombie_launch_boulder(lane_row: int, start_pos: Vector2, target_pos: Vector2, damage: int) -> void:
	if is_game_ended:
		return
	var boulder: Node2D = SCENE_DA_NEM_ZOMBIE.instantiate()
	projectiles_layer.add_child(boulder)
	boulder.setup(lane_row, start_pos, target_pos, damage)


func _on_xe_thang_spawn_zombie(lane_row: int, spawn_pos: Vector2) -> void:
	if is_game_ended:
		return
	# Zombie Xe Thang vừa bắc thang xong và tự xóa (không emit died) ->
	# spawn 1 Zombie Cổ Đại thường thế chỗ ngay ô bên trái vật cản, giữ nguyên tổng đếm thắng màn
	var spawned_zombie: Area2D = SCENE_ZOMBIE.instantiate()
	zombies_layer.add_child(spawned_zombie)
	spawned_zombie.house_boundary_x = grid_board.get_house_breach_x(lane_row)
	var corrected_pos := Vector2(spawn_pos.x, grid_board.get_row_center_y(lane_row))
	spawned_zombie.setup(lane_row, corrected_pos, 18.5, -1.0)
	spawned_zombie.died.connect(_on_zombie_died)
	spawned_zombie.reached_house.connect(_on_zombie_reached_house)


func _on_boss_hp_changed(cur_hp: int, max_hp_val: int) -> void:
	_active_boss_hp = cur_hp
	_active_boss_max_hp = max_hp_val
	var boss_name_key: String = "ch2.boss_name" if current_chapter == 2 else "ch1.boss_name"
	hud.update_boss_bar(LocaleManager.t(boss_name_key), cur_hp, max_hp_val)


func _on_boss_died() -> void:
	_boss_bar_active = false
	_active_supreme_darius = null
	hud.hide_boss_bar()


func _count_active_group_zombies(group_name: String) -> int:
	var count: int = 0
	for n in get_tree().get_nodes_in_group(group_name):
		if is_instance_valid(n) and not n.is_dead:
			count += 1
	return count


func _on_commander_formation_order(commander_row: int, commander_pos: Vector2, roster: Array, spawn_count: int) -> void:
	if is_game_ended or roster.is_empty():
		return
	var active_cmd_escorts: int = _count_active_group_zombies("commander_escorts")
	var slots_left: int = mini(spawn_count, MAX_COMMANDER_ESCORT_COUNT - active_cmd_escorts)
	if slots_left <= 0:
		hud.show_wave_banner(LocaleManager.t("ch2.banners.commander_rally"), Color(1.0, 0.78, 0.28, 1.0))
		return

	var base_x: float = clampf(commander_pos.x + 28.0, grid_board.grid_origin.x + 240.0, ZOMBIE_SPAWN_X - 18.0)
	var candidate_offsets: Array[Vector2i] = [
		Vector2i(-1, -18),
		Vector2i(1, -18),
		Vector2i(0, 56),
	]
	if stage_tactic == "river_fords":
		# Màn 5 (Sông ban ngày): Tướng dồn quân thành hàng dọc qua các bến vượt nông (hàng 1, 2, 3)
		candidate_offsets = [
			Vector2i(0, -48),
			Vector2i(0, 48),
			Vector2i(1 if commander_row < 2 else -1, -12),
		]
	elif stage_tactic == "fog_ambush":
		# Màn 8 (Đêm sương mù): Tướng chia quân rải rác khó đoán qua nhiều hàng cách xa nhau
		candidate_offsets = [
			Vector2i(-2, 16),
			Vector2i(2, 16),
			Vector2i(1 if randf() < 0.5 else -1, 44),
		]

	var player_units_by_row: Array[int] = _count_player_units_by_row()
	var weakest_row: int = 0
	for r_i in range(1, GridBoard.ROWS):
		if player_units_by_row[r_i] < player_units_by_row[weakest_row]:
			weakest_row = r_i

	var spawned_now: int = 0
	for i in range(candidate_offsets.size()):
		if spawned_now >= slots_left:
			break
		var target_row: int = clampi(commander_row + candidate_offsets[i].x, 0, GridBoard.ROWS - 1)
		if stage_tactic == "river_fords":
			target_row = clampi(target_row, 1, 3)
		elif stage_tactic == "night_stealth_raid" and i == 0:
			target_row = weakest_row
		elif i < 2 and candidate_offsets[i].x != 0 and target_row == commander_row:
			continue
		var spawn_x: float = clampf(base_x + float(candidate_offsets[i].y), grid_board.grid_origin.x + 200.0, ZOMBIE_SPAWN_X)
		var target_pos := Vector2(spawn_x, grid_board.get_row_center_y(target_row))
		if _has_zombie_near_pos(target_pos, 54.0):
			continue
		var pick_type: String = str(roster[(spawned_now + randi()) % roster.size()])
		if stage_tactic == "night_stealth_raid" and i == 0 and roster.has("zombie_cuong_loan"):
			pick_type = "zombie_cuong_loan"
		elif stage_tactic == "storm_phalanx" and roster.has("zombie_cam_giao") and spawned_now < 2:
			pick_type = "zombie_cam_giao"
		var z_spd: float = _default_speed_for_type(pick_type)
		var z_hp: int = _default_hp_for_type(pick_type)
		var troop: Area2D = _spawn_boss_escort(target_row, target_pos, z_spd, pick_type, z_hp)
		if troop != null:
			troop.add_to_group("commander_escorts")
			if troop.has_method("apply_commander_order"):
				troop.apply_commander_order(8.0, commander_pos.x - 36.0)
			_spawn_bat_quai_summon_fx(target_pos)
			spawned_now += 1

	if spawned_now > 0:
		hud.show_wave_banner(
			LocaleManager.t("ch2.banners.commander_assemble", {"count": spawned_now}),
			Color(1.0, 0.68, 0.24, 1.0)
		)
		_sync_ui()


func _on_darius_summon_commander(boss_row: int, boss_pos: Vector2, wave_idx: int, is_final: bool) -> void:
	if is_game_ended:
		return
	var active_cmds: int = _count_active_group_zombies("commander_zombies")
	var desired: int = 2 if is_final else 1
	var max_allowed: int = 3 if is_final else MAX_ACTIVE_COMMANDERS
	var to_spawn: int = mini(desired, max_allowed - active_cmds)

	# Đội hình nghe lệnh theo từng đợt của Màn 9 leo thang mạnh về Đợt Cuối
	var roster_for_wave: Array = ["zombie_ba_tu", "zombie_cam_giao"]
	if wave_idx >= 2:
		roster_for_wave.append("zombie_cuong_loan")
	if wave_idx >= 3 or is_final:
		roster_for_wave.append("zombie_cuoi_voi")
		roster_for_wave.append("zombie_cung_thu")

	var lane_choices: Array[int] = [
		clampi(boss_row - 1, 0, GridBoard.ROWS - 1),
		clampi(boss_row + 1, 0, GridBoard.ROWS - 1),
		boss_row,
	]
	var spawned_cmds: int = 0
	for r_lane in lane_choices:
		if spawned_cmds >= to_spawn:
			break
		var sx: float = clampf(boss_pos.x - 34.0 + float(spawned_cmds) * 24.0, grid_board.grid_origin.x + 260.0, ZOMBIE_SPAWN_X - 24.0)
		var pos := Vector2(sx, grid_board.get_row_center_y(r_lane))
		var cmd: Area2D = _spawn_boss_escort(r_lane, pos, 15.5, "zombie_tuong_chi_huy", 1360 if is_final else 1180)
		if cmd != null:
			if cmd.has_method("configure_command_roster"):
				cmd.configure_command_roster(roster_for_wave, 3 if is_final else 2)
			if cmd.has_method("configure_durability"):
				cmd.configure_durability(0.25)
			if cmd.has_signal("commander_formation_order"):
				cmd.commander_formation_order.connect(_on_commander_formation_order)
			_spawn_commander_bodyguards(cmd, r_lane, 2)
			_spawn_bat_quai_summon_fx(pos)
			spawned_cmds += 1

	if is_final:
		hud.show_wave_banner(LocaleManager.t("ch2.banners.darius_final_march"), Color(1.0, 0.30, 0.24, 1.0))
	elif spawned_cmds > 0:
		hud.show_wave_banner(
			LocaleManager.t("ch2.banners.darius_call_commander", {"count": spawned_cmds}),
			Color(0.96, 0.52, 0.92, 1.0)
		)
	else:
		hud.show_wave_banner(LocaleManager.t("ch2.banners.darius_royal_order"), Color(0.96, 0.62, 0.92, 1.0))
	_sync_ui()


func _spawn_commander_bodyguards(commander: Area2D, commander_row: int, bodyguard_count: int) -> void:
	if is_game_ended or commander == null or not is_instance_valid(commander):
		return
	var clamped_row: int = clampi(commander_row, 0, GridBoard.ROWS - 1)
	var cmd_x: float = commander.global_position.x
	var min_x: float = grid_board.grid_origin.x + 190.0
	var max_x: float = ZOMBIE_SPAWN_X - 18.0

	# Lính chắn đạn #1: Cầm Giáo đứng ngay phía trước cùng hàng để hứng đạn trực diện thay Tướng
	# Lính chắn đạn #2: Chiến Binh Ba Tư / Cầm Giáo đứng chéo hàng kề bên bảo vệ sườn đội hình
	var flank_row: int = clamped_row - 1 if clamped_row > 0 else clamped_row + 1
	var alt_flank_row: int = clamped_row + 1 if clamped_row < GridBoard.ROWS - 1 else clamped_row - 1
	var slots: Array[Dictionary] = [
		{"row": clamped_row, "x": clampf(cmd_x - 68.0, min_x, max_x), "type": "zombie_cam_giao", "hp": 310},
		{"row": flank_row, "x": clampf(cmd_x - 46.0, min_x, max_x), "type": "zombie_ba_tu", "hp": 280},
		{"row": alt_flank_row, "x": clampf(cmd_x - 46.0, min_x, max_x), "type": "zombie_cam_giao", "hp": 295},
	]

	var spawned: int = 0
	var want: int = clampi(bodyguard_count, 1, 2)
	for s in slots:
		if spawned >= want:
			break
		var r: int = clampi(int(s["row"]), 0, GridBoard.ROWS - 1)
		var pos := Vector2(float(s["x"]), grid_board.get_row_center_y(r))
		if _has_zombie_near_pos(pos, 46.0):
			# Dịch nhẹ sang trái 34px nếu trùng điểm để không bao giờ chồng đè lên nhau
			pos.x = clampf(pos.x - 34.0, min_x, max_x)
			if _has_zombie_near_pos(pos, 44.0):
				continue
		var z_type: String = str(s["type"])
		var guard: Area2D = _spawn_boss_escort(r, pos, _default_speed_for_type(z_type), z_type, int(s["hp"]))
		if guard != null:
			guard.add_to_group("commander_escorts")
			if guard.has_method("apply_commander_order"):
				guard.apply_commander_order(9.0, clampf(cmd_x - 64.0, min_x, max_x))
			_spawn_bat_quai_summon_fx(pos)
			spawned += 1


func _default_speed_for_type(z_type: String) -> float:
	match z_type:
		"zombie_cuong_loan":
			return 33.5
		"zombie_cuoi_voi":
			return 13.5
		"zombie_cam_giao":
			return 17.5
		"zombie_ba_tu":
			return 18.5
		"zombie_cung_thu":
			return 17.5
		"zombie_tuong_chi_huy":
			return 15.5
		_:
			return 18.0


func _default_hp_for_type(z_type: String) -> int:
	match z_type:
		"zombie_cuong_loan":
			return 120
		"zombie_cuoi_voi":
			return 860
		"zombie_cam_giao":
			return 265
		"zombie_ba_tu":
			return 245
		"zombie_cung_thu":
			return 185
		"zombie_tuong_chi_huy":
			return 540
		_:
			return 140


func _on_boss_skill_rally(lane_row: int) -> void:
	if is_game_ended:
		return
	var zombies: Array[Node] = get_tree().get_nodes_in_group("zombies")
	for z in zombies:
		if not is_instance_valid(z) or z.is_dead:
			continue
		if (z.row == lane_row or z.is_in_group("boss_escorts")) and z.has_method("apply_rally_boost"):
			z.apply_rally_boost(1.35, 4.5)


func _on_boss_skill_bat_quai(boss_row: int, boss_pos: Vector2, is_milestone: bool) -> void:
	if is_game_ended:
		return

	var active_escorts: int = _count_active_boss_escorts()
	var slots_left: int = MAX_BOSS_ESCORT_COUNT - active_escorts
	if slots_left <= 0:
		hud.show_wave_banner(LocaleManager.t("ui.banners.boss_rally_push"), Color(1.0, 0.78, 0.28, 1.0))
		_on_boss_skill_rally(boss_row)
		return

	var boss_col: int = grid_board.world_x_to_col(boss_pos.x)
	var clamped_row: int = clampi(boss_row, 0, GridBoard.ROWS - 1)

	# Thế trận bao vây 4 hướng quanh Boss: Chương 1 dùng quân Cổ Đại/Cầm Khiên; Chương 2 dùng quân Ba Tư dàn đội hình
	var front_type: String
	var front_hp: int
	var flank_type: String
	var flank_hp: int
	if current_chapter == 2:
		front_type = "zombie_cam_giao"
		front_hp = 290 if is_milestone else 265
		flank_type = "zombie_cuong_loan" if is_milestone else "zombie_ba_tu"
		flank_hp = 130 if is_milestone else 245
	else:
		front_type = "zombie_cam_khien" if is_milestone else "zombie_co_dai"
		front_hp = 195 if is_milestone else 125
		flank_type = "zombie_co_dai"
		flank_hp = 125

	var rear_type: String = "zombie_cuong_loan" if current_chapter == 2 else "zombie_cung_thu"
	var rear_hp: int = 120 if current_chapter == 2 else 160
	var rear_speed: float = 32.0 if current_chapter == 2 else 17.5

	var candidates: Array[Dictionary] = [
		{"col": boss_col - 1, "row": clamped_row, "type": front_type, "speed": 17.5, "hp": front_hp, "min_col": 1},
		{"col": boss_col, "row": clamped_row - 1, "type": flank_type, "speed": 26.0 if flank_type == "zombie_cuong_loan" else 18.0, "hp": flank_hp, "min_col": 0},
		{"col": boss_col, "row": clamped_row + 1, "type": flank_type, "speed": 26.0 if flank_type == "zombie_cuong_loan" else 18.0, "hp": flank_hp, "min_col": 0},
		{"col": boss_col + 1, "row": clamped_row, "type": rear_type, "speed": rear_speed, "hp": rear_hp, "min_col": 0},
	]

	var spawned_count: int = 0
	for slot in candidates:
		if spawned_count >= slots_left:
			break
		var c: int = int(slot["col"])
		var r: int = int(slot["row"])
		var min_c: int = int(slot["min_col"])
		if c < min_c or not grid_board.is_valid_cell(c, r):
			continue
		if grid_board.is_cell_occupied(c, r):
			continue
		var target_pos: Vector2 = grid_board.cell_to_center(c, r)
		if _has_zombie_near_pos(target_pos, 38.0):
			continue

		var escort: Area2D = _spawn_boss_escort(
			r,
			target_pos,
			float(slot["speed"]),
			str(slot["type"]),
			int(slot["hp"])
		)
		if escort != null:
			spawned_count += 1
			_spawn_bat_quai_summon_fx(target_pos)

	if spawned_count > 0:
		var banner_text: String
		if current_chapter == 2:
			banner_text = (
				LocaleManager.t("ch2.banners.boss_formation_milestone", {"count": spawned_count})
				if is_milestone
				else LocaleManager.t("ch2.banners.boss_formation", {"count": spawned_count})
			)
		else:
			banner_text = (
				LocaleManager.t("ui.banners.boss_bat_quai_milestone", {"count": spawned_count})
				if is_milestone
				else LocaleManager.t("ui.banners.boss_bat_quai", {"count": spawned_count})
			)
		hud.show_wave_banner(banner_text, Color(1.0, 0.80, 0.26, 1.0))
		_sync_ui()
	else:
		hud.show_wave_banner(LocaleManager.t("ui.banners.boss_speed_boost"), Color(1.0, 0.72, 0.24, 1.0))
		_on_boss_skill_rally(boss_row)


func _count_active_boss_escorts() -> int:
	var count: int = 0
	var escorts: Array[Node] = get_tree().get_nodes_in_group("boss_escorts")
	for e in escorts:
		if is_instance_valid(e) and not e.is_dead:
			count += 1
	return count


func _has_zombie_near_pos(world_pos: Vector2, min_dist: float) -> bool:
	var zombies: Array[Node] = get_tree().get_nodes_in_group("zombies")
	for z in zombies:
		if not is_instance_valid(z) or z.is_dead:
			continue
		if z.global_position.distance_to(world_pos) < min_dist:
			return true
	return false


func _spawn_boss_escort(
	lane_row: int,
	spawn_pos: Vector2,
	custom_speed: float,
	variant_type: String,
	custom_hp: int
) -> Area2D:
	var z_scene: PackedScene = _get_zombie_scene(variant_type)
	var escort: Area2D = z_scene.instantiate()
	zombies_layer.add_child(escort)
	escort.house_boundary_x = grid_board.get_house_breach_x(lane_row)
	escort.setup(lane_row, spawn_pos, custom_speed, -1.0)
	if z_scene == SCENE_ZOMBIE and escort.has_method("apply_variant"):
		escort.apply_variant(variant_type, custom_hp)
	elif custom_hp > 0:
		escort.max_hp = custom_hp
		escort.current_hp = custom_hp
	if escort.has_signal("fire_arrow"):
		escort.fire_arrow.connect(_on_zombie_fire_arrow)
	if enable_formation_synergy and escort.has_method("enable_formation_synergy"):
		escort.enable_formation_synergy()
	escort.add_to_group("boss_escorts")
	escort.died.connect(_on_zombie_died)
	escort.reached_house.connect(_on_zombie_reached_house)

	total_zombies_in_level += 1
	zombies_spawned += 1

	# Hiệu ứng binh sĩ trồi lên mượt từ trận đồ Bát Quái
	escort.scale = Vector2(0.35, 0.35)
	escort.modulate.a = 0.25
	var tw: Tween = escort.create_tween()
	tw.set_parallel(true)
	tw.tween_property(escort, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(escort, "modulate:a", 1.0, 0.24)

	return escort


func _spawn_bat_quai_summon_fx(world_pos: Vector2) -> void:
	var fx := Node2D.new()
	fx.global_position = world_pos + Vector2(0.0, 26.0)
	puddles_layer.add_child(fx)

	var ring := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(8):
		var ang: float = (TAU / 8.0) * float(i)
		pts.append(Vector2(cos(ang) * 34.0, sin(ang) * 15.0))
	ring.polygon = pts
	ring.color = Color(1.0, 0.86, 0.30, 0.65)
	fx.add_child(ring)

	var tw: Tween = fx.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector2(1.45, 1.45), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "rotation", 0.75, 0.42)
	tw.tween_property(ring, "modulate:a", 0.0, 0.42)
	tw.chain().tween_callback(fx.queue_free)


# ==============================================================================
# ĐẶT ĐƠN VỊ, HÀO RƯỢU, PHỐI HƯƠNG LIỆU (FUSION) & NÂNG CẤP
# ==============================================================================

func _is_unit_on_cooldown(unit_id: String) -> bool:
	return float(cooldown_remaining.get(unit_id, 0.0)) > 0.0


func _is_fusion_card(unit_id: String) -> bool:
	return FUSION_CARDS.has(unit_id)


func _get_valid_fusion_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var units: Array[Node] = get_tree().get_nodes_in_group("ruou_so_khai_units")
	for u in units:
		if not is_instance_valid(u) or u.is_dead:
			continue
		if u.has_method("is_fused") and not u.is_fused():
			cells.append(Vector2i(u.col, u.row))
	return cells


func _is_shovel_unlocked() -> bool:
	if is_tutorial_mode:
		# Ở Màn 1 Tutorial: khóa Xẻng trong Bước 1, 2, 3 để không đào nhầm unit bắt buộc; mở từ Bước 4 trở đi
		return tutorial_step >= TutorialStep.STEP_3_LU_AND_CART
	return true


func _on_hud_shovel_toggled() -> void:
	if is_game_ended or not _is_shovel_unlocked():
		return
	_close_upgrade_popup()
	selected_unit_id = ""
	is_shoveling_mode = not is_shoveling_mode
	_sync_ui()


func _on_hud_unit_selected(unit_id: String) -> void:
	if is_game_ended:
		return
	if not is_tutorial_mode and _waiting_for_intro_dismiss and not feature_briefings.is_empty() and not _level_briefing_shown:
		hud.hide_dialogue()
		_show_level_feature_briefings()
		return
	if not unlocked_units.has(unit_id):
		return
	if _is_unit_on_cooldown(unit_id):
		return

	is_shoveling_mode = false
	_close_upgrade_popup()

	if not is_tutorial_mode and DISCOVERABLE_UNITS.has(unit_id):
		_try_show_discovery(unit_id, false, Vector2.ZERO)

	if selected_unit_id == unit_id:
		selected_unit_id = ""
	else:
		var cost: int = UNIT_COSTS.get(unit_id, 0)
		if ngu_coc_points < cost:
			selected_unit_id = ""
		else:
			selected_unit_id = unit_id
	_sync_ui()


func _on_cancel_selection() -> void:
	_close_upgrade_popup()
	var changed: bool = false
	if selected_unit_id != "":
		selected_unit_id = ""
		changed = true
	if is_shoveling_mode:
		is_shoveling_mode = false
		changed = true
	if changed:
		_sync_ui()


func _on_dialogue_continue_pressed() -> void:
	hud.hide_dialogue()
	if _waiting_retreat_confirm:
		_waiting_retreat_confirm = false
		_finish_scripted_retreat()
		return
	if not is_tutorial_mode and _waiting_for_intro_dismiss:
		if not feature_briefings.is_empty() and not _level_briefing_shown:
			_show_level_feature_briefings()
		else:
			_begin_startup_grace()


func _on_grid_cell_clicked(col: int, row: int) -> void:
	if is_game_ended:
		return
	if not is_tutorial_mode and _waiting_for_intro_dismiss and not feature_briefings.is_empty() and not _level_briefing_shown:
		hud.hide_dialogue()
		_show_level_feature_briefings()
		return

	# Chế độ Xẻng: đào bỏ đơn vị đang nằm trên ô và hoàn trả 30% Ngũ Cốc gốc
	if is_shoveling_mode:
		_try_shovel_cell(col, row)
		return

	# Khi không cầm thẻ nào và màn cho phép Nâng Cấp (Màn 4-6): click vào Chum Ủ Men / Rượu Sơ Khai để nâng cấp
	if selected_unit_id == "":
		if enable_upgrade:
			_try_open_upgrade_for_cell(col, row)
		return

	if _is_unit_on_cooldown(selected_unit_id):
		selected_unit_id = ""
		_sync_ui()
		return

	var cost: int = UNIT_COSTS.get(selected_unit_id, 0)
	if ngu_coc_points < cost:
		selected_unit_id = ""
		_sync_ui()
		return

	# Thẻ hương liệu (Gừng Ấm / Quế Hồi): áp dụng Phối Hương Liệu lên Rượu Sơ Khai đã đặt
	if _is_fusion_card(selected_unit_id):
		_try_apply_fusion(selected_unit_id, col, row, cost)
		return

	if not grid_board.is_cell_allowed(col, row):
		return
	if not grid_board.can_place_unit_on_cell(selected_unit_id, col, row):
		if grid_board.is_river_cell(col, row):
			hud.show_wave_banner(LocaleManager.t("ch2.banners.river_place_only_trap"), Color(0.56, 0.88, 1.0, 1.0))
		return
	if grid_board.is_cell_occupied(col, row):
		return

	_place_unit(selected_unit_id, col, row, cost)


func _try_shovel_cell(col: int, row: int) -> void:
	var target: Node = grid_board.get_unit_at(col, row)
	if target == null or not is_instance_valid(target):
		is_shoveling_mode = false
		_sync_ui()
		return

	var base_cost: int = 50
	var raw_cost: Variant = target.get("cost")
	if raw_cost != null:
		base_cost = int(raw_cost)
	var refund: int = maxi(10, int(round(float(base_cost) * 0.3)))

	if _upgrade_target_unit != null and is_instance_valid(_upgrade_target_unit) and _upgrade_target_unit == target:
		_close_upgrade_popup()

	grid_board.unregister_unit(col, row)
	target.set("is_dead", true)
	if target is Area2D:
		(target as Area2D).monitorable = false
		(target as Area2D).monitoring = false

	var cell_center: Vector2 = grid_board.cell_to_center(col, row)
	_spawn_shovel_fx(cell_center, refund)

	# Hiệu ứng thu gọn biến mất mượt mà cho đơn vị vừa đào
	var vanish: Tween = target.create_tween()
	vanish.set_parallel(true)
	vanish.tween_property(target, "scale", Vector2(0.25, 0.25), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	vanish.tween_property(target, "modulate:a", 0.0, 0.16)
	vanish.finished.connect(target.queue_free)

	ngu_coc_points += refund
	hud.flash_ngu_coc()
	is_shoveling_mode = false
	_sync_ui()


func _spawn_shovel_fx(world_pos: Vector2, refund_amount: int) -> void:
	var fx_root := Node2D.new()
	fx_root.global_position = world_pos
	collectibles_layer.add_child(fx_root)

	# Bụi đất & lá nhỏ bắn tỏa quanh ô vừa đào
	var dirt_colors := [
		Color(0.56, 0.36, 0.18, 0.95),
		Color(0.44, 0.28, 0.13, 0.92),
		Color(0.45, 0.68, 0.24, 0.95),
	]
	for i in range(8):
		var clod := Polygon2D.new()
		clod.color = dirt_colors[i % dirt_colors.size()]
		clod.polygon = PackedVector2Array([Vector2(-4, -3), Vector2(4, -4), Vector2(5, 3), Vector2(-3, 4)])
		fx_root.add_child(clod)
		var angle: float = (TAU / 8.0) * float(i) + randf_range(-0.25, 0.25)
		var dist: float = randf_range(22.0, 44.0)
		var end_pos := Vector2(cos(angle) * dist, sin(angle) * dist * 0.7 - 12.0)
		var pt: Tween = fx_root.create_tween()
		pt.set_parallel(true)
		pt.tween_property(clod, "position", end_pos, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		pt.tween_property(clod, "rotation", randf_range(-3.0, 3.0), 0.36)
		pt.tween_property(clod, "modulate:a", 0.0, 0.36).set_delay(0.10)

	# Chữ nổi màu vàng hiển thị lượng Ngũ Cốc hoàn trả (+15, +23, +30...)
	var lbl := Label.new()
	lbl.text = "+%d" % refund_amount
	lbl.position = Vector2(-28.0, -24.0)
	lbl.size = Vector2(56.0, 26.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.30, 1.0))
	lbl.add_theme_color_override("font_outline_color", Color(0.20, 0.10, 0.02, 1.0))
	lbl.add_theme_constant_override("outline_size", 4)
	fx_root.add_child(lbl)

	var txt_tw: Tween = fx_root.create_tween()
	txt_tw.set_parallel(true)
	txt_tw.tween_property(lbl, "position:y", -64.0, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	txt_tw.tween_property(lbl, "modulate:a", 0.0, 0.30).set_delay(0.38)
	txt_tw.chain().tween_callback(fx_root.queue_free)


func _try_apply_fusion(spice_id: String, col: int, row: int, cost: int) -> void:
	var target: Node = grid_board.get_unit_at(col, row)
	if target == null or not target.is_in_group("ruou_so_khai_units"):
		hud.show_wave_banner(LocaleManager.t("ui.fusion.need_ruou_banner"), Color(1.0, 0.84, 0.32, 1.0))
		return
	if target.has_method("is_fused") and target.is_fused():
		hud.show_wave_banner(LocaleManager.t("ui.fusion.already_fused_banner"), Color(1.0, 0.65, 0.35, 1.0))
		return

	var fusion_mode: String = "ginger" if spice_id == "gung_am" else "spice"
	if target.has_method("apply_fusion") and target.apply_fusion(fusion_mode):
		ngu_coc_points -= cost
		cooldown_remaining[spice_id] = float(UNIT_COOLDOWNS.get(spice_id, 10.0))
		selected_unit_id = ""
		var label_text: String = LocaleManager.t("ui.fusion.ginger_success") if fusion_mode == "ginger" else LocaleManager.t("ui.fusion.spice_success")
		hud.show_wave_banner(label_text, Color(1.0, 0.85, 0.34, 1.0))
		_sync_ui()


func _try_open_upgrade_for_cell(col: int, row: int) -> void:
	var target: Node = grid_board.get_unit_at(col, row)
	if target is UnitBase and target.has_method("can_upgrade") and target.can_upgrade():
		_upgrade_target_unit = target as UnitBase
		var up_cost: int = _upgrade_target_unit.get_upgrade_cost()
		hud.show_upgrade_popup(
			_upgrade_target_unit.get_upgrade_title(),
			_upgrade_target_unit.get_upgrade_desc(),
			up_cost,
			ngu_coc_points >= up_cost,
			grid_board.cell_to_center(col, row)
		)
	else:
		_close_upgrade_popup()


func _on_upgrade_confirmed() -> void:
	if _upgrade_target_unit == null or not is_instance_valid(_upgrade_target_unit) or _upgrade_target_unit.is_dead:
		_close_upgrade_popup()
		return
	if not _upgrade_target_unit.can_upgrade():
		_close_upgrade_popup()
		return
	var up_cost: int = _upgrade_target_unit.get_upgrade_cost()
	if ngu_coc_points < up_cost:
		return
	if _upgrade_target_unit.apply_upgrade():
		ngu_coc_points -= up_cost
		hud.show_wave_banner(LocaleManager.t("ui.upgrade.success_banner"), Color(1.0, 0.88, 0.34, 1.0))
		_close_upgrade_popup()
		_sync_ui()


func _close_upgrade_popup() -> void:
	_upgrade_target_unit = null
	hud.hide_upgrade_popup()


func _place_unit(unit_id: String, col: int, row: int, cost: int) -> void:
	# Bình Rượu Vỡ: tạo vùng Hào Rượu 20s trên ô đó và lan sang 1 ô phía trước nếu trống
	if unit_id == "binh_ruou_vo":
		var jar: Node2D = SCENE_BINH_RUOU_VO.instantiate()
		puddles_layer.add_child(jar)
		jar.setup_cell(col, row, grid_board.cell_to_center(col, row))
		jar.expired.connect(_on_unit_died)
		grid_board.register_unit(col, row, jar)

		var front_col: int = col + 1
		if grid_board.is_valid_cell(front_col, row) and not grid_board.is_cell_occupied(front_col, row) and not grid_board.is_river_cell(front_col, row):
			var spill: Node2D = SCENE_HAO_RUOU.instantiate()
			puddles_layer.add_child(spill)
			spill.setup(row, grid_board.cell_to_center(front_col, row), 20.0)

		ngu_coc_points -= cost
		cooldown_remaining[unit_id] = float(UNIT_COOLDOWNS.get(unit_id, 15.0))
		selected_unit_id = ""
		_sync_ui()
		return

	var scene: PackedScene = _get_unit_scene(unit_id)
	if scene == null:
		return

	var unit: UnitBase = scene.instantiate() as UnitBase
	units_layer.add_child(unit)
	unit.setup_cell(col, row, grid_board.cell_to_center(col, row))
	unit.died.connect(_on_unit_died)

	if unit.has_signal("produce_ngu_coc"):
		unit.produce_ngu_coc.connect(_on_unit_produce_ngu_coc)
	if unit.has_signal("fire_projectile"):
		unit.fire_projectile.connect(_on_unit_fire_projectile)

	grid_board.register_unit(col, row, unit)
	ngu_coc_points -= cost
	cooldown_remaining[unit_id] = float(UNIT_COOLDOWNS.get(unit_id, unit.cooldown_time))
	selected_unit_id = ""

	if is_tutorial_mode:
		if tutorial_step == TutorialStep.STEP_1_PLACE_CHUM and unit_id == "chum_u_men":
			_enter_tutorial_step(TutorialStep.STEP_2_PLACE_RUOU)
			return
		elif tutorial_step == TutorialStep.STEP_2_PLACE_RUOU and unit_id == "ruou_so_khai":
			if is_instance_valid(_first_tutorial_zombie):
				_first_tutorial_zombie.release_tutorial_hold(16.5)
			_enter_tutorial_step(TutorialStep.STEP_3_LU_AND_CART)
			return
		elif tutorial_step == TutorialStep.STEP_3_LU_AND_CART and unit_id == "lu_dat_nung":
			highlighted_unit_id = ""
			grid_board.clear_tutorial_cell_guide()

	_sync_ui()


func _get_unit_scene(unit_id: String) -> PackedScene:
	match unit_id:
		"chum_u_men":
			return SCENE_CHUM_U_MEN
		"ruou_so_khai":
			return SCENE_RUOU_SO_KHAI
		"lu_dat_nung":
			return SCENE_LU_DAT_NUNG
		"binh_ruou_tran_men":
			return SCENE_BINH_RUOU_TRAN_MEN
		"binh_mat_ong_hy_lap":
			return SCENE_BINH_MAT_ONG_HY_LAP
		"co_sao_macedonia":
			return SCENE_CO_SAO_MACEDONIA
		"linh_sparta":
			return SCENE_LINH_SPARTA
		"binh_thanh_loc":
			return SCENE_BINH_THANH_LOC
		"ruou_u_dat":
			return SCENE_RUOU_U_DAT
		"ruou_le_nghi":
			return SCENE_RUOU_LE_NGHI
		_:
			return null


func _on_unit_died(col: int, row: int) -> void:
	if _upgrade_target_unit != null and is_instance_valid(_upgrade_target_unit) and _upgrade_target_unit.col == col and _upgrade_target_unit.row == row:
		_close_upgrade_popup()
	grid_board.unregister_unit(col, row)


func _on_unit_produce_ngu_coc(origin_pos: Vector2, landing_pos: Vector2) -> void:
	if is_game_ended:
		return
	var can_despawn: bool = (not is_tutorial_mode) or tutorial_step >= TutorialStep.STEP_3_LU_AND_CART
	var ngu_coc: Node2D = SCENE_NGU_COC.instantiate()
	collectibles_layer.add_child(ngu_coc)
	ngu_coc.setup_pop(origin_pos, landing_pos, can_despawn)
	ngu_coc.collected.connect(_on_ngu_coc_collected)


func _on_unit_fire_projectile(lane_row: int, spawn_pos: Vector2, damage: int, fusion_mode: String) -> void:
	if is_game_ended:
		return
	var projectile: Area2D = SCENE_GIOT_RUOU.instantiate()
	projectiles_layer.add_child(projectile)
	projectile.setup(lane_row, spawn_pos, damage, fusion_mode)


func _spawn_sky_ngu_coc(start_pos: Vector2, target_y: float, can_despawn: bool = true, tutorial_hint: bool = false) -> void:
	var ngu_coc: Node2D = SCENE_NGU_COC.instantiate()
	collectibles_layer.add_child(ngu_coc)
	ngu_coc.setup_falling(start_pos, target_y, can_despawn, tutorial_hint)
	ngu_coc.collected.connect(_on_ngu_coc_collected)


func _on_sky_ngu_coc_timeout() -> void:
	if is_game_ended:
		return
	var rect: Rect2 = grid_board.get_grid_rect()
	var drop_x: float = randf_range(rect.position.x + 56.0, rect.end.x - 56.0)
	var target_y: float = randf_range(rect.position.y + 48.0, rect.end.y - 48.0)
	var can_despawn: bool = (not is_tutorial_mode) or tutorial_step >= TutorialStep.STEP_3_LU_AND_CART
	var hint: bool = is_tutorial_mode and tutorial_step == TutorialStep.STEP_2_PLACE_RUOU and not _step3_zombie_triggered
	_spawn_sky_ngu_coc(Vector2(drop_x, 76.0), target_y, can_despawn, hint)

	var next_interval: float = 3.6 if hint else sky_drop_interval
	sky_ngu_coc_timer.start(next_interval)


func _on_ngu_coc_collected(amount: int) -> void:
	ngu_coc_points += amount
	hud.flash_ngu_coc()

	if is_tutorial_mode:
		if tutorial_step == TutorialStep.STEP_0_COLLECT_GRAIN and ngu_coc_points >= 50:
			_enter_tutorial_step(TutorialStep.STEP_1_PLACE_CHUM)
			return
		elif tutorial_step == TutorialStep.STEP_2_PLACE_RUOU and not _step3_zombie_triggered and ngu_coc_points >= 100:
			_trigger_step3_zombie_alert()
			return

	_sync_ui()


func _on_cart_activated(_lane_row: int) -> void:
	var banner_key: String = "ch2.banners.spartan_charge" if current_chapter == 2 else "ui.banners.cart_launched"
	hud.show_wave_banner(LocaleManager.t(banner_key), Color(1.0, 0.85, 0.28, 1.0))


func _on_zombie_died() -> void:
	zombies_defeated += 1
	_sync_ui()

	if is_game_ended:
		return

	if is_tutorial_mode:
		if tutorial_step == TutorialStep.STEP_3_LU_AND_CART and zombies_defeated >= _tutorial_initial_count:
			_enter_tutorial_step(TutorialStep.STEP_4_FINAL_WAVE)
		elif tutorial_step == TutorialStep.STEP_4_FINAL_WAVE and zombies_defeated >= total_zombies_in_level:
			_enter_tutorial_step(TutorialStep.STEP_5_COMPLETED)
	else:
		if _check_scripted_retreat_on_progress():
			return
		if zombies_defeated >= total_zombies_in_level and total_zombies_in_level > 0:
			_end_game(true)
			return
		if _waiting_for_next_wave and not _in_startup_grace and zombies_spawned > 0 and zombies_defeated >= zombies_spawned and wave_spawn_timer.time_left > 3.2:
			wave_spawn_timer.start(2.8)


func _on_zombie_reached_house() -> void:
	if is_game_ended:
		return
	if not _scripted_retreat_cfg.is_empty() and not _retreat_triggered and bool(_scripted_retreat_cfg.get("trigger_on_any_breach", true)):
		_trigger_scripted_retreat()
		return
	_end_game(false)


func _check_scripted_retreat_on_progress() -> bool:
	if _scripted_retreat_cfg.is_empty() or _retreat_triggered:
		return false
	var req_wave: int = int(_scripted_retreat_cfg.get("trigger_wave_index", 1))
	var req_defeated: int = int(_scripted_retreat_cfg.get("trigger_after_defeated", 5))
	if _current_wave_index >= req_wave and zombies_defeated >= req_defeated:
		_trigger_scripted_retreat()
		return true
	return false


func _trigger_scripted_retreat() -> void:
	if _retreat_triggered or is_game_ended:
		return
	_retreat_triggered = true
	_waiting_retreat_confirm = true
	sky_ngu_coc_timer.stop()
	wave_spawn_timer.stop()
	_pending_zombie_queue.clear()
	_close_upgrade_popup()
	is_shoveling_mode = false
	selected_unit_id = ""
	_sync_ui()

	var banner_key: String = str(_scripted_retreat_cfg.get("banner_key", "ch2.banners.tactical_retreat"))
	var speaker_key: String = str(_scripted_retreat_cfg.get("dialogue_speaker_key", "ui.speakers.alexander"))
	var text_key: String = str(_scripted_retreat_cfg.get("dialogue_text_key", "ch2.levels.1.retreat_dialogue"))
	hud.show_wave_banner(LocaleManager.t(banner_key), Color(1.0, 0.72, 0.24, 1.0))
	_show_localized_dialogue(speaker_key, text_key, "", true, true)
	get_tree().paused = true


func _finish_scripted_retreat() -> void:
	is_game_ended = true
	hud.close_pause_menu(false)
	hud.close_restart_confirm()
	hud.close_discovery_force(false)
	hud.hide_dialogue()
	hud.hide_boss_bar()
	GameProgress.mark_level_completed(current_chapter, current_level)
	var has_next: bool = GameProgress.has_next_level(current_chapter, current_level)
	var next_lvl: int = current_level + 1
	var title_key: String = str(_scripted_retreat_cfg.get("end_title_key", "ch2.end.retreat_title"))
	var desc_key: String = str(_scripted_retreat_cfg.get("end_desc_key", "ch2.end.retreat_desc"))
	hud.show_end_screen(
		LocaleManager.t(title_key),
		LocaleManager.t(desc_key, {"next": next_lvl}),
		true,
		LocaleManager.t("ui.end.next_level_btn", {"next": next_lvl}),
		has_next,
		LocaleManager.t("ui.end.restart_btn")
	)
	get_tree().paused = true


# ==============================================================================
# KẾT THÚC MÀN & CHUYỂN MÀN KẾ TIẾP
# ==============================================================================

func _end_game(victory: bool) -> void:
	is_game_ended = true
	selected_unit_id = ""
	is_shoveling_mode = false
	highlighted_unit_id = ""
	_close_upgrade_popup()
	hud.close_pause_menu(false)
	hud.close_restart_confirm()
	hud.close_discovery_force(false)
	sky_ngu_coc_timer.stop()
	wave_spawn_timer.stop()
	grid_board.clear_tutorial_cell_guide()
	hud.hide_dialogue()
	hud.hide_boss_bar()
	_sync_ui()

	if victory:
		GameProgress.mark_level_completed(current_chapter, current_level)
		var has_next: bool = GameProgress.has_next_level(current_chapter, current_level)
		var next_lvl: int = current_level + 1
		var title: String
		if has_next:
			title = LocaleManager.t("ui.end.win_title")
		elif current_chapter == 2:
			title = LocaleManager.t("ch2.end.prologue_win_title")
		else:
			title = LocaleManager.t("ui.end.win_ch1_title")
		var desc: String
		if is_tutorial_mode:
			desc = LocaleManager.t("ui.end.win_tutorial_desc", {"next": next_lvl})
		elif has_next:
			desc = LocaleManager.t("ui.end.win_level_desc", {
				"chapter": current_chapter,
				"level": current_level,
				"title": level_title,
				"next": next_lvl,
			})
		elif current_chapter == 2:
			desc = LocaleManager.t("ch2.end.prologue_win_desc")
		else:
			desc = LocaleManager.t("ui.end.win_ch1_desc")

		hud.show_end_screen(
			title,
			desc,
			true,
			LocaleManager.t("ui.end.next_level_btn", {"next": next_lvl}),
			has_next,
			LocaleManager.t("ui.end.restart_btn")
		)
	else:
		var fail_desc: String = (
			LocaleManager.t("ui.end.lose_tutorial_desc")
			if is_tutorial_mode
			else LocaleManager.t("ui.end.lose_level_desc", {"chapter": current_chapter, "level": current_level})
		)
		hud.show_end_screen(
			LocaleManager.t("ui.end.lose_title"),
			fail_desc,
			false,
			"",
			false,
			LocaleManager.t("ui.end.restart_tutorial_btn") if is_tutorial_mode else LocaleManager.t("ui.end.restart_level_btn")
		)
	get_tree().paused = true


func _on_restart_requested() -> void:
	hud.close_unit_select()
	hud.close_pause_menu(false)
	hud.close_restart_confirm()
	hud.close_discovery_force(false)
	if AudioManager != null:
		AudioManager.set_bgm_ducked(false)
		if current_chapter == 2 and current_level == 9:
			AudioManager.play_chapter_bgm(current_chapter)
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_next_level_requested() -> void:
	hud.close_pause_menu(false)
	if AudioManager != null:
		AudioManager.set_bgm_ducked(false)
	get_tree().paused = false
	if GameProgress.has_next_level(current_chapter, current_level):
		GameProgress.select_level(current_chapter, current_level + 1)
		get_tree().change_scene_to_file(MAIN_SCENE_PATH)
	else:
		get_tree().change_scene_to_file(MENU_SCENE_PATH)


func _on_menu_requested() -> void:
	hud.close_pause_menu(false)
	if AudioManager != null:
		AudioManager.set_bgm_ducked(false)
		AudioManager.play_chapter_bgm(current_chapter)
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_SCENE_PATH)


func _get_hud_caption() -> String:
	if is_tutorial_mode:
		match tutorial_step:
			TutorialStep.STEP_0_COLLECT_GRAIN:
				return LocaleManager.t("ch1.tutorial.caption_0")
			TutorialStep.STEP_1_PLACE_CHUM:
				return LocaleManager.t("ch1.tutorial.caption_1")
			TutorialStep.STEP_2_PLACE_RUOU:
				return LocaleManager.t("ch1.tutorial.caption_2")
			TutorialStep.STEP_3_LU_AND_CART:
				return LocaleManager.t("ch1.tutorial.caption_3")
			TutorialStep.STEP_4_FINAL_WAVE:
				return LocaleManager.t("ch1.tutorial.caption_4")
			_:
				return LocaleManager.t("ch1.tutorial.caption_5")

	if _waiting_for_intro_dismiss:
		return (
			LocaleManager.t("ui.hud.caption_intro_briefing", {"title": level_title})
			if not feature_briefings.is_empty()
			else LocaleManager.t("ui.hud.caption_intro_read", {"title": level_title})
		)
	if _waiting_for_briefing_confirm:
		return LocaleManager.t("ui.hud.caption_briefing_open", {"title": level_title})
	if _in_startup_grace:
		var remain_s: int = maxi(1, int(ceil(wave_spawn_timer.time_left)))
		return LocaleManager.t("ui.hud.caption_grace", {"sec": remain_s})

	var wave_num: int = clampi(_current_wave_index + 1, 1, maxi(1, _waves.size()))
	if enable_upgrade:
		return LocaleManager.t("ui.hud.caption_wave_upgrade", {
			"title": level_title,
			"wave": wave_num,
			"total": maxi(1, _waves.size()),
		})
	return LocaleManager.t("ui.hud.caption_wave", {
		"title": level_title,
		"wave": wave_num,
		"total": maxi(1, _waves.size()),
	})


func _sync_ui() -> void:
	var has_selected: bool = selected_unit_id != ""
	var selected_cost: int = UNIT_COSTS.get(selected_unit_id, 0)
	var is_fusion: bool = has_selected and _is_fusion_card(selected_unit_id)
	var valid_fusion_cells: Array[Vector2i] = []
	if is_fusion:
		valid_fusion_cells = _get_valid_fusion_cells()

	if not _is_shovel_unlocked():
		is_shoveling_mode = false

	grid_board.set_selection_preview(
		has_selected,
		ngu_coc_points >= selected_cost,
		is_fusion,
		valid_fusion_cells,
		is_shoveling_mode,
		selected_unit_id
	)
	hud.set_shovel_state(_is_shovel_unlocked(), is_shoveling_mode)

	if _upgrade_target_unit != null and is_instance_valid(_upgrade_target_unit) and _upgrade_target_unit.can_upgrade():
		var up_cost: int = _upgrade_target_unit.get_upgrade_cost()
		hud.update_upgrade_affordability(up_cost, ngu_coc_points >= up_cost)

	var card_guide_id: String = "" if has_selected else highlighted_unit_id
	var header_text: String = LocaleManager.t("ui.hud.header_status", {
		"chapter": current_chapter,
		"level": current_level,
		"defeated": zombies_defeated,
		"total": total_zombies_in_level,
	})

	hud.update_state(
		ngu_coc_points,
		selected_unit_id,
		unlocked_units,
		card_guide_id,
		cooldown_remaining,
		UNIT_COOLDOWNS,
		header_text,
		_get_hud_caption()
	)
