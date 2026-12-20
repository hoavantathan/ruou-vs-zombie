extends UnitBase

# Cờ Sao Macedonia (Chương 2 - Hy Lạp Cổ Đại):
# - Biểu tượng Mặt Trời Vergina 16 tia: kỷ luật, gắn kết, tỉnh táo và điều độ trước cơn say.
# - Hào quang kỷ luật vùng 3x3:
#   + Giúp đơn vị phòng thủ xung quanh giảm 30% sát thương nhận vào và tăng +30% hỏa lực bắn.
#   + Định kỳ mỗi 3.5 giây phát xung chấn vàng phá vỡ trạng thái Dàn Đội Hình (Formation Synergy)
#     của kẻ địch trong bán kính 220 px trong 3.2 giây!
const CUSTOM_SPRITE_PATH: String = "res://assets/sprites/co_sao_macedonia.png"

@export var pulse_interval: float = 3.5
@export var disrupt_radius: float = 220.0
@export var disrupt_duration: float = 3.2

var _pulse_timer: float = 1.2
var _wave_anim: float = 0.0
var _wave_active: bool = false
var _sun_angle: float = 0.0
var _has_custom_tex: bool = false


func _ready() -> void:
	if ResourceLoader.exists(CUSTOM_SPRITE_PATH):
		var loaded: Resource = ResourceLoader.load(CUSTOM_SPRITE_PATH)
		if loaded is Texture2D and sprite != null:
			sprite.texture = loaded as Texture2D
			_has_custom_tex = true
	super._ready()
	add_to_group("macedonia_units")
	if sprite != null and not _has_custom_tex:
		sprite.visible = false
	queue_redraw()


func _process(delta: float) -> void:
	super._process(delta)
	if is_dead:
		return

	_sun_angle += delta * 0.9
	if _sun_angle > TAU:
		_sun_angle -= TAU

	_pulse_timer -= delta
	if _pulse_timer <= 0.0:
		_pulse_timer = pulse_interval
		_trigger_discipline_pulse()

	if _wave_active:
		_wave_anim += delta * 2.2
		if _wave_anim >= 1.0:
			_wave_anim = 0.0
			_wave_active = false

	queue_redraw()


func _trigger_discipline_pulse() -> void:
	_wave_active = true
	_wave_anim = 0.0
	var zombies: Array[Node] = get_tree().get_nodes_in_group("zombies")
	for z in zombies:
		if not is_instance_valid(z) or z.is_dead:
			continue
		if z is Node2D and global_position.distance_to((z as Node2D).global_position) <= disrupt_radius:
			if z.has_method("apply_formation_break"):
				z.apply_formation_break(disrupt_duration)
			if z.has_method("apply_slow"):
				z.apply_slow(0.85, 2.0)


func _draw() -> void:
	if is_dead:
		return

	# 1. Vòng hào quang kỷ luật 3x3 (xanh biển Hy Lạp + vàng ánh kim)
	var aura_pts := PackedVector2Array()
	for i in range(25):
		var ang: float = (TAU / 24.0) * float(i)
		aura_pts.append(Vector2(cos(ang) * 116.0, sin(ang) * 108.0))
	draw_colored_polygon(aura_pts, Color(0.16, 0.44, 0.82, 0.14))
	draw_polyline(aura_pts, Color(0.98, 0.84, 0.32, 0.42), 2.0, true)

	# 2. Xung chấn phá vỡ đội hình địch
	if _wave_active:
		var r: float = lerpf(32.0, disrupt_radius, _wave_anim)
		var alpha: float = (1.0 - _wave_anim) * 0.78
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 36, Color(1.0, 0.86, 0.30, alpha), 3.2, true)
		draw_arc(Vector2.ZERO, r * 0.72, 0.0, TAU, 32, Color(0.45, 0.78, 1.0, alpha * 0.7), 2.0, true)

	# 3. Hình lá cờ & Mặt Trời Vergina 16 tia Macedonia (khi chưa có file ảnh riêng)
	if not _has_custom_tex:
		var bob_y: float = visual.position.y if visual != null else 0.0
		# Bệ đá cẩm thạch + cán cờ gỗ đồng
		draw_rect(Rect2(-16.0, 22.0 + bob_y, 32.0, 10.0), Color(0.86, 0.84, 0.78, 1.0))
		draw_rect(Rect2(-19.0, 29.0 + bob_y, 38.0, 6.0), Color(0.72, 0.70, 0.65, 1.0))
		draw_rect(Rect2(-3.0, -34.0 + bob_y, 6.0, 58.0), Color(0.54, 0.36, 0.16, 1.0))

		# Lá cờ xanh hoàng gia viền vàng
		var banner_rect := Rect2(-26.0, -32.0 + bob_y, 52.0, 44.0)
		draw_rect(banner_rect, Color(0.10, 0.28, 0.62, 0.98))
		draw_rect(banner_rect, Color(0.96, 0.80, 0.28, 1.0), false, 2.5)

		# Mặt Trời Vergina 16 tia vàng rực rỡ ở tâm cờ
		var sun_center := Vector2(0.0, -10.0 + bob_y)
		var ray_count: int = 16
		for i in range(ray_count):
			var ang: float = _sun_angle + (TAU / float(ray_count)) * float(i)
			var ray_len: float = 17.5 if (i % 2 == 0) else 13.0
			var perp := Vector2(-sin(ang), cos(ang)) * 1.9
			var tip: Vector2 = sun_center + Vector2(cos(ang), sin(ang)) * ray_len
			var base_a: Vector2 = sun_center + perp
			var base_b: Vector2 = sun_center - perp
			draw_colored_polygon(PackedVector2Array([base_a, tip, base_b]), Color(1.0, 0.86, 0.28, 1.0))
		draw_circle(sun_center, 6.2, Color(1.0, 0.92, 0.44, 1.0))
		draw_circle(sun_center, 3.2, Color(0.96, 0.74, 0.18, 1.0))
