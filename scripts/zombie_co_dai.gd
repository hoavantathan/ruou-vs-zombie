extends Area2D
class_name ZombieCoDai

signal died
signal reached_house

const FALLBACK_SHEET_PATH: String = "res://assets/sprites/zombie_co_dai_sheet.png"

@export var max_hp: int = 125
@export var move_speed: float = 19.0
@export var attack_damage: int = 20
@export var attack_interval: float = 1.0
@export var house_boundary_x: float = 155.0

# Cấu hình Sprite Sheet (mặc định 4 cột x 1 hàng; đổi sang 2x2 hoặc <= 0 để tự nhận diện)
@export var sprite_sheet: Texture2D
@export var h_frames: int = 4
@export var v_frames: int = 1
@export var walk_fps: float = 5.5
@export var attack_fps: float = 6.5
@export var sprite_target_height: float = 102.0

@export var walk_tilt_degrees: float = 3.5
@export var walk_bob_height: float = 3.0
@export var walk_base_cadence: float = 3.8
@export var formation_synergy_enabled: bool = false
@export var multi_row_sheet: bool = false
@export var is_heavy: bool = false

var current_hp: int = 125
var row: int = 0
var is_dead: bool = false

var _attack_timer: float = 0.25
var _reached_house: bool = false
var _tutorial_hold_x: float = -1.0

var _visual_base_pos: Vector2 = Vector2.ZERO
var _walk_phase: float = 0.0
var _prev_walk_sin: float = 0.0
var _step_impact: float = 0.0
var _chomp_phase: float = 0.0
var _bite_lunge: float = 0.0
var _hit_tween: Tween = null
var _base_tint: Color = Color.WHITE
var _variant_scale: float = 1.0

# Trạng thái hiệu ứng (Hào Rượu, Quế Hồi, Gừng Ấm, Binh Pháp Tôn Tử)
var _hao_ruou_timer: float = 0.0
var _hao_ruou_speed_mult: float = 1.0
var _hao_ruou_dmg_mult: float = 1.0
var _slow_timer: float = 0.0
var _slow_multiplier: float = 1.0
var _stun_timer: float = 0.0
var _burn_timer: float = 0.0
var _burn_tick_timer: float = 0.0
var _burn_tick_damage: int = 6
var _rally_timer: float = 0.0
var _rally_multiplier: float = 1.0

# Cơ chế Dàn Đội Hình Chương 2 (Formation Synergy: tăng phòng thủ, giảm choáng, tăng sức công khi đứng gần đồng đội)
var _formation_allies: int = 0
var _formation_neighbors: Array[Node2D] = []
var _formation_check_timer: float = 0.0
var _formation_broken_timer: float = 0.0
var _command_order_timer: float = 0.0
var _command_target_x: float = -1.0
var _in_river: bool = false
var _river_speed_mult: float = 1.0
var _river_ripple_phase: float = 0.0
var _formation_pulse: float = 0.0
var _hurt_anim_timer: float = 0.0

@onready var visual: Node2D = $Visual
@onready var animated_sprite: AnimatedSprite2D = $Visual/AnimatedSprite2D
@onready var hp_bar: ProgressBar = $HpBar


func _ready() -> void:
	add_to_group("zombies")
	current_hp = max_hp
	_visual_base_pos = visual.position
	_setup_animated_sprite()
	_walk_phase = randf_range(0.0, TAU)
	_prev_walk_sin = sin(_walk_phase)
	_update_hp_bar()


