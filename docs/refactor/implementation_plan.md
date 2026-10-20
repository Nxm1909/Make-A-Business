# Kế hoạch refactor Make A Business

Ngày rà soát: 20/10/2026. Trạng thái: **ĐỢT 1 ĐÃ ĐƯỢC DUYỆT — đang triển khai và kiểm thử**.

## 1. Mục tiêu và phạm vi

- Refactor từng chức năng thành phần code dễ đọc, ít phụ thuộc chéo, có chủ sở hữu state và tài nguyên rõ ràng.
- Thống nhất `Init(dependencies)` / `Start()` cho service và controller có vòng đời. Có `Stop()` nếu sở hữu connection, task, tween hoặc model cần dọn.
- Hàm tính toán, module dữ liệu và utility thuần không cần các hàm vòng đời rỗng.
- Bỏ object pooling trong đợt NPC; thay bằng `Clone()` / `Destroy()` với cleanup rõ ràng. Đo lại tình huống spawn/despawn tương đương.
- Chia file theo trách nhiệm và lý do thay đổi, không chia chỉ để đạt một số dòng nhất định.
- Giữ gameplay, schema dữ liệu, tên remote và payload đang dùng trong từng bước chuyển tiếp. Thay đổi core loop sang bắt employee bằng lưới là công việc riêng.
- Project chạy qua MCP/Studio; kế hoạch này không yêu cầu Rojo hoặc CLI mới.
- Chỉ chỉnh repo game `Make A Business/Make A Business`. Grip Studio, thư viện công cụ và bộ source khung ở thư mục ngoài không thuộc đợt refactor này.

## 2. Bằng chứng hiện trạng

- Studio: Test v0.2, PlaceId `76747558878086`, chế độ Edit.
- Đối chiếu lại 40/40 script được Git quản lý: đường dẫn và dấu vân tay nội dung khớp Studio sau chuẩn hoá xuống dòng.
- Baseline Git: branch `feature/inventory-rework`, HEAD `c6256097ca93195c02d933850a224bb6bb844a12`, working tree sạch trước khi tạo tài liệu này.
- Đã truy vấn trực tiếp GitHub bằng `git ls-remote --heads origin`. Remote hiện có `main` tại `d3cc5b3` và `remove/employee-upgrade` tại `f3589ee`; chưa có branch `feature/inventory-rework`. Nhánh hiện tại có 6 commit sau main, cần giữ nguyên khi tạo nhánh refactor.
- Chưa có test runner hoặc CI của game trong các file được repo quản lý. Chưa chạy Play/profiling trong đợt khảo sát này.
- Scene, GUI, assets, các script Workspace và DataStoreViewer nằm ngoài bộ 40 script. Không tự di chuyển/xoá chúng trong refactor code; ghi lại prerequisite của kiểm thử Studio.

## 3. Kết quả rà soát kiến trúc

**NOT READY cho việc thay toàn bộ code cùng lúc.** Cần chia bước có duyệt, kiểm thử và commit độc lập. Đây là kết quả đọc source; tác động runtime cần được kiểm chứng bằng các kiểm thử được liệt kê cho từng đợt.

