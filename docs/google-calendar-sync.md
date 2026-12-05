# Google Calendar: nhóm cần biết gì

> Tóm tắt hành vi hiện hành, đối chiếu ngày 2026-12-04. Tài liệu kỹ thuật chi tiết ở [`../server/docs/calendar_sync.md`](../server/docs/calendar_sync.md); API chuẩn ở [`openapi.yaml`](openapi.yaml).

## Giải thích cho người dùng: lịch lên điện thoại thế nào?

Recolly **không ghi thẳng vào điện thoại**. Recolly gửi lịch lên tài khoản Google của bạn, rồi app Google Calendar trên điện thoại tự tải về. Mọi thứ đi một chiều: **Recolly → Google → điện thoại**.

```mermaid
sequenceDiagram
    autonumber
    actor Ban as 🙋 Bạn
    participant App as 📱 App Recolly
    participant Server as 🖥️ Server Recolly
    participant Google as ☁️ Google Calendar (tài khoản của bạn)
    participant Phone as 📅 App Google Calendar trên điện thoại

    Ban->>App: Kết nối Google (làm một lần)
    App->>Server: Gửi quyền truy cập lịch
    Note over Server: Từ giờ, lịch mới hoặc lịch sửa sẽ tự được gửi lên Google

    Ban->>App: Lưu lịch (quét ảnh, thêm, sửa, kéo, xoá)
    App->>Server: Lưu lịch
    Server-->>App: Đã lưu ✅ (app không phải đợi Google)
    Server->>Google: Gửi lịch lên (chạy ngầm, vài giây)
    Google-->>Server: Đã nhận

    Google->>Phone: Điện thoại tự đồng bộ (vài giây đến vài phút)
    Note over Phone: Lịch hiện ra 🎉 Kéo xuống để làm mới nếu chưa thấy

    alt Gửi lên Google bị lỗi (mất mạng, Google lỗi)
        Server->>Server: Giữ lại lịch, đánh dấu "chưa đẩy được"
        Server->>Google: Thử lại khi bạn bấm "Đồng bộ ngay", hoặc tự thử lại mỗi ngày
    end
```

### Khi nào lịch có trên điện thoại?

| Trường hợp | Lịch có lên điện thoại không? |
|---|---|
| Đã kết nối Google, bạn **lưu lịch mới** (quét ảnh, thêm tay, lịch học gợi ý) | ✅ Có, tự động. Thường dưới 1 phút |
| Bạn **sửa, kéo đổi giờ hoặc xoá** lịch trong Recolly | ✅ Có. Bản trên Google được sửa hoặc xoá theo |
| Lịch tạo **trước khi** kết nối Google | ❌ Không tự lên. Vào màn *Đẩy lịch lên Google*, chọn lịch muốn đẩy rồi bấm đẩy |
| Bạn **tắt đồng bộ** trong cài đặt | ⏸️ Tạm giữ lại. Bật lại thì tất cả được gửi lên |
| Gửi lên bị lỗi | 🔁 Bấm *Đồng bộ ngay* để thử lại, hoặc chờ server tự thử lại mỗi ngày |
| Bạn **sửa lịch ngay trên Google** | ⚠️ Recolly không nhận lại. Lần sau bạn sửa lịch đó trong Recolly, bản trên Google bị ghi đè |

### Đã lưu mà chưa thấy trên điện thoại? Kiểm tra theo thứ tự

1. **Xem đúng ngày chưa?** Lịch học bắt đầu từ *ngày bắt đầu* của môn và lặp lại hằng tuần. Ví dụ hôm nay thứ Bảy, môn học thứ Hai thì phải lật sang tuần sau mới thấy.
2. **Chờ một chút.** Đổi nhiều lịch cùng lúc (ví dụ quét lại và thay cả thời khoá biểu cũ) thì server phải xoá lịch cũ trước, có thể mất 30 giây trở lên. Sau đó kéo xuống trong app Google Calendar để làm mới.
3. **Đúng tài khoản Google chưa?** Điện thoại phải đăng nhập đúng tài khoản đã kết nối với Recolly.
4. **Lịch có đang hiện không?** Lịch được ghi vào lịch chính (`primary`) của tài khoản, trừ khi bạn chọn lịch khác trong cài đặt. Trong app Google Calendar, xem lịch đó có đang được tích chọn hiển thị không.
5. **Vẫn không có?** Trong Recolly, mở mục *Google Calendar*, kiểm tra vẫn đang kết nối và đồng bộ đang bật, rồi bấm *Đồng bộ ngay*.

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
