extends "res://scripts/zombie_ton_tu.gd"

# Boss Chương 2: Đại Tướng Ba Tư (Trận Gaugamela - Màn 9 Chương 2):
# - Kế thừa toàn bộ cơ chế Boss (thanh máu Boss trên HUD, phất hiệu lệnh gọi quân bao vây 4 hướng,
#   kích hoạt ở chu kỳ 11.5s và mốc 75% / 40% HP, giảm 25% sát thương khi còn cận vệ)
#   cộng thêm Dàn Đội Hình (Formation Synergy) đặc trưng của Chương 2!
const CUSTOM_SHEET_PATH: String = "res://assets/sprites/zombie_tuong_ba_tu.png"


func _ready() -> void:
	formation_synergy_enabled = true
	if ResourceLoader.exists(CUSTOM_SHEET_PATH):
		var loaded: Resource = ResourceLoader.load(CUSTOM_SHEET_PATH)
		if loaded is Texture2D:
			sprite_sheet = loaded as Texture2D
	else:
		_base_tint = Color(1.16, 0.84, 1.12, 1.0)
	super._ready()
	add_to_group("persian_boss")
	if animated_sprite != null:
		animated_sprite.modulate = _get_effective_tint()
