# TRBAO · Share Map (Web + Xcode GitHub Dylib)

## 1. Phần Web + Backend (`web/`)
- Giao diện đã được thiết kế lại theo `unslop` với thương hiệu **TRBAO · Share Map**.
- Chạy local hoặc deploy lên Render / Railway / VPS:
  ```bash
  cd web
  npm install
  npm start
  ```
- API:
  - `POST /api/sessions/:code/update` — iOS dylib gửi tọa độ tướng (`{ heroes: [{ x, y, team, name }] }`).
  - `GET /api/sessions/:code/snapshot` — Web kiểm tra mã 6 ký tự và lấy dữ liệu bản đồ.
  - `GET /m/:code` — Giao diện xem map trực tiếp.

## 2. Phần iOS Dylib build bằng Xcode trên GitHub (`ios-dylib/` + `.github/workflows/build.yml`)
1. Đẩy thư mục `trbao-share-map` lên GitHub repo của sếp.
2. Đổi `kShareMapBaseURL` trong `ios-dylib/TRBAOShareMap.mm` sang domain web thật của sếp.
3. Điền hàm đọc tọa độ tướng `il2cpp` của `UnityFramework` trong `collectHeroCoordinates()`.
4. Vào tab **Actions** trên GitHub -> chạy **Build iOS ShareMap Dylib (Xcode)** -> tải `TRBAOShareMap.dylib` và inject vào `kgvn` khi đóng gói IPA.