func _setup_animated_sprite() -> void:
	if animated_sprite == null:
		return

	var sheet: Texture2D = sprite_sheet
	if sheet == null and ResourceLoader.exists(FALLBACK_SHEET_PATH):
		sheet = ResourceLoader.load(FALLBACK_SHEET_PATH) as Texture2D

	if multi_row_sheet:
		_setup_multi_row_sprite(sheet)
		return

	var frames: Array[Texture2D] = SpriteUtils.extract_sheet_frames(sheet, h_frames, v_frames, 360)
	if frames.is_empty():
		return

	var sprite_frames := SpriteFrames.new()
	if sprite_frames.has_animation("default"):
		sprite_frames.remove_animation("default")

	sprite_frames.add_animation("walk")
	sprite_frames.set_animation_loop("walk", true)
	sprite_frames.set_animation_speed("walk", walk_fps)
	for tex in frames:
		sprite_frames.add_frame("walk", tex)

	sprite_frames.add_animation("attack")
	sprite_frames.set_animation_loop("attack", true)
	sprite_frames.set_animation_speed("attack", attack_fps)
	if frames.size() >= 4:
		sprite_frames.add_frame("attack", frames[0])
		sprite_frames.add_frame("attack", frames[2])
		sprite_frames.add_frame("attack", frames[1])
		sprite_frames.add_frame("attack", frames[3])
	else:
		for tex in frames:
			sprite_frames.add_frame("attack", tex)

	animated_sprite.sprite_frames = sprite_frames

	var frame_h: float = float(frames[0].get_height())
	if frame_h > 0.0:
		var s: float = sprite_target_height / frame_h
		animated_sprite.scale = Vector2(s, s)
	animated_sprite.position = Vector2(0.0, -sprite_target_height * 0.5 + 2.0)

	animated_sprite.play(&"walk")
	if frames.size() > 1:
		animated_sprite.frame = randi() % frames.size()


func _setup_multi_row_sprite(sheet: Texture2D) -> void:
	var row_names: Array[String] = ["walk", "attack", "hurt", "death"]
	var anim_map: Dictionary = SpriteUtils.extract_multi_row_animations(sheet, row_names, 210)
	var walk_frames: Array = anim_map.get("walk", [])
	if walk_frames.is_empty():
		return

	var sprite_frames := SpriteFrames.new()
	if sprite_frames.has_animation("default"):
		sprite_frames.remove_animation("default")

	var fps_map: Dictionary = {
		"walk": walk_fps,
		"attack": attack_fps,
		"hurt": 7.0,
		"death": 6.5,
	}
	var loop_map: Dictionary = {
		"walk": true,
		"attack": true,
		"hurt": false,
		"death": false,
	}
	for anim_name in row_names:
		var list: Array = anim_map.get(anim_name, [])
		if list.is_empty():
			list = walk_frames
		sprite_frames.add_animation(anim_name)
		sprite_frames.set_animation_loop(anim_name, bool(loop_map.get(anim_name, true)))
		sprite_frames.set_animation_speed(anim_name, float(fps_map.get(anim_name, 5.5)))
		for tex in list:
			sprite_frames.add_frame(anim_name, tex as Texture2D)

	animated_sprite.sprite_frames = sprite_frames
	var first_tex: Texture2D = walk_frames[0] as Texture2D
	var frame_h: float = float(first_tex.get_height())
	if frame_h > 0.0:
		var s: float = sprite_target_height / frame_h
		animated_sprite.scale = Vector2(s, s)
	animated_sprite.position = Vector2(0.0, -sprite_target_height * 0.5 + 2.0)

	animated_sprite.play(&"walk")
	if walk_frames.size() > 1:
		animated_sprite.frame = randi() % walk_frames.size()


func setup(lane_row: int, start_pos: Vector2, custom_speed: float = -1.0, tutorial_hold_x: float = -1.0) -> void:
	row = lane_row
	global_position = start_pos
	if custom_speed > 0.0:
		move_speed = custom_speed
	_tutorial_hold_x = tutorial_hold_x


