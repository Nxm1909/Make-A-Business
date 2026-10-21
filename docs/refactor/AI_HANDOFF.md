# Bàn giao ngữ cảnh AI — Make A Business

Cập nhật: 2026-10-21
Thư mục Git: `E:\Roblox\Make A Business\Make A Business`
Nhánh đang làm: `refactor/service-lifecycle`
HEAD: `c459fe8f980d978415c2ca975a61a652b6ff90da`
Tình trạng lúc bàn giao: working tree sạch, nhánh đã push và theo dõi `origin/refactor/service-lifecycle`.

## Hướng dẫn cho AI tiếp quản

Đọc tài liệu này trước, sau đó đọc `AGENTS.md`, `docs/refactor/implementation_plan.md`, `docs/refactor/phase-2-verification.md` và `studio/README.md`. Source Roblox nằm trong `src/`; project được kết nối với Roblox Studio qua MCP, không dùng Rojo/CLI để port source.

Tiếp tục theo từng chức năng nhỏ, có plan cụ thể, kiểm tra source local với Studio trước khi sửa, kiểm tra đúng hành vi bị ảnh hưởng, ghi giới hạn xác minh, rồi commit và push lên branch hiện tại. Không merge `main`, force-push hoặc sửa commit đã push. Với công việc code mới, tạo/cập nhật plan và phần tự đánh giá Cleanliness/Maintainability/Scalability trước khi triển khai; quy tắc dự án yêu cầu người dùng gõ xác nhận trong chat trước khi sửa code cho phạm vi mới. User đã duyệt và hoàn tất prototype Đợt 2, nhưng chưa duyệt Đợt 3.

## Mục tiêu refactor và gameplay

Người dùng muốn tiếp tục cải tổ project hiện tại, không vứt project để làm lại. Hướng code là decouple, dễ đọc và bảo trì, mở rộng được, dùng Init/Start/Stop thống nhất cho module thực sự sở hữu tài nguyên runtime. Tách file theo trách nhiệm/caller; tránh framework hoặc pattern nặng khi một service/module nhỏ giải quyết được. Không mặc định dùng object pool; chỉ giữ nếu có caller và dữ liệu hiệu suất chứng minh cần thiết.

Core loop đã mô tả:

1. Bắt employee bằng lưới.
2. Đưa employee qua ranh giới về khu nhà; đặt ở nhà/slot hợp lệ.
3. Employee đặt trong slot có Setup sẽ sinh tiền; **Power hiện tại là số tiền mỗi giây**.
4. Dùng tiền nâng tốc độ chạy.
5. Upgrade tower tăng +1 Equip; purchase equip cũng nằm trong ý tưởng progression nhưng ý nghĩa/capacity/giá cuối cùng chưa chốt.

Cơ chế bắt: employee bị giữ có thanh đếm thời gian trên đầu; hết giờ thì thoát lưới và đánh bật player. Timer này là thời gian bắt giữ, độc lập với income.

Các luật/loại gameplay người dùng muốn loại khỏi hướng mới: upgrade employee, rebirth, computer shop (chỉ giữ employee; Setup chỉ là điều kiện để employee sinh tiền, không tăng stat), và cooldown income. Đợt income đã bỏ cooldown/bonus khỏi phép tính; các field/UI cũ ở những luồng khác vẫn còn chờ migration có kế hoạch.

## Những gì đã hoàn thành

### Refactor và luật income

- Tách phép tính income thuần vào `IncomeCalculator`; lifecycle/scheduler do `IncomeService` sở hữu, có `Init`/`Start`/`Stop`, cleanup rõ ràng và tránh nhiều scheduler khi DataInit chạy lại.
- Income đổi sang Power/giây; setup chỉ là điều kiện đặt. Không dùng Cooldown, MoneyMultiply hay CooldownReduction để tính income mới.
- Đã bỏ nhịp 0,5 giây. Income giữ phần thời gian lẻ, thanh toán mỗi giây hoàn chỉnh; frame dài cộng dồn đủ giây vào một lần cập nhật. Visual cũng chạy cadence một giây.
- API `IncomeService.Create()` cho phép prototype sở hữu một instance độc lập; API mặc định cũ vẫn được giữ để tránh buộc migrate toàn production trong cùng đợt.
- Lịch sử chi tiết: `docs/refactor/phase-1-verification.md` là bằng chứng tại luật income cũ ở commit 3443ff4, không phải luật hiện tại. `docs/refactor/income-alignment-verification.md` ghi lần đổi sang Power/giây. `docs/refactor/phase-2-verification.md` là kết quả cadence cuối cùng và prototype.

