extends UnitBase

# Lính Spartan Khiên Đồng (Chương 2 - Hy Lạp Cổ Đại):
# - Tanker tuyến đầu máu rất cao (680 HP), khiên đồng giảm 25% sát thương cận chiến,
#   định kỳ đâm giáo phản đòn (18 sát thương) vào zombie đang áp sát trên cùng hàng!
@export var spear_damage: int = 18
@export var spear_interval: float = 1.45

var _spear_timer: float = 0.8


func _ready() -> void:
	super._ready()
	add_to_group("sparta_units")


func _process(delta: float) -> void:
	super._process(delta)
	if is_dead:
		return
	_spear_timer -= delta
	if _spear_timer <= 0.0:
		_spear_timer = spear_interval
		_try_spear_thrust()


func _try_spear_thrust() -> void:
	var zombies: Array[Node] = get_tree().get_nodes_in_group("zombies")
	var best_z: Node2D = null
	var best_dx: float = 82.0
	for z in zombies:
		if not is_instance_valid(z) or z.is_dead:
			continue
		if int(z.get("row")) != row:
			continue
		var z2d: Node2D = z as Node2D
		if z2d == null:
			continue
		var dx: float = z2d.global_position.x - global_position.x
		if dx >= -16.0 and dx <= best_dx:
			best_dx = dx
			best_z = z2d
	if best_z != null and best_z.has_method("take_damage"):
		best_z.take_damage(spear_damage, "spear")
		if visual != null:
			var tw: Tween = create_tween()
			tw.tween_property(visual, "position:x", 9.0, 0.08)
			tw.tween_property(visual, "position:x", 0.0, 0.14)


func take_damage(amount: int, source_type: String = "melee") -> void:
	if is_dead:
		return
	var reduced: int = maxi(1, int(round(float(amount) * 0.75)))
	super.take_damage(reduced, source_type)