func apply_variant(variant_type: String, custom_hp: int = -1) -> void:
	match variant_type:
		"zombie_co_dai_nhanh":
			_base_tint = Color(0.86, 1.15, 0.88, 1.0)
			_variant_scale = 0.94
			if custom_hp <= 0:
				max_hp = 100
		"zombie_co_dai_giap":
			_base_tint = Color(1.12, 0.88, 0.72, 1.0)
			_variant_scale = 1.08
			if custom_hp <= 0:
				max_hp = 250
		_:
			_base_tint = Color.WHITE
			_variant_scale = 1.0

	if custom_hp > 0:
		max_hp = custom_hp
	current_hp = max_hp
	_update_hp_bar()

	if animated_sprite != null:
		animated_sprite.modulate = _get_effective_tint()
		if animated_sprite.sprite_frames != null and animated_sprite.sprite_frames.has_animation(&"walk") and animated_sprite.sprite_frames.get_frame_count(&"walk") > 0:
			var first_tex: Texture2D = animated_sprite.sprite_frames.get_frame_texture(&"walk", 0)
			if first_tex != null and first_tex.get_height() > 0:
				var scaled_h: float = sprite_target_height * _variant_scale
				var s: float = scaled_h / float(first_tex.get_height())
				animated_sprite.scale = Vector2(s, s)
				animated_sprite.position = Vector2(0.0, -scaled_h * 0.5 + 2.0)


func release_tutorial_hold(new_speed: float = 17.0) -> void:
	_tutorial_hold_x = -1.0
	move_speed = new_speed


func is_drunk() -> bool:
	return _hao_ruou_timer > 0.0


func apply_hao_ruou(speed_mult: float, dmg_mult: float, duration: float) -> void:
	if is_dead:
		return
	_hao_ruou_speed_mult = minf(_hao_ruou_speed_mult, clampf(speed_mult, 0.35, 1.0))
	_hao_ruou_dmg_mult = minf(_hao_ruou_dmg_mult, clampf(dmg_mult, 0.4, 1.0))
	_hao_ruou_timer = maxf(_hao_ruou_timer, duration)
	_refresh_tint_if_idle()


func apply_slow(multiplier: float, duration: float) -> void:
	if is_dead:
		return
	_slow_multiplier = minf(_slow_multiplier, clampf(multiplier, 0.35, 1.0))
	_slow_timer = maxf(_slow_timer, duration)
	_refresh_tint_if_idle()


func apply_stun(duration: float) -> void:
	if is_dead:
		return
	var mult: float = 1.0
	if is_heavy:
		mult *= 0.25
	if is_in_formation():
		mult *= 0.4
	if _in_river:
		# Lực đẩy dòng sông giúp zombie tăng kháng choáng/đẩy lùi
		mult *= 0.55
	var effective_dur: float = duration * mult
	_stun_timer = maxf(_stun_timer, effective_dur)
	_refresh_tint_if_idle()


func apply_trap_stun(duration: float) -> void:
	if is_dead:
		return
	# Bẫy Bình Rượu Ủ Đất vượt qua kháng choáng của Voi Chiến / Boss
	_stun_timer = maxf(_stun_timer, duration)
	_refresh_tint_if_idle()


func enable_formation_synergy() -> void:
	formation_synergy_enabled = true
	_formation_check_timer = 0.0


func apply_formation_break(duration: float) -> void:
	if is_dead:
		return
	_formation_broken_timer = maxf(_formation_broken_timer, duration)
	_command_order_timer = 0.0
	_command_target_x = -1.0
	_formation_allies = 0
	_formation_neighbors.clear()
	_refresh_tint_if_idle()
	queue_redraw()


func apply_commander_order(duration: float = 6.5, align_x: float = -1.0) -> void:
	if is_dead or _formation_broken_timer > 0.0 or is_drunk():
		return
	formation_synergy_enabled = true
	_command_order_timer = maxf(_command_order_timer, duration)
	if align_x > 0.0:
		_command_target_x = align_x
	_refresh_tint_if_idle()
	queue_redraw()


func is_under_command() -> bool:
	return _command_order_timer > 0.0 and _formation_broken_timer <= 0.0 and not is_drunk()


