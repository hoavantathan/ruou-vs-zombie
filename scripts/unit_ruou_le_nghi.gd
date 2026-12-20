extends UnitBase

# Bình Rượu Lễ Nghi Macedonia (Chương 2 - Hy Lạp Cổ Đại):
# - Hào quang kỷ luật & tinh thần Macedonia vùng 3x3:
#   + Tăng +30% hỏa lực, tăng tốc độ bắn (+28% nhanh hơn) và giảm 30% sát thương nhận vào cho đồng đội xung quanh.
# - Cơ chế Điều Độ (Moderation Cycle — giữ thông điệp tỉnh táo & chừng mực):
#   + Luân phiên 8.5 giây Khích Lệ Kỷ Luật (hào quang vàng xanh rực sáng) -> 2.5 giây Điều Độ Nghỉ Nhịp
#     (hào quang xanh dịu để giữ sự tỉnh táo, không sa đà quá mức).
@export var active_duration: float = 8.5
@export var rest_duration: float = 2.5

var _cycle_timer: float = 8.5
var _aura_is_active: bool = true
var _ring_angle: float = 0.0


func _ready() -> void:
	super._ready()
	add_to_group("macedonia_units")
	add_to_group("le_nghi_units")
	_cycle_timer = active_duration
	_aura_is_active = true
	queue_redraw()


func is_aura_active() -> bool:
	return not is_dead and _aura_is_active


func _process(delta: float) -> void:
	super._process(delta)
	if is_dead:
		return

	_ring_angle += delta * (1.4 if _aura_is_active else 0.45)
	if _ring_angle > TAU:
		_ring_angle -= TAU

	_cycle_timer -= delta
	if _cycle_timer <= 0.0:
		_aura_is_active = not _aura_is_active
		_cycle_timer = active_duration if _aura_is_active else rest_duration
		if sprite != null:
			sprite.modulate = Color(1.12, 1.06, 0.88, 1.0) if _aura_is_active else Color(0.86, 0.92, 1.0, 1.0)

	queue_redraw()


func _draw() -> void:
	if is_dead:
		return
	var aura_pts := PackedVector2Array()
	for i in range(25):
		var ang: float = _ring_angle + (TAU / 24.0) * float(i)
		aura_pts.append(Vector2(cos(ang) * 116.0, sin(ang) * 108.0))
	if _aura_is_active:
		draw_colored_polygon(aura_pts, Color(0.95, 0.78, 0.28, 0.14))
		draw_polyline(aura_pts, Color(1.0, 0.86, 0.34, 0.56), 2.4, true)
	else:
		draw_colored_polygon(aura_pts, Color(0.32, 0.58, 0.92, 0.09))
		draw_polyline(aura_pts, Color(0.56, 0.80, 1.0, 0.30), 1.6, true)
