# Đợt 2 — cập nhật đã được duyệt ngày 2026-10-21

Người dùng xác nhận làm tiếp đợt 2, bỏ nhịp income 0,5 giây, dựng line dài trước cửa nhà khoảng 100 studs, đi qua về phía nhà thì nhận employee, có Tool thể hiện employee đang giữ. Mọi định nghĩa UI/thông báo/event/attribute/tag/object cần hiện sẵn trong Studio để chỉnh được.

## Phạm vi thực hiện

- Income thanh toán một giây hoàn chỉnh mỗi lần, giữ phần thời gian dư; frame dài gộp số giây hoàn chỉnh vào một lần trả, không spam event bù. Visual interval một giây.
- Dựng trong Edit Workspace.EmployeeCapture: BoundaryLine, HomeZone, ba employee mẫu, điểm spawn và ba trạm đặt gắn với từng nhà hiện có. Cửa nhà x khoảng -5,44; line x khoảng -105,44, dài theo Z. Server kiểm tra cắt đường biên đúng hướng và đúng phạm vi, không chỉ Touched.
- ReplicatedStorage.CapturePrototype: Configuration ValueObjects, Messages StringValues, Events RemoteEvents và Registry ObjectValues trỏ tới employee. Tạo sẵn StarterGui.CapturePrototypeHUD, StarterPack.CaptureNet và StarterPack.CarriedEmployee cùng Handle/constraint; timer GUI nằm sẵn trên đầu employee.
- Bắt bằng lưới hợp lệ ở khu ngoài, một phiên/player và một claim/employee. Cầm employee bằng Tool có sẵn; không tạo GUI, event, attribute, tag, Tool hoặc constraint bằng runtime Instance.new.
- Crossing vào HomeZone trước deadline nhận employee vào inventory session; trạm của nhà player đặt employee để sinh tiền; một trạm mua tốc độ thử. Player rời/chết/cất Tool thì huỷ phiên, hết giờ có knockback một lần. Model mẫu trả về spawn sau giao/thất bại.
- Prototype session độc lập, HUD ghi rõ tiền/inventory thử; không sửa save hay profile. Tái sử dụng IncomeService bằng instance closure đơn giản (Create), không tạo economy thứ hai. Lưới và employee riêng không đổi hệ thống hire/shop cũ.
- Ghi scene authored snapshot cùng source vào Git và ghi map đường dẫn để người dùng chỉnh trực tiếp. Không commit script builder vào runtime.

## Kiểm chứng và tự đánh giá

Kiểm thử cadence 1 giây, phần dư/frame dài và lifecycle nhiều instance income. Kiểm thử capture validation, tranh chấp, deadline, crossing, giao lặp, reset/rời/Stop, placement và speed transaction với adapter fake. Chạy integration Play/Server với asset thật, Play/Client cho Tool/GUI và kiểm tra authoring definitions tồn tại trước Play; không mở DataStore thật. Báo rõ multi-client/visual chưa xác nhận nếu công cụ không hỗ trợ.

Cleanliness: service phiên bắt, rule thuần, world adapter và session repository nhỏ; không framework/pool/event bus. Maintainability: mọi giá trị hiển thị/cấu hình sửa trong Explorer, code không dựng UI. Scalability: claim/state theo player/employee, một heartbeat deadline, một income instance riêng; cleanup rõ ràng. Prototype chỉ có ba employee, chưa cam kết tối ưu cho production.

Commits trên refactor/service-lifecycle: sửa nhịp income riêng, feature capture cùng authored scene riêng sau kiểm thử, báo cáo cập nhật cùng tính năng. Không merge main hoặc publish place.
