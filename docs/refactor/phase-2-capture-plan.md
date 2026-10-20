# Đợt 2 — Vòng chơi mẫu bắt employee và mang về nhà

Ngày lập: 2026-10-21. **Trạng thái: ĐÃ DUYỆT VÀ THỰC HIỆN theo cập nhật của người dùng.** Nhánh công việc: `refactor/service-lifecycle`.

Các mục dưới lưu đề xuất ban đầu. [Cập nhật được duyệt](phase-2-authoring-amendment.md) thay thế điểm giao tại nhà bằng line cách cửa khoảng 100 studs: qua biên nhận inventory session, sau đó mới đặt. Mọi định nghĩa object/UI/event/config dựng trong Edit. Xem [báo cáo thực hiện](phase-2-verification.md) và [authoring map](../../studio/README.md) để biết hành vi hiện tại, kết quả 83/83 ca và phần chưa triển khai.

## 1. Mục tiêu và lý do đổi thứ tự

Thử nghiệm một vòng chơi đầy đủ ở quy mô nhỏ trước khi refactor toàn bộ hệ thống cũ: một loại employee, một lưới, một điểm nhà, một slot có setup mặc định, thu nhập Power/giây và một lần mua tăng tốc chạy. Đánh giá thao tác bắt và áp lực mang về, không dành đợt này để làm sạch computer shop hoặc cây upgrade sắp bỏ.

Prototype sử dụng dữ liệu session giả/cô lập và một khu test riêng. Không mở hoặc migrate save Test/Live. Không chuyển ngay project chính sang vòng chơi mới; kết quả đạt mới làm cơ sở cho đợt tích hợp data/session.

## 2. Luật đã chốt và đề xuất cần duyệt cùng plan

Đã chốt: employee bị bắt bằng lưới; có thanh thời gian; hết giờ thoát và đánh bay player; đặt tại nhà có setup mới sinh tiền; Power là tiền/giây; setup không cộng stat. Timer bắt giữ là khái niệm riêng với cooldown income đã bỏ. Nâng cấp tiền mua tốc độ chạy, không nâng stat employee hoặc rebirth.

Đề xuất tối thiểu cho prototype, chưa coi là quyết định sản phẩm cuối cùng:

- Một player chỉ giữ một employee đang bắt. Chỉ bắt NPC tự do trong khu test; chưa lấy employee đã thuộc nhà người khác.
- Server kiểm tra Tool đang equip, khoảng cách, nhân vật còn sống và employee chưa bị người khác giữ. Server cấp quyền giữ employee một lần, client chỉ gửi ý định.
- Timer bắt đầu sau khi server chấp nhận; deadline do server sở hữu, client chỉ vẽ thời gian còn lại. Thả nút chuột không tạo thêm phiên bắt hoặc tự gia hạn timer.
- Đến điểm giao nhà của chính player, có slot/setup trống và còn thời gian thì server đặt employee và kết thúc phiên bắt. Prototype coi employee thuộc player khi đặt thành công; chưa thêm trạng thái inventory trung gian.
- Nhà đầy thì giữ phiên bắt và timer tiếp tục; thông báo thiếu chỗ. Hết giờ có ưu tiên khi deadline đã tới, kể cả yêu cầu giao đến trong cùng frame.
- Hết giờ: giải phóng employee về trạng thái tự do, knockback player đúng một lần. Chết/reset/rời: giải phóng phiên và employee, không tạo thêm knockback. Không cấp employee hoặc tiền từ phiên thất bại.
- Mua một cấp tốc độ bằng tiền vừa kiếm, server xác nhận đủ tiền và trừ một lần; áp dụng lên nhân vật và giữ trong session prototype khi respawn. Tham số giá/tốc độ/duration/khoảng cách để trong config nhỏ, có nhãn giá trị thử nghiệm.

Ý nghĩa sản phẩm cuối của “purchase equip”, tower +1 equip, sức chứa inventory và trạng thái sở hữu trước khi đặt vẫn cần chốt ở đợt progression. Prototype một lưới/một slot không tự định nghĩa lại các khái niệm đó.

## 3. Trách nhiệm và file dự kiến

| File/phần | Trách nhiệm |
| --- | --- |
| Services/CaptureService/CaptureRules.luau | Điều kiện và kết quả chuyển trạng thái; không đọc Workspace, gọi remote hoặc giữ task |
| Services/CaptureService/CaptureService.luau | Init/Start/Stop; sở hữu phiên bắt, claim NPC, deadline, xử lý hết giờ/giao/thất bại; nhận adapter world/player/data cụ thể |
| Controllers/CaptureController.luau | Init/Start/Stop; input Tool → ý định bắt, phản hồi UI và thanh timer; cleanup khi Tool/character/phiên kết thúc |
| Khu test và bootstrap prototype | Dựng một employee, một nhà và slot/setup mặc định từ asset có sẵn; cấp lưới; nối income và adapter tiền session; mua tốc độ thử nghiệm |
| tests/Cases/CaptureRules_Test.luau, CaptureService_Test.luau | Quy tắc, tranh chấp, deadline, cleanup, chống gọi lặp và thử luồng đầy đủ bằng clock/data giả |
| docs/refactor/phase-2-verification.md | Bằng chứng test thực chạy và phần chưa xác nhận |

