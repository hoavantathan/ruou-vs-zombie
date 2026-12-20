extends ZombieCoDai
class_name ZombieTonTu

signal boss_hp_changed(current_hp: int, max_hp: int)
signal boss_skill_bat_quai(boss_row: int, boss_pos: Vector2, is_milestone: bool)
signal boss_skill_rally(lane_row: int)

# Boss Đại Tướng Zombie Tôn Tử (Màn 9 - Chương 1):
# - Sprite sheet 1x4 (zombie_ton_tu.png, hướng gốc sang phải -> flip_h = true):
#   + Khung 0 & 3: bước tiến điềm tĩnh cầm quạt lông vũ
#   + Khung 0 -> 1 -> 2 -> 3: phất quạt lông vũ điều binh Bát Quái Trận
# - Máu trâu (1250 HP ~ 10x zombie thường), giảm 25% sát thương khi có binh lính yểm trợ.
# - Định kỳ mỗi 12 giây hoặc tại các mốc 75% và 40% HP: dừng lại phất quạt tỏa vòng Bát Quái
#   và gọi đội hình binh sĩ yểm trợ xung quanh vị trí hiện tại (trên, dưới, trước, sau).
@export var skill_interval: float = 12.0
@export var fan_cast_duration: float = 1.25
@export var escort_damage_reduction: float = 0.25

var _is_casting_fan: bool = false
var _cast_elapsed: float = 0.0
var _cast_effect_triggered: bool = false
var _cast_is_milestone: bool = false

var _triggered_hp_75: bool = false
var _triggered_hp_40: bool = false
var _pending_milestone_cast: bool = false

var _aura_angle: float = 0.0
var _cast_fx_alpha: float = 0.0
var _cast_fx_progress: float = 0.0
var _escort_shield_active: bool = false
var _escort_check_timer: float = 0.0

@onready var rally_timer: Timer = $RallyTimer


func _ready() -> void:
	super._ready()
	add_to_group("boss_zombies")
	rally_timer.one_shot = false
	rally_timer.wait_time = skill_interval
	rally_timer.timeout.connect(_on_skill_timer_timeout)
	rally_timer.start()


func _setup_animated_sprite() -> void:
	if animated_sprite == null:
		return

	var sheet: Texture2D = sprite_sheet
	if sheet == null and ResourceLoader.exists(FALLBACK_SHEET_PATH):
		sheet = ResourceLoader.load(FALLBACK_SHEET_PATH) as Texture2D

	var frames: Array[Texture2D] = SpriteUtils.extract_sheet_frames(sheet, h_frames, v_frames, 360)
	if frames.is_empty():
		return

	var sprite_frames := SpriteFrames.new()
	if sprite_frames.has_animation("default"):
		sprite_frames.remove_animation("default")

	# Dáng điềm tĩnh tiến quân cầm quạt lông vũ
	sprite_frames.add_animation("walk")
	sprite_frames.set_animation_loop("walk", true)
	sprite_frames.set_animation_speed("walk", walk_fps)
	if frames.size() >= 4:
		sprite_frames.add_frame("walk", frames[0])
		sprite_frames.add_frame("walk", frames[3])
	else:
		for tex in frames:
			sprite_frames.add_frame("walk", tex)

	# Hoạt ảnh phất quạt lông vũ điều binh Bát Quái Trận (đủ 4 khung rõ ràng)
	sprite_frames.add_animation("fan_cast")
	sprite_frames.set_animation_loop("fan_cast", true)
	sprite_frames.set_animation_speed("fan_cast", 6.8)
	for tex in frames:
		sprite_frames.add_frame("fan_cast", tex)

	# Tấn công cận chiến khi gặp bình phòng thủ
	sprite_frames.add_animation("attack")
	sprite_frames.set_animation_loop("attack", true)
	sprite_frames.set_animation_speed("attack", attack_fps)
	if frames.size() >= 4:
		sprite_frames.add_frame("attack", frames[0])
		sprite_frames.add_frame("attack", frames[2])
		sprite_frames.add_frame("attack", frames[3])
	else:
		for tex in frames:
			sprite_frames.add_frame("attack", tex)

	animated_sprite.sprite_frames = sprite_frames
	# Ảnh gốc zombie_ton_tu.png hướng sang phải -> lật ngang để tiến từ phải sang trái
	animated_sprite.flip_h = true

	var frame_h: float = float(frames[0].get_height())
	if frame_h > 0.0:
		var s: float = sprite_target_height / frame_h
		animated_sprite.scale = Vector2(s, s)
	animated_sprite.position = Vector2(0.0, -sprite_target_height * 0.5 + 2.0)

	animated_sprite.play(&"walk")


