<div align="center">

# 🌿 RECOLLY

**Điều hòa lịch trình sinh hoạt cho sinh viên – cân bằng giữa học tập và nghỉ ngơi**

![Flutter](https://img.shields.io/badge/Mobile-Flutter-02569B?logo=flutter&logoColor=white) ![FastAPI](https://img.shields.io/badge/Backend-FastAPI-009688?logo=fastapi&logoColor=white) ![PostgreSQL](https://img.shields.io/badge/Database-PostgreSQL-4169E1?logo=postgresql&logoColor=white) ![Ollama](https://img.shields.io/badge/LLM-Qwen2.5%20(Ollama)-000000?logo=ollama&logoColor=white) ![License](https://img.shields.io/badge/License-MIT-green) ![Status](https://img.shields.io/badge/Status-In%20Development-orange)

</div>

---

## 📑 Mục lục

- [Chạy nhanh](#-chạy-nhanh)
- [Giới thiệu](#-giới-thiệu)
- [Vấn đề & mục tiêu](#-vấn-đề--mục-tiêu)
- [Tính năng chính](#-tính-năng-chính)
- [Ảnh màn hình](#-ảnh-màn-hình)
- [Công nghệ sử dụng](#-công-nghệ-sử-dụng)
- [Kiến trúc hệ thống](#-kiến-trúc-hệ-thống)
- [Lộ trình triển khai](#-lộ-trình-triển-khai)
- [Cài đặt chi tiết](#-cài-đặt-chi-tiết)
- [Cấu hình `server/.env`](#-cấu-hình-serverenv)
- [Theo dõi log & demo](#-theo-dõi-log--demo)
- [Gặp lỗi?](#-gặp-lỗi)
- [Test & đánh giá model](#-test--đánh-giá-model)
- [Thành viên nhóm](#-thành-viên-nhóm)
- [Giấy phép](#-giấy-phép)

---

## ⚡ Chạy nhanh

Cần Docker, Flutter và (cho tính năng AI) tài khoản Kaggle + một [Gemini API key](https://aistudio.google.com/apikey).

| Bước | Việc | Lệnh / nơi làm |
|:-:|---|---|
| 1 | Lấy code | `git clone https://github.com/Znoywho/Recolly.git && cd Recolly` |
| 2 | Tạo `.env` ở thư mục gốc | `cp .env.example .env` rồi điền `POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_DB` |
| 3 | Tạo `server/.env` | Chép [mẫu bên dưới](#-cấu-hình-serverenv) |
| 4 | Bật server | `docker compose up --build` → API docs: http://localhost:8765/docs |
| 5 | Bật AI trên Kaggle (giọng nói, quote) | [Bật Kaggle](#bật-kaggle-giọng-nói--quote), dán 5 dòng vào `server/.env`, `docker compose up -d` |
| 6 | Chạy app | `cd client && flutter pub get && flutter run` |

| Tính năng AI | Chạy ở đâu | Cần |
|---|---|---|
| Giọng nói → todo | Kaggle: PhoWhisper + Qwen2.5 | bước 5 |
| Quote khích lệ | Kaggle: Qwen2.5 (tắt thì dùng câu có sẵn) | bước 5 |
| Quét ảnh thời khoá biểu | Google Gemini | `GEMINI_API_KEY` |

Chưa có Kaggle hay Gemini thì server vẫn chạy, chỉ các tính năng AI tương ứng không dùng được.

---

## 📖 Giới thiệu

**Recolly** là ứng dụng di động giúp sinh viên tự động xếp lịch học, ôn thi và thời gian nghỉ ngơi theo **nhịp sinh học cá nhân**.

Người dùng có thể chụp ảnh thời khóa biểu; Recolly trích xuất dữ liệu, ước tính mức tỉnh táo trong ngày, tự xếp giờ ôn thi – giờ nghỉ vào các khung giờ phù hợp và cho phép chọn lịch để đẩy lên Google Calendar.

**Đối tượng:** sinh viên học theo hệ tín chỉ.

---

## 🎯 Vấn đề & mục tiêu

### Vấn đề

- Học theo tín chỉ nên thời khóa biểu **thay đổi mỗi kỳ**; sinh viên thường phải **nhập thủ công** vào Google Calendar vì phần mềm của trường không đồng bộ được.
- Phải tự quản lý lịch sinh hoạt, lịch ôn thi và giờ ngủ.
- Khi lịch học dày, **giấc ngủ là thứ bị hy sinh đầu tiên** mà không có công cụ nào cảnh báo.

### Mục tiêu

1. Chụp ảnh thời khóa biểu → nhận lại lịch đã được chuẩn hóa.
2. Ước tính **nợ giấc ngủ** và **mức tỉnh táo** trong ngày bằng [mô hình hai quá trình điều hòa giấc ngủ của Borbély](https://www.chronobiology.ch/wp-content/uploads/2019/05/BorbélyJSR2016.pdf).
3. Tự xếp giờ ôn thi và giờ nghỉ vào khung giờ phù hợp, rồi đẩy lên Google Calendar.

---

## ✨ Tính năng chính

### 🗓️ Module 1: Lịch học, lịch cá nhân và Google Calendar
- Xem lịch tuần cùng các giờ vàng, giờ trũng và sự kiện; kéo thả để dời sự kiện.
- Sửa hoặc xóa một buổi của lịch lặp, hoặc áp dụng cho cả chuỗi / học kỳ.
- Đẩy thay đổi từ Recolly lên Google Calendar. Có thể tắt đồng bộ; sự kiện lưu trước khi kết nối được chọn riêng trước khi đẩy.
- Trước khi đẩy lịch cũ, Recolly kiểm tra giờ bận trên Google. Khối ôn/nghỉ do bộ xếp lịch tạo có thể được xếp lại; sự kiện cố định được đưa ra để người dùng chọn đẩy, dời hoặc bỏ qua.
- Google Calendar không đẩy nội dung sự kiện ngược vào Recolly. Recolly chỉ đọc giờ bận để xếp lịch và cảnh báo trùng.

### 😴 Module 2: Chronotype & nợ ngủ
- Từ giờ ngủ ngày học và ngày nghỉ, xếp người dùng vào 1 trong 3 nhóm: 🦁 Sư tử, 🐻 Gấu, 🐺 Sói. Các nhóm này chỉ giúp dễ hiển thị, không phải chẩn đoán.
- Tính nợ ngủ 7 ngày gần nhất: `max(0, tổng của (số giờ cần ngủ − số giờ ngủ thật))`.
- Ước lượng mức tỉnh táo trong ngày bằng **Two-Process Model of Sleep Regulation** (Process S – áp lực ngủ, Process C – nhịp sinh học) của Borbély để làm cơ sở xếp lịch. Hằng số lấy đúng bộ của Daan, Beersma & Borbély (1984) theo [Skeldon & Dijk (2025)](https://doi.org/10.1038/s44323-025-00039-z), Hình 1: χs = 4.2 h, χw = 18.2 h, H0+ = 0.67, H0− = 0.17, a = 0.12.
- Nguồn của từng công thức, hằng số và phần nào còn là giả định của nhóm (ví dụ `KSS = 7.5 − 9·A`): [`docs/sleep-model.md`](docs/sleep-model.md).

### 🔔 Module 3: Giao diện trực quan, nhắc nhở & động lực
- Home tóm tắt lịch hôm nay, giờ ngủ, việc cần làm và mức tỉnh táo; mascot chronotype kèm câu động viên.
- Theo dõi giấc ngủ và nợ ngủ; nhận nhắc giờ ngủ, deadline và sự kiện có giờ qua FCM khi đã cấu hình thiết bị.

### 📸 Module 4: Nhập thời khóa biểu & lời nhắc nhanh
- Quét ảnh thời khóa biểu bằng Gemini, xem lại kết quả rồi sửa hoặc lưu môn học.
- Nhập lời nhắc tiếng Việt bằng giọng nói (PhoWhisper + Qwen2.5); nếu dịch vụ nhận dạng đang tắt, bản ghi được giữ để thử lại.
- Tạo và quản lý todo có deadline hoặc khung giờ cố định.

## 📱 Ảnh màn hình

Ảnh dùng dữ liệu mẫu, chụp trên Android. Màn đăng ký riêng không có vì ứng dụng hiện đăng nhập bằng Google.

| Đăng nhập | Home | Biorhythm |
|---|---|---|
| <img src="docs/screenshots/02-login.png" width="180" alt="Đăng nhập"> | <img src="docs/screenshots/04-home.png" width="180" alt="Home"> | <img src="docs/screenshots/05-biorhythm.png" width="180" alt="Biorhythm"> |

| Lịch tuần | Lịch buổi tối | Chi tiết sự kiện |
|---|---|---|
| <img src="docs/screenshots/06-calendar.png" width="180" alt="Lịch tuần"> | <img src="docs/screenshots/07-calendar-evening.png" width="180" alt="Lịch buổi tối"> | <img src="docs/screenshots/08-event-detail.png" width="180" alt="Chi tiết sự kiện"> |

| Sửa sự kiện | Kéo để dời | Thêm lịch |
|---|---|---|
| <img src="docs/screenshots/09-event-edit.png" width="180" alt="Sửa sự kiện"> | <img src="docs/screenshots/10-drag.png" width="180" alt="Kéo để dời"> | <img src="docs/screenshots/11-add-sheet.png" width="180" alt="Thêm lịch"> |

| Thêm thủ công | Nhập bằng giọng nói | Quét thời khóa biểu |
|---|---|---|
| <img src="docs/screenshots/11-add-manual.png" width="180" alt="Thêm thủ công"> | <img src="docs/screenshots/12-voice-input.png" width="180" alt="Nhập bằng giọng nói"> | <img src="docs/screenshots/13-timetable-import.png" width="180" alt="Quét thời khóa biểu"> |

| Kết quả quét | Sửa môn học | Thêm môn học |
|---|---|---|
| <img src="docs/screenshots/15-timetable-result.png" width="180" alt="Kết quả quét"> | <img src="docs/screenshots/16-subject-edit.png" width="180" alt="Sửa môn học"> | <img src="docs/screenshots/17-subject-add.png" width="180" alt="Thêm môn học"> |

| Danh sách todo | Form todo | Thông báo |
|---|---|---|
| <img src="docs/screenshots/18-todo-list.png" width="180" alt="Danh sách todo"> | <img src="docs/screenshots/19-todo-form.png" width="180" alt="Form todo"> | <img src="docs/screenshots/20-notifications.png" width="180" alt="Thông báo"> |

| Ngủ | Ghi giấc ngủ | Cá nhân |
|---|---|---|
| <img src="docs/screenshots/21-sleep.png" width="180" alt="Ngủ"> | <img src="docs/screenshots/22-sleep-log.png" width="180" alt="Ghi giấc ngủ"> | <img src="docs/screenshots/24-personal.png" width="180" alt="Cá nhân"> |

| Chọn giao diện | Google Calendar | Xem trước khi đẩy lịch |
|---|---|---|
| <img src="docs/screenshots/25-theme-picker.png" width="180" alt="Chọn giao diện"> | <img src="docs/screenshots/26-google-calendar.png" width="180" alt="Google Calendar"> | <img src="docs/screenshots/27-calendar-push.png" width="180" alt="Xem trước khi đẩy lịch"> |

| Home · sáng | Home · tối | Lịch · tối |
|---|---|---|
| <img src="docs/screenshots/04-home.png" width="180" alt="Home sáng"> | <img src="docs/screenshots/04-home-dark.png" width="180" alt="Home tối"> | <img src="docs/screenshots/06-calendar-dark.png" width="180" alt="Lịch tối"> |

| Ngủ · tối | Cá nhân · tối | |
|---|---|---|
| <img src="docs/screenshots/21-sleep-dark.png" width="180" alt="Ngủ tối"> | <img src="docs/screenshots/24-personal-dark.png" width="180" alt="Cá nhân tối"> | |

---

## 🛠️ Công nghệ sử dụng

| Thành phần | Công nghệ |
|---|---|
| Mobile | Flutter |
| Backend | FastAPI (Python) |
| Cơ sở dữ liệu | PostgreSQL |
| Lịch | Google Calendar API (OAuth 2.0) |
| Xếp lịch tối ưu | OR-Tools CP-SAT |
| Đọc ảnh thời khoá biểu (OCR) | Google Gemini (`gemini-3.5-flash-lite`) qua REST API |
| Nhận diện giọng nói (ASR) | [PhoWhisper-medium](https://huggingface.co/vinai/PhoWhisper-medium) trên GPU Kaggle |
| LLM | Qwen2.5 chạy qua [Ollama](https://ollama.com) trên GPU Kaggle (giọng nói → todo, quote) |
| Thông báo đẩy | Firebase Cloud Messaging (HTTP v1) |
| Hạ tầng | Docker Compose, Redis (rate limit, chống gửi trùng), Cloudflare quick tunnel (AI trên Kaggle), ngrok (app kết nối server khi demo), [Dozzle](https://dozzle.dev) (xem log) |

PhoWhisper và Qwen2.5 chạy trên GPU Kaggle (notebook `server/notebooks/kaggle_ollama.ipynb`), server gọi qua tunnel Cloudflare; ảnh thời khóa biểu gửi tới Gemini. Máy chạy server không cần GPU hay `torch`.

---

## 🏗️ Kiến trúc hệ thống

```mermaid
flowchart LR
    subgraph APP["📱 Flutter App (Android)"]
        UI["Today · Sleep · Todo · Calendar"]
        IN["Ghi âm giọng nói / Chụp TKB"]
    end

    subgraph API["⚙️ FastAPI Backend /api/v1"]
        AUTH["Auth: Google Sign-In + JWT"]
        CRUD["TKB · Sự kiện · Todo · Nhật ký ngủ"]
        SLEEP["Two-Process Model S/C<br/>chronotype, nợ ngủ, độ tỉnh táo"]
        SCHED["Xếp lịch OR-Tools CP-SAT"]
        SYNC["Đẩy lịch app → Google"]
        JOB["Job hằng ngày: thử lại push lỗi"]
        VOICE["Giọng nói → bản nháp todo<br/>lưu ghi âm trước, luật thời gian"]
        WORKER["voice-worker: thử lại ghi âm<br/>khi Kaggle tắt"]
        REMIND["reminders: nhắc giờ ngủ, deadline"]
        OCR["OCR thời khóa biểu"]
        QUOTE["Quote khích lệ"]
    end

    DB[("🐘 PostgreSQL")]
    GCAL["📅 Google Calendar API"]
    KAGGLE["Kaggle GPU (qua tunnel)<br/>PhoWhisper-medium + Qwen2.5"]
    REDIS[("Redis")]
    FCM["Firebase Cloud Messaging"]
    GEM["Google Gemini"]
    BUSY["Google busy-time lookup"]

    UI -->|REST + JWT| AUTH
    UI -->|REST| CRUD
    IN -->|file âm thanh| VOICE
    IN -->|ảnh| OCR

    CRUD --> SLEEP
    SLEEP -->|đường tỉnh táo| SCHED
    CRUD -->|lịch học, deadline| SCHED
    SCHED -->|lịch đề xuất| SYNC
    SYNC -->|đẩy sự kiện| GCAL
    GCAL -->|chỉ đọc giờ bận| BUSY
    BUSY --> SCHED
    JOB --> SYNC

    VOICE -->|âm thanh, câu nói| KAGGLE
    WORKER --> KAGGLE
    WORKER -->|voice_ready| FCM
    REMIND --> FCM
    OCR -->|ảnh| GEM
    QUOTE --> KAGGLE

    API --> DB
    API --> REDIS
```

Hợp đồng API nằm ở [`docs/openapi.yaml`](docs/openapi.yaml); tài liệu tóm tắt ở [`docs/api-v1.md`](docs/api-v1.md).

Chi tiết từng pipeline:
- 🎙️ Giọng nói → todo: [`docs/voice-pipeline.md`](docs/voice-pipeline.md)
- 📷 Ảnh thời khoá biểu → môn học (OCR): [`docs/ocr-pipeline.md`](docs/ocr-pipeline.md)
- 😴 Mô hình giấc ngủ — công thức, hằng số, nguồn và mức độ kiểm chứng: [`docs/sleep-model.md`](docs/sleep-model.md)
- 📅 Đồng bộ Google Calendar: [`docs/google-calendar-sync.md`](docs/google-calendar-sync.md)

---

## 🗺️ Lộ trình triển khai

Tình trạng dưới đây được đối chiếu với code và hợp đồng API ngày 2026-12-04.

### Đã có

| Tính năng | Backend |
|---|---|
| Chronotype, nhịp sinh học, giờ vàng/trũng và nợ ngủ | `/chronotype/assess`, `/biorhythm`, `/sleep-debt` |
| Nhật ký ngủ và hồ sơ sức khỏe | `/sleep-logs`, `/health-profile` |
| Xếp giờ ôn/nghỉ bằng CP-SAT, xét thời khóa biểu, deadline và giờ bận Google; xếp lại khối scheduler khi cần ([`server/docs/scheduler.md`](server/docs/scheduler.md)) | `/schedule/generate`, `/schedule/apply` |
| Sự kiện, lịch lặp, todo và cảnh báo giờ trùng; todo chỉ thành event khi có giờ bắt đầu/kết thúc cố định | `/events`, `/todos` |
| Đồng bộ một chiều app → Google; G9 kiểm tra giờ bận và chọn sự kiện cũ trước khi đẩy; tự thử lại lỗi hằng ngày | `/calendar/status`, `/calendar/settings`, `/calendar/sync`, `/calendar/sync/check` |
| OCR thời khóa biểu bằng Gemini, nhập giọng nói thành todo nháp, quote và nhắc nhở | `/ocr/*`, `/voice/*`, `/quotes/random`, reminders service |
| App Flutter: Home, Calendar, Biorhythm, Sleep, Todo, nhập thời khóa biểu, thông báo, Personal và Google Calendar | `client/lib/features/` |

### Còn theo dõi

- Hoàn thiện đăng ký token FCM và xử lý luồng mở app khi đăng ký thông báo lỗi (R40, issue #73).
- Xác nhận cấp scope `calendar.app.created` trong luồng OAuth để tạo lịch Recolly riêng; nếu scope này chưa được cấp, Google Calendar đích có thể là `primary`.

---

## 🚀 Cài đặt chi tiết

### Yêu cầu

- Flutter SDK có Dart `^3.13.5`
- Python `>= 3.14`
- Docker, dùng để chạy PostgreSQL 18
- Tài khoản Google Cloud (bật Calendar API, tạo OAuth 2.0 Client ID), chỉ cần cho đăng nhập và Calendar

### 1. Clone dự án

```bash
git clone https://github.com/Znoywho/Recolly.git
cd Recolly
```

### 2. Chạy bằng Docker (nhanh nhất)

```bash
cp .env.example .env            # điền POSTGRES_USER, POSTGRES_PASSWORD, POSTGRES_DB
# tạo server/.env theo mục "Cấu hình server/.env"
docker compose up --build       # PostgreSQL ở cổng 5433, Redis ở 127.0.0.1:6380, API ở cổng 8765
```

| Service | Việc |
|---|---|
| `db`, `redis` | PostgreSQL 18, Redis 7 |
| `server` | API FastAPI, cổng 8765 |
| `reminders` | Nhắc giờ ngủ / deadline / 15 phút trước khối học, chạy mỗi 5 phút (`python -m app.jobs.send_reminders --loop`) |
| `calendar-maintenance` | Mỗi ngày: thử lại event `pending` / `error` cho người dùng đã bật đồng bộ (`python -m app.jobs.calendar_maintenance --loop`) |
| `voice-worker` | Thử lại các ghi âm lưu lúc Kaggle tắt (mỗi phút), xoá ghi âm sau 7 ngày (`python -m app.jobs.process_voice --loop`) |
| `logs` | Dozzle, xem log mọi container: http://localhost:8888 (chỉ máy này) |
| `tunnel` | Tunnel Cloudflare tùy chọn tới API để demo/debug; không tham gia đồng bộ Google Calendar (`docker compose --profile tunnel up`) |

Ghi âm nằm trong volume `voice-audio` (không mất khi `docker compose down`; `down -v` thì mất cả DB).

Không có key FCM thì nó chỉ ghi log. Muốn push thật tới điện thoại, tạo `docker-compose.override.yml`
(đã gitignore, chỉ nằm trên máy bạn; không commit key):

```yaml
services:
  reminders:
    environment:
      FCM_SERVICE_ACCOUNT_FILE: /run/secrets/fcm.json
    volumes:
      - ~/secrets/recolly-fcm.json:/run/secrets/fcm.json:ro
```

Muốn chạy backend trực tiếp trên máy để dev thì làm bước 3 và 4.

### 3. Chỉ chạy database

```bash
cp .env.example .env            # điền POSTGRES_USER, POSTGRES_PASSWORD, POSTGRES_DB
docker compose up -d db         # PostgreSQL ở cổng 5433 trên máy
```

### 4. Chạy Backend

```bash
cd server
python -m venv venv
source venv/bin/activate        # Windows: venv\Scripts\activate
pip install -r requirements-dev.txt
```

Tạo `server/.env` theo mục [Cấu hình](#-cấu-hình-serverenv) bên dưới.

```bash
python -c "from cryptography.fernet import Fernet; print(Fernet.generate_key().decode())"
uvicorn app.main:app --reload --port 8765
```

API docs: `http://localhost:8765/docs`.

### 5. Chạy Mobile

```bash
cd client
flutter pub get
flutter run
```

---

## 🔧 Cấu hình `server/.env`

Không commit file này.

```bash
# Bắt buộc
POSTGRES_DATABASE_URL=postgresql+psycopg2://<user>:<password>@localhost:5433/<db>   # Docker tự ghi đè
JWT_SECRET=<chuỗi ngẫu nhiên, ít nhất 32 ký tự>
TOKEN_ENCRYPTION_KEY=<lệnh tạo ở bên dưới>
GOOGLE_CLIENT_ID=<OAuth client ID>
GOOGLE_CLIENT_SECRET=<OAuth client secret>

# Quét ảnh thời khoá biểu (OCR_PROVIDER mặc định là gemini)
GEMINI_API_KEY=<key từ https://aistudio.google.com/apikey>
# GEMINI_MODEL=gemini-3.5-flash-lite

# Giọng nói + quote: 5 dòng do notebook Kaggle in ra mỗi lần chạy
OLLAMA_BASE_URL=https://<...>.trycloudflare.com
OLLAMA_MODEL=qwen2.5:14b
ASR_BASE_URL=https://<...>.trycloudflare.com
ASR_TOKEN=<token của session Kaggle>
PHOWHISPER_MODEL=vinai/PhoWhisper-medium
VOICE_LLM_MODEL=qwen2.5:14b     # máy yếu: qwen2.5:7b và VOICE_REPAIR_TRANSCRIPT=0

```

Tạo `TOKEN_ENCRYPTION_KEY`:

```bash
python -c "from cryptography.fernet import Fernet; print(Fernet.generate_key().decode())"
```

> ⚠️ **Riêng tư với Gemini:** ở bản miễn phí, Google có thể dùng và cho người đọc dữ liệu gửi lên, và [điều khoản](https://aistudio.google.com/docs/terms) yêu cầu không gửi thông tin cá nhân. Demo bằng ảnh thử hoặc ảnh đã che tên, mã sinh viên; có người dùng thật thì phải bật thanh toán.

---

## 🔎 Theo dõi log & demo

### Kết nối app với server qua ngrok

Server chạy trên máy cá nhân nên app (emulator hoặc điện thoại) vào qua một domain ngrok cố định. Mặc định mọi thứ đều tắt.

1. `docker compose up -d`, chờ khoảng 30 giây, rồi kiểm tra `curl localhost:8765/api/v1/health` trả `status: ok, db: ok, redis: ok`.
2. Mở tunnel (port **8765**): `ngrok http 8765 --url=https://<domain-của-bạn>.ngrok-free.dev`. Giữ terminal này mở suốt buổi demo.
3. Kiểm tra tunnel: `curl -H "ngrok-skip-browser-warning: true" https://<domain-của-bạn>.ngrok-free.dev/api/v1/health`.
4. Chạy app (`-d` nhận device ID, xem bằng `flutter devices`):

```bash
cd client && flutter run -d emulator-5554 \
  --dart-define=USE_MOCK_API=false \
  --dart-define=API_BASE_URL=https://<domain-của-bạn>.ngrok-free.dev/api/v1 \
  --dart-define=GOOGLE_SERVER_CLIENT_ID=<web-client-id>.apps.googleusercontent.com
```

`GOOGLE_SERVER_CLIENT_ID` phải trùng Web client ID mà server dùng. Thiếu nó thì app báo "Đăng nhập Google lỗi" và server không thấy request `POST /auth/google`.

| Triệu chứng | Cách xử lý |
|---|---|
| ngrok `502` / lỗi `8012` | Docker hoặc server chưa lên: bật compose, chờ ~30 giây |
| `curl: (56) Connection reset` ngay sau compose up | Server đang khởi động, thử lại sau |
| ngrok lỗi `6024` (trang cảnh báo gói free) | Thêm header `ngrok-skip-browser-warning: true` |

Chỉ tunnel port 8765, **không** tunnel Dozzle (8888). Đừng bật "Protect it" của ngrok vì nó chặn app hoặc xung đột với header `Authorization: Bearer`; API đã có JWT và giới hạn tần suất. Authtoken ngrok và client secret không ghi vào README hay commit.

### Bật Kaggle (giọng nói + quote)

1. Mở `server/notebooks/kaggle_ollama.ipynb` trên Kaggle, chọn **GPU T4 x2**, bật **Internet**, rồi *Run All*.
2. Cell tunnel in ra 5 dòng (`OLLAMA_BASE_URL`, `OLLAMA_MODEL`, `ASR_BASE_URL`, `ASR_TOKEN`, `PHOWHISPER_MODEL`): dán vào `server/.env`, rồi `docker compose up -d` (tạo lại container để đọc `.env` mới).
3. Kiểm tra: `curl $ASR_BASE_URL/health` trả `{"status": "ok", ...}`.

URL và token đổi mỗi session. Không dán chúng lên chat/issue/PR và không commit notebook còn output. Demo xong thì tắt session Kaggle.

### Xem log bằng Dozzle

Mở http://localhost:8888 và chọn container:

| Container | Thấy gì |
|---|---|
| `recolly-server-container` | Mỗi request một dòng (`POST /api/v1/schedule/generate 200 812ms user:<id>`), đăng nhập, xếp lịch, đồng bộ Google, `Ollama … ok` / `ASR via … ok` |
| `recolly-voice-worker-container` | `Voice run: {...}` mỗi phút |
| `recolly-reminders-container` | `Push sent …`, `Reminders run: {...}` |
| `recolly-tunnel-container` | URL tunnel tới API (nếu bật profile `tunnel`) |

Vàng = WARNING (lỗi 4xx, Kaggle không tới được), đỏ = ERROR (lỗi 5xx). Server không ghi nội dung câu nói, chỉ ghi độ dài.
Chạy server bằng `uvicorn` (không Docker) thì log hiện ở terminal.

---

## 🆘 Gặp lỗi?

| Triệu chứng | Cách xử lý |
|---|---|
| Quét ảnh: `503 OCR_UNAVAILABLE` | Chưa có `GEMINI_API_KEY`. Sửa `.env`, `docker compose up -d` |
| Quét ảnh: job `OCR_MODEL_ERROR` | Xem log server: sai key hoặc hết hạn mức (`429`, bản miễn phí 15 lượt/phút) |
| Server không khởi động: `OCR_PROVIDER=... is not supported` | Giá trị chỉ nhận `gemini` hoặc `vintern` |
| Đổi `.env` mà không thấy tác dụng | `docker compose up -d` (không dùng `restart`) |
| Kaggle: `Speech server crashed` | Chạy `!tail -n 30 /kaggle/working/asr_server.log` ở cell mới để xem nguyên nhân |
| Kaggle: `nvidia-smi: not found` | Chưa chọn GPU T4 x2 trong *Session options* |
| Giọng nói trả `202`, chưa có kết quả | Kaggle đang tắt; ghi âm đã được lưu và `voice-worker` thử lại mỗi phút |
| App kẹt ở màn hình mở đầu sau đăng nhập | Kiểm tra đăng ký thiết bị FCM (R40, issue #73); cần xử lý lỗi đăng ký để app đi tiếp |
| Thay đổi từ nhiều PR phụ thuộc nhau | Merge theo thứ tự: PR nền trước, rồi mới đến PR dựa trên nó |

---

## 🧪 Test & đánh giá model

Test (trong `server/`, cách bật database test xem [`server/README.md`](server/README.md)):

```bash
pytest
```

| Muốn đo | Lệnh (trong `server/`) |
|---|---|
| Sinh bộ ảnh thời khoá biểu giả | `python -m scripts.generate_timetables --zip` |
| Gemini đọc ảnh | `python -m scripts.gemini_ocr_eval` |
| So hai report OCR | `python -m scripts.ocr_eval <report> outputs/ocr_dataset/dev [report_2]` |
| So quote Ollama với Gemini | `python -m scripts.quote_eval`, chấm CSV, rồi thêm `--score` |
| Xem kết quả ASR, parser, quote dạng web | `python scripts/notebook_report.py` → `notebooks/report.html` |

`server/outputs/` chứa kết quả sinh ra, không commit. Notebook đo Vintern cũ: `notebooks/kaggle_ocr_eval.ipynb`.

---

## 👥 Thành viên nhóm

| STT | Họ và tên | MSSV |
|:-:|---|:-:|
| 1 | Nguyễn Vũ Hoàng | 052206004253 |
| 2 | Cao Lê Huy Hoàng | 077206010722 |
| 3 | Lê Thiên Hạo | 089206010393 |

- **Giảng viên hướng dẫn:** Trương Quang Tuấn
- **Trường:** Đại học Giao thông Vận tải Thành phố Hồ Chí Minh
- **Môn:** Lập trình thiết bị di động
- **MHP:** 012012103403

---

## 📄 Giấy phép

Dự án được phát hành theo giấy phép MIT.

<div align="center">

⭐ Nếu thấy dự án hữu ích, hãy cho nhóm một **Star** nhé! ⭐

</div>
