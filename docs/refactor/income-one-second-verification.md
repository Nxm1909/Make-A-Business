# Income: nhịp thanh toán một giây

Ngày: 2026-10-21. Người dùng yêu cầu bỏ nhịp 0,5 giây. Power vẫn là tiền/giây.

- Server chỉ thanh toán khi đủ một giây hoàn chỉnh; giữ thời gian dư. Frame 1,75 giây trả 1 giây, 0,25 giây tiếp trả thêm 1 giây. Frame dài gộp các giây hoàn chỉnh thành một lần gửi.
- Visual income dùng interval 1 giây, không đọc cooldown employee.
- IncomeService.Create() cung cấp state/connection độc lập cho owner prototype. API Init/Start/Stop mặc định của DataInit giữ nguyên; không tạo Instance hoặc framework mới.
- Kiểm thử liên quan: 17 calculator + 32 service + 3 visual + 3 bootstrap = **55/55 đạt** trong Studio Play/Server với fake session. Có case không trả tiền/không gửi visual ở 0,5 giây, giữ phần giây dư, Start/Stop và hai income instance độc lập.
- Luồng prototype Play/Client nhận các lần tăng tiền liên tiếp cách nhau 0,9826–1,0173 giây ở lần kiểm tra thực tế. Server frame/network gây dao động nhỏ; không còn thanh toán mỗi nửa giây.
- Không typecheck Luau tĩnh đầy đủ hoặc benchmark FPS. Không mở profile thật từ kiểm thử.
