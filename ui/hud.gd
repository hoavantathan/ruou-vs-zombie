extends CanvasLayer

signal unit_selected(unit_id: String)
signal shovel_toggled
signal cancel_requested
signal dialogue_continue_pressed
signal restart_requested
signal next_level_requested
signal menu_requested
signal upgrade_confirmed
signal upgrade_closed
signal discovery_closed
signal pause_toggled(is_paused: bool)
signal unit_select_started(selected_units: Array[String])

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

@onready var ngu_coc_label: Label = $Root/TopBar/BarContent/ResourceBox/VBox/HBox/NguCocLabel
@onready var resource_title_label: Label = $Root/TopBar/BarContent/ResourceBox/VBox/TitleLabel

@onready var btn_chum_u_men: Button = $Root/TopBar/BarContent/UnitButtons/BtnChumUMen
@onready var btn_ruou_so_khai: Button = $Root/TopBar/BarContent/UnitButtons/BtnRuouSoKhai
@onready var btn_lu_dat_nung: Button = $Root/TopBar/BarContent/UnitButtons/BtnLuDatNung
@onready var btn_binh_ruou_vo: Button = $Root/TopBar/BarContent/UnitButtons/BtnBinhRuouVo
@onready var btn_gung_am: Button = $Root/TopBar/BarContent/UnitButtons/BtnGungAm
@onready var btn_que_hoi: Button = $Root/TopBar/BarContent/UnitButtons/BtnQueHoi
@onready var btn_tran_men: Button = $Root/TopBar/BarContent/UnitButtons/BtnTranMen
@onready var btn_mat_ong: Button = $Root/TopBar/BarContent/UnitButtons/BtnMatOngHyLap
@onready var btn_macedonia: Button = $Root/TopBar/BarContent/UnitButtons/BtnCoSaoMacedonia
@onready var btn_linh_sparta: Button = $Root/TopBar/BarContent/UnitButtons/BtnLinhSparta
@onready var btn_binh_thanh_loc: Button = $Root/TopBar/BarContent/UnitButtons/BtnBinhThanhLoc
@onready var btn_ruou_u_dat: Button = $Root/TopBar/BarContent/UnitButtons/BtnRuouUDat
@onready var btn_ruou_le_nghi: Button = $Root/TopBar/BarContent/UnitButtons/BtnRuouLeNghi
@onready var btn_shovel: Button = $Root/TopBar/BarContent/BtnShovel
@onready var shovel_label: Label = $Root/TopBar/BarContent/BtnShovel/ShovelLayout/ShovelLabel
@onready var shovel_lock: Label = $Root/TopBar/BarContent/BtnShovel/ShovelLock
@onready var shovel_cursor: TextureRect = $Root/ShovelCursor

@onready var wave_label: Label = $Root/TopBar/BarContent/InfoBox/WaveLabel
@onready var step_label: Label = $Root/TopBar/BarContent/InfoBox/StepLabel
@onready var btn_pause: Button = $Root/TopBar/BarContent/BtnPause
@onready var btn_mute: Button = $Root/TopBar/BarContent/BtnMute
@onready var btn_restart_top: Button = $Root/TopBar/BarContent/BtnRestartTop
@onready var btn_menu: Button = $Root/TopBar/BarContent/BtnMenu

@onready var card_pointer: Control = $Root/CardPointer

@onready var boss_bar_panel: PanelContainer = $Root/BossBarPanel
@onready var boss_name_label: Label = $Root/BossBarPanel/Margin/VBox/BossNameLabel
@onready var boss_hp_bar: ProgressBar = $Root/BossBarPanel/Margin/VBox/BossHpBar

@onready var weather_badge: PanelContainer = $Root/WeatherBadge
@onready var weather_label: Label = $Root/WeatherBadge/Margin/WeatherLabel

