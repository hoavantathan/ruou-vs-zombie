extends ZombieCoDai

# Zombie Cầm Giáo Dàn Trận (Chương 2 - Hy Lạp Cổ Đại):
# - Sprite sheet 4 hàng x 4 cột (walk, attack, hurt, death) tại assets/sprites/zombie_cam_giao.png.
# - Chiến binh Phalanx cầm giáo dài & khiên đồng:
#   + Đâm giáo tầm xa hơn một chút so với bộ binh thường (chạm đơn vị cách tới 64 px).
#   + Khi đứng trong đội hình (Phalanx / nghe lệnh Tướng Chỉ Huy), nhận thêm 14% kháng đạn thường
#     và hiển thị vòng giáo Phalanx ánh đồng dưới chân; dễ bị bẻ thế bởi Bình Thanh Lọc / Hào Rượu.

@export var spear_reach: float = 64.0


func _ready() -> void:
	multi_row_sheet = true
	formation_synergy_enabled = true
	super._ready()
	add_to_group("phalanx_zombies")
	add_to_group("persian_formation")


func _find_blocking_unit() -> Area2D:
	var direct: Area2D = super._find_blocking_unit()
	if direct != null:
		return direct
	# Giáo dài cho phép dừng đâm sớm hơn một nhịp trước khi áp sát hẳn
	var best_unit: Area2D = null
	var units: Array[Node] = get_tree().get_nodes_in_group("units")
	for u in units:
		if not is_instance_valid(u) or u.is_dead:
			continue
		if u.row != row or u.get("has_ladder") == true:
			continue
		var u_area: Area2D = u as Area2D
		if u_area == null:
			continue
		var dx: float = global_position.x - u_area.global_position.x
		if dx > 12.0 and dx <= spear_reach:
			if best_unit == null or u_area.global_position.x > best_unit.global_position.x:
				best_unit = u_area
	return best_unit


func take_damage(amount: int, damage_type: String = "normal") -> void:
	if is_dead:
		return
	var adjusted: int = amount
	# Khi xếp đội hình Phalanx, khiên & giáo đồng giảm thêm 14% sát thương đạn thường
	if is_in_formation() and damage_type == "normal":
		adjusted = maxi(1, int(round(float(amount) * 0.86)))
	super.take_damage(adjusted, damage_type)


func _draw() -> void:
	super._draw()
	if is_dead:
		return
	if is_in_formation():
		# Cung khiên Phalanx hướng về phía trước báo hiệu trạng thái đội hình giáo dài
		var pts := PackedVector2Array()
		for i in range(9):
			var ang: float = lerpf(PI * 0.65, PI * 1.35, float(i) / 8.0)
			pts.append(Vector2(-10.0 + cos(ang) * 28.0, 22.0 + sin(ang) * 16.0))
		draw_polyline(pts, Color(0.96, 0.78, 0.30, 0.85), 2.8, true)
