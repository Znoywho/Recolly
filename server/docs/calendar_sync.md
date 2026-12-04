# Luồng đồng bộ Google Calendar (R30, R31, R45)

> Owner: Backend, Member 1. Thiết kế 2026-11-28, cập nhật 2026-12-04 (sửa lỗi sửa/xoá-trong-lúc-đẩy, job thử lại, kết nối không cần `id_token`).
> Trang tương tác (sơ đồ, quy trình từng bước, lab): Recolly Sync Lab trên claude.ai (link trong note Obsidian ngày 04/12).

Code: `app/service/calendar_sync.py` (push/pull/merge), `calendar_autopush.py` (tự đẩy),
`schedule_guard.py` (trùng giờ), `app/api/calendar_api.py`, job `app/jobs/calendar_maintenance.py`,
`app/service/google/client.py` (gọi Google, thử lại khi bị giới hạn).

**Nguyên tắc**
1. PostgreSQL là nguồn chính. Google chỉ là nơi hiển thị và nơi người dùng có thể sửa.
2. Người dùng chọn chế độ sync. App không tự bật hai chiều thay người dùng.
3. Có hai loại "conflict" khác nhau và được xử lý riêng:
   - **Sửa trùng**: cùng một event bị sửa ở cả app lẫn Google.
   - **Trùng giờ**: hai lịch đè lên nhau.
4. Lịch cá nhân trên Google **không bị copy về DB**. App chỉ đọc *giờ bận* khi cần, để xếp lịch và cảnh báo.
5. Mọi lần ghi lên Google phải **làm lại được** (idempotent): mạng rớt rồi đẩy lại cũng không sinh bản trùng.

## 0. Bản đồ thành phần

```mermaid
flowchart LR
    APP["📱 App"] -->|E2/E4/D2/D4| API["API + Postgres<br/>event → pending"]
    API -->|after_commit| HOOK["calendar_autopush<br/>listener"]
    HOOK --> POOL["thread pool<br/>push_now"]
    POOL --> SYNC["sync()<br/>lock → push → pull → push"]
    APP -->|G2 Đồng bộ ngay| SYNC
    SYNC --> PUSH["_push / _push_event"]
    SYNC --> PULL["_pull"]
    PUSH -->|412| MERGE["_merge_or_conflict"]
    PULL --> MERGE
    PUSH --> G[("Google Calendar")]
    G -.->|thông báo| WH["G5 webhook<br/>pull_for"]
    WH --> PULL
    JOB["calendar-maintenance<br/>mỗi ngày"] --> SYNC
    JOB --> PULL
    G -.->|giờ bận| BUSY["google_busy → CP-SAT"]
    PULL --> GUARD["schedule_guard.make_room"]
```

| Thành phần | Code | Việc |
|---|---|---|
| Kết nối / ngắt | `save_connection` :107, `disconnect` :148, API G6/G7 | Lưu refresh token (mã hoá), chọn lịch đích, dọn dẹp khi ngắt |
| Đánh dấu thay đổi | `event_service.mark_changed`, `initial_sync_status`, `forget_google_copy` | Event mới hoặc vừa sửa thành `pending`; xoá thì ghi `calendar_deletions` |
| Tự đẩy | `calendar_autopush.py` | Sau commit, đẩy ở nền cho user có thay đổi |
| Một lượt sync | `sync` :613 | Khoá theo user, đẩy, kéo (two_way), đẩy lại phần đã merge |
| Đẩy | `_push`, `_push_event`, `_insert`, `_committed_fields` | Xoá, insert/patch, xử lý 409/412/404 |
| Kéo | `_pull`, `_apply_pulled`, `_pull_new_occurrence` | Lấy thay đổi theo `sync_token`, áp vào DB |
| Merge | `_merge_or_conflict` :451, `resolve_conflict` | Merge ba bên, `conflict_policy`, G3/G4 |
| Webhook | `channel_owner`, `pull_for`, `_renew_channel`, API G5 | Nhận thông báo Google, kéo ở nền |
| Job hằng ngày | `jobs/calendar_maintenance.py`, `daily_maintenance` | Thử lại push, gia hạn kênh, kéo dự phòng |
| Giờ bận | `google_busy` :715 | Đọc giờ bận lịch chính cho CP-SAT và cảnh báo trùng giờ |
| Gọi Google | `service/google/client.py` | HTTP, đổi code lấy token, cache access token, backoff |

