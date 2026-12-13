extends ZombieCoDai

signal ladder_deployed_spawn_zombie(lane_row: int, spawn_pos: Vector2)

# Zombie Đẩy Xe Thang:
# - Sprite sheet 1x4 (zombie_xe_thang.png, hướng sẵn sang trái):
#   + Khung 0..2: đẩy và nâng xe thang di chuyển
#   + Khung 3 (khung thứ 4): hình chiếc xe thang đặt cố định tại chướng ngại
# - Khi chạm đơn vị phòng thủ (Chum Ủ Men, Rượu Sơ Khai, Lu Đất Nung, Bình Rượu...):
#   + Dừng di chuyển tại chỗ, chuyển sang khung thứ 4 (xe thang), không phá hủy vật cản.
#   + Sau ~1.0 giây: gắn thang lên vật cản (để zombie đi sau trèo qua), spawn 1 Zombie Cổ Đại
#     ở ô ngay bên trái vật cản trên cùng hàng, rồi xóa node zombie_xe_thang sạch sẽ.
#   + Nếu bị tiêu diệt trước khi bắc thang xong thì hủy spawn sạch sẽ.
@export var max_cart_armor: int = 160
@export var ladder_deploy_duration: float = 1.0

var cart_armor_hp: int = 160
var is_deploying_ladder: bool = false

var _deploy_elapsed: float = 0.0
var _deploy_target_unit: Area2D = null
var _spawn_behind_x: float = 0.0
var _ladder_cart_texture: Texture2D = null

@onready var armor_bar: ProgressBar = $ArmorBar


func _ready() -> void:
	super._ready()
	cart_armor_hp = max_cart_armor
	is_deploying_ladder = false
	_deploy_elapsed = 0.0
	_deploy_target_unit = null
	_update_armor_bar()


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

	# Trạng thái di chuyển đẩy xe thang (dùng khung 0, 1, 2)
	sprite_frames.add_animation("walk")
	sprite_frames.set_animation_loop("walk", true)
	sprite_frames.set_animation_speed("walk", walk_fps)
	if frames.size() >= 4:
		sprite_frames.add_frame("walk", frames[0])
		sprite_frames.add_frame("walk", frames[1])
		sprite_frames.add_frame("walk", frames[2])
		_ladder_cart_texture = frames[3]
	else:
		for tex in frames:
			sprite_frames.add_frame("walk", tex)
		_ladder_cart_texture = frames[frames.size() - 1]

	# Khung thứ 4 (index 3): hình chiếc xe thang đặt tại chướng ngại
	sprite_frames.add_animation("ladder_cart")
	sprite_frames.set_animation_loop("ladder_cart", false)
	sprite_frames.set_animation_speed("ladder_cart", 1.0)
	sprite_frames.add_frame("ladder_cart", _ladder_cart_texture)

	# Giữ animation attack dự phòng tương thích lớp cha
	sprite_frames.add_animation("attack")
	sprite_frames.set_animation_loop("attack", true)
	sprite_frames.set_animation_speed("attack", attack_fps)
	sprite_frames.add_frame("attack", frames[0])

	animated_sprite.sprite_frames = sprite_frames
	# Ảnh zombie_xe_thang.png mới đã hướng sang trái sẵn -> không lật ngang
	animated_sprite.flip_h = false

	var frame_h: float = float(frames[0].get_height())
	if frame_h > 0.0:
		var s: float = sprite_target_height / frame_h
		animated_sprite.scale = Vector2(s, s)
	animated_sprite.position = Vector2(0.0, -sprite_target_height * 0.5 + 2.0)

	animated_sprite.play(&"walk")


