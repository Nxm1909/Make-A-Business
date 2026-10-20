# Kiểm chứng điều chỉnh income theo gameplay mới

Ngày: 2026-10-21. Baseline: `3443ff4`. Nhánh: `refactor/service-lifecycle`.

## Hợp đồng đã được xác nhận

Người dùng xác nhận chuyển ngay sang thu nhập cố định mỗi giây và giữ Power làm tiền/giây. Income bỏ phụ thuộc Cooldown, MoneyMultiply và CooldownReduction; Setup không rỗng trong slot là điều kiện đặt. Số tiền vẫn qua DataManager vào UncollectedCash và remote giữ payload hiện có. Cap offline 8 giờ giữ nguyên.

Online thanh toán theo toàn bộ deltaTime tích luỹ, gửi kết quả khoảng 0,5 giây/lần. Mỗi player/employee giữ phần tiền lẻ giữa các lần thanh toán; phần lẻ bị xoá khi employee không còn ở slot tại lần quét, player rời hoặc Stop. Đổi setup không đổi rate và không xoá phần lẻ của employee. Trạng thái slot được xét tại lần thanh toán; hệ thống chưa ghi lịch sử thời điểm equip/unequip giữa hai lần quét.

EmployeeVisualController bỏ đọc/chờ attribute Cooldown, dùng cadence trình bày cố định 0,5 giây. Visual là hiệu ứng trình bày, không xác nhận số tiền và không điều khiển income server.

## Kết quả thực thi

Studio Test v0.2, PlaceId `76747558878086`, Play/Server; module production được copy hoặc bọc nguyên source trong fixture. Fake session/signal/clock/remote không mở ProfileStore hoặc ghi DataStore thật.

| Nhóm | Kết quả | Nội dung chính |
| --- | --- | --- |
| IncomeCalculator_Test | 17/17 | Power/giây; legacy cooldown không ảnh hưởng; Power sai; offline cap; tiền lẻ; thời gian dài |
| IncomeService_Test | 29/29 | 1/2/4 player; Start lặp; frame tích luỹ; frame dài; setup chỉ là điều kiện; payload; cleanup/restart; offline |
| EmployeeIncomeVisual_Test | 3/3 | Cooldown thiếu/0,8/40 đều tạo GUI với interval 0,5 giây; model ancestry thực dọn GUI |
| IncomeBootstrapIntegration | 3/3 | Production DataInit với fake session 1/4 player và shutdown; fake không cung cấp SetupData để phát hiện dependency cũ |
| **Tổng** | **52/52** | Không có failure hoặc timeout |

Các case chu kỳ/cooldown/bonus cũ được thay bằng spec gameplay mới đã được người dùng duyệt, không dùng chúng để khẳng định gameplay cũ không đổi. [Báo cáo commit trước](phase-1-verification.md) là lịch sử kiểm chứng tại baseline trước thay đổi luật.

## Phạm vi và môi trường

- Bốn source production thay đổi: IncomeCalculator, IncomeService, DataInit (bỏ một dependency income) và EmployeeVisualController (bỏ chờ/read cooldown).
- Source và Disabled state của Emitter2D và ProfileStore được kiểm tra nguyên vẹn. Khôi phục đủ 12 Script; xoá UnitTest và runner tạm; Studio trở về Edit.
- Đối chiếu lại toàn bộ 41 source repo/Studio trước commit và chạy git diff --check.
- Output có lỗi asset quyền truy cập/loại asset từ scene/plugin; không coi các asset đó là đã kiểm thử đạt.

## Giới hạn và phần còn lại

Visual test chạy wrapper controller với GUI template thực và model ancestry thực, nhưng TweenService là spy và background job được giữ lại, không chạy animation/Emitter2D. Không xác nhận độ đẹp, nhịp animation, multi-client network hoặc toàn bộ game với save thật. Không benchmark FPS hoặc thực hiện lượt typecheck Luau tĩnh đầy đủ.

Cooldown/bonus vẫn có thể xuất hiện trong catalog, profile, model attribute, hire UI và inventory UI cũ. Chúng không tham gia income mới; việc loại bỏ hoàn toàn các field và UI đó thuộc các đợt chức năng tiếp theo, không âm thầm mở rộng commit income. DataInit còn migration NPC cũ và các bootstrap khác vẫn có auto-start; roadmap mới xử lý sau khi thử nghiệm core loop. Không sửa schema/giá trị NPC hoặc xoá dữ liệu người chơi trong đợt này.