## 1. Chế độ sync (`PATCH /calendar/settings {sync_mode}`)

| `sync_mode` | App → Google | Google → app | Webhook |
|---|---|---|---|
| `off` | – (thay đổi vẫn ở `pending`, bật lại thì đẩy hết) | – | tắt |
| `push` *(mặc định)* | tự động sau mỗi thay đổi | chỉ đọc giờ bận | tắt |
| `two_way` | tự động | kéo các sửa đổi trên lịch đích + đọc giờ bận | bật |

- `two_way_sync` (kiểu boolean) vẫn được nhận và vẫn trả về, nhưng đã **deprecated**: `true` tương ứng `two_way`, `false` tương ứng `push`.
- `POST /calendar/sync` khi đang ở `off` trả 409 `CALENDAR_SYNC_OFF`.
- Rời `off` thì đẩy ngay những gì đã đổi trong lúc tắt. Rời `two_way` thì xoá `sync_token` và đóng kênh webhook.

## 2. Lịch đích: lịch riêng "Recolly"

- Khi kết nối, nếu Google cấp scope `https://www.googleapis.com/auth/calendar.app.created`, server gọi `calendars.insert`
  để tạo lịch **"Recolly"** và ghi mọi thứ vào đó. Người dùng có thể ẩn hiện hoặc xoá cả lịch này,
  và lịch cá nhân không bị lẫn vào.
- Nếu chưa được cấp scope đó thì ghi vào `primary` như trước. **Hiện client chỉ xin `calendar.events`, nên đang ghi vào `primary`** (việc của Member 2).
- Ngắt kết nối thì **xoá lịch "Recolly"** (`calendars.delete`, scope đó cho phép), để kết nối lại không sinh ra lịch thứ hai.
  Lịch người dùng tự chọn (G8) thì Google không cho app xoá (403), nên luôn được giữ lại.
- Đổi lịch đích (G8): xoá các bản đã kéo từ lịch cũ, đặt mọi event về `pending` và đẩy lại toàn bộ sang lịch mới. Bản trên lịch cũ được giữ nguyên.
- Nguồn: Google Calendar API, trang *Choose Google Calendar API scopes* (developers.google.com/workspace/calendar/api/auth)
  và trang reference `calendars.insert` / `freebusy.query`. Trang không ghi ngày cập nhật; đọc ngày 2026-11-28.

## 3. Kết nối và ngắt kết nối

```mermaid
sequenceDiagram
    participant App
    participant API as G6 POST /calendar/connection
    participant G as Google OAuth
    App->>API: server_auth_code
    API->>G: exchange_code(require_identity=False)
    G-->>API: refresh_token, scopes (id_token có thể không có)
    API->>API: thiếu scope calendar → 403 GOOGLE_SCOPE_MISSING
    API->>API: không có refresh_token → 400 GOOGLE_CODE_INVALID
    API->>API: save_connection: mã hoá token, chọn lịch đích, event not_synced → pending
    API-->>App: CalendarStatus
    Note over API: after_commit → tự đẩy toàn bộ
```

- **Không bắt buộc `id_token`** (sửa 2026-12-04): màn sync chỉ xin scope calendar nên Google không trả `id_token`.
  Đăng nhập (A1) thì vẫn bắt buộc, vì cần biết người dùng là ai. Email lấy từ `id_token` nếu có, không thì giữ email cũ của user.
- Refresh token được mã hoá (Fernet, `TOKEN_ENCRYPTION_KEY`). Giải mã lỗi (đổi khoá) thì coi như bị thu hồi: người dùng phải kết nối lại.
- Kết nối lại khi đã có connection: chỉ thay refresh token, giữ chế độ, policy và lịch đích.
- **Ngắt (G7)**: dừng kênh webhook, xoá lịch "Recolly" (nếu app tạo), thu hồi token với Google, xoá conflict còn mở và
  `calendar_deletions`, đặt mọi event về `not_synced`, rồi xoá connection. Event trong app **không bị xoá**.