### Prototype vòng bắt employee

- Studio Edit có `Workspace.EmployeeCapture`: line ranh giới cách mặt phẳng cửa nhà khoảng 100 studs (line dài 285 studs), vùng nhà, spawn và ba employee mẫu.
- Lưới `StarterPack.CaptureNet`; Tool `StarterPack.CarriedEmployee` hiển thị employee đang mang; `StarterGui.CapturePrototypeHUD` cho timer/trạng thái/cash/inventory.
- Tất cả định nghĩa cần chỉnh như object, UI, message, RemoteEvent, config, constraint, registry, attribute mặc định đều được tạo sẵn trong Studio Edit và hiển thị trong Explorer/Properties. Runtime chỉ đọc definition, cập nhật state/property hiện hữu và reparent object. Không tạo definition bằng `Instance.new`, `Clone`, `SetAttribute` hay `AddTag` trong runtime của prototype.
- Server xác thực claim độc quyền, player/tool/range, timer/deadline, hướng crossing qua line, delivery, slot ownership, speed purchase, expiry và cleanup. Qua line vào phía nhà trước deadline thì employee vào inventory **session của prototype**; đặt ở station nhà hợp lệ để kiếm Power/giây. Một purchase speed thử nghiệm giá $100 tăng WalkSpeed 16 → 24.
- Hết giờ: NPC trở về trạng thái tự do và knockback một lần. Chết/reset, cất tool, rời game hoặc Stop dọn phiên; NPC không gắn vào đời character.
- Có scene snapshot `studio/CapturePrototype.rbxm` cùng hướng dẫn Explorer/import ở `studio/README.md`. Khi import sang scene khác, ba `BaseReference` trỏ nhà ngoài snapshot phải gán lại trong Properties.

## Điều chưa hoàn tất / giới hạn hiện tại

- Prototype là session-only. Employee, cash, inventory và speed thử nghiệm không được lưu và không đi qua inventory/save production. Không sửa ProfileStore/DataStore cho prototype.
- Bootstrap, hire/shop, inventory, NPC và Base production cũ vẫn tồn tại và chưa được chuyển hoàn toàn sang luật mới. Cooldown/stat setup có thể vẫn hiện trong schema, catalog, model hoặc UI cũ. Không tuyên bố toàn game đã migrate.
- Tower +1 Equip, purchase equip, sức chứa/cách sở hữu employee trước khi đặt, giá cân bằng chưa được chốt.
- Đã chạy 83 ca tự động trong Studio Play/Server, gồm unit/fake adapters và bootstrap. Đã chạy integration một client thực cho input Tool → Remote → capture → crossing → inventory → placement → income → mua speed → expiry/knockback → respawn.
- Chưa chạy full-game playthrough với save thật, chưa thử hai client thực qua mạng, chưa benchmark hiệu suất, chưa có người dùng duyệt cảm giác chơi/hình ảnh. Test không mở ProfileStore hoặc ghi DataStore.
- Prototype test đã hoàn nguyên: 14 Script Disabled state ban đầu, fixture test đã xóa, Studio về Edit. 48/48 source local/Studio đối chiếu khớp. `Emitter2D` và `ProfileStore` được giữ nguyên. Xem `AGENTS.md` và báo cáo verification để biết giới hạn chi tiết.

## Quy ước thiết kế phải giữ

- `require` không tự khởi động gameplay hoặc nối event.
- `Init(dependencies)` nhận dependency rõ ràng, nhỏ; `Start()` bắt đầu sau Init; `Stop()` dọn connection/task/state và an toàn khi gọi lặp. Module thuần không cần lifecycle rỗng.
- Không thêm DI container, generic service framework, event bus, Promise library hoặc object pool nếu chưa có nhu cầu được chứng minh.
- Server quyết định ownership, deadline, giao dịch, reward và state; client chỉ gửi ý định hợp lệ và trình bày kết quả.
- Không âm thầm tạo definition còn thiếu ở runtime. Tạo/chỉnh UI, message, event, attribute/tag, object, Tool, constraint và config trong Studio Edit để người dùng tự quản lý.
- Không sửa nội bộ thư viện bên thứ ba `Emitter2D`/`ProfileStore`. Không reset save hoặc tự thêm migration schema.
- Dùng MCP/Studio; trước mutation kiểm tra đúng Studio instance và Edit mode, đọc script trong Studio/local trước, sau mutation đối chiếu lại. Khôi phục mọi trạng thái tạm và báo nếu MCP không xác nhận được.