@onready var upgrade_panel: PanelContainer = $Root/UpgradePanel
@onready var upgrade_title_label: Label = $Root/UpgradePanel/Margin/VBox/UpgradeTitleLabel
@onready var upgrade_desc_label: Label = $Root/UpgradePanel/Margin/VBox/UpgradeDescLabel
@onready var btn_confirm_upgrade: Button = $Root/UpgradePanel/Margin/VBox/ButtonsRow/BtnConfirmUpgrade
@onready var btn_close_upgrade: Button = $Root/UpgradePanel/Margin/VBox/ButtonsRow/BtnCloseUpgrade

@onready var dialogue_box: PanelContainer = $Root/DialogueBox
@onready var speaker_label: Label = $Root/DialogueBox/Margin/HBox/TextCol/SpeakerLabel
@onready var dialogue_text_label: Label = $Root/DialogueBox/Margin/HBox/TextCol/DialogueTextLabel
@onready var continue_button: Button = $Root/DialogueBox/Margin/HBox/ContinueButton

@onready var wave_banner_label: Label = $Root/WaveBannerLabel

@onready var overlay_panel: ColorRect = $Root/OverlayPanel
@onready var end_title_label: Label = $Root/OverlayPanel/EndBox/Margin/VBox/EndTitleLabel
@onready var end_desc_label: Label = $Root/OverlayPanel/EndBox/Margin/VBox/EndDescLabel
@onready var next_level_button: Button = $Root/OverlayPanel/EndBox/Margin/VBox/ButtonsRow/NextLevelButton
@onready var restart_button: Button = $Root/OverlayPanel/EndBox/Margin/VBox/ButtonsRow/RestartButton
@onready var menu_button: Button = $Root/OverlayPanel/EndBox/Margin/VBox/ButtonsRow/MenuButton
@onready var discovery_popup: Control = $Root/DiscoveryPopup
@onready var restart_confirm_overlay: ColorRect = $Root/RestartConfirmOverlay
@onready var restart_confirm_title: Label = $Root/RestartConfirmOverlay/ConfirmBox/Margin/VBox/TitleLabel
@onready var restart_confirm_desc: Label = $Root/RestartConfirmOverlay/ConfirmBox/Margin/VBox/DescLabel
@onready var btn_confirm_restart: Button = $Root/RestartConfirmOverlay/ConfirmBox/Margin/VBox/ButtonsRow/BtnConfirmRestart
@onready var btn_cancel_restart: Button = $Root/RestartConfirmOverlay/ConfirmBox/Margin/VBox/ButtonsRow/BtnCancelRestart
@onready var pause_overlay: ColorRect = $Root/PauseOverlay
@onready var pause_title_label: Label = $Root/PauseOverlay/PauseBox/Margin/VBox/TitleLabel
@onready var pause_subtitle_label: Label = $Root/PauseOverlay/PauseBox/Margin/VBox/SubtitleLabel
@onready var btn_pause_resume: Button = $Root/PauseOverlay/PauseBox/Margin/VBox/BtnPauseResume
@onready var btn_pause_restart: Button = $Root/PauseOverlay/PauseBox/Margin/VBox/BtnPauseRestart
@onready var btn_pause_mute: Button = $Root/PauseOverlay/PauseBox/Margin/VBox/BtnPauseMute
@onready var btn_pause_lang: Button = $Root/PauseOverlay/PauseBox/Margin/VBox/BtnPauseLang
@onready var btn_pause_menu: Button = $Root/PauseOverlay/PauseBox/Margin/VBox/BtnPauseMenu
@onready var unit_select_overlay: ColorRect = $Root/UnitSelectOverlay

