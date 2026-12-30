# Ghi Chú Kinh Thánh

Ứng dụng Flutter cho Android và iOS. Người đọc có thể tô màu từng chữ và lưu nhiều ghi chú trên một chữ, cụm từ hoặc cả câu Kinh Thánh.

## Dùng thử

Lần đầu mở, ứng dụng hiển thị **Sáng thế 1** của bản **VIE1934**. Chạm **Bản dịch** để chuyển giữa VIE1934, OVCB và WEB. Cả ba bản đều đọc được trong chế độ máy bay. Khi cập nhật ứng dụng, lựa chọn bản dịch và chương đã lưu vẫn được ưu tiên.

Chạm tên sách để chọn chương, hoặc dùng hai mũi tên ở chân màn hình. Các câu trong cùng đoạn nối tiếp nhau, ví dụ **(1)** … **(2)** … Chữ tự xuống dòng theo chiều rộng và cỡ chữ. Nút **Aa** mở tùy chọn cỡ chữ, ngôn ngữ giao diện và thông tin bản quyền.

### Đọc Kinh Thánh trong một năm

Chạm **biểu tượng lịch** trên màn hình đọc. Kế hoạch theo danh mục VIE1934 gồm 66 sách, từ Sáng thế đến Khải huyền, với 3–4 chương mỗi ngày trong 365 ngày. Bạn có thể bắt đầu bất cứ lúc nào và đọc bằng bản dịch đang chọn.

Lần đầu mở giao diện lịch, ứng dụng lấy ngày hiện tại làm Ngày 1. Vuốt dải ngày rồi chạm một ô, hoặc dùng **Chọn ngày** để đến thẳng một ngày bất kỳ. Chạm **ngày cần đọc bù** để xem các ngày đã qua còn chương chưa đọc.

Chọn **Bắt đầu đọc** hoặc **Đọc tiếp** để mở chương đầu tiên chưa đọc của ngày đang chọn. Trong màn hình đọc, chạm **Đánh dấu đã đọc** để lưu chương và chuyển đến chương chưa đọc tiếp theo. Bạn cũng có thể đánh dấu hoặc bỏ đánh dấu từng chương ngay trên lịch. Ô ngày hiện dấu kiểm khi tất cả chương đã đọc. Tiến độ dùng chung giữa các bản dịch và được lưu ngoại tuyến trên thiết bị. Những ngày đã hoàn thành trên phiên bản cũ được giữ đầy đủ.

### Dàn trang VIE1934 · G2

Chọn **VIE1934**, chạm tên sách rồi nhập mã sách vào ô tìm kiếm. Cả 66 sách dùng bố cục riêng khi đọc ngoại tuyến. Các chương dưới đây giúp kiểm tra cách trình bày văn xuôi và thơ.

| Tìm sách | Chương | Chi tiết để kiểm tra |
| --- | ---: | --- |
| GEN | 1 | Câu 1 đứng riêng. Câu 2–5 nối tiếp trong cùng đoạn. Câu 6 mở đoạn mới. |
| GEN | 2 | Câu 1–3 liền đoạn. Câu 4 và 5 mở hai đoạn mới. |
| PSA | 1 | Câu 1 có ba dòng thơ. Thử nhấn giữ chữ “Chẳng” ở dòng thứ hai. |
| PSA | 2 | Có khoảng cách trước khổ mới ở câu 7 và 10. |
| PSA | 23 | Câu 2 xuống dòng trước “Dẫn tôi đến”. Câu 5 có bốn dòng thơ và chỉ một số câu. |
| JHN | 1 | Các tiêu đề nằm trước câu 1, 19 và 35. Chạm số câu để mở ghi chú như trước. |