func is_in_formation() -> bool:
	return formation_synergy_enabled and (_formation_allies > 0 or _command_order_timer > 0.0) and _formation_broken_timer <= 0.0 and not is_drunk()


func apply_fire_burn(total_dmg: int, duration: float) -> void:
	if is_dead:
		return
	_burn_timer = maxf(_burn_timer, duration)
	_burn_tick_damage = maxi(4, int(round(float(total_dmg) / maxf(1.0, duration))))
	if _burn_tick_timer <= 0.0:
		_burn_tick_timer = 0.85
	_refresh_tint_if_idle()


func apply_rally_boost(multiplier: float, duration: float) -> void:
	if is_dead:
		return
	_rally_multiplier = maxf(_rally_multiplier, clampf(multiplier, 1.0, 1.6))
	_rally_timer = maxf(_rally_timer, duration)
	_refresh_tint_if_idle()


func clear_rally_boost() -> void:
	if _rally_timer <= 0.0:
		return
	_rally_timer = 0.0
	_rally_multiplier = 1.0
	_refresh_tint_if_idle()


func _refresh_tint_if_idle() -> void:
	if animated_sprite != null and (_hit_tween == null or not _hit_tween.is_valid()):
		animated_sprite.modulate = _get_effective_tint()


func _get_effective_speed() -> float:
	var slow_factor: float = minf(_slow_multiplier, _hao_ruou_speed_mult)
	var river_mult: float = _river_speed_mult if _in_river else 1.0
	return move_speed * slow_factor * _rally_multiplier * river_mult


func _get_effective_tint() -> Color:
	var c: Color = _base_tint
	if _hao_ruou_timer > 0.0:
		c = c * Color(1.08, 0.96, 0.72, 1.0)
	if _slow_timer > 0.0 or _stun_timer > 0.0:
		c = c * Color(0.84, 0.86, 1.18, 1.0)
	if _burn_timer > 0.0:
		c = c * Color(1.24, 0.84, 0.68, 1.0)
	if _rally_timer > 0.0:
		c = c * Color(1.20, 0.90, 0.82, 1.0)
	if is_in_formation():
		c = c * Color(1.08, 1.03, 0.88, 1.0)
	return c


func _physics_process(delta: float) -> void:
	if is_dead or _reached_house:
		return

	_update_status_effects(delta)
	if is_dead:
		return

	if _stun_timer > 0.0:
		if animated_sprite != null:
			animated_sprite.speed_scale = 0.1
		visual.rotation = sin(_walk_phase * 3.0) * 0.1
		return

	var target_unit: Area2D = _find_blocking_unit()
	if target_unit != null:
		if _handle_blocking_unit_override(delta, target_unit):
			return
		_update_attack_state(delta, target_unit)
	else:
		_update_walk_state(delta)


