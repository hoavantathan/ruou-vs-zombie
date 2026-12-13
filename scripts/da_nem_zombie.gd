extends Node2D

@export var flight_duration: float = 0.95
@export var arc_height: float = 135.0
@export var splash_radius: float = 88.0

var target_row: int = 0
var direct_damage: int = 45
var splash_damage: int = 20

var _start_pos: Vector2 = Vector2.ZERO
var _target_pos: Vector2 = Vector2.ZERO
var _elapsed: float = 0.0
var _landed: bool = false

@onready var rock_visual: Node2D = $RockVisual
@onready var impact_ring: Polygon2D = $ImpactRing


func setup(lane_row: int, start_pos: Vector2, target_pos: Vector2, dmg: int = 45) -> void:
	target_row = lane_row
	_start_pos = start_pos
	_target_pos = target_pos
	direct_damage = dmg
	splash_damage = maxi(10, int(round(float(dmg) * 0.45)))
	global_position = start_pos
	if impact_ring != null:
		impact_ring.visible = false


func _physics_process(delta: float) -> void:
	if _landed:
		return

	_elapsed += delta
	var t: float = clampf(_elapsed / maxf(0.2, flight_duration), 0.0, 1.0)
	var base_pos: Vector2 = _start_pos.lerp(_target_pos, t)
	var y_arc: float = -4.0 * arc_height * t * (1.0 - t)
	global_position = base_pos + Vector2(0.0, y_arc)

	if rock_visual != null:
		rock_visual.rotation -= delta * 7.5

	if t >= 1.0:
		_on_impact()


func _on_impact() -> void:
	_landed = true
	global_position = _target_pos

	var units: Array[Node] = get_tree().get_nodes_in_group("units")
	for unit in units:
		if not is_instance_valid(unit) or unit.is_dead:
			continue
		var dist: float = global_position.distance_to(unit.global_position)
		if dist <= 46.0:
			if unit.has_method("take_damage"):
				unit.take_damage(direct_damage, "boulder")
		elif dist <= splash_radius:
			if unit.has_method("take_damage"):
				unit.take_damage(splash_damage, "boulder")

	if rock_visual != null:
		rock_visual.visible = false
	if impact_ring != null:
		impact_ring.visible = true
		impact_ring.scale = Vector2(0.3, 0.3)
		impact_ring.modulate.a = 0.85
		var tw: Tween = create_tween()
		tw.set_parallel(true)
		tw.tween_property(impact_ring, "scale", Vector2(2.0, 1.6), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(impact_ring, "modulate:a", 0.0, 0.28)
		tw.finished.connect(queue_free)
	else:
		queue_free()
