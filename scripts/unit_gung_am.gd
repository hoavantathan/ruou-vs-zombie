extends UnitBase

@export var pulse_interval: float = 1.2
@export var burn_radius: float = 110.0
@export var burn_damage: int = 16

@onready var aura_ring: Polygon2D = $AuraRing
@onready var aura_timer: Timer = $AuraTimer


func _ready() -> void:
	super._ready()
	add_to_group("gung_am_units")
	aura_timer.one_shot = false
	aura_timer.wait_time = pulse_interval
	aura_timer.timeout.connect(_on_aura_timer_timeout)
	aura_timer.start()


func _on_aura_timer_timeout() -> void:
	if is_dead:
		return

	# Hơi ấm của Gừng Ấm thiêu đốt nhẹ zombie tới gần & tăng tốc bắn cho Rượu Sơ Khai quanh 3x3
	var hit_any: bool = false
	var zombies: Array[Node] = get_tree().get_nodes_in_group("zombies")
	for zombie in zombies:
		if not is_instance_valid(zombie) or zombie.is_dead:
			continue
		if global_position.distance_to(zombie.global_position) <= burn_radius:
			if zombie.has_method("take_damage"):
				zombie.take_damage(burn_damage)
				hit_any = true

	if aura_ring != null:
		aura_ring.scale = Vector2(0.82, 0.82)
		aura_ring.modulate.a = 0.45 if hit_any else 0.25
		var tween: Tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(aura_ring, "scale", Vector2(1.25, 1.15), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(aura_ring, "modulate:a", 0.12, 0.35)