func _update_status_effects(delta: float) -> void:
	var tint_changed: bool = false
	if _hao_ruou_timer > 0.0:
		_hao_ruou_timer -= delta
		if _hao_ruou_timer <= 0.0:
			_hao_ruou_timer = 0.0
			_hao_ruou_speed_mult = 1.0
			_hao_ruou_dmg_mult = 1.0
			tint_changed = true
	if _slow_timer > 0.0:
		_slow_timer -= delta
		if _slow_timer <= 0.0:
			_slow_timer = 0.0
			_slow_multiplier = 1.0
			tint_changed = true
	if _stun_timer > 0.0:
		_stun_timer -= delta
		if _stun_timer <= 0.0:
			_stun_timer = 0.0
			tint_changed = true
	if _rally_timer > 0.0:
		_rally_timer -= delta
		if _rally_timer <= 0.0:
			_rally_timer = 0.0
			_rally_multiplier = 1.0
			tint_changed = true
	if _burn_timer > 0.0:
		_burn_timer -= delta
		_burn_tick_timer -= delta
		if _burn_tick_timer <= 0.0:
			_burn_tick_timer = 0.9
			take_damage(_burn_tick_damage, "fire")
		if _burn_timer <= 0.0:
			_burn_timer = 0.0
			tint_changed = true
	if _command_order_timer > 0.0:
		_command_order_timer = maxf(0.0, _command_order_timer - delta)
		if _command_order_timer <= 0.0:
			_command_target_x = -1.0
			tint_changed = true
			queue_redraw()
	if _formation_broken_timer > 0.0:
		_formation_broken_timer = maxf(0.0, _formation_broken_timer - delta)
		if _formation_broken_timer <= 0.0:
			tint_changed = true
	if _hurt_anim_timer > 0.0:
		_hurt_anim_timer = maxf(0.0, _hurt_anim_timer - delta)
	var env: Node = get_tree().get_first_node_in_group("env_controller")
	if env != null and env.has_method("is_x_in_river"):
		var now_in_river: bool = bool(env.is_x_in_river(global_position.x))
		if now_in_river != _in_river:
			_in_river = now_in_river
			queue_redraw()
		if _in_river:
			_river_speed_mult = float(env.get_river_speed_multiplier())
			_river_ripple_phase += delta * 5.0
			queue_redraw()
		else:
			_river_speed_mult = 1.0
	else:
		_in_river = false
		_river_speed_mult = 1.0
	if formation_synergy_enabled:
		_update_formation_synergy(delta)
	if tint_changed:
		_refresh_tint_if_idle()


func _update_formation_synergy(delta: float) -> void:
	_formation_pulse += delta * 4.0
	if _formation_pulse > TAU:
		_formation_pulse -= TAU

	_formation_check_timer -= delta
	if _formation_check_timer <= 0.0:
		_formation_check_timer = 0.25
		var prev_allies: int = _formation_allies
		_formation_neighbors.clear()
		if _formation_broken_timer <= 0.0 and not is_drunk():
			var zombies: Array[Node] = get_tree().get_nodes_in_group("zombies")
			for z in zombies:
				if not is_instance_valid(z) or z == self or z.is_dead:
					continue
				if not (z is Node2D):
					continue
				var z2d: Node2D = z as Node2D
				var row_diff: int = absi(int(z.get("row")) - row)
				if row_diff == 0 and absf(z2d.global_position.x - global_position.x) <= 98.0:
					_formation_neighbors.append(z2d)
				elif row_diff == 1 and global_position.distance_to(z2d.global_position) <= 116.0:
					_formation_neighbors.append(z2d)
		_formation_allies = mini(3, _formation_neighbors.size())
		if prev_allies != _formation_allies:
			_refresh_tint_if_idle()
			queue_redraw()
	elif is_in_formation():
		queue_redraw()


func _draw() -> void:
	if is_dead:
		return
	var foot := Vector2(0.0, 32.0)
	# Vẽ vòng sóng nước quanh chân khi lội qua dòng sông (Cột 6 & 7)
	if _in_river:
		var rp: float = 0.5 + 0.5 * sin(_river_ripple_phase)
		var rpts := PackedVector2Array()
		for i in range(13):
			var ang: float = (TAU / 12.0) * float(i)
			rpts.append(foot + Vector2(cos(ang) * (28.0 + rp * 6.0), sin(ang) * (10.0 + rp * 2.5)))
		draw_polyline(rpts, Color(0.72, 0.94, 1.0, 0.72), 2.2, true)
	if not is_in_formation():
		return
	var pulse: float = 0.5 + 0.5 * sin(_formation_pulse)
	var r_x: float = 32.0 + pulse * 3.0
	var r_y: float = 12.0 + pulse * 1.5
	var ring_pts := PackedVector2Array()
	for i in range(13):
		var ang: float = (TAU / 12.0) * float(i)
		ring_pts.append(foot + Vector2(cos(ang) * r_x, sin(ang) * r_y))
	draw_polyline(ring_pts, Color(0.98, 0.78, 0.26, 0.65 + 0.2 * pulse), 2.2, true)

	# Vẽ dây liên kết đội hình tới đồng đội đứng kề (chỉ vẽ 1 chiều theo instance_id để tránh trùng nét)
	var my_id: int = get_instance_id()
	for ally in _formation_neighbors:
		if not is_instance_valid(ally) or ally.get("is_dead") == true:
			continue
		if ally.has_method("is_in_formation") and not ally.is_in_formation():
			continue
		if my_id < ally.get_instance_id():
			var local_target: Vector2 = to_local(ally.global_position) + Vector2(0.0, 32.0)
			draw_line(foot, local_target, Color(1.0, 0.64, 0.22, 0.52 + 0.18 * pulse), 2.5, true)
			var mid: Vector2 = (foot + local_target) * 0.5
			var diamond := PackedVector2Array([
				mid + Vector2(0, -5), mid + Vector2(5, 0),
				mid + Vector2(0, 5), mid + Vector2(-5, 0),
			])
			draw_colored_polygon(diamond, Color(1.0, 0.86, 0.34, 0.85))