var _unit_buttons: Dictionary = {}
var _lock_badges: Dictionary = {}
var _cd_overlays: Dictionary = {}
var _cd_labels: Dictionary = {}
var _highlighted_card_id: String = ""
var _pulse_time: float = 0.0
var _banner_tween: Tween = null
var _is_shovel_active: bool = false
var _shovel_pulse_time: float = 0.0
var _paused_before_restart_confirm: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	overlay_panel.visible = false
	wave_banner_label.visible = false
	card_pointer.visible = false
	dialogue_box.visible = false
	boss_bar_panel.visible = false
	weather_badge.visible = false
	upgrade_panel.visible = false
	shovel_cursor.visible = false
	restart_confirm_overlay.visible = false
	pause_overlay.visible = false

	_register_unit_card("chum_u_men", btn_chum_u_men)
	_register_unit_card("ruou_so_khai", btn_ruou_so_khai)
	_register_unit_card("lu_dat_nung", btn_lu_dat_nung)
	_register_unit_card("binh_ruou_vo", btn_binh_ruou_vo)
	_register_unit_card("gung_am", btn_gung_am)
	_register_unit_card("que_hoi", btn_que_hoi)
	_register_unit_card("binh_ruou_tran_men", btn_tran_men)
	_register_unit_card("binh_mat_ong_hy_lap", btn_mat_ong)
	var honey_icon: TextureRect = btn_mat_ong.get_node_or_null("CardLayout/TopRow/IconRect") as TextureRect
	if honey_icon != null:
		honey_icon.texture = SpriteUtils.get_honey_amphora_texture(96)
	_register_unit_card("co_sao_macedonia", btn_macedonia)
	var mac_icon: TextureRect = btn_macedonia.get_node_or_null("CardLayout/TopRow/IconRect") as TextureRect
	if mac_icon != null:
		mac_icon.texture = SpriteUtils.get_macedonia_emblem_texture(96)
	_register_unit_card("linh_sparta", btn_linh_sparta)
	_register_unit_card("binh_thanh_loc", btn_binh_thanh_loc)
	_register_unit_card("ruou_u_dat", btn_ruou_u_dat)
	_register_unit_card("ruou_le_nghi", btn_ruou_le_nghi)
	if ResourceLoader.exists("res://assets/sprites/binh_ruou_tran_men.png"):
		var tran_icon: TextureRect = btn_tran_men.get_node_or_null("CardLayout/TopRow/IconRect") as TextureRect
		var loaded_tex: Resource = ResourceLoader.load("res://assets/sprites/binh_ruou_tran_men.png")
		if tran_icon != null and loaded_tex is Texture2D:
			tran_icon.texture = SpriteUtils.get_cutout_texture(loaded_tex as Texture2D, 128)
			tran_icon.modulate = Color.WHITE

	btn_pause.pressed.connect(toggle_pause_menu)
	btn_mute.pressed.connect(_on_mute_button_pressed)
	btn_restart_top.pressed.connect(_on_restart_top_pressed)
	btn_shovel.pressed.connect(func() -> void: shovel_toggled.emit())
	btn_menu.pressed.connect(func() -> void: menu_requested.emit())
	continue_button.pressed.connect(func() -> void: dialogue_continue_pressed.emit())
	restart_button.pressed.connect(func() -> void: restart_requested.emit())
	next_level_button.pressed.connect(func() -> void: next_level_requested.emit())
	menu_button.pressed.connect(func() -> void: menu_requested.emit())
	btn_confirm_upgrade.pressed.connect(func() -> void: upgrade_confirmed.emit())
	btn_close_upgrade.pressed.connect(func() -> void: upgrade_closed.emit())
	btn_confirm_restart.pressed.connect(_on_confirm_restart_pressed)
	btn_cancel_restart.pressed.connect(_on_cancel_restart_pressed)
	btn_pause_resume.pressed.connect(func() -> void: close_pause_menu(true))
	btn_pause_restart.pressed.connect(_on_pause_restart_pressed)
	btn_pause_mute.pressed.connect(_on_mute_button_pressed)
	btn_pause_lang.pressed.connect(_on_pause_lang_pressed)
	btn_pause_menu.pressed.connect(_on_pause_menu_pressed)
	discovery_popup.all_closed.connect(func() -> void: discovery_closed.emit())
	unit_select_overlay.battle_started.connect(func(chosen: Array[String]) -> void: unit_select_started.emit(chosen))
	unit_select_overlay.back_to_menu.connect(func() -> void: menu_requested.emit())

	if AudioManager != null:
		AudioManager.mute_changed.connect(_on_audio_mute_changed)
	if LocaleManager != null:
		LocaleManager.language_changed.connect(_on_language_changed)

	_apply_locale()


