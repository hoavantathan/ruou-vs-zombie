extends UnitBase

# Bình Mật Ong Thanh Tỉnh (Chương 2 - Hy Lạp Cổ Đại):
# - Biểu trưng cho sự điều độ, làm dịu men say và phục hồi thể lực.
# - Định kỳ mỗi 4.0 giây tỏa hương mật ong & thảo mộc:
#   + Hồi +28 HP cho các đơn vị phòng thủ đồng minh trong vùng 3x3.
#   + Làm dịu cơn cuồng say của zombie trong bán kính 185 px (xóa buff tốc độ, làm chậm nhẹ 20%).
const CUSTOM_SPRITE_PATH: String = "res://assets/sprites/binh_mat_ong_hy_lap.png"

@export var soothe_interval: float = 4.0
@export var heal_amount: int = 28
@export var calm_radius: float = 185.0

var _soothe_timer: float = 1.8
var _wave_anim: float = 0.0
var _wave_active: bool = false
var _has_custom_tex: bool = false


func _ready() -> void:
	if ResourceLoader.exists(CUSTOM_SPRITE_PATH):
		var loaded: Resource = ResourceLoader.load(CUSTOM_SPRITE_PATH)
		if loaded is Texture2D and sprite != null:
			sprite.texture = loaded as Texture2D
			_has_custom_tex = true
	super._ready()
	add_to_group("honey_amphora_units")
	if sprite != null and not _has_custom_tex:
		sprite.texture = SpriteUtils.get_honey_amphora_texture(96)
		sprite.scale = Vector2(0.84, 0.84)
	queue_redraw()


func _process(delta: float) -> void:
	super._process(delta)
	if is_dead:
		return

	_soothe_timer -= delta
	if _soothe_timer <= 0.0:
		_soothe_timer = soothe_interval
		_trigger_soothe_pulse()

	if _wave_active:
		_wave_anim += delta * 2.0
		if _wave_anim >= 1.0:
			_wave_anim = 0.0
			_wave_active = false
		queue_redraw()


func _trigger_soothe_pulse() -> void:
	_wave_active = true
	_wave_anim = 0.0

	# 1. Hồi phục sức bền cho đồng minh trong vùng 3x3
	var units: Array[Node] = get_tree().get_nodes_in_group("units")
	for u in units:
		if not is_instance_valid(u) or u.is_dead:
			continue
		if absi(int(u.get("col")) - col) <= 1 and absi(int(u.get("row")) - row) <= 1:
			if u.has_method("heal"):
				u.heal(heal_amount)

	# 2. Làm dịu men say & triệt tiêu buff cuồng nộ của zombie gần đó
	var zombies: Array[Node] = get_tree().get_nodes_in_group("zombies")
	for z in zombies:
		if not is_instance_valid(z) or z.is_dead:
			continue
		if z is Node2D and global_position.distance_to((z as Node2D).global_position) <= calm_radius:
			if z.has_method("clear_rally_boost"):
				z.clear_rally_boost()
			if z.has_method("apply_slow"):
				z.apply_slow(0.80, 2.5)
	queue_redraw()


func _draw() -> void:
	if is_dead:
		return
	var aura_pts := PackedVector2Array()
	for i in range(25):
		var ang: float = (TAU / 24.0) * float(i)
		aura_pts.append(Vector2(cos(ang) * 104.0, sin(ang) * 96.0))
	draw_colored_polygon(aura_pts, Color(0.96, 0.80, 0.28, 0.11))
	draw_polyline(aura_pts, Color(0.56, 0.86, 0.42, 0.34), 1.8, true)

	if _wave_active:
		var r: float = lerpf(28.0, calm_radius, _wave_anim)
		var alpha: float = (1.0 - _wave_anim) * 0.72
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 36, Color(0.98, 0.84, 0.34, alpha), 3.0, true)
		draw_arc(Vector2.ZERO, r * 0.76, 0.0, TAU, 32, Color(0.52, 0.88, 0.46, alpha * 0.75), 2.0, true)