func _physics_process(delta: float) -> void:
	if is_dead or _reached_house:
		return

	_aura_angle += delta * (3.2 if _is_casting_fan else 1.25)
	if _aura_angle > TAU:
		_aura_angle -= TAU

	_escort_check_timer -= delta
	if _escort_check_timer <= 0.0:
		_escort_check_timer = 0.25
		_escort_shield_active = _has_active_escorts()

	if _is_casting_fan:
		_cast_fx_alpha = minf(1.0, _cast_fx_alpha + delta * 4.5)
	elif _cast_fx_alpha > 0.0:
		_cast_fx_alpha = maxf(0.0, _cast_fx_alpha - delta * 2.2)

	if _escort_shield_active or _is_casting_fan or _cast_fx_alpha > 0.0:
		queue_redraw()

	_update_status_effects(delta)
	if is_dead:
		return

	if _is_casting_fan:
		_update_fan_cast(delta)
		return

	if _pending_milestone_cast and global_position.x <= 1075.0:
		_pending_milestone_cast = false
		_start_fan_cast(true)
		return

	if _stun_timer > 0.0:
		if animated_sprite != null:
			animated_sprite.speed_scale = 0.1
		visual.rotation = sin(_walk_phase * 3.0) * 0.1
		return

	var target_unit: Area2D = _find_blocking_unit()
	if target_unit != null:
		_update_attack_state(delta, target_unit)
	else:
		_update_walk_state(delta)


func _start_fan_cast(is_milestone: bool) -> void:
	if is_dead or _reached_house or _is_casting_fan:
		return

	_is_casting_fan = true
	_cast_elapsed = 0.0
	_cast_effect_triggered = false
	_cast_is_milestone = is_milestone
	_cast_fx_progress = 0.0
	_cast_fx_alpha = 0.35

	if animated_sprite != null and animated_sprite.sprite_frames != null and animated_sprite.sprite_frames.has_animation(&"fan_cast"):
		animated_sprite.play(&"fan_cast")
		animated_sprite.frame = 0
		animated_sprite.speed_scale = 1.0

	queue_redraw()


func _update_fan_cast(delta: float) -> void:
	_cast_elapsed += delta
	var total_dur: float = maxf(0.7, fan_cast_duration)
	_cast_fx_progress = clampf(_cast_elapsed / total_dur, 0.0, 1.0)

	# Nhịp vung quạt lông vũ uy nghi tại chỗ (không trôi khỏi hàng)
	var pulse: float = sin(_cast_fx_progress * PI)
	visual.scale = Vector2(1.0 + 0.08 * pulse, 1.0 + 0.10 * pulse)
	visual.position = _visual_base_pos + Vector2(0.0, -5.0 * pulse)
	visual.rotation = deg_to_rad(-4.0 * sin(_cast_fx_progress * TAU))

	if animated_sprite != null and animated_sprite.sprite_frames != null and animated_sprite.sprite_frames.has_animation(&"fan_cast"):
		if animated_sprite.animation != &"fan_cast" or not animated_sprite.is_playing():
			animated_sprite.play(&"fan_cast")
		animated_sprite.speed_scale = 1.0

	if not _cast_effect_triggered and _cast_elapsed >= total_dur * 0.52:
		_cast_effect_triggered = true
		boss_skill_bat_quai.emit(row, global_position, _cast_is_milestone)
		if _cast_is_milestone:
			boss_skill_rally.emit(row)

	if _cast_elapsed >= total_dur:
		_finish_fan_cast()


func _finish_fan_cast() -> void:
	_is_casting_fan = false
	_cast_elapsed = 0.0
	_cast_effect_triggered = false
	visual.scale = Vector2.ONE
	visual.position = _visual_base_pos
	visual.rotation = 0.0
	if animated_sprite != null and animated_sprite.sprite_frames != null:
		animated_sprite.speed_scale = 1.0
		animated_sprite.play(&"walk")
	_escort_shield_active = _has_active_escorts()
	queue_redraw()


func _cancel_cast_state() -> void:
	_is_casting_fan = false
	_cast_elapsed = 0.0
	_cast_effect_triggered = false
	_pending_milestone_cast = false
	_cast_fx_alpha = 0.0
	_escort_shield_active = false
	if rally_timer != null:
		rally_timer.stop()
	queue_redraw()


func _on_skill_timer_timeout() -> void:
	if is_dead or _reached_house or _is_casting_fan:
		return
	if global_position.x > 1075.0:
		return
	_start_fan_cast(false)


