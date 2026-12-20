extends ZombieCoDai
class_name ZombieTuongChiHuy

signal commander_formation_order(commander_row: int, commander_pos: Vector2, roster: Array, spawn_count: int)

# Zombie Tướng Chỉ Huy (Chương 2 - Hy Lạp Cổ Đại):
# - Sprite sheet 4 hàng x 4 cột (walk, attack/command, hurt, death) tại assets/sprites/zombie_tuong_chi_huy.png.
# - Thủ lĩnh điều phối đội hình (từ Wave cuối Màn 3 đến Màn 8, và được Vua Darius III triệu hồi ở Màn 9):
#   + Định kỳ mỗi ~8.5s (và 1 nhịp đầu ngay khi bước vào sân `x <= 1110`): giơ trượng & giáo chỉ huy
#     kéo các zombie xung quanh vào đội hình phối hợp (Formation + tăng nhịp tấn công + căn hàng),
#     đồng thời điều thêm quân nghe lệnh theo danh sách chủng loại của màn đó!
@export var order_interval: float = 8.5
@export var command_cast_duration: float = 1.15
@export var command_radius: float = 360.0
@export var command_damage_reduction: float = 0.0

var command_roster: Array[String] = ["zombie_ba_tu", "zombie_cam_giao"]
var command_spawn_count: int = 2
var _is_ordering: bool = false
var _order_elapsed: float = 0.0
var _order_fired: bool = false
var _initial_order_done: bool = false
var _order_cooldown: float = 2.0
var _fx_alpha: float = 0.0
var _fx_progress: float = 0.0
var _linked_allies: Array[Vector2] = []
var _link_refresh_timer: float = 0.0


func _ready() -> void:
	multi_row_sheet = true
	formation_synergy_enabled = true
	super._ready()
	add_to_group("commander_zombies")
	add_to_group("persian_formation")


func configure_command_roster(roster: Array, spawn_count: int = 2) -> void:
	command_roster = []
	for item in roster:
		var s: String = str(item)
		if s != "" and not command_roster.has(s):
			command_roster.append(s)
	if command_roster.is_empty():
		command_roster = ["zombie_ba_tu", "zombie_cam_giao"]
	command_spawn_count = clampi(spawn_count, 1, 3)


func configure_durability(dmg_reduction: float) -> void:
	command_damage_reduction = clampf(dmg_reduction, 0.0, 0.45)


func _is_command_shield_active() -> bool:
	if command_damage_reduction <= 0.0 or _formation_broken_timer > 0.0 or is_drunk():
		return false
	return _is_ordering or not _linked_allies.is_empty()


func take_damage(amount: int, damage_type: String = "normal") -> void:
	if is_dead:
		return
	var adjusted: int = amount
	# Từ Màn 4 trở đi, Tướng Chỉ Huy giảm sát thương nhận vào khi đang điều phối đội hình (trừ bẫy đất)
	if damage_type != "trap" and _is_command_shield_active():
		adjusted = maxi(1, int(round(float(amount) * (1.0 - command_damage_reduction))))
	super.take_damage(adjusted, damage_type)


func _physics_process(delta: float) -> void:
	if is_dead or _reached_house:
		return

	if _is_ordering:
		_fx_alpha = minf(1.0, _fx_alpha + delta * 4.5)
	elif _fx_alpha > 0.0:
		_fx_alpha = maxf(0.0, _fx_alpha - delta * 2.4)

	_link_refresh_timer -= delta
	if _link_refresh_timer <= 0.0:
		_link_refresh_timer = 0.28
		_refresh_command_links()

	if _is_ordering or _fx_alpha > 0.0 or not _linked_allies.is_empty():
		queue_redraw()

	_update_status_effects(delta)
	if is_dead:
		return

	if _is_ordering:
		_update_order_cast(delta)
		return

	# Khi tiến vào sân đấu (<= 1110px) và không bị choáng/phá đội hình, phát lệnh tập hợp đội hình
	if _stun_timer <= 0.0 and _formation_broken_timer <= 0.0 and not is_drunk() and global_position.x <= 1110.0:
		_order_cooldown -= delta
		if not _initial_order_done or _order_cooldown <= 0.0:
			_initial_order_done = true
			_order_cooldown = order_interval
			_start_order_cast()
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