func _register_unit_card(unit_id: String, button: Button) -> void:
	_unit_buttons[unit_id] = button
	var icon_rect: TextureRect = button.get_node_or_null("CardLayout/TopRow/IconRect") as TextureRect
	if icon_rect != null and icon_rect.texture != null:
		icon_rect.texture = SpriteUtils.get_cutout_texture(icon_rect.texture, 128)
	_cd_overlays[unit_id] = button.get_node_or_null("CooldownOverlay") as ColorRect
	_cd_labels[unit_id] = button.get_node_or_null("CooldownLabel") as Label
	_lock_badges[unit_id] = button.get_node_or_null("LockBadge") as Label
	button.pressed.connect(func() -> void: unit_selected.emit(unit_id))


func _exit_tree() -> void:
	if AudioManager != null and AudioManager.mute_changed.is_connected(_on_audio_mute_changed):
		AudioManager.mute_changed.disconnect(_on_audio_mute_changed)
	if LocaleManager != null and LocaleManager.language_changed.is_connected(_on_language_changed):
		LocaleManager.language_changed.disconnect(_on_language_changed)


func _on_pause_lang_pressed() -> void:
	if LocaleManager != null:
		LocaleManager.toggle_language()


func _on_language_changed(_new_lang: String) -> void:
	_apply_locale()


