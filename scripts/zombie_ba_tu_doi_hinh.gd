extends ZombieCoDai

# Chiến Binh Ba Tư Dàn Trận (Chương 2 - Hy Lạp Cổ Đại):
# - Kích hoạt sẵn cơ chế Dàn Đội Hình (Formation Synergy): khi đi sát đồng đội cùng hàng hoặc hàng kề
#   sẽ hiện vòng khiên đồng + dây liên kết đội hình, giảm tới 40% sát thương nhận vào, kháng choáng
#   và tăng tới +30% sức công.
# - Khắc chế: dùng Cờ Sao Macedonia để phá đội hình, hoặc đổ Hào Rượu / Quế Hồi làm vỡ kỷ luật hàng ngũ.
const CUSTOM_SHEET_PATH: String = "res://assets/sprites/zombie_ba_tu_doi_hinh.png"


func _ready() -> void:
	formation_synergy_enabled = true
	if ResourceLoader.exists(CUSTOM_SHEET_PATH):
		var loaded: Resource = ResourceLoader.load(CUSTOM_SHEET_PATH)
		if loaded is Texture2D:
			sprite_sheet = loaded as Texture2D
	else:
		_base_tint = Color(1.06, 0.86, 1.16, 1.0)
	super._ready()
	add_to_group("formation_zombies")
	if animated_sprite != null:
		animated_sprite.modulate = _get_effective_tint()
