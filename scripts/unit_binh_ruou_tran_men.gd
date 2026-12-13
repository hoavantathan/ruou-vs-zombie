extends UnitBase

# Bình Rượu Trần Men: tạo Màn Sương Trần Men bảo vệ vùng 3x3 (giảm 60% sát thương đá ném/tên tầm xa)
# và làm chậm 50% nhịp bắn của Zombie Máy Bắn Đá ở hàng này và 2 hàng kề cận.
const OPTIONAL_CUSTOM_PNG: String = "res://assets/sprites/binh_ruou_tran_men.png"

@export var custom_texture: Texture2D
@export var mist_slow_radius: float = 125.0
@export var mist_slow_multiplier: float = 0.78

var _mist_time: float = 0.0
var _mist_tick: float = 0.0

@onready var mist_shroud: Polygon2D = $MistShroud


func _ready() -> void:
	if custom_texture != null:
		sprite.texture = custom_texture
	elif ResourceLoader.exists(OPTIONAL_CUSTOM_PNG):
		var loaded: Resource = ResourceLoader.load(OPTIONAL_CUSTOM_PNG)
		if loaded is Texture2D:
			sprite.texture = loaded as Texture2D

	super._ready()
	add_to_group("tran_men_units")

	# Nếu đang dùng ảnh dự phòng thì pha sắc xanh ngọc sương khói để dễ phân biệt ngay trên sân
	if custom_texture == null and not ResourceLoader.exists(OPTIONAL_CUSTOM_PNG) and sprite != null:
		sprite.modulate = Color(0.74, 1.08, 1.18, 1.0)


func _process(delta: float) -> void:
	super._process(delta)
	if is_dead:
		return
	_mist_time += delta * 2.4
	if mist_shroud != null:
		mist_shroud.scale = Vector2(1.0 + 0.06 * sin(_mist_time), 1.0 + 0.05 * cos(_mist_time))
		mist_shroud.modulate.a = 0.22 + 0.08 * sin(_mist_time * 1.3)

	_mist_tick -= delta
	if _mist_tick <= 0.0:
		_mist_tick = 0.45
		_apply_mist_slow()


func _apply_mist_slow() -> void:
	var zombies: Array[Node] = get_tree().get_nodes_in_group("zombies")
	for zombie in zombies:
		if not is_instance_valid(zombie) or zombie.is_dead:
			continue
		if global_position.distance_to(zombie.global_position) <= mist_slow_radius:
			if zombie.has_method("apply_slow"):
				zombie.apply_slow(mist_slow_multiplier, 0.8)
