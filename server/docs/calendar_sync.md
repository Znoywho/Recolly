# Đồng bộ Google Calendar

> Hành vi được đối chiếu với server và OpenAPI ngày 2026-12-04. Hợp đồng đầy đủ: [`../../docs/openapi.yaml`](../../docs/openapi.yaml).

## Nguyên tắc

- PostgreSQL là nguồn dữ liệu chính. Recolly **đẩy** sự kiện lên Google Calendar; không nhập các chỉnh sửa từ Google về app.
- Recolly đọc giờ bận trên Google để xếp lịch và phát hiện giờ trùng. Các sự kiện Google không được lưu thành sự kiện Recolly.
- Thay đổi được ghi vào DB trước. Khi chế độ `push` bật, server tự đẩy sau commit; lỗi được giữ lại để thử lại.
- Kết nối Google không tự đẩy các sự kiện đã tạo trước đó. App gọi G9 để người dùng xem và chọn những sự kiện sẽ đẩy.

```mermaid
flowchart LR
    APP[Flutter] -->|tạo/sửa/xóa| DB[(PostgreSQL)]
    DB -->|pending| PUSH[Đẩy sau commit]
    PUSH -->|insert/update/delete| GOOGLE[Google Calendar]
    DB -->|G9 kiểm tra trước khi đẩy| BUSY[Giờ bận Google]
    BUSY -->|trùng giờ| APP
    RETRY[calendar-maintenance mỗi ngày] -->|thử lại| PUSH
```

## Chế độ và lịch đích

`sync_mode` có hai giá trị:

| Giá trị | Hành vi |
|---|---|
| `off` | Tạm dừng đẩy. Thay đổi được giữ lại để đồng bộ sau khi bật lại. G2/G9 trả `409 CALENDAR_SYNC_OFF`. |
| `push` | Chế độ mặc định. App đẩy thay đổi lên Google; Google chỉ được đọc để lấy giờ bận. |

`two_way` không còn là giá trị hợp lệ. `two_way_sync` luôn `false`; `conflict_count` và `SyncResult.pulled/conflicts` luôn `0`. `conflict_policy` có thể còn giá trị đã lưu nhưng không điều khiển luồng đồng bộ.

Đích ghi là `calendar_id` trong G8, mặc định `primary`. Nếu Google cấp scope `calendar.app.created`, server có thể tạo lịch riêng “Recolly”; client hiện chỉ yêu cầu `calendar.events`, nên không nên giả định lịch riêng đã được tạo. G8 có thể đổi sang một lịch mà tài khoản có quyền ghi.

## Kết nối và chọn lịch cũ

G6 kết nối hoặc cấp lại quyền Calendar. Sự kiện được tạo sau khi kết nối sẽ tự đẩy nếu chế độ là `push`. Các sự kiện có từ trước vẫn là `not_synced`.

Trước khi đẩy các sự kiện đó, app gọi **G9 `POST /calendar/sync/check`**. G9 liệt kê sự kiện chưa có trên Google trong 28 ngày tới và kiểm tra trùng giờ:

- Khối học/nghỉ do CP-SAT tạo bị giờ bận đè lên được xếp lại. Các khối mới nằm trong `rescheduled` và danh sách `events`.
- Lớp học, sự kiện thủ công và todo có khung giờ cố định được trả kèm `clashes` để người dùng chọn đẩy, dời hoặc bỏ qua.
- Sự kiện Google có trạng thái “free” không được tính là giờ bận.

Sau khi người dùng chọn, app gọi **G2 `POST /calendar/sync`** với `event_ids`. G2 đẩy đúng các sự kiện đã chọn, kể cả `not_synced`. Nếu không truyền `event_ids`, G2 xử lý các mục đang chờ nói chung.

## Đẩy và thử lại

Tạo hoặc sửa sự kiện đặt `sync_status = pending`. Xóa sự kiện đã đẩy sẽ tạo mục xóa để gửi lên Google. Tự đẩy chạy sau commit; G2 dùng cho thao tác đồng bộ ngay và thử lại. `calendar-maintenance` chạy hàng ngày, thử lại các đẩy đang chờ hoặc lỗi cho tài khoản đã bật đồng bộ.

