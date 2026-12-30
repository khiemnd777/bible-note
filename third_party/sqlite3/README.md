# SQLite cho Flutter 3.41.2

Thư mục này chứa mã nguồn, cấu hình phân tích và giấy phép MIT của sqlite3 3.5.2. Đây là phiên bản gói dùng để tạo bản iOS trước khi đổi sang SQLite hệ thống. [Gói sqlite3 3.5.2](https://pub.dev/packages/sqlite3/versions/3.5.2)

`pubspec.yaml` được tách khỏi workspace upstream. Build hook nhận thêm cấu hình `source` theo hệ điều hành. Ứng dụng chọn `/usr/lib/libsqlite3.dylib` trên iOS. Các nền tảng khác dùng lại thư viện mặc định và mã băm phát hành của 3.5.2. [Thay đổi upstream](https://github.com/simolus3/sqlite3.dart/commit/507aaaf1150059176a77e7e9562d3ff4eb901a11)

Gói chính thức 3.6.0 có cấu hình này nhưng yêu cầu `hooks ^2.2.0`. Phụ thuộc `record_use` của phiên bản hooks đó cần `meta ^1.19.0`, trong khi Flutter 3.41.2 ghim `meta 1.17.0`. Khi dự án chuyển sang một SDK tương thích với gói chính thức và đã kiểm tra lại hỗ trợ iOS, có thể gỡ override và thư mục này.