func _start_order_cast() -> void:
	if is_dead or _reached_house or _is_ordering:
		return
	_is_ordering = true
	_order_elapsed = 0.0
	_order_fired = false
	_fx_progress = 0.0
	_fx_alpha = 0.45
	if animated_sprite != null and animated_sprite.sprite_frames != null and animated_sprite.sprite_frames.has_animation(&"attack"):
		animated_sprite.play(&"attack")
		animated_sprite.frame = 0
		animated_sprite.speed_scale = 0.9
	queue_redraw()


func _update_order_cast(delta: float) -> void:
	_order_elapsed += delta
	var dur: float = maxf(0.7, command_cast_duration)
	_fx_progress = clampf(_order_elapsed / dur, 0.0, 1.0)
	var pulse: float = sin(_fx_progress * PI)
	visual.scale = Vector2(1.0 + 0.06 * pulse, 1.0 + 0.08 * pulse)
	visual.position = _visual_base_pos + Vector2(0.0, -3.5 * pulse)

	if not _order_fired and _order_elapsed >= dur * 0.5:
		_order_fired = true
		_organize_nearby_troops()
		var roster_copy: Array = []
		for r_id in command_roster:
			roster_copy.append(r_id)
		commander_formation_order.emit(row, global_position, roster_copy, command_spawn_count)

	if _order_elapsed >= dur:
		_is_ordering = false
		visual.scale = Vector2.ONE
		visual.position = _visual_base_pos
		if animated_sprite != null and animated_sprite.sprite_frames != null:
			animated_sprite.speed_scale = 1.0
			animated_sprite.play(&"walk")
		queue_redraw()


func _organize_nearby_troops() -> void:
	var zombies: Array[Node] = get_tree().get_nodes_in_group("zombies")
	for z in zombies:
		if not is_instance_valid(z) or z == self or z.is_dead:
			continue
		var z2d: Node2D = z as Node2D
		if z2d == null:
			continue
		if global_position.distance_to(z2d.global_position) <= command_radius:
			# Kéo toàn bộ lính lân cận vào trạng thái đội hình phối hợp (căn cột cùng Tướng & tăng nhịp đánh)
			var align_x: float = global_position.x - 44.0
			if z.has_method("apply_commander_order"):
				z.apply_commander_order(7.5, align_x)
			if z.has_method("apply_rally_boost"):
				z.apply_rally_boost(1.18, 4.5)


func _refresh_command_links() -> void:
	_linked_allies.clear()
	if is_dead or _formation_broken_timer > 0.0 or is_drunk():
		return
	var zombies: Array[Node] = get_tree().get_nodes_in_group("zombies")
	for z in zombies:
		if not is_instance_valid(z) or z == self or z.is_dead:
			continue
		var z2d: Node2D = z as Node2D
		if z2d == null:
			continue
		if z.has_method("is_under_command") and z.is_under_command():
			if global_position.distance_to(z2d.global_position) <= command_radius:
				_linked_allies.append(z2d.global_position - global_position)


func _draw() -> void:
	super._draw()
	if is_dead:
		return
	var base := Vector2(0.0, 26.0)
	# Vẽ dây liên kết đỏ-vàng hoàng gia từ Tướng Chỉ Huy tới các quân đang nghe lệnh đội hình
	for rel in _linked_allies:
		draw_line(base, rel + Vector2(0.0, 24.0), Color(0.98, 0.32, 0.24, 0.56), 2.4, true)

	# Vòng dấu ấn Tướng Chỉ Huy dưới chân (dày & sáng vàng hơn khi đang có giáp điều phối)
	if _formation_broken_timer <= 0.0 and not is_drunk():
		var pts := PackedVector2Array()
		for i in range(13):
			var ang: float = (TAU / 12.0) * float(i)
			pts.append(base + Vector2(cos(ang) * 34.0, sin(ang) * 14.0))
		var shield_on: bool = _is_command_shield_active()
		draw_polyline(pts, Color(1.0, 0.78, 0.28, 0.88) if shield_on else Color(0.98, 0.42, 0.22, 0.72), 3.2 if shield_on else 2.5, true)

	# Sóng phát lệnh điều phối đội hình
	if _fx_alpha > 0.01:
		var r: float = lerpf(32.0, 145.0, _fx_progress)
		var ring := PackedVector2Array()
		for i in range(17):
			var ang: float = (TAU / 16.0) * float(i)
			ring.append(base + Vector2(cos(ang) * r, sin(ang) * r * 0.48))
		draw_polyline(ring, Color(1.0, 0.76, 0.24, 0.88 * _fx_alpha), 3.0, true)
