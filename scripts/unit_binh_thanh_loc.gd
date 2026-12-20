extends UnitBase

# Bình Thanh Lọc (Ô-liu, Mật Ong, Nước Suối — Chương 2 Hy Lạp Cổ Đại):
# - Định kỳ mỗi 3.4 giây phát xung thanh lọc bán kính 230 px:
#   + Phá vỡ liên kết "Dàn Đội Hình" (Formation Synergy) của zombie Ba Tư trong 3.6 giây.
#   + Làm loãng men say, xóa buff cuồng nộ và làm chậm 35% tốc độ địch.
#   + Hồi nhẹ +20 HP cho đơn vị đồng minh trong vùng 3x3.
@export var purify_interval: float = 3.4
@export var purify_radius: float = 230.0
@export var break_duration: float = 3.6
@export var heal_amount: int = 20

var _pulse_timer: float = 1.2
var _wave_anim: float = 0.0
var _wave_active: bool = false


func _ready() -> void:
	super._ready()
	add_to_group("thanh_loc_units")
	queue_redraw()


func _process(delta: float) -> void:
	super._process(delta)
	if is_dead:
		return

	_pulse_timer -= delta
	if _pulse_timer <= 0.0:
		_pulse_timer = purify_interval
		_trigger_purify_pulse()

	if _wave_active:
		_wave_anim += delta * 2.0
		if _wave_anim >= 1.0:
			_wave_anim = 0.0
			_wave_active = false
		queue_redraw()


func _trigger_purify_pulse() -> void:
	_wave_active = true
	_wave_anim = 0.0

	var units: Array[Node] = get_tree().get_nodes_in_group("units")
	for u in units:
		if not is_instance_valid(u) or u.is_dead:
			continue
		if absi(int(u.get("col")) - col) <= 1 and absi(int(u.get("row")) - row) <= 1:
			if u.has_method("heal"):
				u.heal(heal_amount)

	var zombies: Array[Node] = get_tree().get_nodes_in_group("zombies")
	for z in zombies:
		if not is_instance_valid(z) or z.is_dead:
			continue
		if z is Node2D and global_position.distance_to((z as Node2D).global_position) <= purify_radius:
			if z.has_method("apply_formation_break"):
				z.apply_formation_break(break_duration)
			if z.has_method("clear_rally_boost"):
				z.clear_rally_boost()
			if z.has_method("apply_slow"):
				z.apply_slow(0.65, 3.0)
	queue_redraw()


func _draw() -> void:
	if is_dead:
		return
	var aura_pts := PackedVector2Array()
	for i in range(25):
		var ang: float = (TAU / 24.0) * float(i)
		aura_pts.append(Vector2(cos(ang) * 112.0, sin(ang) * 102.0))
	draw_colored_polygon(aura_pts, Color(0.32, 0.84, 0.78, 0.12))
	draw_polyline(aura_pts, Color(0.56, 0.94, 0.86, 0.38), 1.8, true)

	if _wave_active:
		var r: float = lerpf(28.0, purify_radius, _wave_anim)
		var alpha: float = (1.0 - _wave_anim) * 0.78
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(0.42, 0.96, 0.88, alpha), 3.4, true)
		draw_arc(Vector2.ZERO, r * 0.76, 0.0, TAU, 32, Color(0.96, 0.88, 0.42, alpha * 0.75), 2.0, true)