## 4. Trạng thái `sync_status` của một event

```mermaid
stateDiagram-v2
    [*] --> not_synced: tạo khi chưa kết nối
    [*] --> pending: tạo khi đã kết nối
    not_synced --> pending: kết nối Calendar
    pending --> synced: đẩy thành công
    pending --> pending: bị sửa trong lúc đang đẩy
    pending --> error: Google từ chối (4xx)
    error --> synced: thử lại thành công
    synced --> pending: mark_changed (sửa trong app)
    synced --> synced: kéo bản Google về
    pending --> conflict: cả hai cùng sửa một field, policy ask
    conflict --> synced: G4 keep_google
    conflict --> pending: G4 keep_local
    synced --> not_synced: ngắt kết nối
    pending --> not_synced: ngắt kết nối
```

`pending` và `error` là hai trạng thái "cần đẩy" (`TO_PUSH`). Ngoài ra, mỗi event còn lưu:
- `google_event_id`, `google_etag`: bản trên Google và phiên bản của nó.
- `synced_snapshot`: bản hai bên thống nhất ở lần sync gần nhất (base cho merge).

## 5. Một lượt `sync()`

```
sync(user, pull=True|False):
  1. connection off            → 409 CALENDAR_SYNC_OFF
  2. _lock: SELECT … FOR UPDATE trên calendar_connections   (mỗi user một sync một lúc)
  3. lấy access token (cache trong process, hết hạn thì đổi bằng refresh token)
  4. _push: xoá các dòng calendar_deletions, rồi đẩy mọi event pending/error (theo start_at)
  5. nếu pull và two_way và quá PULL_COOLDOWN (2 phút) từ lần kéo trước:
        _pull → _renew_channel → _push lần nữa (đẩy những gì merge vừa tạo ra)
  6. lỗi Google giữa chừng: commit phần đã lên Google rồi trả lỗi
     (không commit thì etag cũ còn trong DB, lần sau tưởng là conflict)
```

| Ai gọi | `pull` | Ghi chú |
|---|---|---|
| Tự đẩy sau commit (`push_now`) | `False` | Chạy ở nền, lỗi chỉ ghi log |
| G2 `POST /calendar/sync` (nút "Đồng bộ ngay") | `True` | Trả `SyncResult {pushed, pulled, failed, conflicts}` |
| Job hằng ngày | `False` | Thử lại push cho mọi user đang bật sync |
| Webhook / job (two_way) | – | Dùng `pull_for`: chỉ kéo, không có cooldown |

- Cooldown chỉ chặn **kéo**, không chặn đẩy. Lần kéo đầu tiên sau khi bật two_way (chưa có `sync_token`) không bao giờ bị chặn.
- Một lượt sync chỉ đẩy lại phần merge **một lần**, nên không thể lặp vô hạn.

## 6. Tự đẩy và đẩy (app → Google)

```mermaid
sequenceDiagram
    participant API as Request (tạo/sửa/xoá)
    participant S as SQLAlchemy Session
    participant P as calendar_autopush (thread pool)
    participant G as Google
    API->>S: flush: Event → pending / CalendarDeletion
    S->>S: after_flush: ghi user_id vào session.info
    API->>S: commit
    S->>P: after_commit: push_now(user_id)
    P->>G: sync(pull=False): xoá, insert/patch (If-Match khi two_way)
```

- Một chỗ duy nhất (event listener) nên mọi API tạo hoặc sửa event đều được đẩy, không phải nhớ gọi ở từng nơi.
- Rollback thì không đẩy gì. Phiên push tự đánh dấu `gcal_pushing`, nên chính nó không kích hoạt lần đẩy khác (không lặp).
- Nếu push lỗi, thay đổi vẫn ở `pending`/`error`. Nút "Đồng bộ ngay" (`POST /calendar/sync`) dùng để thử lại ngay; job `calendar-maintenance` cũng thử lại mỗi ngày cho mọi user đang bật sync.

### Chi tiết `_push_event`