func _physics_process(delta: float) -> void:
	if is_dead or _reached_house:
		return

	_update_status_effects(delta)
	if is_dead:
		return

	# Khi đang dừng bắc xe thang tại chướng ngại (~1.0 giây): không di chuyển ngang, không cắn vật cản
	if is_deploying_ladder:
		_update_ladder_deploy(delta)
		return

	if _stun_timer > 0.0:
		if animated_sprite != null:
			animated_sprite.speed_scale = 0.1
		visual.rotation = sin(_walk_phase * 3.0) * 0.1
		return

	var target_unit: Area2D = _find_blocking_unit()
	if target_unit != null:
		_start_ladder_deploy(target_unit)
		return

	_update_walk_state(delta)


func _find_blocking_unit() -> Area2D:
	var best_unit: Area2D = null

	# 1. Ưu tiên kiểm tra va chạm trực tiếp với đơn vị phòng thủ cùng hàng chưa có thang
	var overlapping: Array[Area2D] = get_overlapping_areas()
	for area in overlapping:
		if not _is_valid_blocking_unit(area):
			continue
		if best_unit == null or area.global_position.x > best_unit.global_position.x:
			best_unit = area

	if best_unit != null:
		return best_unit

	# 2. Quét sát phía trước cùng hàng để dừng đúng mép chướng ngại mượt mà
	var units: Array[Node] = get_tree().get_nodes_in_group("units")
	for node in units:
		var unit: Area2D = node as Area2D
		if not _is_valid_blocking_unit(unit):
			continue
		var dx: float = global_position.x - unit.global_position.x
		if dx >= -8.0 and dx <= 56.0:
			if best_unit == null or unit.global_position.x > best_unit.global_position.x:
				best_unit = unit

	return best_unit


func _is_valid_blocking_unit(area: Area2D) -> bool:
	if not is_instance_valid(area):
		return false
	if not area.is_in_group("units"):
		return false
	if area.row != row or area.is_dead:
		return false
	# Nếu chướng ngại đã có thang bắc sẵn (hoặc đang có xe thang khác bắc lên) thì đi qua luôn
	if area.get("has_ladder") == true or area.get_meta("ladder_deploying", false) == true:
		return false
	return true


func _start_ladder_deploy(target_unit: Area2D) -> void:
	if not is_instance_valid(target_unit) or is_deploying_ladder:
		return

	is_deploying_ladder = true
	_deploy_elapsed = 0.0
	_deploy_target_unit = target_unit
	_deploy_target_unit.set_meta("ladder_deploying", true)
	_spawn_behind_x = _compute_spawn_behind_x(target_unit)
	cart_armor_hp = 0
	_update_armor_bar()

	# Dừng tại chỗ và chuyển ngay sang khung thứ 4 (hình chiếc xe thang)
	visual.position = _visual_base_pos
	visual.rotation = 0.0
	visual.scale = Vector2(1.08, 0.92)
	if animated_sprite != null and animated_sprite.sprite_frames != null and animated_sprite.sprite_frames.has_animation(&"ladder_cart"):
		animated_sprite.play(&"ladder_cart")
		animated_sprite.frame = 0
		animated_sprite.speed_scale = 0.0


func _compute_spawn_behind_x(target_unit: Area2D) -> float:
	# Vị trí ô ngay bên trái (phía sau chướng ngại trên cùng hàng)
	var desired_x: float = target_unit.global_position.x - GridBoard.CELL_SIZE.x
	var min_clear_x: float = target_unit.global_position.x - 66.0

	# Nếu ngay ô bên trái đã có đơn vị khác, đặt gọn phía trước đơn vị đó nhưng vẫn thoát hoàn toàn vật cản cũ
	var units: Array[Node] = get_tree().get_nodes_in_group("units")
	for node in units:
		var other: Area2D = node as Area2D
		if not is_instance_valid(other) or other == target_unit or other.is_dead or other.row != row:
			continue
		var dx: float = target_unit.global_position.x - other.global_position.x
		if dx > 20.0 and dx <= GridBoard.CELL_SIZE.x + 20.0:
			desired_x = minf(min_clear_x, maxf(desired_x, other.global_position.x + 42.0))
			break

	return desired_x