Tên file có thể tinh chỉnh trước khi triển khai theo caller thực tế. Knockback, visual hoặc fixture được tách thành module riêng chỉ khi trách nhiệm đủ lớn; không thêm generic manager, state-machine framework, pool hoặc event bus. Tái sử dụng IncomeService đã có, không tạo hệ thống tiền thứ hai. Instance employee Clone/Destroy theo owner của khu prototype; không mượn object pool cũ.

## 4. Ranh giới và tích hợp

1. Đọc lại Studio source và đối chiếu Git trước sửa; giữ các thay đổi ngoài phạm vi của người dùng.
2. Khu prototype có root và cleanup owner riêng; bootstrap thử nghiệm mặc định tắt, chỉ bật theo phiên test MCP/Studio. Không publish fixture hoặc để Script gameplay bị tắt sau test.
3. Adapter data prototype cung cấp cùng API income cần, dùng table session; tiền/tham số speed không ghi vào ProfileStore. Không sửa DataTemplate để phục vụ riêng test.
4. Tách domain capture khỏi hire hiện tại: prototype không đổi handler HireNPC cũ, không đổi shop/upgrade board, không chỉnh source Base/pool chỉ để dựng test. Các luồng cũ được cô lập trong lượt test và được khôi phục sau đó.
5. UI countdown và Tool là code/asset dự án; giữ nguyên thư viện Emitter2D, ProfileStore và Grip Studio. Hiệu ứng có thể gọi API Emitter2D có sẵn nếu cần, không sửa nội bộ.
6. Prototype chỉ bật trong khu test với điều kiện server kiểm tra; không mở remote thử nghiệm không kiểm soát trong game thật. Rà soát đường input → server → state → world/GUI → cleanup.

## 5. Thứ tự triển khai sau khi duyệt

1. Chốt config và luật prototype ở mục 2; tạo rule thuần cùng test deadline, claim và đặt.
2. Tạo CaptureService với adapter fake; test Start/Stop, tranh chấp và cleanup trước khi thêm physics.
3. Dựng khu test, lưới cầm đúng Handle/Grip và luồng request server; tích hợp timer/knockback.
4. Nối đặt vào slot, IncomeService và một giao dịch mua tốc độ session; không thêm cân bằng dài hạn.
5. Chạy kiểm thử tự động và playtest thực phần input/world/visual, review diff, cleanup và commit/push.

## 6. Tiêu chí nghiệm thu

- Bắt hợp lệ → giao đúng nhà trong hạn → đặt đúng một employee → sinh đúng Power/giây → mua tăng tốc trừ đúng tiền và áp dụng đúng speed.
- Bắt sai khoảng cách/không equip Tool/chết/NPC đang bị giữ bị từ chối; client không thể gửi Power, duration, giá hoặc speed tuỳ ý.
- Hai player cùng bắt một employee chỉ có một người được claim. Spam request, giao lặp hoặc callback hết giờ lặp không nhân employee, tiền hoặc knockback.
- Kiểm tra ngay trước deadline, đúng deadline, sau deadline và frame dài. UI không có quyền kéo dài timer; phiên cũ không tác động phiên bắt mới.
- Nhà sai owner, slot đầy, setup thiếu không cấp ownership; hết giờ vẫn thoát. Chết/reset/rời ở từng trạng thái không để NPC/player mắc kẹt hoặc GUI tồn tại.
- Start lặp không thêm listener; Stop tháo listener/task, dọn model/UI do prototype tạo; có thể chạy lại test.
- Test tích hợp fake không ghi save thật. Playtest Tool equip, input, bám/đưa NPC về, timer trên đầu, knockback và mua speed trong Studio. Chạy thêm client thực thứ hai nếu công cụ hỗ trợ; nếu chưa chạy được thì ghi rõ giới hạn, không thay bằng tuyên bố đã test mạng nhiều client.
- Unit test income hiện tại tiếp tục đạt. Báo riêng lỗi asset quyền truy cập hoặc thiếu model; không đánh dấu animation/physics đạt chỉ vì test logic đã pass.

## 7. Tự đánh giá kiến trúc

- **Cleanliness:** một service sở hữu phiên bắt, rule thuần và controller input/visual; adapter prototype nhỏ, không tổng quát hoá framework.
- **Maintainability:** luật bắt được kiểm thử độc lập, tên trạng thái rõ, world/data thay được khi nối hệ thống chính. Trạng thái runtime không bị trộn vào schema save.
- **Scalability:** một claim cho mỗi employee, một phiên cho mỗi player; một owner cập nhật deadline, không loop vô hạn theo NPC hoặc player. Clone/Destroy đơn giản; tối ưu theo đo đạc sau.

## 8. Git và điểm kết thúc

Plan nằm trong commit docs riêng trên nhánh hiện tại. Khi được duyệt, chia commit theo phần có thể kiểm chứng: rule/session; Tool/world; vòng chơi hoàn chỉnh và báo cáo. Dùng Conventional Commits, không ghi “refactor” cho tính năng đổi gameplay. Mỗi phần đã test phải push branch, báo SHA và phần chưa test; không force-push hoặc tự merge main.

Đợt 2 kết thúc khi vòng chơi mẫu được kiểm chứng và người dùng có thể đánh giá thao tác thực. Tiếp theo mới lập plan data/session và bootstrap cho game chính dựa trên luật đã thử; không tiếp tục refactor toàn bộ hệ thống cũ theo roadmap tám đợt ban đầu.