| Tình huống | Server làm gì | Vì sao |
|---|---|---|
| Event chưa có trên Google | `insert` với `id = UUID local (hex)` | Đẩy lại cùng id thì Google trả 409 chứ không tạo bản thứ hai |
| Insert trả **409** | `get` bản đó: còn thì `patch`, đã bị huỷ thì insert với id mới | Lần trước đã lên Google nhưng mất phản hồi |
| Đã có trên Google | `patch`; ở two_way kèm `If-Match: etag` | Không ghi đè mù lên bản người dùng vừa sửa trên Google |
| Patch trả **412** | Lấy bản Google → `_merge_or_conflict` → đẩy lại **một lần** với etag mới | Google đã đổi từ lần sync trước |
| Patch trả **404/410** | Insert lại (Google tự chọn id) | Bản trên Google đã bị xoá |
| Google trả lỗi khác (4xx) | Event thành `error`, `failed += 1`, đẩy tiếp event khác | Một event hỏng không chặn cả lượt |
| Token bị thu hồi / Google không truy cập được | Dừng cả lượt, commit phần đã đẩy, trả 403/503 | Đẩy tiếp cũng sẽ lỗi |
| Đẩy xong | `_committed_fields`: đọc lại dòng (`FOR UPDATE`), so 7 field | Xem mục 13 |
| Event đã bị xoá trong lúc chờ | Xoá luôn bản vừa đẩy lên Google | Request xoá chưa biết `google_event_id` nên không ghi được `calendar_deletions` |

- Xoá: đọc từ `calendar_deletions` (vì dòng `events` đã mất). Xoá lỗi thì giữ dòng đó để lần sau thử lại.
- Map sang Google (`to_google`): `summary/description/location`, giờ theo múi giờ của user, `recurrence = RRULE`,
  `colorId` theo loại (lịch học 9, khối học 10, nghỉ 2, giờ ngủ 8), `extendedProperties.private.recolly_id`.
  Một buổi bị dời của chuỗi lặp không mang `recurrence`.

## 7. Kéo về (Google → app, chỉ two_way)

- `events.list` với `sync_token`: chỉ nhận những gì đổi từ lần trước. Lần đầu (hoặc token hết hạn, **410**) thì kéo lại 30 ngày gần nhất.
- Mỗi item tìm event local theo `google_event_id`, không có thì theo `recolly_id` trong `extendedProperties` (trừ buổi lẻ của chuỗi lặp).
- Buổi lẻ của chuỗi lặp được xử lý **sau cùng**, vì khi kéo lại từ đầu chuỗi của nó có thể đứng sau trong danh sách.

| Item kéo về | Event local | Kết quả |
|---|---|---|
| Mới, không huỷ | không có | Tạo event `source = google`, `kind = other` |
| Mới, đã huỷ | không có | Bỏ qua |
| Cùng etag với bản local | có | Bỏ qua (tiếng vọng từ lần đẩy của chính server) |
| Đã huỷ | đang `pending`/`error`, hoặc là lịch học | Chỉ quên bản Google; thay đổi local thắng, lịch học vẫn ở trong thời khoá biểu |
| Đã huỷ | còn lại | Xoá event local |
| Đổi | đang `conflict` | Cập nhật phía Google của conflict đang mở |
| Đổi | đang `pending`/`error` | `_merge_or_conflict` (mục 9) |
| Đổi | `synced` | Nhận bản Google; chuỗi lịch học thì môn học đổi theo |
| Buổi lẻ dời/huỷ của chuỗi | – | Ghi `event_exceptions`; buổi bị dời thành event riêng |

- Event được tạo hoặc bị dời giờ (còn trong tương lai) được đưa vào `schedule_guard.make_room` **một lần cho cả lượt kéo**.
  Khối học CP-SAT bị đè sẽ bị dời, và các khối đó thành `pending` để tự đẩy lại.

## 8. Webhook và job hằng ngày

**Webhook (G5 `POST /calendar/webhook`)**
- Chỉ mở kênh khi `two_way` và có `WEBHOOK_BASE_URL` (URL public: ngrok, hoặc `docker compose --profile tunnel up`).
- Google không gửi nội dung, chỉ báo "có thay đổi". Server kiểm `X-Goog-Channel-ID` + `X-Goog-Resource-ID` khớp connection,
  và `X-Goog-Channel-Token` = HMAC-SHA256 của channel id (so bằng `hmac.compare_digest`). Sai thì bỏ qua.
