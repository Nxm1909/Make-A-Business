# Đợt 1 — Thu nhập online/offline

> Báo cáo lịch sử cho luật tiền tại commit `3443ff4`. Người dùng đã duyệt thay luật sang Power/giây; kết quả hiện tại nằm trong [báo cáo điều chỉnh income](income-alignment-verification.md). Các ca chu kỳ/bonus dưới đây không phải spec của gameplay mới.

Ngày xác nhận: 2026-10-21. Baseline: `c6256097ca93195c02d933850a224bb6bb844a12`. Nhánh: `refactor/service-lifecycle`.

## Thay đổi và lý do

Trước đây, mỗi lần InitializeData chạy lại gọi ProcessOnlineIncome và tạo thêm một vòng lặp cho toàn bộ player. Số session mới có thể làm tăng tốc thu nhập của cả server; các vòng lặp không có owner để dừng.

- IncomeCalculator giữ phép tính thuần, gồm hệ số setup, chu kỳ, tiền dư và offline cap.
- IncomeService nhận dependency qua Init; Start chỉ đăng ký một Heartbeat và một PlayerRemoving; Stop ngắt cả hai và xoá timer. Require/Init không khởi chạy gameplay.
- DataInit tạm là owner duy nhất của income: Init/Start trước khi xử lý player và Stop khi shutdown. Phần session/restore còn lại dành cho đợt 2.
- Bỏ dữ liệu không hợp lệ trước khi tính tiền; timestamp tương lai không trừ tiền. Giữ quy tắc làm tròn online theo chu kỳ, offline sau khi cộng các slot, cap 28.800 giây, tick cố định 0,5 giây và payload hiện tại.

Không sửa Emitter2D, ProfileStore, schema, cân bằng hoặc subsystem khác. Nhánh giữ nguyên các commit inventory có sẵn trong baseline.

## Kiểm thử thực thi

Chạy qua MCP trong Roblox Studio **Test v0.2**, PlaceId `76747558878086`, ngữ cảnh **Play / Server**. Dùng fake clock, signal, player, session và remote; không mở profile hay ghi DataStore thật từ test.

| Nhóm | Đạt | Phạm vi |
| --- | ---: | --- |
| IncomeCalculator_Test | 22/22 | Hệ số setup, giá trị không hợp lệ, first join/timestamp tương lai, offline cap, fractional cycles, rounding, thời gian dư và nhiều chu kỳ |
| IncomeService_Test | 24/24 | Init/Start/Stop, 1/2/4 player, late join, tick/long frame, payload, nhiều slot, profile chưa sẵn sàng, đổi employee/setup, unequip, player rời và restart |
| IncomeBootstrapIntegration | 3/3 | Chạy nguyên nội dung production DataInit trong wrapper với dependency giả: startup 1/4 session chỉ có một scheduler, khởi tạo player hoàn tất, shutdown dừng income |
| **Tổng** | **49/49** | Không có ca lỗi hoặc timeout ở lần chạy cuối |

Lần chạy bootstrap đầu tiên không thực thi được vì runtime không hỗ trợ loadstring. Fixture được đổi sang ModuleScript wrapper do engine biên dịch, không bật LoadStringEnabled; sau đó cả ba ca đã chạy và đạt. Không thay đổi expectation hoặc production code để bỏ qua lỗi harness.

Output lần chạy cuối có 46 dòng PASS và SUMMARY `46 run, 46 passed, 0 failed` cho unit, cùng 3 dòng PASS bootstrap. Các cảnh báo CorePackages/UIBlox và asset từ plugin/scene có sẵn không thuộc test income.

## Kiểm tra phạm vi và hoàn nguyên môi trường test

- Đối chiếu normalized source hash + byte count + loại Instance: **41/41** source trong repo khớp Studio, không có mismatch.
- Trong 40 source baseline, **38 source không đổi**; hai source được sửa là DataInit và IncomeService. IncomeCalculator là source production mới duy nhất.
- Kiểm tra trực tiếp ba source được bảo vệ: ProfileStore, Emitter2D LocalScript và Emitter2D ModuleScript giữ nguyên; trạng thái Disabled của vendor LocalScript không đổi.
- Khôi phục đủ **12 Script** về Disabled ban đầu. Xoá ServerStorage.UnitTest và ServerScriptService.UnitTestRunner tạm; không còn file runner phát sinh trong src.
- Studio trở về Edit. Không publish place trong quá trình refactor.
- Rà soát caller xác nhận không còn ProcessOnlineIncome; DataInit là nơi duy nhất khởi động service. DataManager và client giữ nguyên.
- `git diff --check` không báo lỗi khoảng trắng; review diff chỉ có ba source production, tài liệu và test source có thể chạy lại theo `tests/README.md`.

## Giới hạn của kết quả

Test xác nhận logic income và cách bootstrap nối dependency trong môi trường cô lập. Remote được kiểm tra tại biên adapter; không xác nhận hiển thị UI thật hoặc truyền mạng nhiều client. Không chạy luồng gameplay đầy đủ với profile thật, không benchmark FPS và không thay đổi chính sách catch-up theo thời gian thực. Không coi việc ModuleScript chạy thành công là một lượt kiểm tra kiểu tĩnh Luau đầy đủ.

Đợt tiếp theo được đề xuất là Data/session và bootstrap player. Chưa triển khai khi chưa có duyệt riêng.