# Hook cho lớp con (ví dụ Zombie Xe Thang bắc thang lên Lu Đất Nung)
func _handle_blocking_unit_override(_delta: float, _target_unit: Area2D) -> bool:
	return false


func _update_walk_state(delta: float) -> void:
	_attack_timer = 0.25
	_bite_lunge = maxf(0.0, _bite_lunge - delta * 6.0)

	var is_held: bool = _tutorial_hold_x > 0.0 and global_position.x <= _tutorial_hold_x
	var effective_speed: float = _get_effective_speed()
	var speed_ratio: float = clampf(effective_speed / 19.0, 0.45, 1.5)

	if animated_sprite != null and animated_sprite.sprite_frames != null:
		if _hurt_anim_timer <= 0.0 and (animated_sprite.animation != &"walk" or not animated_sprite.is_playing()):
			animated_sprite.play(&"walk")
		animated_sprite.speed_scale = 0.45 if is_held else speed_ratio

	var cadence: float = walk_base_cadence * (0.55 if is_held else speed_ratio)
	_walk_phase += delta * cadence
	if _walk_phase > TAU:
		_walk_phase -= TAU

	var walk_sin: float = sin(_walk_phase)
	var step_wave: float = absf(walk_sin)

	if not is_held and ((_prev_walk_sin < 0.0 and walk_sin >= 0.0) or (_prev_walk_sin > 0.0 and walk_sin <= 0.0)):
		_step_impact = 1.0
	_prev_walk_sin = walk_sin
	_step_impact = maxf(0.0, _step_impact - delta * 6.5)

	# Nếu đang leo qua Lu Đất Nung đã bị bắc thang, nhấc thân hình lên theo vòng cung mượt mà
	var climb_lift_y: float = _get_ladder_climb_lift_y()

	var tilt_amp: float = deg_to_rad(walk_tilt_degrees * (0.45 if is_held else 1.0))
	var target_rot: float = tilt_amp * walk_sin
	var lift_y: float = -pow(step_wave, 0.75) * walk_bob_height * (0.4 if is_held else 1.0) + climb_lift_y
	var impact_y: float = _step_impact * 1.6
	var target_pos: Vector2 = _visual_base_pos + Vector2(0.0, lift_y + impact_y)
	var target_scale := Vector2(
		1.0 + _step_impact * 0.035 - step_wave * 0.015,
		1.0 - _step_impact * 0.045 + step_wave * 0.02
	)

	var blend: float = minf(1.0, delta * 14.0)
	visual.rotation = lerpf(visual.rotation, target_rot, blend)
	visual.position = visual.position.lerp(target_pos, blend)
	visual.scale = visual.scale.lerp(target_scale, blend)

	if is_held:
		return

	var stride_factor: float = 0.65 + 0.5498 * step_wave
	var speed_step: float = effective_speed * stride_factor
	if is_under_command() and _command_target_x > 0.0:
		var dx_align: float = global_position.x - _command_target_x
		if dx_align > 36.0:
			speed_step *= 1.18
		elif dx_align < -42.0:
			speed_step *= 0.84
	global_position.x -= speed_step * delta
	if global_position.x <= house_boundary_x:
		_reached_house = true
		reached_house.emit()