## Commit/branch đã có

- `3443ff4` `refactor(economy): make income lifecycle explicit` — lifecycle income ban đầu, khi đó giữ luật cũ.
- `f9d5ec6` `fix(economy): align income with power per second` — chốt Power/giây và bỏ dependency cooldown/bonus khỏi phép tính.
- `04e4d78` `docs(plan): scope capture prototype for next phase` — roadmap migration theo gameplay mới và plan prototype.
- `3d7fe71` `fix(economy): settle and present income once per second` — loại nhịp nửa giây.
- `c459fe8` `feat(capture): add editor-defined capture and delivery prototype` — prototype và scene snapshot, 83 ca kiểm thử.

Các SHA đầy đủ và báo cáo nằm trong Git log và `docs/refactor/`. Remote tên `origin` có URL cũ `Nxm1909/src.git` redirect tới repository `Nxm1909/Make-A-Business`; commit HEAD đã được xác nhận trên upstream branch `refactor/service-lifecycle`.

## Roadmap dự kiến

| Đợt | Phạm vi | Trạng thái / điều kiện mở đầu |
| --- | --- | --- |
| 1 | Refactor income lifecycle | Hoàn tất, 3443ff4 |
| 1b | Income Power/giây, bỏ nhịp 0,5 giây | Hoàn tất, f9d5ec6 và 3d7fe71 |
| 2 | Prototype capture, line 100 studs, carried Tool, timer/escape/knockback, session inventory, placement, speed thử | Hoàn tất, c459fe8; cần người dùng chơi thử và nhận xét |
| 3 | Data/session và bootstrap game chính | Chưa làm; chỉ lập plan/triển khai sau khi vòng chơi mẫu được đánh giá. Cần thứ tự rõ data readiness → nhà → restore → snapshot; kế hoạch migration và test data cũ; giữ ProfileStore nguyên vẹn. |
| 4 | Tích hợp NPC capture, Base/placement, progression vào game chính | Sau Đợt 3; cần chốt tower capacity/equip, cách mua equip, giá speed và ownership trước khi code. Dùng Clone/Destroy đơn giản nếu đủ, bỏ pool khi không còn caller. |
| 5 | Inventory/UI và loại luồng gameplay cũ | Gỡ shop/stat/upgrade employee/rebirth/cooldown cũ theo caller thực; không xóa asset hoặc dữ liệu theo phỏng đoán; xác định cách xử lý save cũ qua migration đã duyệt. |
| 6 | Kiểm thử xuyên suốt, cleanup bootstrap và hiệu suất | Kiểm tra gameplay/runtime, cleanup và đo thực tế; không kết luận hiệu suất chỉ từ review code. |

Mỗi đợt cần plan phạm vi và tự đánh giá riêng, xác nhận của người dùng trước thay code, kiểm thử đúng hành vi thay đổi, commit riêng có message phù hợp, push branch và báo SHA/giới hạn. Không chạy song song refactor sâu các subsystem legacy có khả năng bị bỏ; chuyển đổi theo chức năng gameplay mới để tránh làm sạch thứ sắp xóa.

## Việc tiếp theo được đề xuất

1. Nhờ người dùng chơi prototype trong Studio và ghi lại điểm cần chỉnh về lưới, timer, crossing, placement, camera/knockback.
2. Chốt định nghĩa Equip: tower tăng capacity thế nào, purchase equip mua cái gì, employee được sở hữu ở inventory hay chỉ sau khi đặt, sức chứa tối đa và giá.
3. Sau khi luật rõ, lập plan Đợt 3 cho data/session/bootstrap, phần tự đánh giá kiến trúc và strategy migration dữ liệu cũ; chờ xác nhận phạm vi mới trước khi sửa code.
4. Thực hiện từng lát nhỏ, giữ test/save isolation và quy ước editor-owned definitions.

Các bước này là roadmap, không phải công việc đã được triển khai hoặc phê duyệt tự động.