- Luôn trả 200 ngay. Với `resource_state` là `exists`/`not_exists` thì `pull_for` chạy trong background task.
- Kênh sống khoảng 7 ngày. Còn dưới 1 ngày thì mở kênh mới trước, rồi mới dừng kênh cũ (không có khoảng trống).

**Job `calendar-maintenance`** (Compose service, `--loop`, mỗi ngày một lần)
1. Với mọi user có `sync_mode ≠ off`: `sync(pull=False)` để đẩy lại event còn `pending`/`error` (thêm 2026-12-04).
2. Với user two_way: gia hạn kênh sắp hết hạn; không còn kênh sống thì kéo dự phòng.
3. Mỗi user một transaction riêng: một user lỗi (ví dụ token bị thu hồi) không chặn user khác.
   Kết quả ghi log dạng `{"push_only": n, "channel_ok": n, "pulled": n, "failed": n}`.

## 9. Sửa trùng: merge ba bên + chính sách

Mỗi event lưu `synced_snapshot`, là bản mà cả hai bên thống nhất ở lần sync gần nhất (base).
Khi event bị sửa ở cả hai phía (lúc pull, hoặc khi push bị Google trả 412):

```mermaid
flowchart TD
    A[local ≠ base?  Google ≠ base?] --> B{cùng một field?}
    B -->|không| M[gộp: lấy field Google đổi + field app đổi → đẩy bản gộp]
    B -->|có| P{conflict_policy}
    P -->|ask - mặc định| C[SyncConflict → app hỏi người dùng]
    P -->|google| G[lấy bản Google]
    P -->|local| L[giữ bản app, ghi đè Google]
    P -->|latest| T[bên sửa sau cùng thắng]
```

Các field được so sánh: title, description, location, start_at, end_at, all_day, rrule (giờ so theo UTC).
Ví dụ: app đổi tên, còn Google đổi phòng thì hai thay đổi được gộp lại, không phát sinh conflict.

- Không có base (event cũ chưa có `synced_snapshot`) thì đi thẳng vào policy.
- **Policy áp dụng cho cả event, không theo từng field.** Ví dụ: hai bên cùng đổi tên, app đổi thêm phòng, policy `google`
  → phòng app vừa đổi cũng mất. Đây là lựa chọn có chủ ý (đơn giản, dễ giải thích), nhưng cần ghi vào báo cáo.
- `latest` so `updated` của Google với `updated_at` của event local.
- `ask`: tạo `SyncConflict` (một conflict mở cho mỗi event), event thành `conflict`. Server **chưa gửi** push `sync_conflict`;
  app biết qua `conflict_count` của G1 và G3.
  G4 `keep_google` áp bản Google; `keep_local` nhận etag Google rồi đẩy bản app đè lên.
  Hiện client tự chọn "bên sửa sau thắng" (`conflict_auto_resolver.dart`), nên chế độ ask chưa đến được người dùng.

## 10. Trùng giờ

| Loại | Dời được? |
|---|---|
| Lịch học, event tự tạo, todo có giờ cố định, event từ Google, giờ bận trên Google | Cố định |
| Khối học/nghỉ do CP-SAT xếp (`source = scheduler`) | **Dời được** |

- Khi tạo hoặc sửa event/todo (E2, E4, D2, D4), và khi kéo về một event mới hoặc vừa bị dời trên Google:
  - Khối CP-SAT bị đè thì **bị xoá và được CP-SAT xếp lại** trong 14 ngày tới. Response trả về chúng trong `rescheduled`.
  - Các thứ cố định bị đè thì trả về trong `clashes`. App hỏi người dùng: giữ cả hai, dời, hay bỏ.
- Event lặp được kiểm tra trùng giờ trong 14 ngày tới. Event cả ngày không bao giờ tính là trùng.
- Giờ bận trên Google lấy bằng `events.list` (singleEvents) trên `primary`. Chỉ đọc giờ và tiêu đề, bỏ qua event
  của chính Recolly, bỏ qua event đánh dấu `transparent` (hiện là "rảnh"), và không lưu gì.
  Cách này chạy được với scope `calendar.events` hiện có (`freebusy.query` thì cần scope khác).
  Google lỗi thì coi như không có giờ bận (ghi log), không làm hỏng request.
