extends Node2D

signal expired(col: int, row: int)

@export var cost: int = 75
@export var cooldown_time: float = 15.0
@export var duration: float = 20.0
@export var effect_half_width: float = 46.0
@export var slow_multiplier: float = 0.5
@export var damage_multiplier: float = 0.7
@export var sprite_target_height: float = 78.0

var col: int = 0
var row: int = 0
var is_dead: bool = false

var _elapsed: float = 0.0
var _pulse_time: float = 0.0
var _tick_timer: float = 0.0

@onready var puddle_visual: Node2D = $PuddleVisual
@onready var visual: Node2D = $Visual
@onready var sprite: Sprite2D = $Visual/Sprite2D
@onready var timer_label: Label = $TimerLabel


func _ready() -> void:
	add_to_group("hao_ruou")
	SpriteUtils.apply_cutout_to_sprite(sprite, sprite_target_height)


func setup_cell(grid_col: int, grid_row: int, world_pos: Vector2) -> void:
	col = grid_col
	row = grid_row
	global_position = world_pos


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	_elapsed += delta
	_pulse_time += delta * 3.5
	_tick_timer -= delta

	var remaining: float = maxf(0.0, duration - _elapsed)
	if timer_label != null:
		timer_label.text = "%ds" % int(ceil(remaining))

	if puddle_visual != null:
		puddle_visual.scale = Vector2(1.0 + 0.03 * sin(_pulse_time), 1.0 - 0.025 * sin(_pulse_time))

	if remaining <= 2.5 and remaining > 0.0:
		var a: float = 0.4 + 0.6 * absf(sin(_elapsed * 8.0))
		visual.modulate.a = a
		if puddle_visual != null:
			puddle_visual.modulate.a = a

	if _tick_timer <= 0.0:
		_tick_timer = 0.2
		_apply_puddle_to_zombies()

	if _elapsed >= duration:
		is_dead = true
		expired.emit(col, row)
		queue_free()


func _apply_puddle_to_zombies() -> void:
	var zombies: Array[Node] = get_tree().get_nodes_in_group("zombies")
	for zombie in zombies:
		if not is_instance_valid(zombie) or zombie.is_dead:
			continue
		if zombie.row != row:
			continue
		if absf(zombie.global_position.x - global_position.x) <= effect_half_width:
			if zombie.has_method("apply_hao_ruou"):
				zombie.apply_hao_ruou(slow_multiplier, damage_multiplier, 0.65)