func _apply_locale() -> void:
	if LocaleManager == null:
		return
	resource_title_label.text = LocaleManager.t("ui.hud.resource_title")
	shovel_label.text = LocaleManager.t("ui.hud.shovel_label")
	shovel_lock.text = LocaleManager.t("ui.hud.lock_badge")
	btn_shovel.tooltip_text = LocaleManager.t("ui.hud.shovel_tooltip")

	for unit_id in _unit_buttons.keys():
		var button: Button = _unit_buttons[unit_id]
		var name_lbl: Label = button.get_node_or_null("CardLayout/NameLabel") as Label
		var unit_name_key: String = "ch2.units.%s.name" % unit_id if LocaleManager.has_key("ch2.units.%s.name" % unit_id) else "ch1.units.%s.name" % unit_id
		var unit_tip_key: String = "ch2.units.%s.tooltip" % unit_id if LocaleManager.has_key("ch2.units.%s.tooltip" % unit_id) else "ch1.units.%s.tooltip" % unit_id
		if name_lbl != null:
			name_lbl.text = LocaleManager.t(unit_name_key)
		button.tooltip_text = LocaleManager.t(unit_tip_key)
		var lock_lbl: Label = _lock_badges.get(unit_id, null)
		if lock_lbl != null:
			lock_lbl.text = LocaleManager.t("ui.hud.lock_badge")

	btn_pause.text = LocaleManager.t("ui.hud.pause_btn")
	btn_pause.tooltip_text = LocaleManager.t("ui.hud.pause_tooltip")
	btn_mute.tooltip_text = LocaleManager.t("ui.hud.mute_tooltip")
	btn_restart_top.text = LocaleManager.t("ui.hud.restart_btn")
	btn_restart_top.tooltip_text = LocaleManager.t("ui.hud.restart_tooltip")
	btn_menu.text = LocaleManager.t("ui.hud.menu_btn")
	btn_menu.tooltip_text = LocaleManager.t("ui.hud.menu_tooltip")
	continue_button.text = LocaleManager.t("ui.hud.continue_btn")

	btn_close_upgrade.text = LocaleManager.t("ui.upgrade.close_btn")
	menu_button.text = LocaleManager.t("ui.end.menu_btn")

	restart_confirm_title.text = LocaleManager.t("ui.restart_confirm.title")
	restart_confirm_desc.text = LocaleManager.t("ui.restart_confirm.desc")
	btn_confirm_restart.text = LocaleManager.t("ui.restart_confirm.confirm")
	btn_cancel_restart.text = LocaleManager.t("ui.restart_confirm.cancel")

	pause_title_label.text = LocaleManager.t("ui.pause.title")
	pause_subtitle_label.text = LocaleManager.t("ui.pause.subtitle")
	btn_pause_resume.text = LocaleManager.t("ui.pause.resume")
	btn_pause_restart.text = LocaleManager.t("ui.pause.restart")
	btn_pause_lang.text = LocaleManager.t("ui.pause.lang_btn")
	btn_pause_menu.text = LocaleManager.t("ui.pause.menu")

	_update_mute_button(AudioManager.is_muted if AudioManager != null else false)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_M:
			_on_mute_button_pressed()
		elif event.keycode == KEY_P:
			if not overlay_panel.visible and not discovery_popup.visible and not restart_confirm_overlay.visible and not unit_select_overlay.visible:
				toggle_pause_menu()
				get_viewport().set_input_as_handled()
		elif event.keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			if dialogue_box.visible and continue_button.visible and not discovery_popup.visible and not pause_overlay.visible and not restart_confirm_overlay.visible and not overlay_panel.visible and not unit_select_overlay.visible:
				dialogue_continue_pressed.emit()
				get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE:
			if unit_select_overlay.visible:
				return
			if restart_confirm_overlay.visible:
				_on_cancel_restart_pressed()
				get_viewport().set_input_as_handled()
			elif pause_overlay.visible:
				close_pause_menu(true)
				get_viewport().set_input_as_handled()
			elif _is_shovel_active:
				cancel_requested.emit()
				get_viewport().set_input_as_handled()
			elif not overlay_panel.visible and not discovery_popup.visible:
				open_pause_menu()
				get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _highlighted_card_id != "" and _unit_buttons.has(_highlighted_card_id):
		_pulse_time += delta * 6.0
		var btn: Button = _unit_buttons[_highlighted_card_id]
		var pulse: float = 0.5 + 0.5 * sin(_pulse_time)
		btn.modulate = Color(1.15 + 0.25 * pulse, 1.05 + 0.25 * pulse, 0.55 + 0.2 * pulse, 1.0)

		card_pointer.visible = true
		var btn_rect: Rect2 = btn.get_global_rect()
		card_pointer.position = Vector2(
			btn_rect.position.x + btn_rect.size.x * 0.5 - card_pointer.size.x * 0.5,
			btn_rect.end.y + 4.0 + sin(_pulse_time * 1.2) * 5.0
		)
	else:
		card_pointer.visible = false

	var show_shovel_cursor: bool = _is_shovel_active and not overlay_panel.visible and not discovery_popup.visible and not restart_confirm_overlay.visible and not pause_overlay.visible and not unit_select_overlay.visible
	shovel_cursor.visible = show_shovel_cursor
	if show_shovel_cursor:
		_shovel_pulse_time += delta * 6.0
		var m_pos: Vector2 = get_viewport().get_mouse_position()
		shovel_cursor.position = m_pos - Vector2(48.0, 50.0)
		var sp: float = 0.5 + 0.5 * sin(_shovel_pulse_time)
		btn_shovel.modulate = Color(1.25 + 0.22 * sp, 1.08 + 0.2 * sp, 0.58 + 0.15 * sp, 1.0)


func set_shovel_state(is_unlocked: bool, is_active: bool) -> void:
	_is_shovel_active = is_unlocked and is_active
	btn_shovel.disabled = not is_unlocked
	shovel_lock.visible = not is_unlocked
	if not is_unlocked:
		btn_shovel.modulate = Color(0.42, 0.38, 0.35, 0.72)
	elif _is_shovel_active:
		btn_shovel.modulate = Color(1.35, 1.18, 0.62, 1.0)
	else:
		btn_shovel.modulate = Color(1.0, 1.0, 1.0, 1.0)
	if not _is_shovel_active:
		shovel_cursor.visible = false


func set_available_units(available_units: Array[String]) -> void:
	for unit_id in _unit_buttons.keys():
		var button: Button = _unit_buttons[unit_id]
		button.visible = available_units.has(unit_id)