- `POST /schedule/generate` cũng tránh các giờ bận này.
- Một lần pull có nhiều event đè lên khối học thì chỉ chạy **một** lần CP-SAT cho tất cả (`schedule_guard.make_room`).

## 11. Todo nào thành event

| Todo | Event? |
|---|---|
| Không giờ, không deadline | Không |
| Có deadline (+ ước tính) | Không. CP-SAT tạo *khối học* trước deadline; nhắc deadline bằng thông báo (R39) |
| Có giờ cố định (`start_at`/`end_at`) | Có, 1 event (kind `other`, `todo_id`), có kiểm tra trùng giờ |

Đổi tên todo thì các khối học đổi tên theo. Todo xong hoặc bị xoá thì event giờ cố định của nó bị xoá, khối học vẫn giữ.

## 12. Hai chiều: các trường hợp đặc biệt

- Một buổi của chuỗi lặp bị dời hoặc huỷ trên Google: lưu vào `event_exceptions`, và chuỗi bỏ qua buổi đó.
  Buổi bị dời thành một event riêng.
- Cả chuỗi lịch học bị dời trên Google: Subject trong thời khoá biểu đổi theo (tên, phòng, thứ, giờ).
- Lịch học bị xoá trên Google: vẫn giữ trong thời khoá biểu, chỉ quên bản Google.

## 13. Đồng thời và khoá

| Khoá | Ở đâu | Bảo vệ gì |
|---|---|---|
| Dòng `calendar_connections` (`FOR UPDATE`) | `_lock`, đầu mỗi `sync` / `pull_for` | Hai lượt sync của cùng user (tự đẩy, nút đồng bộ, webhook) không chạy chồng |
| Dòng `events` (`FOR UPDATE`) | `_committed_fields`, sau khi Google trả lời | Bản sửa chen vào giữa lúc đang đẩy không bị mất |
| `flag_modified(sync_status)` | `event_service.mark_changed` | Request đã đọc `pending` từ trước vẫn ghi lại `pending` |

**Lỗi đã sửa ngày 2026-12-04 (sửa trong lúc đang đẩy).** Trước đây push đánh dấu `synced` sau khi Google trả lời,
đè lên `pending` của một request sửa vừa commit, và bản sửa không bao giờ lên Google. Có hai đường gây mất:
1. Request sửa commit trước, push ghi `synced` sau, đè lên.
2. Request sửa đọc event lúc còn `pending` và gán lại `pending`. SQLAlchemy thấy giá trị "không đổi" nên không ghi cột,
   và `synced` của push được giữ. Vì vậy chỉ khoá dòng thôi thì **không đủ**.

Bây giờ: Google trả lời xong thì push đọc lại dòng event. Nếu đã bị sửa: giữ `pending`, lấy bản vừa đẩy làm `synced_snapshot`
(để lần đẩy sau, kể cả khi Google sửa thêm, không báo conflict giả), và lượt đẩy kế tiếp sẽ gửi bản mới.
Event bị **xoá** trong lúc chờ thì dòng không còn: push xoá luôn bản vừa lên Google, vì request xoá chưa biết `google_event_id`.
Test: `test_an_edit_made_while_google_answers_is_pushed_next`, `test_an_edit_loaded_before_a_push_still_becomes_pending`,
`test_two_way_edit_while_patching_then_a_google_edit_merges_cleanly`,
`test_an_event_deleted_while_its_first_push_is_in_flight_leaves_nothing_on_google`.

**Cái giá:** push giữ khoá dòng event đến khi commit, nên request sửa cùng event phải chờ. Hiếm khi có deadlock (xem Giới hạn).

## 14. Lỗi và cách xử lý

**Gọi Google** (`service/google/client.py`)

