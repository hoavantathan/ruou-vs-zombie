extends Area2D

@export var speed: float = 250.0
@export var damage: int = 25

var row: int = 0
var fusion_mode: String = "none" # "none", "ginger", "spice"
var _has_hit: bool = false
var _spin_time: float = 0.0

@onready var visual: Node2D = $Visual
@onready var outer_glow: Polygon2D = $Visual/OuterGlow
@onready var drop_amber: Polygon2D = $Visual/DropAmber
@onready var drop_water: Polygon2D = $Visual/DropWater


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func setup(lane_row: int, start_pos: Vector2, custom_damage: int = 25, mode: String = "none") -> void:
	row = lane_row
	global_position = start_pos
	damage = custom_damage
	fusion_mode = mode
	_apply_mode_visual()


func _apply_mode_visual() -> void:
	if fusion_mode == "ginger":
		# Đạn Rượu Gừng rực lửa cam đỏ
		if outer_glow != null:
			outer_glow.color = Color(1.0, 0.36, 0.12, 0.55)
		if drop_amber != null:
			drop_amber.color = Color(0.98, 0.32, 0.10, 0.98)
		if drop_water != null:
			drop_water.color = Color(1.0, 0.82, 0.24, 0.9)
		scale = Vector2(1.18, 1.18)
	elif fusion_mode == "spice":
		# Đạn Rượu Quế Hồi tím-hổ phách tỏa hương làm chậm diện rộng
		if outer_glow != null:
			outer_glow.color = Color(0.76, 0.42, 0.96, 0.52)
		if drop_amber != null:
			drop_amber.color = Color(0.68, 0.34, 0.82, 0.96)
		if drop_water != null:
			drop_water.color = Color(0.96, 0.82, 0.54, 0.85)
		scale = Vector2(1.14, 1.14)


func _physics_process(delta: float) -> void:
	global_position.x += speed * delta
	_spin_time += delta * 6.0
	if visual != null:
		visual.rotation = sin(_spin_time) * 0.28
		visual.scale = Vector2(1.0 + 0.06 * sin(_spin_time * 1.5), 1.0 - 0.05 * sin(_spin_time * 1.5))

	if global_position.x > 1340.0:
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	if _has_hit:
		return
	if area.is_in_group("zombies") and area.row == row:
		_has_hit = true
		var dmg_type: String = "normal"
		if fusion_mode == "ginger":
			dmg_type = "fire"
		elif fusion_mode == "spice":
			dmg_type = "spice"
		if area.has_method("take_damage"):
			area.take_damage(damage, dmg_type)

		if fusion_mode == "ginger":
			# Hiệu ứng lửa thiêu đốt nhẹ trên mục tiêu trúng đạn Rượu Gừng
			if area.has_method("apply_fire_burn"):
				area.apply_fire_burn(12, 2.0)
		elif fusion_mode == "spice":
			# Đạn Rượu Quế Hồi làm chậm + choáng nhẹ diện rộng quanh điểm chạm
			var hit_pos: Vector2 = global_position
			var zombies: Array[Node] = get_tree().get_nodes_in_group("zombies")
			for z in zombies:
				if not is_instance_valid(z) or z.is_dead:
					continue
				if hit_pos.distance_to(z.global_position) <= 118.0:
					if z.has_method("apply_slow"):
						z.apply_slow(0.55, 3.5)
					if z.has_method("apply_stun"):
						z.apply_stun(0.55)

		queue_free()
