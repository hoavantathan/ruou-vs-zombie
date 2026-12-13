extends Area2D

@export var speed: float = 225.0
@export var damage: int = 16

var row: int = 0
var is_skewed: bool = false
var _vel_y: float = 0.0
var _has_hit: bool = false


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func setup(lane_row: int, start_pos: Vector2, custom_damage: int = 16, skewed: bool = false) -> void:
	row = lane_row
	global_position = start_pos
	damage = custom_damage
	is_skewed = skewed
	if is_skewed:
		# Mũi tên bắn lệch lên trên khi Cung Thủ bị say men Hào Rượu
		_vel_y = -115.0
		rotation = deg_to_rad(24.0)
		modulate = Color(1.0, 0.92, 0.62, 0.85)


func _physics_process(delta: float) -> void:
	global_position.x -= speed * delta
	if is_skewed:
		global_position.y += _vel_y * delta
	if global_position.x < 120.0 or global_position.y < 60.0 or global_position.y > 740.0:
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	if _has_hit or is_skewed:
		return
	if area.is_in_group("units") and area.row == row and not area.is_dead:
		_has_hit = true
		if area.has_method("take_damage"):
			area.take_damage(damage, "arrow")
		queue_free()
