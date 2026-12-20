extends ZombieCoDai
class_name VuaDarius

signal boss_hp_changed(current_hp: int, max_hp: int)
signal boss_skill_bat_quai(boss_row: int, boss_pos: Vector2, is_milestone: bool)
signal boss_skill_rally(lane_row: int)
signal boss_summon_commander(boss_row: int, boss_pos: Vector2, wave_idx: int, is_final: bool)

# Boss Cuối Chương 2: Vua Darius III (Trận Quyết Chiến Gaugamela — Màn 9 Chương 2):
# - Xuất hiện NGAY TỪ ĐẦU TRẬN (Wave 1) với lượng máu siêu trâu (5200 HP) để trụ vững xuyên suốt cả 5 đợt!
# - Đóng vai trò Tổng Chỉ Huy trên sân:
#   + Ở các đợt 1–4: đứng vị trí hậu phương chỉ huy (x ~ 935 px), giảm 35% sát thương khi còn Tướng/cận vệ,
#     và theo từng đợt/mốc máu (75%, 45%, 20%) kêu gọi Zombie Tướng Chỉ Huy ra điều phối đội hình!
#   + Khi bước vào Đợt Cuối (Final Wave): tháo chốt vị trí hậu phương, triệu hồi 2 Zombie Tướng Chỉ Huy
#     và thân chinh tổng tiến công cùng toàn quân Ba Tư!
@export var skill_interval: float = 16.0
@export var cast_duration: float = 1.35
@export var escort_damage_reduction: float = 0.35
@export var backline_guard_reduction: float = 0.45

var supreme_commander_mode: bool = false
var command_hold_x: float = 935.0
var _final_march_released: bool = false

var _is_casting: bool = false
var _cast_elapsed: float = 0.0
var _cast_triggered: bool = false
var _cast_is_milestone: bool = false
var _cast_summons_commander: bool = false
var _cast_wave_idx: int = 0
var _cast_is_final: bool = false

var _triggered_hp_75: bool = false
var _triggered_hp_45: bool = false
var _triggered_hp_20: bool = false
var _pending_milestone: bool = false

var _aura_angle: float = 0.0
var _cast_fx_alpha: float = 0.0
var _cast_fx_progress: float = 0.0
var _escort_shield_active: bool = false
var _escort_check_timer: float = 0.0

@onready var rally_timer: Timer = $RallyTimer


func _ready() -> void:
	multi_row_sheet = true
	formation_synergy_enabled = true
	is_heavy = true
	super._ready()
	add_to_group("boss_zombies")
	add_to_group("persian_boss")
	rally_timer.one_shot = false
	rally_timer.wait_time = skill_interval
	rally_timer.timeout.connect(_on_skill_timer_timeout)
	rally_timer.start()


func enable_supreme_commander_mode(hold_x: float = 935.0) -> void:
	supreme_commander_mode = true
	command_hold_x = hold_x
	_final_march_released = false
	_tutorial_hold_x = hold_x


func trigger_wave_command(wave_idx: int, is_final: bool) -> void:
	if is_dead or _reached_house:
		return
	if is_final:
		release_final_march()
	if _is_casting:
		# Nếu đang tung chiêu dở, phát lệnh triệu hồi Tướng ngay để không bỏ lỡ nhịp đợt
		_buff_all_persian_formations()
		boss_summon_commander.emit(row, global_position, wave_idx, is_final)
		return
	_start_cast(true, true, wave_idx, is_final)


func release_final_march() -> void:
	if _final_march_released:
		return
	_final_march_released = true
	_tutorial_hold_x = -1.0
	move_speed = maxf(move_speed, 13.0)


