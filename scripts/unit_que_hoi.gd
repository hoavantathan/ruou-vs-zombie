extends UnitBase

@export var aura_interval: float = 1.5
@export var slow_radius: float = 165.0
@export var slow_multiplier: float = 0.65
@export var slow_duration: float = 2.2
@export var heal_amount: int = 15

var _tick_count: int = 0

@onready var aura_ring: Polygon2D = $AuraRing
@onready var aura_timer: Timer = $AuraTimer


func _ready() -> void:
	super._ready()
	add_to_group("que_hoi_units")
	aura_timer.one_shot = false
	aura_timer.wait_time = aura_interval
	aura_timer.timeout.connect(_on_aura_timer_timeout)
	aura_timer.start()


func _on_aura_timer_timeout() -> void:
	if is_dead:
		return

	_tick_count += 1

	# Tỏa hương Quế Hồi làm chậm zombie quanh khu vực
	var zombies: Array[Node] = get_tree().get_nodes_in_group("zombies")
	for zombie in zombies:
		if not is_instance_valid(zombie) or zombie.is_dead:
			continue
		if global_position.distance_to(zombie.global_position) <= slow_radius:
			if zombie.has_method("apply_slow"):
				zombie.apply_slow(slow_multiplier, slow_duration)

	# Mỗi 3 giây hồi phục nhẹ cho các đơn vị phòng thủ xung quanh 3x3
	if _tick_count % 2 == 0:
		var units: Array[Node] = get_tree().get_nodes_in_group("units")
		for u in units:
			if not is_instance_valid(u) or u.is_dead:
				continue
			if absi(u.col - col) <= 1 and absi(u.row - row) <= 1:
				if u.has_method("heal"):
					u.heal(heal_amount)

	if aura_ring != null:
		aura_ring.scale = Vector2(0.85, 0.85)
		aura_ring.modulate.a = 0.35
		var tween: Tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(aura_ring, "scale", Vector2(1.35, 1.25), 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(aura_ring, "modulate:a", 0.10, 0.4)
