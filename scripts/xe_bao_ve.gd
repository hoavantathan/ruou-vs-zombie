extends Area2D

signal activated(lane_row: int)

const SPARTAN_TEX_PATH: String = "res://assets/sprites/linh_sparta.png"

@export var charge_speed: float = 560.0
@export var sprite_target_height: float = 58.0
@export var spartan_target_height: float = 74.0

var row: int = 0
var is_activated: bool = false
var is_spartan_guard: bool = false
var _rumble_time: float = 0.0
var _idle_time: float = 0.0

@onready var visual: Node2D = $Visual
@onready var sprite: Sprite2D = $Visual/Sprite2D


func _ready() -> void:
	add_to_group("carts")
	if is_spartan_guard:
		_apply_spartan_visual()
	else:
		SpriteUtils.apply_cutout_to_sprite(sprite, sprite_target_height, 512)


func configure_as_spartan() -> void:
	is_spartan_guard = true
	if is_node_ready():
		_apply_spartan_visual()


func _apply_spartan_visual() -> void:
	if sprite == null:
		return
	if ResourceLoader.exists(SPARTAN_TEX_PATH):
		var tex: Resource = ResourceLoader.load(SPARTAN_TEX_PATH)
		if tex is Texture2D:
			sprite.texture = tex as Texture2D
			SpriteUtils.apply_cutout_to_sprite(sprite, spartan_target_height, 512)
			sprite.flip_h = false


func setup(lane_row: int, start_pos: Vector2) -> void:
	row = lane_row
	global_position = start_pos


func _physics_process(delta: float) -> void:
	if not is_activated:
		if is_spartan_guard and visual != null:
			_idle_time += delta * 2.8
			visual.position.y = sin(_idle_time) * 1.4
		_check_trigger_by_zombie()
		return

	global_position.x += charge_speed * delta
	_rumble_time += delta * 28.0
	if is_spartan_guard:
		visual.position.y = -absf(sin(_rumble_time * 0.65)) * 5.0
		visual.rotation = 0.08 + sin(_rumble_time * 0.65) * 0.04
	else:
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
		if zombie.global_position.x <= global_position.x + 36.0:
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
