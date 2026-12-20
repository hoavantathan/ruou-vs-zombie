extends UnitBase

signal fire_projectile(lane_row: int, spawn_pos: Vector2, damage: int, fusion_mode: String)

@export var fire_interval: float = 1.65
@export var base_damage: int = 25
@export var upgrade_cost: int = 100

var upgrade_level: int = 1
var fusion_type: String = "" # "", "ginger" (Rượu Gừng), "spice" (Rượu Quế Hồi)

@onready var fire_timer: Timer = $FireTimer
@onready var badge_label: Label = $BadgeLabel


func _ready() -> void:
	super._ready()
	add_to_group("ruou_so_khai_units")
	if badge_label != null:
		badge_label.visible = false
	fire_timer.one_shot = true
	fire_timer.timeout.connect(_on_fire_timer_timeout)
	fire_timer.start(0.45)


func can_upgrade() -> bool:
	return not is_dead and upgrade_level < 2


func get_upgrade_cost() -> int:
	return upgrade_cost


func get_upgrade_title() -> String:
	return LocaleManager.t("ui.upgrade.ruou_title", {"name": _get_current_display_name()})


func get_upgrade_desc() -> String:
	return LocaleManager.t("ui.upgrade.ruou_desc")


func apply_upgrade() -> bool:
	if not can_upgrade():
		return false
	upgrade_level = 2
	_refresh_visual_state()
	var tween: Tween = create_tween()
	tween.tween_property(visual, "scale", Vector2(1.22, 1.22), 0.14)
	tween.tween_property(visual, "scale", Vector2(1.0, 1.0), 0.16)
	return true


func is_fused() -> bool:
	return fusion_type != ""


func apply_fusion(new_fusion: String) -> bool:
	if is_dead or fusion_type != "":
		return false
	if new_fusion != "ginger" and new_fusion != "spice":
		return false
	fusion_type = new_fusion
	_refresh_visual_state()
	var tween: Tween = create_tween()
	tween.tween_property(visual, "scale", Vector2(1.28, 1.18), 0.16)
	tween.tween_property(visual, "scale", Vector2(1.0, 1.0), 0.18)
	return true


func _get_current_display_name() -> String:
	if fusion_type == "ginger":
		return LocaleManager.t("ch1.units.ruou_gung.name")
	if fusion_type == "spice":
		return LocaleManager.t("ch1.units.ruou_que_hoi.name")
	return LocaleManager.t("ch1.units.ruou_so_khai.name")


func _refresh_visual_state() -> void:
	if sprite != null:
		if fusion_type == "ginger":
			sprite.modulate = Color(1.25, 0.86, 0.72, 1.0)
		elif fusion_type == "spice":
			sprite.modulate = Color(0.95, 0.86, 1.25, 1.0)
		elif upgrade_level >= 2:
			sprite.modulate = Color(1.14, 1.08, 0.86, 1.0)
		else:
			sprite.modulate = Color.WHITE

	if badge_label != null:
		var parts: Array[String] = []
		if fusion_type == "ginger":
			parts.append("Gừng")
		elif fusion_type == "spice":
			parts.append("Quế Hồi")
		if upgrade_level >= 2:
			parts.append("★2")
		badge_label.text = " ".join(parts)
		badge_label.visible = not parts.is_empty()
		if fusion_type == "ginger":
			badge_label.add_theme_color_override("font_color", Color(1.0, 0.62, 0.28, 1.0))
		elif fusion_type == "spice":
			badge_label.add_theme_color_override("font_color", Color(0.88, 0.74, 1.0, 1.0))
		else:
			badge_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.3, 1.0))


func _on_fire_timer_timeout() -> void:
	if is_dead:
		return
	if _has_zombie_in_lane():
		_fire_single_shot()
		if upgrade_level >= 2:
			var burst: Tween = create_tween()
			burst.tween_interval(0.18)
			burst.tween_callback(_fire_second_shot)
		var next_interval: float = fire_interval
		if _is_bolstered_by_macedonia():
			next_interval = fire_interval * 0.78
		fire_timer.start(next_interval)
	else:
		fire_timer.start(0.35)


func _fire_second_shot() -> void:
	if is_dead:
		return
	_fire_single_shot()


func _fire_single_shot() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(visual, "scale", Vector2(1.14, 0.90), 0.08)
	tween.tween_property(visual, "scale", Vector2(1.0, 1.0), 0.14)

	var dmg: int = base_damage
	var mode: String = "none"
	if fusion_type == "ginger":
		dmg = int(round(float(base_damage) * 1.5)) # +50% sát thương = 38
		mode = "ginger"
	elif fusion_type == "spice":
		mode = "spice"

	# Hào quang kỷ luật Cờ Sao Macedonia (3x3): tăng +30% hỏa lực
	if _is_bolstered_by_macedonia():
		dmg = int(round(float(dmg) * 1.3))

	fire_projectile.emit(row, global_position + Vector2(28.0, -8.0), dmg, mode)


func _has_zombie_in_lane() -> bool:
	var zombies: Array[Node] = get_tree().get_nodes_in_group("zombies")
	for zombie in zombies:
		if not is_instance_valid(zombie) or zombie.is_dead:
			continue
		if zombie.row == row and zombie.global_position.x >= global_position.x - 10.0 and zombie.global_position.x <= 1280.0:
			return true
	return false