func _physics_process(delta: float) -> void:
	if is_dead or _reached_house:
		return

	_aura_angle += delta * (3.2 if _is_casting else 1.25)
	if _aura_angle > TAU:
		_aura_angle -= TAU

	_escort_check_timer -= delta
	if _escort_check_timer <= 0.0:
		_escort_check_timer = 0.25
		_escort_shield_active = _has_active_escorts()

	if _is_casting:
		_cast_fx_alpha = minf(1.0, _cast_fx_alpha + delta * 4.2)
	elif _cast_fx_alpha > 0.0:
		_cast_fx_alpha = maxf(0.0, _cast_fx_alpha - delta * 2.0)

	if _escort_shield_active or _is_casting or _cast_fx_alpha > 0.0 or supreme_commander_mode:
		queue_redraw()

	_update_status_effects(delta)
	if is_dead:
		return

	if _is_casting:
		_update_cast(delta)
		return

	if _pending_milestone and global_position.x <= 1090.0:
		_pending_milestone = false
		_start_cast(true, true, _cast_wave_idx, _final_march_released)
		return

	if _stun_timer > 0.0:
		if animated_sprite != null:
			animated_sprite.speed_scale = 0.1
		visual.rotation = sin(_walk_phase * 3.0) * 0.08
		return

	var target_unit: Area2D = _find_blocking_unit()
	if target_unit != null:
		_update_attack_state(delta, target_unit)
	else:
		_update_walk_state(delta)


func _start_cast(
	is_milestone: bool,
	summons_commander: bool = false,
	wave_idx: int = 0,
	is_final: bool = false
) -> void:
	if is_dead or _reached_house or _is_casting:
		return
	_is_casting = true
	_cast_elapsed = 0.0
	_cast_triggered = false
	_cast_is_milestone = is_milestone
	_cast_summons_commander = summons_commander
	_cast_wave_idx = wave_idx
	_cast_is_final = is_final
	_cast_fx_progress = 0.0
	_cast_fx_alpha = 0.45
	if animated_sprite != null and animated_sprite.sprite_frames != null and animated_sprite.sprite_frames.has_animation(&"attack"):
		animated_sprite.play(&"attack")
		animated_sprite.frame = 0
		animated_sprite.speed_scale = 0.85
	queue_redraw()


func _update_cast(delta: float) -> void:
	_cast_elapsed += delta
	var total_dur: float = maxf(0.8, cast_duration)
	_cast_fx_progress = clampf(_cast_elapsed / total_dur, 0.0, 1.0)

	var pulse: float = sin(_cast_fx_progress * PI)
	visual.scale = Vector2(1.0 + 0.07 * pulse, 1.0 + 0.09 * pulse)
	visual.position = _visual_base_pos + Vector2(0.0, -4.5 * pulse)

	if not _cast_triggered and _cast_elapsed >= total_dur * 0.50:
		_cast_triggered = true
		_buff_all_persian_formations()
		if _cast_summons_commander:
			boss_summon_commander.emit(row, global_position, _cast_wave_idx, _cast_is_final)
		else:
			boss_skill_bat_quai.emit(row, global_position, _cast_is_milestone)
		boss_skill_rally.emit(row)

	if _cast_elapsed >= total_dur:
		_finish_cast()


func _buff_all_persian_formations() -> void:
	var zombies: Array[Node] = get_tree().get_nodes_in_group("zombies")
	for z in zombies:
		if not is_instance_valid(z) or z.is_dead:
			continue
		if z.has_method("enable_formation_synergy"):
			z.enable_formation_synergy()
		if z.has_method("apply_commander_order"):
			z.apply_commander_order(6.0, -1.0)
		if z.has_method("apply_rally_boost"):
			z.apply_rally_boost(1.26, 4.5)


func _finish_cast() -> void:
	_is_casting = false
	_cast_elapsed = 0.0
	_cast_triggered = false
	_cast_summons_commander = false
	visual.scale = Vector2.ONE
	visual.position = _visual_base_pos
	visual.rotation = 0.0
	if animated_sprite != null and animated_sprite.sprite_frames != null:
		animated_sprite.speed_scale = 1.0
		animated_sprite.play(&"walk")
	_escort_shield_active = _has_active_escorts()
	queue_redraw()


func _cancel_cast() -> void:
	_is_casting = false
	_cast_elapsed = 0.0
	_cast_triggered = false
	_cast_summons_commander = false
	_pending_milestone = false
	_cast_fx_alpha = 0.0
	_escort_shield_active = false
	if rally_timer != null:
		rally_timer.stop()
	queue_redraw()


