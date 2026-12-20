extends ZombieCoDai

signal fire_arrow(lane_row: int, spawn_pos: Vector2, damage: int, is_skewed: bool)

# Đứng cách đơn vị phòng thủ gần nhất 3 ô (~240 px) để bắn tên tầm xa
@export var shoot_range: float = 242.0
@export var shoot_interval: float = 2.6
@export var arrow_damage: int = 16

var _ranged_timer: float = 1.2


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

	var melee_target: Area2D = _find_blocking_unit()
	if melee_target != null:
		_update_attack_state(delta, melee_target)
		return

	# Khi tiến vào trong sân và cách unit cùng hàng <= 3 ô, dừng lại bắn tên tầm xa theo nhịp
	if global_position.x <= 1065.0 and _has_unit_in_shoot_range():
		_update_ranged_attack_state(delta)
		return

	_ranged_timer = 0.9
	_update_walk_state(delta)


func _update_ranged_attack_state(delta: float) -> void:
	_step_impact = maxf(0.0, _step_impact - delta * 8.0)
	_bite_lunge = maxf(0.0, _bite_lunge - delta * 5.0)
	_chomp_phase += delta * (3.5 if is_drunk() else 5.2)

	if animated_sprite != null and animated_sprite.sprite_frames != null:
		if animated_sprite.animation != &"attack" or not animated_sprite.is_playing():
			animated_sprite.play(&"attack")
		animated_sprite.speed_scale = 0.55 if is_drunk() else 0.9

	# Khi dính Hào Rượu (say men): tốc độ bắn giảm 50% (chu kỳ tăng gấp đôi) và có thể bắn lệch!
	var rate_scale: float = 0.5 if is_drunk() else 1.0
	_ranged_timer -= delta * rate_scale
	if _ranged_timer <= 0.0:
		var skewed: bool = is_drunk() and randf() < 0.4
		var dmg: int = maxi(1, int(round(float(arrow_damage) * _hao_ruou_dmg_mult)))
		_bite_lunge = 0.9
		fire_arrow.emit(row, global_position + Vector2(-30.0, -8.0), dmg, skewed)
		_ranged_timer = shoot_interval

	var sway: float = sin(_chomp_phase) * (deg_to_rad(6.0) if is_drunk() else deg_to_rad(2.5))
	var target_offset := Vector2(-_bite_lunge * 6.0, -absf(sin(_chomp_phase)) * 2.0)
	var blend: float = minf(1.0, delta * 12.0)
	visual.rotation = lerpf(visual.rotation, sway, blend)
	visual.position = visual.position.lerp(_visual_base_pos + target_offset, blend)
	visual.scale = visual.scale.lerp(Vector2.ONE, blend)


func _has_unit_in_shoot_range() -> bool:
	var effective_range: float = shoot_range
	var env: Node = get_tree().get_first_node_in_group("env_controller")
	if env != null and env.has_method("get_archer_range_multiplier"):
		effective_range *= float(env.get_archer_range_multiplier())
	var units: Array[Node] = get_tree().get_nodes_in_group("units")
	for unit in units:
		if not is_instance_valid(unit) or unit.is_dead:
			continue
		if unit.row != row:
			continue
		var dist_x: float = global_position.x - unit.global_position.x
		if dist_x >= 42.0 and dist_x <= effective_range:
			return true
	return false
