# Đợt 2 — kết quả prototype capture

Ngày: 2026-10-21. Nhánh: refactor/service-lifecycle. Phạm vi thực tế theo [cập nhật được duyệt](phase-2-authoring-amendment.md), gồm nhận vào inventory session khi qua biên, sau đó mới đặt tại nhà.

## Chức năng đã thực hiện

- Lưới có Handle/Grip/weld sẵn; server xác nhận còn sống, Tool equip, khoảng cách và claim độc quyền. Client gửi ý định, không gửi Power/giá/deadline.
- Một phiên bắt/player; timer server sở hữu. Tool CarriedEmployee thể hiện employee đang giữ, head GUI và HUD đọc các định nghĩa sẵn. Model luôn ở Workspace để không bị phá huỷ theo character.
- Line dài 285 studs, X = -105.44, cách mặt cửa nhà khoảng 100 studs. Cắt đường biên từ phía ngoài vào phía nhà trước deadline cấp một employee vào inventory thử; đi ngược hoặc ngoài phạm vi không cấp.
- Ba trạm đặt gắn nhà hiện có; xác nhận owner/khoảng cách/slot/inventory. Một income instance riêng trả Power mỗi giây cho employee đã đặt. Một lần mua tốc độ session giá $100, tăng 16 → 24, từ chối mua lặp.
- Hết giờ giải phóng NPC và knockback đúng một lần. Chết/cất Tool/rời/Stop huỷ phiên. Knockback tạm lấy network ownership server trong thời gian được cấu hình rồi trả về automatic.
- Config, notification text, GUI, events, Tools, constraints, attributes và registry tồn tại trong Edit. Quét toàn bộ source capture không thấy Instance.new, Clone, SetAttribute hoặc AddTag. Có quy ước lâu dài trong AGENTS.md.
- Snapshot scene engine-generated đã lưu tại studio/CapturePrototype.rbxm; xem [authoring map](../../studio/README.md) để chỉnh và khôi phục. Snapshot không chứa các nhà cũ; cần bind lại ba BaseReference nếu import.

## Kiểm thử tự động

Studio Test v0.2, PlaceId 76747558878086, Play/Server, gameplay cũ được tạm cô lập. Không dùng ProfileStore thật từ test.

| Nhóm | Đạt |
| --- | ---: |
| CaptureRules_Test | 4/4 |
| CaptureService_Test | 19/19 |
| CaptureScene_Test (đọc định nghĩa authored trước bootstrap) | 5/5 |
| IncomeCalculator_Test | 17/17 |
| IncomeService_Test | 32/32 |
| EmployeeIncomeVisual_Test | 3/3 |
| DataInit bootstrap integration | 3/3 |
| **Tổng** | **83/83** |

Các case bao gồm tranh chấp hai player giả, spam, deadline đúng thời điểm giao, hướng/độ dài/chiều cao crossing, chuyển động vượt giới hạn, inventory đầy, death/unequip/leave, Stop/restart, placement và tiền → mua speed.

Test đầu phát hiện slot prototype dùng tên chuỗi không được income xử lý. Đã sửa thành SlotNumber authored dạng số và giữ test vòng chơi đầy đủ. Không đổi expectation để bỏ qua lỗi.

## Play integration với client thực

Tắt bootstrap legacy trong phiên test, chạy nguyên body bootstrap prototype bằng wrapper, chỉ dùng session repository thật của prototype. Các model/Tool/GUI/remote/physics là instance thật trong Play; thao tác di chuyển được tự động điều khiển qua MCP, không phải một lượt chơi tay.

- Tool.Activate ở client đi qua controller → RemoteEvent → server, equip CarriedEmployee, CurrentEmployee đúng model, timer hiện 11,9 giây.
- Di chuyển qua line: nhận đúng một employee, sau đặt inventory còn 0, worker hiển thị và Cash = 60 sau khoảng ba giây ở lần xác nhận cuối.
- StateChanged đến client với khoảng cách các lần tăng cash: 0,9997; 0,9826; 1,0173; 0,9988; 1,0005 giây. HUD cập nhật trạng thái, inventory, tiền và timer.
- Mua speed: trừ đúng $100, WalkSpeed = 24; gọi lại không trừ tiền.
- Expiry: NPC về Free, không cấp employee. Test physics với automatic client ownership ban đầu không có impulse; đã sửa quyền mô phỏng tạm thời. Sau sửa đo được vận tốc X nhỏ nhất khoảng -60,09 studs/s và GetNetworkOwnershipAuto() trở lại true.
- Destroy character khi đang giữ: model NPC không phải descendant của character, vẫn tồn tại và trở về spawn/Free; player respawn có lưới mới.

## Hoàn nguyên và giới hạn

Đã khôi phục 14 Script về Disabled ban đầu, xoá ServerStorage.UnitTest và trở về Edit. Emitter2D và ProfileStore source/state nguyên vẹn. Không publish place. Fixture không nằm trong snapshot scene hoặc runtime bootstrap.

Đối chiếu cuối: **48/48 source local/Studio khớp** sau chuẩn hoá newline, byte count và loại Instance; không có mismatch. git diff --check đạt. Snapshot scene 32.788 byte đã round-trip, registry nội bộ còn đúng, ba reference nhà ngoài snapshot cần bind lại khi import.

Chỉ chạy một client thật; tranh chấp hai người được xác nhận bằng fake adapters, chưa phải test mạng hai client. Screenshot tool không hiển thị đầy đủ world 3D, nên không coi hình ảnh tổng thể/độ đẹp là đã duyệt. Cần người dùng chơi tay để đánh giá cảm giác lưới, nhịp chạy, camera và knockback. Asset từ scene/plugin cũ có thông báo quyền/loại asset; không xác nhận toàn bộ chúng tải được.

Đây là prototype session độc lập: không cấp employee vào inventory/save production, không đổi shop/hire/base bootstrap cũ, không làm tower/equip progression đầy đủ. Việc nối save và migration cần plan riêng. Ranh giới đơn giản và kiểm tra chuyển động ở đây chưa thay cho hệ thống chống gian lận production. Không benchmark hoặc chạy full static typecheck trong đợt này.
