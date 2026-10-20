# Kế hoạch cải tổ và refactor Make A Business

Cập nhật: 2026-10-21. Nhánh: `refactor/service-lifecycle`. **Income 1 giây và prototype đợt 2 đã thực hiện, kiểm thử 83/83 ca.**

## 1. Hướng làm hiện tại

Thực hiện cải tổ gameplay và refactor theo từng chức năng có thể kiểm chứng. Thử core loop mới ở quy mô nhỏ trước khi thay toàn bộ data, NPC, shop và client. Roadmap tám đợt giữ nguyên gameplay cũ trước đây được thay bằng roadmap ở mục 5; không tiếp tục làm sạch sâu hệ thống đã xác định bỏ.

Người dùng đã xác nhận:

- Bắt employee bằng lưới, mang về nhà, đặt để sinh tiền; dùng tiền nâng tốc độ chạy.
- Employee đang bị bắt có timer trên đầu; hết hạn sẽ thoát lưới và đánh bay player.
- Upgrade tower tăng equip, có purchase equip; ý nghĩa cụ thể của equip cần chốt khi làm progression.
- Bỏ upgrade employee, rebirth, computer shop và stat bonus của setup. Setup chỉ là điều kiện để employee sinh tiền.
- Bỏ cooldown income. **Giữ Power hiện tại làm tiền/giây**, không chuyển thành Power/Cooldown.

Timer bắt giữ thuộc gameplay capture, không liên quan đến cooldown income đã bỏ.

## 2. Phạm vi đã hoàn tất

| Commit | Nội dung | Bằng chứng |
| --- | --- | --- |
| `3443ff4` | Tách IncomeCalculator và lifecycle IncomeService, sửa lỗi nhiều scheduler theo session; giữ luật tiền cũ tại thời điểm đó | [Báo cáo lịch sử đợt 1](phase-1-verification.md), 49/49 ca |
| `f9d5ec6` | Chuyển income theo Power/giây; bỏ cooldown/bonus setup khỏi phép tính và chờ cooldown trong visual income | [Báo cáo điều chỉnh](income-alignment-verification.md), 52/52 ca |
| Hiện tại | Income thanh toán theo giây hoàn chỉnh; prototype lưới, Tool giữ employee, biên 100 studs, inventory session, placement và speed | [Báo cáo đợt 2](phase-2-verification.md), 83/83 ca |

Source và scene đã cập nhật Studio; snapshot scene trong studio/CapturePrototype.rbxm. Đã khôi phục 14 Script, xoá fixture và về Edit. Giữ nguyên Emitter2D/ProfileStore; kiểm thử fake và một client thật, không mở save thật từ test. Chưa có full-game playthrough, test mạng hai client hoặc benchmark.

Các field/UI gameplay cũ vẫn tồn tại ngoài income: Cooldown trong NPCData/profile/model, stat setup trong catalog/inventory/hire UI, luồng shop/hire và auto-start bootstrap. Đây là phần còn lại có chủ đích, không coi toàn bộ game đã chuyển luật.

## 3. Quy ước code tiếp tục áp dụng

- `require` khai báo API/type/constant; module mới không tự nối sự kiện hoặc spawn gameplay khi require.
- `Init(dependencies)` nhận table nhỏ với dependency được gọi tên trực tiếp, không truyền cả container. Không chạy gameplay trong Init.
- `Start()` khởi động sau khi đã Init; gọi lặp không tăng connection/task. `Stop()` dọn tài nguyên/state thuộc owner và an toàn khi gọi lặp.
- Module tính thuần/config không cần Init/Start/Stop rỗng. Ưu tiên hàm/module table; metatable chỉ dùng khi thực sự có nhiều instance cần state độc lập.
- Không thêm service framework, generic manager, DI container, event bus, Promise library hoặc pooling để phục vụ refactor.
- Chia file theo trách nhiệm và lý do thay đổi, không dựa vào số dòng. Đường input/server/state/world/data/cleanup phải đọc và test được.
- Server xác nhận ownership, điều kiện bắt, deadline và giao dịch; client gửi ý định và trình bày phản hồi.
- Schema mới/migration chỉ làm sau khi luật sở hữu/capacity đủ rõ, có test fixture dữ liệu cũ. Không reset save hoặc chuyển store ngầm.

