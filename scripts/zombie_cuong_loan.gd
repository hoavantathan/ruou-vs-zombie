extends ZombieCoDai

# Zombie Cuồng Loạn (Chương 2 - Hy Lạp Cổ Đại):
# - Sprite sheet 4 hàng (walk 5 khung, attack 4 khung, hurt 2 khung, death 4 khung) tại assets/sprites/zombie_cuong_loan.png.
# - Chạy cực nhanh (34 px/s), chém điên cuồng (mỗi 0.58s) nhưng máu mỏng (115 HP).
# - Khắc chế: Lính Spartan chặn đầu và Bình Thanh Lọc / Hào Rượu làm dịu cơn cuồng loạn.


func _ready() -> void:
	multi_row_sheet = true
	super._ready()
	add_to_group("berserker_zombies")