| Mức độ | Vị trí | Hiện trạng / tác động | Hướng sửa nhỏ nhất |
| --- | --- | --- | --- |
| High | DataInit:60; IncomeService:71 | Mỗi player khởi tạo một vòng lặp mới; mỗi vòng lại quét tất cả player. Các vòng còn tồn tại sau khi player rời, có thể làm thu nhập và tải tăng theo số lần vào server. | Một owner gọi Init/Start đúng một lần; Stop dừng task và dọn connection. |
| High | DataInit, Base, NPCSpawner, NPCManager | Load profile, nhận Base, khôi phục world và prewarm NPC nằm trên những đường khởi tạo khác nhau; `require` có thể nối sự kiện, tạo model hoặc khởi chạy task. | Chuyển phần wiring sang bootstrap rõ thứ tự; player chỉ được khôi phục sau khi data và Base sẵn sàng. |
| Medium | Base, 369 dòng | Cùng quản lý ownership, floor, slot, setup, employee và pooling; tạo employee được lặp lại giữa restore và replace. | Tách world rendering khỏi ownership; dùng chung một đường tạo employee. |
| Medium | DataManager, 264 dòng | Mutation profile trộn cập nhật leaderstats và FireClient; các service phải biết cấu trúc profile, slot key và payload UI. | Tách session, thao tác dữ liệu và việc đồng bộ ra client; giữ public API chuyển tiếp ngắn hạn khi cần. |
| Medium | InventoryController, 570 dòng | Trộn UI references, layout, cards, detail, world prompts, remote và local records; hoạt động ngay lúc require. | Controller điều phối nhỏ; tách view/cards/detail và placement theo trách nhiệm thực tế. |
| Medium | NPC, NPCSpawner, PoolManager, Base | Pool dùng chung cho NPC đi lại và employee ở bàn; reset phải sửa AI, animation, prompt và tags từ trạng thái trước. | Tạo model mới theo mục đích; actor đi lại và employee đặt tại slot có ownership/cleanup riêng. |
| Medium | MoneyPadManager | Connection Touched không có owner để tháo; đường chạm còn giả định có player sau khi tìm Humanoid. | Owner giữ connection theo Base/player và release rõ ràng; kiểm tra player hợp lệ. |
| Medium | ReplaceService, SetupShop | Validation, mutation và cập nhật world trộn nhau; có truy cập item trước khi kiểm tra tồn tại và biểu thức kiểm tra slot không đúng ý định. | Mỗi lần refactor chức năng phải test input sai và trạng thái thiếu; sửa lỗi kèm kiểm thử hồi quy trong đúng phạm vi đó. |
| Low | ClientNPCStore và các controller | Subscribe remote, tạo BindableEvent, nối UI và khởi tạo state lúc require. | Store giữ state; controller Start mới subscribe; Stop/Destroy dọn tài nguyên của mình. |

ProfileStore và Emitter2D là thư viện bên thứ ba. Người dùng đã xác nhận Emitter2D là thư viện thêm vào: giữ nguyên toàn bộ Emitter2D và ProfileStore, không refactor nội bộ hoặc sửa file của chúng.

## 4. Quy ước chung

### Vòng đời

1. `require`: khai báo hàm, type, constant; không kết nối remote/player/UI, không spawn loop hay model.
2. `Init(dependencies)`: nhận những dependency module thực sự dùng; kiểm tra cấu hình và lưu reference. Không bắt đầu xử lý gameplay.
3. `Start()`: nối sự kiện và khởi động công việc sau khi dependency đã Init. Gọi Start lặp không tạo thêm loop/connection.
4. `Stop()`: tháo connection, dừng task/tween và giải phóng state/model thuộc module. Phải an toàn khi gọi lặp. Cho phép Start lại khi subsystem hỗ trợ.

Bootstrap server và client có danh sách wiring tường minh. Thứ tự cuối cùng là: nạp module → Init tất cả dependency cần thiết theo thứ tự → Start service nền → bật xử lý player/client. Player flow là data ready → nhận Base → restore nội dung → snapshot client ready. Quy trình ready/snapshot sẽ được chốt trong đợt data/client, không thêm delay để che race.

Module nhận dependency qua table nhỏ, có tên cụ thể; không truyền cả container dịch vụ để module tự tìm. Tầng dữ liệu không gọi trực tiếp UI/world. Logic thuần không gọi DataStore, RemoteEvent hoặc tìm Instance trong Workspace.

### Mức độ trừu tượng

- Ưu tiên hàm và module table. Chỉ dùng object/metatable khi có nhiều thực thể độc lập cần state riêng, như NPC actor.
- Không thêm framework service, service locator, global event bus, container DI, Promise library hoặc inheritance chỉ để refactor.
- Dùng callback hoặc RBXScriptSignal/BindableEvent khi có nhu cầu thật. Cleanup ban đầu bằng reference/list connection/task nhỏ tại owner.
- Dùng type ở public API và record quan trọng. Tên biến diễn tả rõ dữ liệu; comment giải thích quyết định thay vì diễn lại từng dòng.
- Không format lại file không liên quan. Mỗi commit chỉ chứa chức năng đã được duyệt, kiểm thử và ghi chú tương ứng.

### Chuyển tiếp

