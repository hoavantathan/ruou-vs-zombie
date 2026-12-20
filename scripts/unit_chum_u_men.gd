extends UnitBase

signal produce_ngu_coc(origin_pos: Vector2, landing_pos: Vector2)

@export var first_produce_delay: float = 3.2
@export var produce_interval: float = 7.5
@export var upgrade_cost: int = 75

var upgrade_level: int = 1

@onready var produce_timer: Timer = $ProduceTimer
@onready var badge_label: Label = $BadgeLabel


func _ready() -> void:
	super._ready()
	add_to_group("chum_u_men_units")
	if badge_label != null:
		badge_label.visible = false
	produce_timer.one_shot = true
	produce_timer.timeout.connect(_on_produce_timer_timeout)
	produce_timer.start(first_produce_delay)


func can_upgrade() -> bool:
	return not is_dead and upgrade_level < 2


func get_upgrade_cost() -> int:
	return upgrade_cost


func get_upgrade_title() -> String:
	return LocaleManager.t("ui.upgrade.chum_title")


func get_upgrade_desc() -> String:
	return LocaleManager.t("ui.upgrade.chum_desc")


func apply_upgrade() -> bool:
	if not can_upgrade():
		return false
	upgrade_level = 2
	produce_interval = produce_interval * 0.5
	if sprite != null:
		sprite.modulate = Color(1.16, 1.08, 0.82, 1.0)
	if badge_label != null:
		badge_label.text = "★2"
		badge_label.visible = true
	var tween: Tween = create_tween()
	tween.tween_property(visual, "scale", Vector2(1.22, 1.22), 0.14)
	tween.tween_property(visual, "scale", Vector2(1.0, 1.0), 0.16)
	if produce_timer.time_left > produce_interval:
		produce_timer.start(produce_interval)
	return true


func _on_produce_timer_timeout() -> void:
	if is_dead:
		return

	var tween: Tween = create_tween()
	tween.tween_property(visual, "scale", Vector2(1.14, 0.88), 0.12)
	tween.tween_property(visual, "scale", Vector2(0.95, 1.08), 0.12)
	tween.tween_property(visual, "scale", Vector2(1.0, 1.0), 0.12)

	var offset_x: float = randf_range(-22.0, 26.0)
	var offset_y: float = randf_range(12.0, 28.0)
	var origin: Vector2 = global_position + Vector2(0.0, -20.0)
	var landing: Vector2 = global_position + Vector2(offset_x, offset_y)
	produce_ngu_coc.emit(origin, landing)
	produce_timer.start(produce_interval)
