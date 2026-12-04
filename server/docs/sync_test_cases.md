# Checklist kiểm tra Google Calendar

Checklist thủ công cho luồng đồng bộ một chiều hiện tại. Đây là kịch bản để người kiểm tra chạy; tài liệu không khẳng định các bước đã được chạy.

Hợp đồng và giải thích hành vi: [`../../docs/openapi.yaml`](../../docs/openapi.yaml), [`calendar_sync.md`](calendar_sync.md).

## Chuẩn bị

1. Dùng môi trường thử nghiệm và một tài khoản Google dành riêng cho kiểm tra. Không chạy trên lịch cá nhân có dữ liệu cần giữ.
2. Bật API, PostgreSQL và `calendar-maintenance`; cấu hình OAuth Calendar và `TOKEN_ENCRYPTION_KEY`.
3. Có một sự kiện bận mẫu trong Google `primary` để kiểm tra giờ trùng. Dùng lịch thử nghiệm làm `calendar_id` đích nếu có thể.
4. Thử qua app hoặc `http://localhost:8765/docs`. Lấy access token bằng đăng nhập thử nghiệm; không ghi token, refresh token hay thông tin OAuth vào checklist.

## Các bước

| # | Thao tác | Kỳ vọng |
|---:|---|---|
| 1 | Trước khi kết nối Calendar, tạo một event local trong tương lai. Sau đó kết nối bằng G6 hoặc từ màn Google Calendar. | Event local còn nguyên và `sync_status = not_synced`; kết nối mới không tự đẩy event cũ. |
| 2 | Gọi G9 `POST /calendar/sync/check`. | Event chưa có trên Google trong 28 ngày tới xuất hiện để người dùng chọn. Event ngoài khoảng đó không nằm trong danh sách G9. |
| 3 | Tạo một khối scheduler trùng giờ bận mẫu và một event cố định trùng cùng giờ; gọi G9. | Khối scheduler được xếp lại, xuất hiện trong `rescheduled` và `events`. Event cố định có `clashes` nguồn Google để app yêu cầu lựa chọn. |
| 4 | Chọn một event không trùng và event cố định, gọi G2 `POST /calendar/sync` với `event_ids`. | Chỉ các ID đã chọn được đẩy. Các event thành công có Google ID/etag và trạng thái `synced`; event bỏ qua vẫn local. |
| 5 | Tạo event mới khi `sync_mode = push`, rồi sửa tiêu đề sau khi đã đẩy. | Tự đẩy sau commit; trên Google có một bản event với tiêu đề mới, không có bản trùng. |
| 6 | Tạo lịch lặp rồi sửa một thuộc tính không liên quan đến thời gian mà không truyền `occurrence_start` vào E4. | Cả chuỗi được sửa; các lần xuất hiện tiếp tục theo cùng quy tắc lặp. |
| 7 | Lấy `occurrence_start` từ E1, sửa giờ của riêng buổi đó qua E4. | Buổi được dời thành ngoại lệ riêng; các buổi còn lại không đổi và Google phản ánh ngoại lệ. |
| 8 | Xóa một buổi khác bằng E5 với query `occurrence_start`. | Chỉ buổi đó bị bỏ qua; các buổi khác trong chuỗi còn nguyên. |
| 9 | Tạo todo chỉ có `deadline_at`, rồi tạo todo có cả `start_at` và `end_at`. Hoàn tất hoặc xóa todo có giờ. | Todo chỉ có deadline không tạo Calendar event. Todo có khung giờ tạo một event; hoàn tất/xóa todo xóa event của todo, không xóa khối học scheduler liên quan. |
| 10 | Đặt G8 `sync_mode = off`, thử G2/G9; tạo hoặc sửa event. Sau đó bật lại `push` và chạy G2. | G2/G9 khi `off` trả `409 CALENDAR_SYNC_OFF`. Thay đổi trong lúc tắt được giữ và có thể đẩy sau khi bật lại. |
| 11 | Ngắt kết nối bằng G7 trên tài khoản/lịch thử nghiệm. | Sự kiện local vẫn còn và trở thành `not_synced`; Google Calendar do app tạo (nếu có) được dọn theo hành vi G7. Lịch đích người dùng chọn không bị xóa. |

## Ghi nhận kết quả

Ghi môi trường, phiên bản commit, tài khoản thử nghiệm đã ẩn danh, thời điểm chạy và kết quả từng bước. Khi báo lỗi, đính kèm request/response đã loại bỏ token, log liên quan và ID event giả lập. Không đưa dữ liệu lịch cá nhân hoặc bí mật OAuth vào issue/PR.

Các trường `pulled` và `conflicts` trong response G2 hiện luôn bằng `0`; G3/G4/G5 không còn là endpoint hoạt động. Xem [`calendar_sync.md`](calendar_sync.md) để biết hành vi và giới hạn hiện tại.
