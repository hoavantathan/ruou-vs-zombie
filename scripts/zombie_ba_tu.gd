extends ZombieCoDai

# Chiến Binh Ba Tư Dàn Trận (Chương 2 - Hy Lạp Cổ Đại):
# - Sprite sheet 4 hàng (walk 5 khung, attack 4 khung, hurt 2 khung, death 4 khung) tại assets/sprites/zombie_ba_tu.png.
# - Kích hoạt Formation Synergy khi đứng kề đồng đội: hiện dây liên kết ánh kim, giảm tới 40% sát thương nhận & +30% sức công.
# - Khắc chế: Bình Thanh Lọc (`binh_thanh_loc`) hoặc Hào Rượu phá vỡ liên kết đội hình.


func _ready() -> void:
	multi_row_sheet = true
	formation_synergy_enabled = true
	super._ready()
	add_to_group("formation_zombies")