func update_state(
	ngu_coc: int,
	selected_unit_id: String,
	unlocked_units: Array[String],
	highlighted_unit_id: String,
	cooldown_remaining: Dictionary,
	cooldown_totals: Dictionary,
	header_text: String,
	caption_text: String
) -> void:
	ngu_coc_label.text = "%d" % ngu_coc
	wave_label.text = header_text
	step_label.text = caption_text

	var highlight_cost: int = UNIT_COSTS.get(highlighted_unit_id, 0)
	var highlight_on_cd: bool = float(cooldown_remaining.get(highlighted_unit_id, 0.0)) > 0.0
	_highlighted_card_id = (
		highlighted_unit_id
		if (
			highlighted_unit_id != ""
			and unlocked_units.has(highlighted_unit_id)
			and ngu_coc >= highlight_cost
			and not highlight_on_cd
		)
		else ""
	)

	for unit_id in _unit_buttons.keys():
		var button: Button = _unit_buttons[unit_id]
		var lock_badge: Label = _lock_badges.get(unit_id, null)
		var cost: int = UNIT_COSTS.get(unit_id, 0)
		var is_unlocked: bool = unlocked_units.has(unit_id)
		var on_cooldown: bool = float(cooldown_remaining.get(unit_id, 0.0)) > 0.0
		var is_selected: bool = unit_id == selected_unit_id
		var can_afford: bool = ngu_coc >= cost

		button.disabled = (not is_unlocked) or on_cooldown
		if lock_badge != null:
			lock_badge.visible = not is_unlocked

		if not is_unlocked:
			button.modulate = Color(0.40, 0.38, 0.36, 0.72)
		elif on_cooldown:
			button.modulate = Color(0.75, 0.74, 0.72, 0.92)
		elif is_selected:
			button.modulate = Color(1.30, 1.20, 0.65, 1.0)
		elif unit_id == _highlighted_card_id:
			button.modulate = Color(1.25, 1.15, 0.60, 1.0)
		elif can_afford:
			button.modulate = Color(1.0, 1.0, 1.0, 1.0)
		else:
			button.modulate = Color(0.55, 0.55, 0.55, 0.78)

	update_cooldowns(cooldown_remaining, cooldown_totals)


func update_cooldowns(cooldown_remaining: Dictionary, cooldown_totals: Dictionary) -> void:
	for unit_id in _cd_overlays.keys():
		var overlay: ColorRect = _cd_overlays.get(unit_id, null)
		var cd_label: Label = _cd_labels.get(unit_id, null)
		var lock_badge: Label = _lock_badges.get(unit_id, null)
		if overlay == null or cd_label == null:
			continue
		var is_locked: bool = lock_badge != null and lock_badge.visible
		var rem: float = float(cooldown_remaining.get(unit_id, 0.0))
		var total: float = maxf(0.01, float(cooldown_totals.get(unit_id, 1.0)))

		if rem > 0.0 and not is_locked:
			var ratio: float = clampf(rem / total, 0.0, 1.0)
			overlay.visible = true
			overlay.anchor_top = 0.0
			overlay.anchor_bottom = ratio
			overlay.offset_top = 2.0
			overlay.offset_bottom = 0.0

			cd_label.visible = true
			if rem >= 10.0:
				cd_label.text = "%ds" % int(ceil(rem))
			else:
				cd_label.text = "%.1fs" % rem
		else:
			overlay.visible = false
			cd_label.visible = false


func flash_card_ready(unit_id: String) -> void:
	if not _unit_buttons.has(unit_id):
		return
	var lock_badge: Label = _lock_badges.get(unit_id, null)
	if lock_badge != null and lock_badge.visible:
		return
	var button: Button = _unit_buttons[unit_id]
	if not button.visible:
		return
	var target_color: Color = button.modulate
	button.modulate = Color(1.38, 1.32, 0.85, 1.0)
	var tween: Tween = create_tween()
	tween.tween_property(button, "modulate", target_color, 0.22)


func _on_restart_top_pressed() -> void:
	if overlay_panel.visible or discovery_popup.visible or pause_overlay.visible or unit_select_overlay.visible:
		return
	_paused_before_restart_confirm = get_tree().paused
	get_tree().paused = true
	restart_confirm_overlay.visible = true


func _on_confirm_restart_pressed() -> void:
	restart_confirm_overlay.visible = false
	restart_requested.emit()