func _get_ladder_climb_lift_y() -> float:
	var units: Array[Node] = get_tree().get_nodes_in_group("units")
	for unit in units:
		if not is_instance_valid(unit) or unit.is_dead:
			continue
		if unit.row != row or unit.get("has_ladder") != true:
			continue
		var dx: float = absf(global_position.x - unit.global_position.x)
		if dx <= 46.0:
			var t: float = 1.0 - (dx / 46.0)
			return -32.0 * sin(t * PI * 0.5)
	return 0.0


func _update_attack_state(delta: float, target_unit: Area2D) -> void:
	_step_impact = maxf(0.0, _step_impact - delta * 8.0)
	_bite_lunge = maxf(0.0, _bite_lunge - delta * 5.8)
	_chomp_phase += delta * 6.5

	if animated_sprite != null and animated_sprite.sprite_frames != null:
		if _hurt_anim_timer <= 0.0 and (animated_sprite.animation != &"attack" or not animated_sprite.is_playing()):
			animated_sprite.play(&"attack")
		animated_sprite.speed_scale = 1.0

	_attack_timer -= delta
	if _attack_timer <= 0.0:
		_attack_unit(target_unit)
		var cadence_mult: float = 0.84 if is_under_command() else 1.0
		# Ban đêm: Zombie Cuồng Loạn & Chiến Binh Ba Tư hung hãn hơn (+15% tốc độ đánh nếu chưa bị Bình Thanh Lọc làm dịu)
		if (is_in_group("berserker_zombies") or is_in_group("persian_formation")) and _formation_broken_timer <= 0.0 and not is_drunk():
			var env: Node = get_tree().get_first_node_in_group("env_controller")
			if env != null and env.has_method("get_night_attack_speed_multiplier"):
				cadence_mult *= float(env.get_night_attack_speed_multiplier())
		_attack_timer = maxf(0.42, attack_interval * cadence_mult)

	var chomp_sin: float = sin(_chomp_phase)
	var target_rot: float = deg_to_rad(-4.5 + 3.5 * chomp_sin - 5.5 * _bite_lunge)
	var target_offset := Vector2(
		-3.0 - _bite_lunge * 9.5,
		-absf(chomp_sin) * 2.2 + _bite_lunge * 1.4
	)
	var target_scale := Vector2(
		1.0 + 0.03 * chomp_sin + 0.05 * _bite_lunge,
		1.0 - 0.03 * chomp_sin - 0.04 * _bite_lunge
	)

	var blend: float = minf(1.0, delta * 14.0)
	visual.rotation = lerpf(visual.rotation, target_rot, blend)
	visual.position = visual.position.lerp(_visual_base_pos + target_offset, blend)
	visual.scale = visual.scale.lerp(target_scale, blend)


func _find_blocking_unit() -> Area2D:
	var best_unit: Area2D = null
	var overlapping: Array[Area2D] = get_overlapping_areas()
	for area in overlapping:
		if not is_instance_valid(area):
			continue
		if not area.is_in_group("units"):
			continue
		if area.row != row or area.is_dead:
			continue
		# Nếu Lu Đất Nung đã bị bắc thang thì zombie trèo qua, không dừng lại cắn
		if area.get("has_ladder") == true:
			continue
		if best_unit == null or area.global_position.x > best_unit.global_position.x:
			best_unit = area
	return best_unit


func _compute_attack_damage(_unit: Area2D) -> int:
	var form_mult: float = (1.0 + minf(0.30, 0.12 * float(_formation_allies))) if is_in_formation() else 1.0
	return maxi(1, int(round(float(attack_damage) * _hao_ruou_dmg_mult * form_mult)))