G2 giữ nguyên ba chương đã duyệt ở G1. Các chương khác dùng mốc chuyển thể từ bản chép Kinh Thánh 1925 của Wikisource tiếng Việt. Vị trí ngắt dòng tự nhiên thay đổi theo màn hình. OVCB và WEB giữ bố cục riêng của từng bản. Xem [nguồn và giới hạn đối chiếu](docs/nguon-ban-dich.md#bố-cục-vie1934-g2) hoặc **Aa → Nguồn và bản quyền → VIE1934**.

### Kiểm toán văn bản VIE1934 · G3

Mở [danh sách đối chiếu G3](output/g3/vie1934.html) trong trình duyệt, chọn **Xem 43 mục ưu tiên 1** rồi so hai cột với liên kết **Ảnh in**. Dùng **Tải ý kiến duyệt** để lưu các lựa chọn ra tệp JSON. Tệp này chỉ ghi ý kiến. Công cụ chạy riêng, không sửa nội dung đã đóng gói, ghi chú hoặc vùng tô. Xem [phương pháp và cách kiểm tra lại](docs/nguon-ban-dich.md#kiểm-toán-văn-bản-g3).

### Tô màu và ghi chú

- Chạm **số câu** để xem toàn bộ ghi chú của câu. Các ghi chú được gom theo đúng đoạn chữ và xếp theo thứ tự xuất hiện trong câu. Nhóm **Cả câu** xuất hiện ở cuối nếu có ghi chú gắn với toàn câu. Chọn **Thêm ghi chú** để viết cho cả câu.
- Nhấn giữ một chữ và kéo để mở rộng vùng chọn trong cùng một câu. Bấm một màu để tô ngay và giữ bảng thao tác. Có thể đổi màu, chạm ngoài vùng chọn để đọc tiếp, hoặc bấm **Ghi chú** để mở danh sách và viết cho vùng chữ đó. Thoát trình soạn trước khi lưu sẽ bỏ bản nháp và giữ màu tô đã lưu.
- Màn hình **Ghi chú** hiển thị màu tô trên câu hoặc đoạn trích. Chấm màu cạnh tên cụm chữ trong danh sách phản ánh màu tô hiện tại trong phạm vi ghi chú.
- Dùng **B**, **I**, **U** để in đậm, in nghiêng hoặc gạch chân. Chọn văn bản có sẵn hoặc bật định dạng trước khi gõ. Nhấn **Lưu** để lưu cả nội dung và định dạng.
- Số câu được gạch dưới khi có ghi chú. Chạm chữ có gạch chấm để mở lại ghi chú của phần đó. Nút **Tất cả ghi chú** cạnh **Aa** mở danh sách trên mọi bản dịch. Chạm một ghi chú để đọc, sửa hoặc xóa.
- Mở ghi chú đã lưu và chạm **Chia sẻ ảnh**. Ảnh PNG chứa toàn bộ câu gốc, tham chiếu, bản dịch và nội dung ghi chú có định dạng. Sau khi xem trước, chạm **Chia sẻ ảnh** để chọn ứng dụng nhận trong bảng chia sẻ của thiết bị. Nếu đang sửa, hãy lưu và mở lại ghi chú trước khi chia sẻ. Ứng dụng tạo ảnh ngay trên thiết bị.
- Xóa ghi chú giữ nguyên màu tô. Nút xóa màu trong bảng màu chỉ tác động đến vùng chữ đang chọn.

Ứng dụng lưu vùng tô và ghi chú trên thiết bị. Dữ liệu có thể mất khi xóa ứng dụng, xóa dữ liệu hoặc đổi máy. Ứng dụng chưa hỗ trợ tài khoản hay đồng bộ.

## Chạy từ mã nguồn

Dự án dùng Flutter 3.41.2, Dart 3.11 và các phiên bản thư viện trong `pubspec.lock`. Cần Android SDK hoặc Xcode cùng runtime mô phỏng tương thích. Máy build cần mạng ở lần đầu tải dependencies. iOS dùng SQLite hệ thống. Android dùng SQLite đi kèm ứng dụng.

```sh
flutter pub get
flutter devices
flutter run -d <device-id>
```

Tạo APK cài thử Android bằng `flutter build apk --profile`. Tệp đầu ra là `build/app/outputs/flutter-apk/app-profile.apk`. Build cho iOS Simulator bằng `flutter build ios --simulator --debug`. Xem [hồ sơ App Store](docs/phat-hanh-app-store.md) để chuẩn bị bản phát hành iOS và cấu hình ký của chủ ứng dụng.

## Cấu trúc và dữ liệu

- `lib/scripture/` đọc danh mục và tải từng sách từ tài sản đi kèm ứng dụng. Tên sách, chương và nhãn câu lấy từ từng ấn bản.
- `assets/layout/vie1934/` lưu tiêu đề, ngắt đoạn và dòng thơ tách khỏi văn bản. Mỗi mốc gắn với một phiên bản văn bản cụ thể. Ứng dụng giải mã tệp bố cục theo sách, giữ một sách trong bộ nhớ đệm và kiểm tra lại các mốc khi mở chương.
- `lib/reader/` quản lý màn hình đọc, vùng chọn và cài đặt đọc. Bản dịch nội dung và ngôn ngữ giao diện là hai lựa chọn độc lập. Giao diện dùng ARB trong `lib/l10n/`.
- `lib/reading_plan/` chia chương theo ngày và lưu ngày bắt đầu cùng tiến độ từng chương trong `reading_plan.sqlite`.
- `lib/annotations/` dùng Drift và SQLite. Mỗi vùng tô thuộc một bản dịch, phiên bản văn bản, sách, chương và câu. Vị trí được lưu theo khoảng UTF-16 có hai đầu nằm ở ranh giới cụm ký tự. Giao dịch tô mới giữ các phần bên ngoài vùng chọn và gộp những đoạn cùng màu liền nhau.
- `lib/notes/` hiển thị danh sách và trình soạn ghi chú. Mỗi ghi chú lưu nội dung cùng các khoảng định dạng trong JSON phiên bản 1. Khi mở `annotations.sqlite` phiên bản 1, ứng dụng nâng lên phiên bản 2 bằng cách thêm bảng `verse_note` và chỉ mục trong một giao dịch. Các vùng tô cũ được giữ nguyên. Ghi chú dùng chung bản chụp câu với vùng tô và có thể xem lại từ **Tất cả ghi chú** khi ấn bản thay đổi.
- Khi thay gói bản dịch, vùng tô của phiên bản trước vẫn có bản chụp câu trong SQLite. Chọn **Aa → Vùng tô ở phiên bản trước** để xem lại, kể cả khi ấn bản hoặc sách đã được gỡ. Nếu chương vẫn có trong danh mục, màn hình đọc của chương cũng có lối mở bản chụp.
- Nguồn, quyền sử dụng và cách nhập lại các ấn bản được ghi ở [Nguồn bản dịch ngoại tuyến](docs/nguon-ban-dich.md). Khai báo ấn bản mặc định bằng `defaultEditionId` trong danh mục do công cụ nhập tạo.

## Kiểm thử

```sh
flutter analyze
flutter test
flutter test -d <device-id> integration_test/reader_flow_test.dart
```

Dùng máy mô phỏng dành riêng cho kiểm thử tích hợp, bắt đầu với dữ liệu ứng dụng trống. Bài thử bao gồm ba chương G1, Sáng thế 2 và Thi Thiên 1. Bài thử tô chữ “Dẫn” trong Thi Thiên 23 câu 2, đổi sách rồi quay lại và kiểm tra tô, xóa màu chữ “Chẳng” trong Thi Thiên 1 câu 1. Bài kiểm thử cũng tạo ghi chú trên chữ và cả câu, kiểm tra danh sách, chuyển sang WEB và OVCB, rồi mở lại để kiểm tra bản dịch, định dạng và vùng tô. Trên thiết bị thật, kiểm tra thêm bàn phím tiếng Việt, độ chính xác khi nhấn giữ, kéo qua dòng, cuộn chương và đọc ở cỡ chữ lớn.