func _on_cancel_restart_pressed() -> void:
	restart_confirm_overlay.visible = false
	get_tree().paused = _paused_before_restart_confirm


func close_restart_confirm() -> void:
	restart_confirm_overlay.visible = false


func is_pause_menu_open() -> bool:
	return pause_overlay.visible


func is_restart_confirm_open() -> bool:
	return restart_confirm_overlay.visible


func toggle_pause_menu() -> void:
	if pause_overlay.visible:
		close_pause_menu(true)
	else:
		open_pause_menu()


func open_pause_menu() -> void:
	if overlay_panel.visible or discovery_popup.visible or restart_confirm_overlay.visible or pause_overlay.visible or unit_select_overlay.visible:
		return
	pause_overlay.visible = true
	get_tree().paused = true
	if AudioManager != null:
		AudioManager.set_bgm_ducked(true)
		_update_mute_button(AudioManager.is_muted)
	pause_toggled.emit(true)


func close_pause_menu(unpause_tree: bool = true) -> void:
	if not pause_overlay.visible:
		return
	pause_overlay.visible = false
	if AudioManager != null:
		AudioManager.set_bgm_ducked(false)
	if unpause_tree and not overlay_panel.visible and not discovery_popup.visible and not restart_confirm_overlay.visible:
		get_tree().paused = false
	pause_toggled.emit(false)


func _on_pause_restart_pressed() -> void:
	close_pause_menu(false)
	restart_requested.emit()


func _on_pause_menu_pressed() -> void:
	close_pause_menu(false)
	menu_requested.emit()


func _on_mute_button_pressed() -> void:
	if AudioManager != null:
		AudioManager.toggle_mute()


func _on_audio_mute_changed(muted: bool) -> void:
	_update_mute_button(muted)


func _update_mute_button(muted: bool) -> void:
	if btn_mute != null:
		if muted:
			btn_mute.text = LocaleManager.t("ui.hud.mute_off")
			btn_mute.modulate = Color(0.82, 0.55, 0.52, 0.95)
		else:
			btn_mute.text = LocaleManager.t("ui.hud.mute_on")
			btn_mute.modulate = Color(1.0, 1.0, 1.0, 1.0)
	if btn_pause_mute != null:
		if muted:
			btn_pause_mute.text = LocaleManager.t("ui.pause.mute_off")
			btn_pause_mute.modulate = Color(0.92, 0.68, 0.65, 0.98)
		else:
			btn_pause_mute.text = LocaleManager.t("ui.pause.mute_on")
			btn_pause_mute.modulate = Color(1.0, 1.0, 1.0, 1.0)


func show_boss_bar(boss_name: String, current_hp: int, max_hp: int) -> void:
	boss_bar_panel.visible = true
	update_boss_bar(boss_name, current_hp, max_hp)


func update_boss_bar(boss_name: String, current_hp: int, max_hp: int) -> void:
	boss_name_label.text = "%s  —  %d / %d" % [boss_name, maxi(0, current_hp), maxi(1, max_hp)]
	boss_hp_bar.max_value = maxi(1, max_hp)
	boss_hp_bar.value = maxi(0, current_hp)


func hide_boss_bar() -> void:
	boss_bar_panel.visible = false


func show_weather_badge(text: String, accent_color: Color = Color(0.92, 0.86, 0.62, 1.0)) -> void:
	if text == "":
		weather_badge.visible = false
		return
	weather_label.text = text
	weather_label.modulate = accent_color
	weather_badge.visible = true


func hide_weather_badge() -> void:
	weather_badge.visible = false


func show_upgrade_popup(title: String, desc: String, cost: int, can_afford: bool, world_pos: Vector2) -> void:
	upgrade_title_label.text = title
	upgrade_desc_label.text = desc
	btn_confirm_upgrade.text = LocaleManager.t("ui.upgrade.confirm_btn", {"cost": cost})
	btn_confirm_upgrade.disabled = not can_afford
	var px: float = clampf(world_pos.x - 140.0, 20.0, 1260.0 - 280.0)
	var py: float = clampf(world_pos.y - 135.0, 96.0, 580.0 - 118.0)
	upgrade_panel.position = Vector2(px, py)
	upgrade_panel.visible = true


