extends Area2D

signal activated(lane_row: int)

@export var charge_speed: float = 560.0
@export var sprite_target_height: float = 70.0

var row: int = 0
var is_activated: bool = false
var _rumble_time: float = 0.0

@onready var visual: Node2D = $Visual
@onready var sprite: Sprite2D = $Visual/Sprite2D


func _ready() -> void:
	add_to_group("carts")
	SpriteUtils.apply_cutout_to_sprite(sprite, sprite_target_height, 512)


func setup(lane_row: int, start_pos: Vector2) -> void:
	row = lane_row
	global_position = start_pos


func _physics_process(delta: float) -> void:
	if not is_activated:
		_check_trigger_by_zombie()
		return

	global_position.x += charge_speed * delta
	_rumble_time += delta * 28.0
	visual.position.y = sin(_rumble_time) * 2.5
	visual.rotation = -0.05 + sin(_rumble_time * 0.6) * 0.04

	_crush_zombies_in_path()

	if global_position.x > 1380.0:
		queue_free()


func _check_trigger_by_zombie() -> void:
	var zombies: Array[Node] = get_tree().get_nodes_in_group("zombies")
	for zombie in zombies:
		if not is_instance_valid(zombie) or zombie.is_dead:
			continue
		if zombie.row != row:
			continue
		if zombie.global_position.x <= global_position.x + 42.0:
			_activate()
			return


func _activate() -> void:
	if is_activated:
		return
	is_activated = true
	activated.emit(row)
	_crush_zombies_in_path()


func _crush_zombies_in_path() -> void:
	var zombies: Array[Node] = get_tree().get_nodes_in_group("zombies")
	for zombie in zombies:
		if not is_instance_valid(zombie) or zombie.is_dead:
			continue
		if zombie.row != row:
			continue
		if absf(zombie.global_position.x - global_position.x) <= 58.0:
			if zombie.has_method("crush_by_cart"):
				zombie.crush_by_cart()
			elif zombie.has_method("take_damage"):
				zombie.take_damage(9999)
