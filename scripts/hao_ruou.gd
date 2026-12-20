extends Node2D

@export var duration: float = 20.0
@export var effect_half_width: float = 44.0
@export var slow_multiplier: float = 0.5
@export var damage_multiplier: float = 0.7

var row: int = 0
var _elapsed: float = 0.0
var _pulse_time: float = 0.0
var _tick_timer: float = 0.0

@onready var puddle_visual: Node2D = $PuddleVisual


func setup(lane_row: int, world_pos: Vector2, life_seconds: float = 20.0) -> void:
	row = lane_row
	global_position = world_pos
	duration = life_seconds


func _physics_process(delta: float) -> void:
	var decay_rate: float = 1.0
	var env: Node = get_tree().get_first_node_in_group("env_controller")
	if env != null and env.has_method("get_puddle_decay_rate"):
		decay_rate = float(env.get_puddle_decay_rate())
	_elapsed += delta * decay_rate
	_pulse_time += delta * 3.5
	_tick_timer -= delta

	if puddle_visual != null:
		puddle_visual.scale = Vector2(1.0 + 0.03 * sin(_pulse_time), 1.0 - 0.025 * sin(_pulse_time))
		var remaining: float = duration - _elapsed
		if remaining <= 2.5 and remaining > 0.0:
			puddle_visual.modulate.a = 0.35 + 0.45 * absf(sin(_elapsed * 8.0))

	if _tick_timer <= 0.0:
		_tick_timer = 0.2
		_apply_puddle_to_zombies()

	if _elapsed >= duration:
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
