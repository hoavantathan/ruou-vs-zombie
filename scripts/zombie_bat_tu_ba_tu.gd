extends ZombieCoDai

# Đội Quân Bất Tử Ba Tư (Chương 2 - Hy Lạp Cổ Đại):
# - Binh chủng tinh nhuệ dàn đội hình: máu cao (320 HP), luôn bật Formation Synergy.
# - Nếu bị hạ gục khi VẪN ĐANG trong đội hình (chưa bị phá đội hình bởi Cờ Sao Macedonia / Hào Rượu),
#   sẽ hô vang thúc quân (+25% tốc độ trong 3.2s) cho đồng đội Ba Tư xung quanh!
const CUSTOM_SHEET_PATH: String = "res://assets/sprites/zombie_bat_tu_ba_tu.png"


func _ready() -> void:
	formation_synergy_enabled = true
	if ResourceLoader.exists(CUSTOM_SHEET_PATH):
		var loaded: Resource = ResourceLoader.load(CUSTOM_SHEET_PATH)
		if loaded is Texture2D:
			sprite_sheet = loaded as Texture2D
	else:
		_base_tint = Color(1.18, 0.78, 0.88, 1.0)
	super._ready()
	add_to_group("formation_zombies")
	if animated_sprite != null:
		animated_sprite.modulate = _get_effective_tint()


func _die_normal() -> void:
	# Nếu chết khi còn đang giữ đội hình, khích lệ tốc chiến cho đồng đội quanh mình
	if is_in_formation():
		var zombies: Array[Node] = get_tree().get_nodes_in_group("zombies")
		for z in zombies:
			if not is_instance_valid(z) or z == self or z.is_dead:
				continue
			if z is Node2D and global_position.distance_to((z as Node2D).global_position) <= 180.0:
				if z.has_method("apply_rally_boost"):
					z.apply_rally_boost(1.25, 3.2)
	super._die_normal()