Chuyển từng service, không gọi Start hàng loạt cho module cũ còn auto-start. Trong thời gian chuyển tiếp, ghi rõ owner của từng phần; loại bỏ adapter cũ khi không còn caller. Trước mỗi lần cập nhật Studio phải đọc lại source, đối chiếu với local để không ghi đè chỉnh sửa mới của người dùng.

## 5. Thứ tự dự kiến — duyệt riêng từng đợt

| Đợt | Chức năng | Kết quả chính |
| --- | --- | --- |
| 1 | Thu nhập online/offline | Calculator thuần, IncomeService Init/Start/Stop, một scheduler duy nhất; giữ công thức và payload. |
| 2 | Data/session và bootstrap player | Session owner, readiness và thứ tự restore rõ; giảm vai trò DataInit độc lập, không đổi schema hay sửa ProfileStore. |
| 3 | NPC và loại bỏ pooling | Factory Clone/Destroy; spawn, actor di chuyển, hire và employee model có ranh giới rõ; xoá PoolManager khi hết caller, kể cả trong Base. |
| 4 | Base, floor, slot và MoneyPad | Ownership riêng, tái sử dụng đường restore/placement, cleanup theo player; sửa vòng đời touch và release Base. |
| 5 | Inventory server và placement | Mutation/validation nhất quán; slot key thống nhất; giữ hợp đồng remote và trạng thái equip. |
| 6 | Shop và nâng cấp | Tách giá/điều kiện/transaction/world update vừa đủ; lifecycle và remote validation tường minh. |
| 7 | Client inventory | Store/replication, controller, view/cards/detail, sorting/search và prompt placement tách trách nhiệm; thống nhất Init/Start/Stop. |
| 8 | Client visual, collision, admin và bootstrap cuối | Cleanup tiền/UI/animation/tween; các subsystem còn lại có owner; kiểm tra luồng xuyên suốt và xoá adapter không còn dùng. |

Sau mỗi đợt sẽ cập nhật kế hoạch theo code thực tế và trình phạm vi đợt tiếp theo. Số lượng file mới chỉ quyết định khi trách nhiệm và caller đã rõ.

## 6. Đề nghị duyệt đợt 1: hệ thống thu nhập

### File và trách nhiệm

- Sửa `src/ServerScriptService/Services/EconomyService/IncomeService.luau`: giữ API nhận yêu cầu tính offline; nhận dependency qua Init; Start một scheduler và connection cleanup; Stop giải phóng tài nguyên; tách state timer khỏi phép tính.
- Thêm `IncomeCalculator.luau` trong cùng thư mục: chỉ tính chu kỳ, hệ số setup, tiền và thời gian dư. Không giữ player, không FireClient, không tạo task.
- Sửa `src/ServerScriptService/DataInit.legacy.luau` ở phạm vi tích hợp income: bỏ Start lặp trong InitializeData. Trong đợt này DataInit tạm là owner duy nhất, gọi Init/Start trước các callback player và có shutdown cleanup. Không chuyển Start sang Script Server chạy song song rồi để lại race với yêu cầu tính offline. Đợt 2 mới gom owner vào bootstrap thống nhất.
- Thêm kiểm thử economy trong `tests/` và hướng dẫn chạy qua MCP/Studio, dùng module/test fixture tách khỏi profile thật.
- Không sửa MoneyPad, NPC, inventory, schema hoặc giá trị cân bằng ở đợt 1. Không thêm framework lifecycle chung cho một service.

### Hành vi cần giữ

- Tick hiện tại 0,5 giây; offline cap 28.800 giây; tiền sinh vào UncollectedCash.
- Hệ số setup, Power, Cooldown và quy tắc làm tròn online/offline hiện tại.
- Remote EmployeeMoneyBar và UpdateMoneyPad giữ tên/payload để client cũ tiếp tục chạy.
- Dữ liệu chưa sẵn sàng hoặc slot/record không hợp lệ được bỏ qua có chủ đích. Cooldown không hữu hạn hoặc không dương cần được xử lý thống nhất, không chia cho 0.
- Thay đổi thuật toán catch-up theo đồng hồ thực hoặc quy tắc cân bằng sẽ trình riêng nếu cần, không lẫn vào refactor vòng đời.

### Tiêu chí nghiệm thu

