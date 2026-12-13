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
	_stun_timer = maxf(_stun_timer, duration)
	_refresh_tint_if_idle()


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


func _refresh_tint_if_idle() -> void:
	if animated_sprite != null and (_hit_tween == null or not _hit_tween.is_valid()):
		animated_sprite.modulate = _get_effective_tint()


func _get_effective_speed() -> float:
	var slow_factor: float = minf(_slow_multiplier, _hao_ruou_speed_mult)
	return move_speed * slow_factor * _rally_multiplier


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
	if tint_changed:
		_refresh_tint_if_idle()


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
		if animated_sprite.animation != &"walk" or not animated_sprite.is_playing():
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
	global_position.x -= effective_speed * stride_factor * delta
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
		if animated_sprite.animation != &"attack" or not animated_sprite.is_playing():
			animated_sprite.play(&"attack")
		animated_sprite.speed_scale = 1.0

	_attack_timer -= delta
	if _attack_timer <= 0.0:
		_attack_unit(target_unit)
		_attack_timer = attack_interval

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
	return maxi(1, int(round(float(attack_damage) * _hao_ruou_dmg_mult)))


func _attack_unit(unit: Area2D) -> void:
	if not is_instance_valid(unit) or unit.is_dead:
		return
	if unit.has_method("take_damage"):
		unit.take_damage(_compute_attack_damage(unit))
	_bite_lunge = 1.0


func take_damage(amount: int, _damage_type: String = "normal") -> void:
	if is_dead:
		return
	current_hp = max(0, current_hp - amount)
	_update_hp_bar()
	_play_hit_flash()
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
	if animated_sprite != null:
		animated_sprite.stop()
		animated_sprite.modulate = Color.WHITE
	if hp_bar != null:
		hp_bar.visible = false
	died.emit()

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