func _update_ladder_deploy(delta: float) -> void:
	_deploy_elapsed += delta
	visual.scale = visual.scale.lerp(Vector2.ONE, minf(1.0, delta * 12.0))
	visual.position = visual.position.lerp(_visual_base_pos, minf(1.0, delta * 12.0))
	visual.rotation = lerpf(visual.rotation, 0.0, minf(1.0, delta * 12.0))

	if animated_sprite != null and animated_sprite.sprite_frames != null and animated_sprite.sprite_frames.has_animation(&"ladder_cart"):
		if animated_sprite.animation != &"ladder_cart":
			animated_sprite.play(&"ladder_cart")
		animated_sprite.frame = 0
		animated_sprite.speed_scale = 0.0

	if _deploy_elapsed >= maxf(0.4, ladder_deploy_duration):
		_complete_ladder_deploy()


func _complete_ladder_deploy() -> void:
	if is_dead:
		return

	# Gắn cờ + hình xe thang lên đơn vị phòng thủ để các zombie đi sau trèo vượt qua
	if is_instance_valid(_deploy_target_unit):
		if _deploy_target_unit.has_meta("ladder_deploying"):
			_deploy_target_unit.remove_meta("ladder_deploying")
		if not _deploy_target_unit.is_dead and _deploy_target_unit.has_method("attach_ladder"):
			_deploy_target_unit.attach_ladder(_ladder_cart_texture)

	var spawn_pos := Vector2(_spawn_behind_x, global_position.y)

	# Đánh dấu kết thúc sạch sẽ và KHÔNG phát signal `died` vì Zombie Cổ Đại spawn ra sẽ thay thế slot đếm của node này
	is_deploying_ladder = false
	is_dead = true
	monitoring = false
	monitorable = false
	_deploy_target_unit = null
	_cancel_hit_tween()
	if armor_bar != null:
		armor_bar.visible = false
	if hp_bar != null:
		hp_bar.visible = false

	ladder_deployed_spawn_zombie.emit(row, spawn_pos)
	queue_free()


func _cancel_deploy_state() -> void:
	if is_instance_valid(_deploy_target_unit) and _deploy_target_unit.has_meta("ladder_deploying"):
		_deploy_target_unit.remove_meta("ladder_deploying")
	is_deploying_ladder = false
	_deploy_target_unit = null
	_deploy_elapsed = 0.0


func take_damage(amount: int, damage_type: String = "normal") -> void:
	if is_dead:
		return

	var remaining_dmg: int = amount
	if not is_deploying_ladder and cart_armor_hp > 0:
		var absorbed: int = mini(cart_armor_hp, remaining_dmg)
		cart_armor_hp -= absorbed
		remaining_dmg -= absorbed
		_update_armor_bar()
		_play_armor_hit_flash()

	if remaining_dmg > 0:
		super.take_damage(remaining_dmg, damage_type)


func crush_by_cart() -> void:
	_cancel_deploy_state()
	cart_armor_hp = 0
	if armor_bar != null:
		armor_bar.visible = false
	super.crush_by_cart()


func _die_normal() -> void:
	_cancel_deploy_state()
	cart_armor_hp = 0
	if armor_bar != null:
		armor_bar.visible = false
	super._die_normal()


func _update_armor_bar() -> void:
	if armor_bar == null:
		return
	armor_bar.max_value = maxi(1, max_cart_armor)
	armor_bar.value = maxi(0, cart_armor_hp)
	armor_bar.visible = (not is_deploying_ladder) and cart_armor_hp > 0 and cart_armor_hp < max_cart_armor


func _play_armor_hit_flash() -> void:
	if animated_sprite == null:
		return
	_cancel_hit_tween()
	animated_sprite.modulate = Color(1.38, 1.15, 0.65, 1.0)
	_hit_tween = create_tween()
	_hit_tween.tween_property(animated_sprite, "modulate", _get_effective_tint(), 0.14)