1. Require và Init không tạo loop/connection gameplay; Start lặp không nhân đôi scheduler.
2. Một, hai và bốn player giả lập đều nhận đúng thu nhập mỗi người; player mới không tăng tốc thu nhập của player khác.
3. Offline: first join, thời gian ngắn, vượt cap, slot không có employee/setup, dữ liệu thiếu, cooldown sai và rounding.
4. Online: nhiều chu kỳ, thời gian dư, thay employee/setup và player rời; payload gửi client đúng slot và số tiền.
5. Stop dừng cập nhật và tháo connection; Stop lặp an toàn; restart không giữ timer/connection cũ ngoài hợp đồng.
6. Test fixture/fake profile không ghi vào Live hoặc Test DataStore thật. Chỉ Playtest tích hợp khi bộ fixture và cách cô lập đã sẵn sàng; báo riêng phần chưa xác nhận runtime.
7. Local/Studio diff đúng phạm vi; script biên dịch; không còn caller tạo loop theo mỗi player.

### Tự đánh giá thiết kế

- **Cleanliness:** một module tính thuần và một module điều phối, một owner khởi động, không thêm tầng quản lý chung.
- **Maintainability:** đọc Calculator để hiểu công thức; đọc Service để hiểu khi nào tính và gửi kết quả; dependency đặt tên trực tiếp để test không cần dựng toàn bộ game.
- **Scalability:** một scheduler cho server; timer theo player/employee được dọn đúng vòng đời. Chưa cam kết mức cải thiện FPS khi chưa đo trong cùng tình huống.

## 7. Git, GitHub và kiểm chứng mỗi đợt

1. Chỉ bắt đầu code sau khi người dùng duyệt rõ đợt tương ứng. Quy tắc src/GEMINI.md cũng yêu cầu kế hoạch và xác nhận bằng tin nhắn.
2. Khi đợt 1 được duyệt, tạo nhánh làm việc `refactor/service-lifecycle` từ HEAD `c625609` hiện tại, giữ nguyên 6 commit inventory đang có. Không reset về main hoặc force-push.
3. Mỗi chức năng hoàn tất có diff review, kiểm thử đúng phạm vi và ghi nhận kết quả; sau đó commit riêng theo Conventional Commits.
4. Commit đầu dự kiến: `refactor(economy): make income lifecycle explicit`. Nội dung commit mô tả lỗi vòng đời, hành vi giữ nguyên và kiểm thử. Kế hoạch này đi cùng commit đầu sau khi được duyệt.
5. Push branch và thiết lập upstream ở lần đầu; các đợt sau commit/push lên cùng branch theo từng chức năng. Báo SHA, link commit GitHub, file chính, kết quả kiểm thử và giới hạn còn lại trước khi xin duyệt đợt kế tiếp.
6. Không tự merge vào main. Nếu mở PR tổng hợp sau này, mô tả phải nói rõ 6 commit inventory có sẵn trong baseline; không trình chúng như thay đổi mới của đợt refactor.
7. Không commit fixture tạm, dữ liệu player, credential hay source không thuộc phạm vi. Không xóa scene assets hoặc thay đổi DataStore ngoài phạm vi đã duyệt.

## 8. Trạng thái thực hiện

- [x] Quét 40 script, caller, require, loop và connection chính.
- [x] Đối chiếu source local với Studio và kiểm tra branch GitHub.
- [x] Viết quy ước, lộ trình, phạm vi đợt 1 và tiêu chí nghiệm thu.
- [x] Người dùng duyệt đợt 1; yêu cầu không đụng Emitter2D và kiểm thử đúng phần thay đổi.
- [x] Code, kiểm thử, cập nhật Studio và review diff đợt 1: 49/49 ca đạt trong Play/Server; 41 source local/Studio khớp; fixture đã dọn, trạng thái Script đã khôi phục.
- Đợt 1 đóng gói thành commit riêng trên `refactor/service-lifecycle`; SHA và xác nhận push được báo trong chat sau khi kiểm tra remote. Xem [báo cáo kiểm chứng](phase-1-verification.md).
- Đợt 2 (Data/session và bootstrap player) chưa triển khai, chờ người dùng duyệt riêng. Giữ schema và ProfileStore; gom trình tự load/restore và lifecycle vào owner rõ ràng.