| Google trả | Client làm gì |
|---|---|
| 429, 5xx, 403 `rateLimitExceeded`/`userRateLimitExceeded` | Thử lại với backoff (tổng tối đa khoảng 7 s), vẫn lỗi thì `GoogleUnavailable` |
| `invalid_grant` khi làm mới access token | `GoogleAuthRevoked` |
| 4xx khác | `GoogleError(status)`, không thử lại |

**Mã lỗi API** (ra app)

| HTTP / `error` | Khi nào |
|---|---|
| 409 `CALENDAR_NOT_CONNECTED` | Gọi G2/G8/G3 khi chưa kết nối |
| 409 `CALENDAR_SYNC_OFF` | G2 khi `sync_mode = off` |
| 400 `GOOGLE_CODE_INVALID` | Google từ chối code, hoặc không trả refresh token (thiếu `forceCodeForRefreshToken`) |
| 403 `GOOGLE_SCOPE_MISSING` | Thiếu scope calendar, hoặc token bị thu hồi / hết hạn: kết nối lại |
| 503 `GOOGLE_UNAVAILABLE` | Google không truy cập được, hoặc server chưa cấu hình OAuth |
| 409 `CONFLICT_ALREADY_RESOLVED` | G4 trên conflict đã giải |

Lỗi trong tự đẩy, webhook và job **không** ra app: chỉ ghi log, dữ liệu vẫn `pending` để thử lại.

## 15. Schema và API (báo cả team)

- DB: `calendar_connections.sync_mode`, `conflict_policy` (bỏ `two_way_sync`); `events.synced_snapshot`;
  bảng `event_exceptions`. Các thay đổi này được áp dụng tự động lúc server khởi động (`app/db/upgrade.py`, idempotent).
- API (chỉ **thêm**, không bỏ gì): `CalendarStatus.sync_mode/conflict_policy`; `CalendarSettingsUpdate.sync_mode/conflict_policy`;
  E2/E4 trả `EventSaved` (`clashes`, `rescheduled`); D2/D4 trả `TodoSaved`; `ScheduleBlock.focus/window`;
  D2 điền `difficulty` theo category khi app gửi null; PushPayload có thêm `type = event_start`
  (nhắc 15 phút trước khối học / todo có giờ). Đã có trong `docs/openapi.yaml` (draft.3).
- Bản sửa 2026-12-04 **không đổi** schema hay hợp đồng API.

## 16. Test

Tất cả chạy với `tests/fake_google.py` (Google giả, giữ lịch trong bộ nhớ, có etag, sync token, 409/412/404, kênh webhook).
Chạy: `TEST_DATABASE_URL=… pytest tests/test_calendar_api.py tests/test_google_client.py tests/test_schedule_guard.py`.

| Phần | Số hàm test | Ví dụ |
|---|---|---|
| Kết nối / ngắt | 7 | `test_reconnect_with_calendar_only_code`, `test_disconnect_deletes_only_the_calendar_the_app_created` |
| Tự đẩy | 1 | `test_changes_are_pushed_automatically_after_commit` |
| `sync()`, cooldown, chế độ | 3 | `test_sync_inside_cooldown_skips_pull_but_still_pushes`, `test_sync_modes` |
| Đẩy | 9 | `test_retry_after_a_lost_answer_does_not_duplicate`, `test_a_412_merge_is_pushed_in_the_same_sync`, 4 test sửa/xoá-trong-lúc-đẩy |
| Kéo | 4 | `test_two_way_pulls_one_moved_and_one_cancelled_class` |
| Merge / policy | 3 | `test_conflict_policy_decides_when_both_sides_changed_the_same_field` |
| Webhook | 1 | `test_webhook_triggers_a_pull` |
| Job hằng ngày | 4 | `test_daily_job_retries_pushes_that_failed` |
| Trùng giờ + giờ bận | 5 | `test_google_busy_times_are_reported_as_clashes`, `test_schedule_guard.py` |
| Google client | 5 | `test_rate_limit_is_retried_until_it_succeeds`, `test_sign_in_still_needs_the_id_token` |
| Todo → event | 1 | `test_only_a_todo_with_a_fixed_slot_becomes_an_event` |

