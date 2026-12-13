# Rượu vs. Zombie (Chương 1: Trung Hoa Cổ Đại)

Tựa game chiến thuật phòng thủ theo lưới 5x9 phát triển bằng **Godot 4 (GDScript)** ở độ phân giải 1280x720, kết hợp yếu tố phòng thủ truyền thống với chủ đề Trung Hoa cổ đại và thông điệp **đẩy lùi tác hại của rượu bia** — đề cao sự tỉnh táo, chừng mực và bản lĩnh trước men say.

## Tính năng chính của Chương 1
- **9 màn chơi (`Màn 1` – `Màn 9`):** Có khoảng nghỉ đầu màn (grace period) và độ khó/số lượng đợt tấn công tăng dần, khép lại với Boss **Zombie Tôn Tử** cùng thế trận yểm trợ kiểu Bát Quái.
- **Đơn vị, nâng cấp & phối hương liệu:** Chum Ủ Men, Rượu Sơ Khai, Lu Đất Nung, Bình Rượu Vỡ (tạo Hào Men), nâng cấp cấp độ trên sân và phối hương liệu (**Gừng Ấm**, **Quế Hồi**).
- **Kẻ địch đa dạng:** Zombie Cổ Đại, Vác Gỗ, Cung Thủ, Xe Thang (đặt thang & sinh quân phía sau chướng ngại), Cầm Khiên, Kỵ Binh, Máy Bắn Đá và Boss Tôn Tử.
- **Tiện ích gameplay:** Công cụ **Xẻng** thu hồi đơn vị, nút **Chơi lại màn**, **Tạm dừng (Pause)**, hộp thoại dừng hướng dẫn khi gặp cơ chế mới lần đầu và phần giới thiệu mang thông điệp cốt lõi của game.

## Cấu trúc thư mục chính
- `assets/` — Hình ảnh, sprite sheet và tài nguyên game.
- `data/` — Dữ liệu cấu hình 9 màn chơi và bách khoa/giới thiệu.
- `scenes/` & `ui/` — Các scene màn chơi, lưới ô, giao diện HUD, menu chọn màn và popup.
- `scripts/` — Mã nguồn GDScript xử lý gameplay, đơn vị, kẻ địch và lưu tiến độ.

## Cách chạy trên Godot 4
1. Mở **Godot 4** và chọn **Import** trỏ tới file `project.godot`.
2. Nhấn **`F5`** để chạy game từ màn hình chính/chọn màn.