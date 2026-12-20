extends ZombieCoDai

# Zombie Cưỡi Voi Ba Tư (Chương 2 - Hy Lạp Cổ Đại):
# - Sprite sheet 4 hàng (walk, attack, hurt, death) tại assets/sprites/zombie_cuoi_voi.png.
# - Máu cực trâu (860 HP), lớp giáp càn quét dày:
#   + Kháng mạnh đạn hương liệu thông thường (Rượu Gừng / Rượu Quế Hồi chỉ gây 30% sát thương & hầu như miễn thiêu đốt/làm chậm từ hương liệu)!
#   + Giảm 25% sát thương đạn thường khi lớp giáp còn nguyên.
# - Khắc chế đặc trị: Bẫy Bình Rượu Ủ Đất (`ruou_u_dat`) gây sát thương cực lớn (560), làm choáng 3.0s
#   và PHÁ VỠ VĨNH VIỄN lớp giáp càn quét (giảm tốc, giảm 35% sức húc và chịu đủ 100% sát thương từ mọi nguồn)!

var armor_intact: bool = true
var _armor_break_flash: float = 0.0
var _was_in_river: bool = false
var _bank_surge_timer: float = 0.0


func _ready() -> void:
	multi_row_sheet = true
	is_heavy = true
	armor_intact = true
	super._ready()
	add_to_group("heavy_zombies")


func _physics_process(delta: float) -> void:
	if _armor_break_flash > 0.0:
		_armor_break_flash = maxf(0.0, _armor_break_flash - delta)
		queue_redraw()
	if _bank_surge_timer > 0.0:
		_bank_surge_timer = maxf(0.0, _bank_surge_timer - delta)
		queue_redraw()
	var prev_river: bool = _in_river
	super._physics_process(delta)
	# Voi chiến lội sông dồn nước chậm lại, nhưng vừa bước lên bờ sẽ dẫm nát đà phòng thủ mạnh hơn trong 5.5s!
	if prev_river and not _in_river and not is_dead:
		_bank_surge_timer = 5.5
		queue_redraw()
	_was_in_river = _in_river


func _get_effective_speed() -> float:
	var spd: float = super._get_effective_speed()
	if _bank_surge_timer > 0.0:
		spd *= 1.24
	return spd


func _compute_attack_damage(unit: Area2D) -> int:
	var base_dmg: int = super._compute_attack_damage(unit)
	if _bank_surge_timer > 0.0:
		return maxi(1, int(round(float(base_dmg) * 1.22)))
	return base_dmg


func apply_elephant_armor_break() -> void:
	if is_dead:
		return
	if armor_intact:
		armor_intact = false
		_armor_break_flash = 0.85
		# Phá đà càn quét: giảm tốc độ di chuyển & giảm 35% sức húc vĩnh viễn
		move_speed = maxf(9.0, move_speed * 0.75)
		attack_damage = maxi(28, int(round(float(attack_damage) * 0.65)))
		_base_tint = Color(1.08, 0.84, 0.78, 1.0)
		_refresh_tint_if_idle()
		queue_redraw()


func take_damage(amount: int, damage_type: String = "normal") -> void:
	if is_dead:
		return
	var adjusted: int = amount
	if damage_type == "trap":
		# Bẫy Rượu Ủ Đất đặc trị xuyên giáp 100%
		adjusted = amount
	elif armor_intact:
		if damage_type == "fire" or damage_type == "spice":
			# Kháng mạnh hương liệu thông thường (Gừng Ấm / Quế Hồi chỉ còn 30% sát thương)
			adjusted = maxi(1, int(round(float(amount) * 0.30)))
		elif damage_type == "normal":
			adjusted = maxi(1, int(round(float(amount) * 0.75)))
	super.take_damage(adjusted, damage_type)


func apply_fire_burn(total_dmg: int, duration: float) -> void:
	if is_dead:
		return
	if armor_intact:
		# Da voi chiến bọc giáp hầu như kháng thiêu đốt từ hương liệu Gừng
		return
	super.apply_fire_burn(total_dmg, duration)


func apply_slow(multiplier: float, duration: float) -> void:
	if is_dead:
		return
	if armor_intact:
		# Khi giáp càn quét còn nguyên, chỉ bị làm chậm rất nhẹ (tối đa 15%) và thời gian ngắn
		super.apply_slow(maxf(0.85, multiplier), duration * 0.45)
		return
	super.apply_slow(multiplier, duration)


func _draw() -> void:
	super._draw()
	if is_dead:
		return
	if _in_river:
		# Voi chiến dồn nước tạo sóng lớn quanh chân khi vượt sông
		var wp: float = 0.5 + 0.5 * sin(_river_ripple_phase * 1.2)
		var wave_pts := PackedVector2Array()
		for i in range(17):
			var ang: float = (TAU / 16.0) * float(i)
			wave_pts.append(Vector2(cos(ang) * (44.0 + wp * 9.0), 28.0 + sin(ang) * (15.0 + wp * 3.0)))
		draw_polyline(wave_pts, Color(0.84, 0.98, 1.0, 0.85), 3.0, true)
	if _bank_surge_timer > 0.0:
		draw_circle(Vector2(-12.0, 22.0), 30.0, Color(1.0, 0.56, 0.20, 0.22))
	if armor_intact:
		# Vòng giáp đồng đặc trưng quanh chân voi chiến báo hiệu đang kháng hương liệu
		var pts := PackedVector2Array()
		for i in range(17):
			var ang: float = (TAU / 16.0) * float(i)
			pts.append(Vector2(cos(ang) * 34.0, 26.0 + sin(ang) * 12.0))
		draw_polyline(pts, Color(0.95, 0.72, 0.28, 0.68), 2.5, true)
	elif _armor_break_flash > 0.0:
		draw_circle(Vector2(0.0, -8.0), 42.0 * (1.2 - _armor_break_flash * 0.4), Color(1.0, 0.46, 0.16, _armor_break_flash * 0.45))
