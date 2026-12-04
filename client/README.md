# Recolly Flutter app

Ứng dụng Flutter cho Android. Cấu hình mặc định dùng dữ liệu mẫu, nên có thể mở và xem các màn hình mà không cần backend.

## Chạy bằng mock data

```bash
cd client
flutter pub get
flutter run
```

`USE_MOCK_API` mặc định là `true`. Các mock repositories nằm trong `lib/data/repositories/mock_repositories.dart`.

## Chạy với backend

Khởi động API theo hướng dẫn ở [README gốc](../README.md#-chạy-nhanh), rồi chạy app trên Android Emulator:

```bash
cd client
flutter run \
  --dart-define=USE_MOCK_API=false \
  --dart-define=API_BASE_URL=http://10.0.2.2:8765/api/v1 \
  --dart-define=GOOGLE_SERVER_CLIENT_ID=<web-oauth-client-id>.apps.googleusercontent.com
```

`10.0.2.2` là địa chỉ máy host nhìn từ Android Emulator. Nếu chạy trên điện thoại thật, thay bằng địa chỉ LAN của máy chạy API hoặc URL tunnel đang hoạt động. `GOOGLE_SERVER_CLIENT_ID` phải là Web OAuth client ID tương ứng với cấu hình backend để Google Sign-In trả server auth code.

`API_BASE_URL` mặc định là `http://10.0.2.2:8765/api/v1`; `USE_MOCK_API` và các giá trị build-time khác được khai báo trong [`lib/data/api/api_config.dart`](lib/data/api/api_config.dart).

## Ảnh màn hình

Ảnh chụp dữ liệu mẫu (sáng và tối) nằm ở [`../docs/screenshots/`](../docs/screenshots/) và được trình bày trong [README gốc](../README.md#-ảnh-màn-hình).