## 4. Ranh giới bảo vệ

Chỉ làm repo game `Make A Business/Make A Business`. Không sửa nội bộ Emitter2D, ProfileStore hoặc Grip Studio. Giữ assets có thể tái sử dụng; không xoá scene/model theo phỏng đoán.

Làm qua MCP/Studio, không yêu cầu Rojo hoặc cài CLI mới. Trước sửa đọc source và so local/Studio để giữ chỉnh sửa mới của người dùng. Fixture và mọi Disabled state tạm phải được khôi phục; không publish test harness hay nối test vào save thật.

## 5. Roadmap thay thế

| Đợt | Phạm vi | Điều kiện kết thúc |
| --- | --- | --- |
| 1 và điều chỉnh | Income lifecycle rồi chuyển Power/giây | Hoàn tất, kiểm thử và commit riêng như mục 2 |
| 2 — đã thực hiện | Ba employee mẫu, lưới/Tool giữ, timer/thoát/knockback, line trước nhà 100 studs, inventory session, trạm đặt và một cấp tốc độ | 83/83 ca đạt và Play integration một client; chờ người dùng chơi tay đánh giá, chưa migrate save |
| 3 | Data/session và bootstrap game chính theo core loop đã thử | Owner session/readiness rõ; data → nhà → restore → snapshot có thứ tự; migration được kiểm thử; ProfileStore không sửa |
| 4 | Tích hợp NPC capture, Base/placement và progression vào game chính | Chốt purchase equip/tower capacity, giá/speed; Clone/Destroy đơn giản; bỏ pool khi không còn caller |
| 5 | Chuyển inventory/UI, xoá luồng shop/stat/upgrade/rebirth cũ theo caller thực | Không còn UI hoặc remote đưa ra hành động/stat đã bỏ; dữ liệu cũ được xử lý theo migration đã duyệt |
| 6 | Kiểm thử xuyên suốt, cleanup bootstrap còn lại và hiệu suất | Có bằng chứng gameplay/runtime, cleanup và đo đạc; không hứa FPS từ static review |

Đây là thứ tự dự kiến; mỗi đợt có plan cụ thể, duyệt riêng, test và commit/push. Không tự mở rộng từ prototype thành thay toàn bộ game.

## 6. Plan đợt tiếp theo

Đợt 2 đã được người dùng duyệt cùng yêu cầu bổ sung line, Tool và editor-owned definitions; xem [cập nhật phạm vi](phase-2-authoring-amendment.md) và [kết quả](phase-2-verification.md). Qua biên nhận inventory session, đặt sau; không cấp save production.

Bước tiếp theo là người dùng chơi thử prototype và chốt purchase equip/tower capacity/ownership trước khi lập plan tích hợp data/session vào game chính. Chưa triển khai đợt 3. Các đợt mới tiếp tục cần duyệt theo từng chức năng và xác nhận bằng tin nhắn theo `src/GEMINI.md`.

## 7. Git và quy trình kiểm chứng

- Baseline inventory `c625609` và các commit sẵn có được giữ nguyên. Mọi thay đổi hiện tại ở `refactor/service-lifecycle`; không tự merge main hoặc force-push.
- Đổi luật gameplay dùng commit `fix`/`feat` đúng bản chất; thay cấu trúc giữ hành vi dùng `refactor`; plan/docs có commit riêng.
- Mỗi phần code chỉ hoàn tất khi test đúng hợp đồng hiện tại, review diff và chạy git diff --check; ghi rõ mock/adapter và phần chưa xác nhận runtime.
- Trước push kiểm tra staged diff và vendor không đổi; sau push xác nhận SHA remote, upstream và working tree. Báo SHA/link commit và báo cáo kiểm chứng.
- Không amend commit đã push để che lịch sử đổi phạm vi; tài liệu cũ đánh dấu lịch sử thay vì trình kết quả cũ như bằng chứng cho luật mới.