func _on_skill_timer_timeout() -> void:
	if is_dead or _reached_house or _is_casting:
		return
	if global_position.x > 1090.0:
		return
	_start_cast(false, false, _cast_wave_idx, _final_march_released)


func _has_active_escorts() -> bool:
	var commanders: Array[Node] = get_tree().get_nodes_in_group("commander_zombies")
	for c in commanders:
		if is_instance_valid(c) and not c.is_dead:
			return true
	var escorts: Array[Node] = get_tree().get_nodes_in_group("boss_escorts")
	for e in escorts:
		if is_instance_valid(e) and not e.is_dead:
			return true
	var zombies: Array[Node] = get_tree().get_nodes_in_group("zombies")
	for z in zombies:
		if not is_instance_valid(z) or z == self or z.is_dead:
			continue
		if absi(z.row - row) <= 1 and global_position.distance_to(z.global_position) <= 215.0:
			return true
	return false


func take_damage(amount: int, damage_type: String = "normal") -> void:
	if is_dead:
		return
	var final_dmg: int = amount
	# Trước Đợt Cuối khi còn đứng chốt hậu phương chỉ huy, Vua Darius III được đội cận vệ hoàng gia che chắn mạnh để trụ vững xuyên suốt trận
	if supreme_commander_mode and not _final_march_released:
		final_dmg = maxi(1, int(round(float(final_dmg) * (1.0 - backline_guard_reduction))))
	if _escort_shield_active:
		final_dmg = maxi(1, int(round(float(final_dmg) * (1.0 - escort_damage_reduction))))
	super.take_damage(final_dmg, damage_type)
	boss_hp_changed.emit(current_hp, max_hp)

	if is_dead or max_hp <= 0:
		return

	var hp_ratio: float = float(current_hp) / float(max_hp)
	var hit_milestone: bool = false
	if not _triggered_hp_75 and hp_ratio <= 0.75:
		_triggered_hp_75 = true
		hit_milestone = true
	elif not _triggered_hp_45 and hp_ratio <= 0.45:
		_triggered_hp_45 = true
		hit_milestone = true
	elif not _triggered_hp_20 and hp_ratio <= 0.20:
		_triggered_hp_20 = true
		hit_milestone = true

	if hit_milestone:
		if rally_timer != null:
			rally_timer.start(skill_interval)
		if _is_casting or global_position.x > 1090.0:
			_pending_milestone = true
		else:
			_start_cast(true, true, _cast_wave_idx, _final_march_released)


func crush_by_cart() -> void:
	_cancel_cast()
	super.crush_by_cart()


func _die_normal() -> void:
	_cancel_cast()
	super._die_normal()


func _draw() -> void:
	super._draw()
	if is_dead:
		return
	var center := Vector2(0.0, 34.0)
	var squash_y: float = 0.42
	if _escort_shield_active and not _is_casting:
		var pts := PackedVector2Array()
		for i in range(13):
			var ang: float = _aura_angle + (TAU / 12.0) * float(i)
			pts.append(center + Vector2(cos(ang) * 54.0, sin(ang) * 54.0 * squash_y))
		draw_polyline(pts, Color(0.88, 0.34, 0.82, 0.65), 2.8, true)

	if _cast_fx_alpha > 0.01:
		var r: float = lerpf(44.0, 148.0, _cast_fx_progress)
		var royal_purple := Color(0.84, 0.24, 0.78, 0.88 * _cast_fx_alpha)
		var gold := Color(1.0, 0.84, 0.28, 0.82 * _cast_fx_alpha)
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in range(13):
			var ang: float = _aura_angle + (TAU / 12.0) * float(i)
			var dir := Vector2(cos(ang), sin(ang) * squash_y)
			outer.append(center + dir * r)
			inner.append(center + dir * (r * 0.62))
		draw_polyline(outer, royal_purple, 3.2, true)
		draw_polyline(inner, gold, 2.2, true)
		for i in range(8):
			var ang: float = _aura_angle + (TAU / 8.0) * float(i)
			var dir := Vector2(cos(ang), sin(ang) * squash_y)
			draw_line(center + dir * (r * 0.3), center + dir * (r * 1.12), gold, 2.0, true)