func _has_active_escorts() -> bool:
	var escorts: Array[Node] = get_tree().get_nodes_in_group("boss_escorts")
	for e in escorts:
		if is_instance_valid(e) and not e.is_dead:
			return true
	var zombies: Array[Node] = get_tree().get_nodes_in_group("zombies")
	for z in zombies:
		if not is_instance_valid(z) or z == self or z.is_dead:
			continue
		if absi(z.row - row) <= 1 and global_position.distance_to(z.global_position) <= 190.0:
			return true
	return false


func take_damage(amount: int, damage_type: String = "normal") -> void:
	if is_dead:
		return

	var final_dmg: int = amount
	# Khi có binh lính yểm trợ quanh thân, thế trận Bát Quái giúp Tôn Tử giảm 25% sát thương nhận vào
	if _escort_shield_active:
		final_dmg = maxi(1, int(round(float(amount) * (1.0 - escort_damage_reduction))))

	super.take_damage(final_dmg, damage_type)
	boss_hp_changed.emit(current_hp, max_hp)

	if is_dead or max_hp <= 0:
		return

	var hp_ratio: float = float(current_hp) / float(max_hp)
	var hit_milestone: bool = false
	if not _triggered_hp_75 and hp_ratio <= 0.75:
		_triggered_hp_75 = true
		hit_milestone = true
	elif not _triggered_hp_40 and hp_ratio <= 0.40:
		_triggered_hp_40 = true
		hit_milestone = true

	if hit_milestone:
		if rally_timer != null:
			rally_timer.start(skill_interval)
		if _is_casting_fan or global_position.x > 1075.0:
			_pending_milestone_cast = true
		else:
			_start_fan_cast(true)


func crush_by_cart() -> void:
	_cancel_cast_state()
	super.crush_by_cart()


func _die_normal() -> void:
	_cancel_cast_state()
	super._die_normal()


func _draw() -> void:
	if is_dead:
		return

	var center := Vector2(0.0, 34.0)
	var squash_y: float = 0.42

	# 1. Vòng hào quang hộ thân nhẹ khi đang có quân yểm trợ Bát Quái
	if _escort_shield_active and not _is_casting_fan:
		var base_r: float = 46.0
		var ring_pts := PackedVector2Array()
		for i in range(9):
			var ang: float = _aura_angle + (TAU / 8.0) * float(i)
			ring_pts.append(center + Vector2(cos(ang) * base_r, sin(ang) * base_r * squash_y))
		draw_polyline(ring_pts, Color(0.96, 0.82, 0.32, 0.48), 2.2, true)
		var inner_pts := PackedVector2Array()
		for i in range(9):
			var ang: float = -_aura_angle * 1.2 + (TAU / 8.0) * float(i)
			inner_pts.append(center + Vector2(cos(ang) * (base_r * 0.68), sin(ang) * (base_r * 0.68) * squash_y))
		draw_polyline(inner_pts, Color(0.42, 0.90, 0.74, 0.36), 1.6, true)

	# 2. Hiệu ứng phất quạt Bát Quái Trận: bát giác tỏa sáng + 8 tia quẻ mở rộng quanh Tôn Tử
	if _cast_fx_alpha > 0.01:
		var burst_r: float = lerpf(42.0, 122.0, _cast_fx_progress)
		var gold := Color(1.0, 0.84, 0.28, 0.86 * _cast_fx_alpha)
		var jade := Color(0.35, 0.94, 0.76, 0.65 * _cast_fx_alpha)
		var ray_col := Color(1.0, 0.92, 0.56, 0.55 * _cast_fx_alpha)

		var outer_oct := PackedVector2Array()
		var inner_oct := PackedVector2Array()
		for i in range(9):
			var ang: float = _aura_angle + (TAU / 8.0) * float(i)
			var dir := Vector2(cos(ang), sin(ang) * squash_y)
			outer_oct.append(center + dir * burst_r)
			inner_oct.append(center + dir * (burst_r * 0.60))
		draw_polyline(outer_oct, gold, 3.0, true)
		draw_polyline(inner_oct, jade, 2.0, true)

		# 8 tia Bát Quái + vạch quẻ xoay quanh trận đồ
		for i in range(8):
			var ang: float = _aura_angle + (TAU / 8.0) * float(i)
			var dir := Vector2(cos(ang), sin(ang) * squash_y)
			var p_in: Vector2 = center + dir * (burst_r * 0.32)
			var p_out: Vector2 = center + dir * (burst_r * 1.08)
			draw_line(p_in, p_out, ray_col, 2.0, true)

			# Vạch quẻ ngắn vuông góc ở viền bát giác
			var tangent := Vector2(-sin(ang), cos(ang) * squash_y) * 9.0
			var trigram_pos: Vector2 = center + dir * (burst_r * 0.82)
			draw_line(trigram_pos - tangent, trigram_pos + tangent, gold, 2.2, true)