func _attack_unit(unit: Area2D) -> void:
	if not is_instance_valid(unit) or unit.is_dead:
		return
	if unit.has_method("take_damage"):
		unit.take_damage(_compute_attack_damage(unit))
	_bite_lunge = 1.0


func take_damage(amount: int, _damage_type: String = "normal") -> void:
	if is_dead:
		return
	var final_amount: int = amount
	# Hiệu ứng Dàn Đội Hình: giảm sát thương nhận vào tới 40% khi đứng liền khối với đồng đội
	if is_in_formation():
		var reduction: float = minf(0.40, 0.18 * float(_formation_allies))
		final_amount = maxi(1, int(round(float(amount) * (1.0 - reduction))))
	current_hp = max(0, current_hp - final_amount)
	_update_hp_bar()
	_play_hit_flash()
	if current_hp > 0 and multi_row_sheet and final_amount >= 28 and _hurt_anim_timer <= 0.0:
		if animated_sprite != null and animated_sprite.sprite_frames != null and animated_sprite.sprite_frames.has_animation(&"hurt"):
			_hurt_anim_timer = 0.28
			animated_sprite.play(&"hurt")
	if current_hp <= 0:
		_die_normal()


func crush_by_cart() -> void:
	if is_dead:
		return
	is_dead = true
	monitoring = false
	monitorable = false
	_cancel_hit_tween()
	if animated_sprite != null:
		animated_sprite.stop()
		animated_sprite.modulate = Color.WHITE
	if hp_bar != null:
		hp_bar.visible = false
	died.emit()

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "global_position", global_position + Vector2(115.0, -72.0), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(visual, "rotation", 2.5, 0.32)
	tween.tween_property(visual, "modulate:a", 0.0, 0.32)
	tween.finished.connect(queue_free)


func _die_normal() -> void:
	is_dead = true
	monitoring = false
	monitorable = false
	_cancel_hit_tween()
	if hp_bar != null:
		hp_bar.visible = false
	died.emit()

	if multi_row_sheet and animated_sprite != null and animated_sprite.sprite_frames != null and animated_sprite.sprite_frames.has_animation(&"death"):
		animated_sprite.modulate = Color.WHITE
		animated_sprite.speed_scale = 1.0
		animated_sprite.play(&"death")
		visual.rotation = 0.0
		visual.position = _visual_base_pos
		visual.scale = Vector2.ONE
		var death_tw: Tween = create_tween()
		death_tw.tween_interval(0.55)
		death_tw.tween_property(visual, "modulate:a", 0.0, 0.30)
		death_tw.finished.connect(queue_free)
		return

	if animated_sprite != null:
		animated_sprite.stop()
		animated_sprite.modulate = Color.WHITE

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(visual, "rotation", 1.38, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_property(visual, "position", _visual_base_pos + Vector2(10.0, 8.0), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(visual, "scale", Vector2(1.04, 0.90), 0.42)
	tween.tween_property(visual, "modulate:a", 0.0, 0.42).set_delay(0.08)
	tween.finished.connect(queue_free)


func _update_hp_bar() -> void:
	if hp_bar == null or max_hp <= 0:
		return
	hp_bar.max_value = max_hp
	hp_bar.value = current_hp
	hp_bar.visible = current_hp < max_hp


func _cancel_hit_tween() -> void:
	if _hit_tween != null and _hit_tween.is_valid():
		_hit_tween.kill()
	_hit_tween = null


func _play_hit_flash() -> void:
	if animated_sprite == null:
		return
	_cancel_hit_tween()
	animated_sprite.modulate = Color(1.5, 0.65, 0.65, 1.0)
	_hit_tween = create_tween()
	_hit_tween.tween_property(animated_sprite, "modulate", _get_effective_tint(), 0.14)
