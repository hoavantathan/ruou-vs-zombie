extends ZombieCoDai

signal launch_boulder(lane_row: int, start_pos: Vector2, target_pos: Vector2, damage: int)

# Zombie Máy Bắn Đá: dừng ở tầm công thành (~5.5 ô) và ném đá hình vòng cung theo chu kỳ
@export var siege_range: float = 460.0
@export var fire_interval: float = 4.4
@export var boulder_damage: int = 45

var _siege_timer: float = 1.6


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

	# Khi tiến vào trong sân và có đơn vị phòng thủ trong tầm công thành, dừng lại ném đá
	var siege_target: Area2D = _find_siege_target()
	if global_position.x <= 1055.0 and siege_target != null:
		_update_siege_state(delta, siege_target)
		return

	_siege_timer = 1.4
	_update_walk_state(delta)


func _update_siege_state(delta: float, target_unit: Area2D) -> void:
	_step_impact = maxf(0.0, _step_impact - delta * 8.0)
	_bite_lunge = maxf(0.0, _bite_lunge - delta * 4.5)
	_chomp_phase += delta * 4.2

	if animated_sprite != null and animated_sprite.sprite_frames != null:
		if animated_sprite.animation != &"attack" or not animated_sprite.is_playing():
			animated_sprite.play(&"attack")

	# Nếu bị làn sương Bình Rượu Trần Men ảnh hưởng (hoặc dính Hào Rượu): nhịp bắn đá chậm 50%!
	var slowed_by_mist: bool = _is_slowed_by_tran_men()
	var rate_scale: float = 0.5 if (slowed_by_mist or is_drunk()) else 1.0
	if animated_sprite != null:
		animated_sprite.speed_scale = 0.5 if rate_scale < 1.0 else 0.85

	_siege_timer -= delta * rate_scale
	if _siege_timer <= 0.0:
		var dmg: int = maxi(10, int(round(float(boulder_damage) * _hao_ruou_dmg_mult)))
		_bite_lunge = 1.0
		launch_boulder.emit(row, global_position + Vector2(-24.0, -30.0), target_unit.global_position, dmg)
		_siege_timer = fire_interval

	var sway: float = sin(_chomp_phase) * deg_to_rad(2.2) - deg_to_rad(6.0 * _bite_lunge)
	var blend: float = minf(1.0, delta * 12.0)
	visual.rotation = lerpf(visual.rotation, sway, blend)
	visual.position = visual.position.lerp(_visual_base_pos + Vector2(_bite_lunge * 5.0, -absf(sin(_chomp_phase)) * 1.5), blend)
	visual.scale = visual.scale.lerp(Vector2.ONE, blend)


func _find_siege_target() -> Area2D:
	var best: Area2D = null
	var units: Array[Node] = get_tree().get_nodes_in_group("units")
	for u in units:
		if not is_instance_valid(u) or u.is_dead:
			continue
		if u.row != row:
			continue
		var dist_x: float = global_position.x - u.global_position.x
		if dist_x >= 45.0 and dist_x <= siege_range:
			# Ưu tiên ném vào đơn vị trong tầm (hoặc bình/chum phía sau)
			if best == null or u.global_position.x < best.global_position.x:
				best = u as Area2D
	return best


func _is_slowed_by_tran_men() -> bool:
	var mists: Array[Node] = get_tree().get_nodes_in_group("tran_men_units")
	for m in mists:
		if not is_instance_valid(m) or m.is_dead:
			continue
		if absi(m.row - row) <= 1 and global_position.distance_to(m.global_position) <= 560.0:
			return true
	return false