Server lưu `google_event_id` và `google_etag` để cập nhật cùng một bản Google và xử lý phiên bản. Tạo sự kiện dùng ID ổn định để lần thử lại sau lỗi mạng không tạo bản trùng.

Các trạng thái chính:

| Trạng thái | Ý nghĩa |
|---|---|
| `not_synced` | Chưa đưa lên Google; thường là sự kiện có trước khi kết nối. G9 dùng trạng thái này để hỏi người dùng. |
| `pending` | Cần đẩy hoặc đẩy lại. |
| `synced` | Bản local đã được đẩy thành công. |
| `error` | Google từ chối; lỗi được giữ để xem log hoặc thử lại. |

## Sửa lịch lặp

E1 trả mỗi lần xuất hiện của lịch lặp cùng `occurrence_start`.

- **Cả chuỗi / cả học kỳ:** E4 không có `occurrence_start`; E5 không có query `occurrence_start`.
- **Chỉ một buổi:** E4 nhận `occurrence_start` trong body; E5 nhận query `occurrence_start`. Giá trị phải khớp một lần xuất hiện chưa bị thay đổi.
- Khi sửa riêng một buổi, server lưu ngoại lệ cho chuỗi và tạo sự kiện độc lập cho buổi được dời. Khi xóa riêng một buổi, chuỗi bỏ qua buổi đó. Khi đẩy lên Google, ngoại lệ được biểu diễn bằng EXDATE và sự kiện độc lập nếu có giờ mới.

Todo chỉ thành sự kiện Calendar khi có cả `start_at` và `end_at`. Todo chỉ có `deadline_at` vẫn là lời nhắc/deadline; lịch học do CP-SAT xếp trước deadline là các event riêng.

## Google busy time và giờ trùng

Server đọc sự kiện trong `primary` để lấy giờ bận. Nó bỏ qua sự kiện Recolly và sự kiện Google đánh dấu “free”; nội dung không được nhập vào DB. Nếu Google không truy cập được, thao tác local vẫn tiếp tục và lỗi được ghi log.

Khi có giờ trùng, khối scheduler có thể được xếp lại bằng CP-SAT. Lịch học, sự kiện thủ công và todo có giờ cố định không tự dời; app hiển thị lựa chọn cho người dùng. Bộ xếp lịch cũng xét giờ bận Google.

## Chỉnh sửa đồng thời

Nếu event đổi trong lúc yêu cầu Google đang chạy, server đọc lại bản đã commit trước khi đánh dấu đồng bộ. Bản mới được giữ ở `pending` để lượt sau đẩy tiếp. Nếu event bị xóa trong lúc lần tạo đầu tiên đang chạy, server xóa bản vừa tạo trên Google. Cách này tránh đánh dấu nhầm dữ liệu mới thành `synced` hoặc bỏ sót lệnh xóa.

## Lỗi thường gặp

| Mã / trạng thái | Nguyên nhân và cách xử lý |
|---|---|
| `409 CALENDAR_NOT_CONNECTED` | Kết nối Google Calendar trước. |
| `409 CALENDAR_SYNC_OFF` | Bật `sync_mode = push` rồi gọi lại G2/G9. |
| `403 GOOGLE_SCOPE_MISSING` | Cấp lại quyền Calendar. |
| `503 GOOGLE_UNAVAILABLE` | Google hoặc cấu hình OAuth tạm thời không sẵn sàng; dữ liệu local vẫn được giữ. |
| `sync_status = error` | Xem log server. Job hằng ngày và thao tác G2 có thể thử lại. |

Lỗi trả về khi tự đẩy hoặc chạy job được ghi log; event chưa hoàn tất vẫn ở trạng thái cần xử lý. Không có webhook Calendar hoặc luồng pull/merge trong phiên bản hiện tại.

## Mã nguồn liên quan

- Luồng chính và G9: `server/app/service/calendar_sync.py`
- Endpoint: `server/app/api/calendar_api.py`
- Tự đẩy sau commit: `server/app/service/calendar_autopush.py`
- Job thử lại: `server/app/jobs/calendar_maintenance.py`
- Sửa/xóa một buổi: `server/app/api/event_api.py`
- Kịch bản kiểm tra thủ công: [`sync_test_cases.md`](sync_test_cases.md)
