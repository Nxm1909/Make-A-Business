# Điều chỉnh đợt 1 theo gameplay mới

Ngày: 2026-10-21. Baseline: `3443ff4`. Nhánh: `refactor/service-lifecycle`.

## Xác nhận và phạm vi

Người dùng đã yêu cầu sửa phần income còn gắn với thiết kế cũ và xác nhận bằng tin nhắn: chuyển ngay sang tiền/giây, giữ Power hiện tại làm tiền/giây. Đây là thay đổi gameplay có chủ đích sau refactor, không hồi tố kết quả kiểm thử của commit trước.

- Giữ Init/Start/Stop, một scheduler, cleanup và dependency injection của đợt 1.
- IncomeCalculator chỉ nhận Power; không đọc Cooldown, MoneyMultiply hoặc CooldownReduction. Online = Power × thời gian đã trôi qua; offline = Power × thời gian offline hợp lệ, giữ cap 8 giờ.
- Giữ cadence gửi kết quả khoảng 0,5 giây; tính bằng toàn bộ deltaTime tích luỹ, kể cả frame dài. Đây là thay đổi rõ ràng so với fixed-step cũ. Mỗi employee giữ phần tiền lẻ trong session để không mất thu nhập do làm tròn từng tick; xoá khi gỡ employee/player rời/Stop.
- Slot cần Setup và Employee không rỗng; Setup là điều kiện đặt, không còn là dependency cấu hình stat của income. Bỏ require SetupData khỏi wiring income trong DataInit. Giữ schema và payload hiện tại.
- EmployeeVisualController dùng cadence trình bày cố định 0,5 giây thay vì chờ/read attribute Cooldown. Đây chỉ là bản tương thích cho income; không refactor cả client trong đợt này.
- Chưa xoá field Cooldown khỏi catalog/profile/model hoặc sửa shop, inventory detail, hire UI; các caller đó được chuyển theo đợt chức năng riêng. Không chạm Emitter2D, ProfileStore, plugin hoặc scene assets.

## File và trách nhiệm

IncomeCalculator: validate Power, số tiền theo thời gian, tích luỹ phần lẻ, offline duration. IncomeService: điều phối và thanh toán qua DataManager; state phần lẻ theo player/UUID. DataInit: bỏ dependency setup stat. EmployeeVisualController: bỏ chờ cooldown cũ. tests: thay spec chu kỳ cũ bằng spec tiền/giây, giữ các kiểm thử vòng đời và bootstrap còn đúng.

## Kiểm chứng

1. Power 25 trả đúng 25 tiền sau 1 giây dù Cooldown cũ là 0,8, 0 hoặc không tồn tại; setup đắt không tăng tiền.
2. Nhiều deltaTime cộng cùng khoảng thời gian cho cùng tổng tiền; frame dài được tính đủ; phần lẻ không mất qua nhiều tick.
3. 1/2/4 player, Start lặp, late join, slot thiếu, record sai, đổi setup/employee, unequip, rời, Stop/restart và payload.
4. Offline first join/timestamp tương lai/cap/rounding, setup chỉ là điều kiện. Bootstrap thực chạy với fake session, không dùng DataStore thật.
5. Test wrapper client xác nhận model không có Cooldown vẫn tạo money bar, tween dùng interval cố định, không cần thư viện Emitter2D thực.
6. Đối chiếu local/Studio, bảo toàn source vendor và trạng thái Disabled; dọn fixture, đọc Output, review diff và git diff --check trước commit/push.

## Tự đánh giá

- Cleanliness: giảm Rate/Setup/cycle thành một mức tiền/giây và phần lẻ; không thêm framework hoặc module lifecycle chung.
- Maintainability: giữ Power để không buộc migration toàn bộ caller trong cùng commit; ghi rõ phần giao diện/schema cũ còn phải chuyển.
- Scalability: một scheduler và một map phần lẻ, không tạo loop theo player hay employee. Chưa đưa ra cam kết FPS khi chưa đo.

## Git

Commit sửa income/test/báo cáo riêng: `fix(economy): align income with power per second`. Commit kế tiếp chỉ cập nhật roadmap và plan đợt sau: `docs(plan): scope capture prototype for next phase`. Không amend commit đã push, không force-push hoặc merge main. Đợt sau chỉ là kế hoạch, chưa triển khai.

## Kết quả thực hiện

Đã thực hiện phạm vi trên và kiểm thử 52/52 ca đạt trong Play/Server; 41/41 source local/Studio khớp, fixture đã xoá và trạng thái Script được khôi phục. Xem [báo cáo kiểm chứng](income-alignment-verification.md) để biết giới hạn và phần gameplay cũ còn lại.
