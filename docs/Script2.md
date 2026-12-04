# Kịch bản demo Recolly

Thời lượng gợi ý: 5–7 phút. Dùng tài khoản và dữ liệu thử nghiệm; không chiếu thông tin lịch cá nhân.

## 1. Mở đầu — Home

“Recolly giúp sinh viên sắp xếp lịch học, việc cần làm và thời gian nghỉ theo nhịp sinh học. Home tóm tắt lịch hôm nay, mức tỉnh táo, giấc ngủ và việc sắp tới.”

Chỉ vào thẻ nhịp sinh học/mascot và câu động viên. Nhấn mạnh đây là ước tính hỗ trợ lập kế hoạch, không phải chẩn đoán sức khỏe.

## 2. Nhịp sinh học và lịch tuần

Mở **Biorhythm**, chỉ đường tỉnh táo, giờ vàng và giờ trũng. Sang **Lịch** để xem các dải giờ này cùng lớp, deadline và sự kiện.

Kéo một khối học đến khung giờ mới. Chỉ vào chip thời gian xem trước khi thả, rồi mở chi tiết để cho thấy thời gian và ghi chú đã đổi. Với lịch lặp, sửa một buổi chỉ tác động lần đó; chọn cả chuỗi để sửa mọi lần.

## 3. Nhập lịch học và việc cần làm

Mở nút **+**. Có thể thêm lịch thủ công, nhập lời nhắc bằng giọng nói hoặc quét ảnh thời khóa biểu. Ở luồng quét, người dùng xem lại kết quả rồi sửa môn học trước khi lưu.

Mở danh sách todo và form tạo việc. Giải thích khác biệt: deadline nhắc việc cần hoàn thành; todo có giờ bắt đầu/kết thúc cố định mới xuất hiện như một sự kiện trên lịch.

## 4. Theo dõi giấc ngủ

Mở **Ngủ**, xem nhật ký và nợ ngủ. Thêm một giấc ngủ thủ công để minh họa dữ liệu người dùng nhập. Recolly dùng lịch sử để trình bày nhịp ngủ và mức tỉnh táo dự kiến.

## 5. Google Calendar: xem trước rồi chọn đẩy

Mở **Cá nhân → Google Calendar**. Giải thích luồng hiện tại là một chiều từ Recolly lên Google; app có thể đọc giờ bận để phát hiện trùng nhưng không nhập sự kiện Google về lịch Recolly.

Mở danh sách sự kiện chờ đẩy. Chỉ ra hai trường hợp:

- Khối ôn tập do bộ xếp lịch tạo bị giờ bận đè lên có thể được xếp lại.
- Lớp học hoặc sự kiện cố định bị trùng cần người dùng chọn đẩy, dời hoặc bỏ qua.

Chọn sự kiện muốn đưa lên Google. Các sự kiện đã có trước khi kết nối không tự đẩy; người dùng xem trước và chọn chúng tại bước này.

## 6. Kết thúc

“Recolly kết hợp nhịp sinh học, lịch học và việc cá nhân để giúp sinh viên chọn thời điểm học/nghỉ phù hợp. Người dùng vẫn quyết định sự kiện nào sẽ được đẩy và cách xử lý giờ trùng.”

### Chuẩn bị kỹ thuật

- Demo UI không cần backend: app mặc định dùng mock repositories. Ảnh chụp giao diện nằm trong thư mục [`screenshots/`](screenshots/).
- Demo với server: xem lệnh chạy app ở [`../client/README.md`](../client/README.md) và cấu hình backend ở [`../README.md`](../README.md).
- Nếu cần gọi Google thật, dùng tài khoản/lịch thử nghiệm và kiểm tra scope OAuth trước buổi demo. Không chiếu access token, refresh token hoặc thông tin tài khoản cá nhân.
