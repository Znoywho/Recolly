# Google Calendar: nhóm cần biết gì

> Tóm tắt hành vi hiện hành, đối chiếu ngày 2026-12-04. Tài liệu kỹ thuật chi tiết ở [`../server/docs/calendar_sync.md`](../server/docs/calendar_sync.md); API chuẩn ở [`openapi.yaml`](openapi.yaml).

## Hành vi

- Recolly là nguồn chính và **chỉ đẩy app → Google**. Chỉnh sửa Google không được nhập vào app.
- Google được đọc để lấy giờ bận, dùng cho bộ xếp lịch và cảnh báo trùng.
- Sự kiện mới/sửa được tự đẩy sau khi lưu nếu `sync_mode = push`. `off` giữ các thay đổi lại để đẩy sau.
- Sự kiện có trước lúc kết nối không tự lên Google. App dùng G9 (`POST /calendar/sync/check`) để hiển thị lịch sắp tới và giờ trùng; người dùng chọn sự kiện, rồi G2 (`POST /calendar/sync`) đẩy các ID đã chọn.
- Khối học/nghỉ do CP-SAT tạo có thể được xếp lại khi trùng giờ Google. Sự kiện cố định cần người dùng chọn đẩy, dời hoặc bỏ qua.
- Lịch lặp hỗ trợ sửa/xóa một lần xuất hiện qua `occurrence_start`; bỏ trường này để sửa/xóa cả chuỗi.

## Lịch đích và giới hạn hiện tại

`calendar_id` mặc định là `primary` và có thể đổi sang lịch mà tài khoản có quyền ghi. Server có thể tạo lịch riêng “Recolly” khi Google cấp `calendar.app.created`; luồng OAuth hiện tại của app chỉ yêu cầu `calendar.events`, nên kiểm tra scope trước khi kỳ vọng lịch riêng.

Google Calendar không có luồng webhook, pull, merge conflict hoặc xử lý xung đột hai chiều đang hoạt động. `two_way_sync`, `conflict_count` và `pulled/conflicts` còn để tương thích và luôn false/0; `conflict_policy` có thể còn giá trị đã lưu nhưng không ảnh hưởng hành vi.

## Khi chỉnh tài liệu hoặc API

- Kiểm tra `docs/openapi.yaml` và [tóm tắt API v1](api-v1.md) cùng lúc.
- Tham khảo [server design](../server/docs/calendar_sync.md) cho trạng thái, G9, retry, event lặp và lỗi.
- Dùng [checklist thủ công](../server/docs/sync_test_cases.md) với tài khoản/lịch thử nghiệm; không đưa token OAuth hoặc lịch cá nhân vào PR.
- `calendar-maintenance` thử lại các event lỗi mỗi ngày.