Tổng 43 hàm test. Giới hạn: `FakeGoogle` do chính nhóm viết, nên nếu hiểu sai cách Google hoạt động thì bản giả cũng sai theo.
Kiểm với Google thật bằng kịch bản tay `docs/sync_test_cases.md` + `scripts/sync_lab.py`.

## 17. Đánh giá từng thành phần (2026-12-04)

| Thành phần | Làm tốt | Còn yếu | Trạng thái |
|---|---|---|---|
| Kết nối (G6) | Mã hoá token; lịch riêng nếu có scope; ngắt thì xoá lịch Recolly | Client chỉ xin `calendar.events` → ghi vào lịch chính | Đã sửa 04/12 (không cần `id_token`); chờ client |
| Tự đẩy | Một chỗ duy nhất, API trả lời ngay | Pool trong process, restart mất việc đang chờ (dữ liệu vẫn `pending`) | Tốt |
| `sync()` + lock + cooldown | Mỗi user một sync; bấm liên tục không gọi Google liên tục | – | Tốt |
| Đẩy | Idempotent (409 → patch), If-Match, 412 → merge | Mỗi event một request, gọi lần lượt; giữ khoá dòng đến khi commit | Đã sửa 04/12 |
| Kéo | `sync_token`, bỏ tiếng vọng, buổi lẻ của chuỗi | Kéo lại từ đầu chỉ lấy 30 ngày | Chưa kiểm với Google thật |
| Merge + policy | Khác field thì gộp, không làm phiền người dùng | Policy áp cho cả event; client bỏ qua chế độ ask | Chờ client |
| Webhook | HMAC, trả 200 ngay, kéo ở nền | Cần URL public; chưa chạy với Google thật | Chưa kiểm với Google thật |
| Job hằng ngày | Gia hạn kênh, kéo dự phòng, thử lại push | Push lỗi có thể chờ tới 24 giờ | Đã sửa 04/12 |
| Trùng giờ + giờ bận | Khối CP-SAT tự dời, giờ bận không lưu | Dời bằng tuỳ chọn mặc định; client chưa hiện `clashes` | Chờ client |
| Google client | Backoff cả cho 403 rate limit | – | Tốt |

## Xem khi chạy

```bash
docker compose logs -f server | grep -iE "GCal|Auto push|webhook|Push of event"
docker compose logs calendar-maintenance
```

| Dòng log | Nghĩa |
|---|---|
| `GCal sync user=… SyncResult(pushed=…, pulled=…, failed=…, conflicts=…)` | Một lượt `sync()` xong |
| `GCal webhook pull user=…` | Kéo sau thông báo webhook |
| `Auto push for user … failed: …` | Tự đẩy lỗi (Google, token, hoặc deadlock); dữ liệu vẫn `pending` |
| `Push of event … failed: …` | Một event bị Google từ chối → `error` |
| `Ignored Google notification for channel …` | Webhook sai token / kênh cũ |
| `Calendar maintenance run: {…}` | Kết quả job hằng ngày |

## Giới hạn đã biết

- Tự đẩy dùng thread pool trong tiến trình server. Server khởi động lại thì việc đang chờ mất, nhưng event vẫn `pending` cho lần sync sau (job hằng ngày hoặc nút đồng bộ).
- Push giữ khoá dòng event đến khi commit. Một request sửa cùng event phải chờ, và một request sửa nhiều event cùng lúc (ví dụ dời nhiều khối học) có thể bị Postgres huỷ vì deadlock. Worker ghi log và lần sync sau đẩy lại.
- Mỗi event một request HTTP, gọi lần lượt. Chưa dùng batch của Google; chỉ làm khi đo thấy chậm.
- Policy conflict áp dụng cho cả event, không theo từng field (mục 9).
- Giờ bận chỉ lấy tối đa 250 event mỗi lần đọc (không phân trang).
- Dời khối học dùng `ScheduleOptions` mặc định, không dùng tuỳ chọn mà người dùng chọn lúc xếp lịch.
- Đổi `UNTIL` của chuỗi trên Google không làm đổi `end_date` của môn học. Sửa event của todo trên Google không làm đổi todo.
- Todo đã có từ trước bản này mà chưa có `difficulty` thì scheduler dùng giá trị mặc định theo category (không ghi vào DB).
