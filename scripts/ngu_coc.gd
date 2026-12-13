extends Node2D

signal collected(amount: int)

@export var value: int = 25
@export var fall_speed: float = 95.0
@export var lifetime: float = 13.0

var auto_despawn: bool = true
var show_tutorial_hint: bool = false

var _is_falling: bool = false
var _target_y: float = 0.0
var _is_collected: bool = false
var _elapsed: float = 0.0
var _bob_time: float = 0.0

@onready var visual: Node2D = $Visual
@onready var glow_ring: Polygon2D = $Visual/GlowRing
@onready var click_button: Button = $ClickButton


func _ready() -> void:
	click_button.pressed.connect(_on_click_button_pressed)


func setup_falling(start_pos: Vector2, target_y_pos: float, can_despawn: bool = true, tutorial_hint: bool = false) -> void:
	global_position = start_pos
	_target_y = target_y_pos
	_is_falling = true
	auto_despawn = can_despawn
	show_tutorial_hint = tutorial_hint


func setup_pop(origin_pos: Vector2, landing_pos: Vector2, can_despawn: bool = true) -> void:
	global_position = origin_pos
	_is_falling = false
	auto_despawn = can_despawn
	var mid_pos: Vector2 = (origin_pos + landing_pos) * 0.5 + Vector2(0.0, -38.0)
	var tween: Tween = create_tween()
	tween.tween_property(self, "global_position", mid_pos, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "global_position", landing_pos, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(visual, "scale", Vector2(1.15, 0.85), 0.09)
	tween.tween_property(visual, "scale", Vector2(1.0, 1.0), 0.12)


func _process(delta: float) -> void:
	if _is_collected:
		return

	_bob_time += delta * 5.0
	var glow_pulse: float = 0.55 + 0.45 * sin(_bob_time * 1.4)
	if glow_ring != null:
		glow_ring.scale = Vector2.ONE * (0.95 + 0.18 * glow_pulse)
		glow_ring.modulate.a = 0.45 + 0.45 * glow_pulse if show_tutorial_hint else 0.25 + 0.25 * glow_pulse

	if _is_falling:
		global_position.y += fall_speed * delta
		visual.rotation = sin(_bob_time * 0.8) * 0.14
		if global_position.y >= _target_y:
			global_position.y = _target_y
			_is_falling = false
			visual.rotation = 0.0
			# Nảy nhẹ khi chạm đất
			var bounce: Tween = create_tween()
			bounce.tween_property(visual, "scale", Vector2(1.18, 0.82), 0.09)
			bounce.tween_property(visual, "scale", Vector2(0.95, 1.08), 0.10)
			bounce.tween_property(visual, "scale", Vector2(1.0, 1.0), 0.10)
	else:
		visual.position.y = sin(_bob_time) * 3.5
		if auto_despawn:
			_elapsed += delta
			var remaining: float = lifetime - _elapsed
			if remaining <= 2.5 and remaining > 0.0:
				visual.modulate.a = 0.45 + 0.55 * abs(sin(_elapsed * 10.0))
			elif remaining <= 0.0:
				queue_free()


func _on_click_button_pressed() -> void:
	if _is_collected:
		return
	_is_collected = true
	click_button.disabled = true
	collected.emit(value)

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "global_position", Vector2(105.0, 42.0), 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "scale", Vector2(0.4, 0.4), 0.30)
	tween.tween_property(visual, "modulate:a", 0.1, 0.30)
	tween.finished.connect(queue_free)