func update_upgrade_affordability(cost: int, can_afford: bool) -> void:
	if upgrade_panel.visible:
		btn_confirm_upgrade.text = LocaleManager.t("ui.upgrade.confirm_btn", {"cost": cost})
		btn_confirm_upgrade.disabled = not can_afford


func hide_upgrade_popup() -> void:
	upgrade_panel.visible = false


func open_unit_select(
	chapter_num: int,
	level_num: int,
	stage_title: String,
	stage_subtitle: String,
	unlocked_pool: Array[String],
	recommended_units: Array[String],
	enemy_types: Array[String]
) -> void:
	if unit_select_overlay != null and unit_select_overlay.has_method("open_selection"):
		unit_select_overlay.open_selection(
			chapter_num,
			level_num,
			stage_title,
			stage_subtitle,
			unlocked_pool,
			recommended_units,
			enemy_types
		)


func is_unit_select_open() -> bool:
	return unit_select_overlay != null and unit_select_overlay.visible


func close_unit_select() -> void:
	if unit_select_overlay != null and unit_select_overlay.has_method("force_close"):
		unit_select_overlay.force_close()


func show_discovery(
	entry: Dictionary,
	has_spot: bool = false,
	spot_pos: Vector2 = Vector2.ZERO,
	confirm_text: String = ""
) -> void:
	if discovery_popup != null and discovery_popup.has_method("enqueue_discovery"):
		discovery_popup.enqueue_discovery(entry, has_spot, spot_pos, confirm_text)


func close_discovery_force(unpause_tree: bool = false) -> void:
	if discovery_popup != null and discovery_popup.has_method("force_close"):
		discovery_popup.force_close(unpause_tree)


func show_dialogue(speaker: String, text: String, show_continue: bool = false, is_alert: bool = false) -> void:
	speaker_label.text = speaker
	dialogue_text_label.text = text
	continue_button.visible = show_continue
	if is_alert:
		speaker_label.modulate = Color(1.0, 0.35, 0.28, 1.0)
	else:
		speaker_label.modulate = Color(1.0, 0.86, 0.38, 1.0)
	dialogue_box.visible = true


func hide_dialogue() -> void:
	dialogue_box.visible = false


func show_wave_banner(text: String, tint: Color = Color(1.0, 0.28, 0.22, 1.0)) -> void:
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	wave_banner_label.text = text
	wave_banner_label.modulate = tint
	wave_banner_label.modulate.a = 0.0
	wave_banner_label.scale = Vector2(0.7, 0.7)
	wave_banner_label.visible = true

	_banner_tween = create_tween()
	_banner_tween.set_parallel(true)
	_banner_tween.tween_property(wave_banner_label, "modulate:a", 1.0, 0.25)
	_banner_tween.tween_property(wave_banner_label, "scale", Vector2(1.05, 1.05), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_banner_tween.chain().tween_interval(1.9)
	_banner_tween.chain().tween_property(wave_banner_label, "modulate:a", 0.0, 0.45)
	_banner_tween.chain().tween_callback(func() -> void: wave_banner_label.visible = false)


func flash_ngu_coc() -> void:
	ngu_coc_label.modulate = Color(1.45, 1.35, 0.45, 1.0)
	var tween: Tween = create_tween()
	tween.tween_property(ngu_coc_label, "modulate", Color.WHITE, 0.25)


func show_end_screen(
	title: String,
	description: String,
	is_victory: bool,
	next_button_text: String = "",
	show_next_button: bool = false,
	restart_text: String = "Chơi lại"
) -> void:
	end_title_label.text = title
	end_desc_label.text = description
	next_level_button.visible = is_victory and show_next_button
	if next_button_text != "":
		next_level_button.text = next_button_text
	restart_button.text = restart_text
	if is_victory:
		end_title_label.modulate = Color(1.0, 0.86, 0.34, 1.0)
	else:
		end_title_label.modulate = Color(0.98, 0.34, 0.28, 1.0)
	overlay_panel.visible = true
