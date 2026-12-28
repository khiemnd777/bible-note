# Nguồn bản dịch ngoại tuyến

Ứng dụng đóng gói ba ấn bản eBible. Công cụ nhập đọc VPL XML (mỗi phần tử là một câu do eBible xuất), lấy tên sách từ `BookNames.xml` và đối chiếu toàn bộ danh sách tham chiếu theo thứ tự với USFX của cùng ấn bản.

| Ấn bản | Nguồn và quyền sử dụng đã công bố | Sách có câu | Chương | Mục câu |
| --- | --- | ---: | ---: | ---: |
| Kinh Thánh (VIE1934), mặc định | Gói `vie1934`. eBible ghi tên *Vietnamese Bible 1923*, viết tắt *VIE* và công bố văn bản thuộc phạm vi công cộng. Tân Ước in lần đầu năm 1923 và Cựu Ước năm 1925. [Trang ấn bản](https://ebible.org/details.php?id=vie1934) | 66 | 1.189 | 31.102 |
| Biblica® Thiên Ban Kinh Thánh Hiện Đại™ | Gói `vieovcb`, CC BY-SA 4.0, kèm điều kiện về ghi nguồn và thương hiệu. [Trang ấn bản](https://ebible.org/Scriptures/details.php?id=vieovcb) · [Giấy phép CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) | 66 | 1.189 | 31.096 |
| World English Bible Classic | Gói `eng-web`, nhà xuất bản công bố văn bản thuộc phạm vi công cộng. World English Bible là thương hiệu của eBible.org. [Trang ấn bản](https://ebible.org/Scriptures/details.php?id=eng-web) | 81 | 1.402 | 38.058 |

Thông báo quyền sử dụng đầy đủ nằm trong trường `notice` của từng ấn bản trong `assets/scripture/manifest.json`. Công cụ trích phần thông báo từ chính gói VPL để ứng dụng hiển thị ngoại tuyến. Nguồn OVCB ghi năm 1982, 1987, 1994, 2005, 2015 cho Biblica, Inc. Gói văn bản OVCB được phân phối theo CC BY-SA 4.0.

## Văn bản, vị trí tô sáng và ghi chú

- Giữ nguyên chữ, dấu câu và khoảng trắng bên trong mỗi mục VPL. Chỉ bỏ khoảng trắng ở hai đầu. VPL là bản văn theo câu của nhà xuất bản, đã loại chú thích, ngắt đoạn và định dạng. Tiêu đề Thi Thiên được giữ khi nhà xuất bản đưa tiêu đề vào nội dung một câu.
- Dùng USFX để lấy nhãn câu đầu của các đoạn tiếp theo trong chương. Công cụ lưu các mốc này ở `paragraphs` trong danh mục sách. Gói USFX VIE1934 hiện có một đoạn nội dung mỗi chương. Mốc USFX trong danh mục chỉ phân đoạn ở ranh giới câu. G2 dùng tệp bố cục riêng cho mỗi sách VIE1934.
- Số câu, khoảng cách giữa các câu và dấu ngắt đoạn chỉ dùng khi hiển thị. Thay đổi dàn trang không làm đổi `revision`, vị trí tô màu hay vị trí ghi chú trong nội dung gốc.
- Mỗi sách có tệp riêng, dùng mã sách trong nguồn. VIE1934 dùng tên sách đầy đủ của nguồn, ví dụ **Sáng thế**. OVCB và WEB dùng tên ngắn.
- WEB Classic có 6 nhãn câu ghép, ví dụ `4MA 8:28-29`, và 29 mục có số nhưng không có thân câu trong VPL. Có 24 mục như vậy thuộc Sirach và 5 mục thuộc Tân Ước. Các mục này giữ đúng nhãn và chuỗi rỗng. Lời tựa `FRT` và bảng thuật ngữ `GLO` trong gói USFX là tài liệu phụ không có câu được đánh số.
- Mỗi `revision` là SHA-256 của mã sách và nội dung JSON các sách theo thứ tự. Nếu nội dung thay đổi, các vùng tô của bản cũ vẫn phải gắn với phiên bản đã lưu. Trước khi thay gói đang phát hành, cần kiểm tra luồng xem lại vùng tô cũ.
- Dữ liệu kiểm thử thao tác chọn có thể lấy ở Giăng 1:1 (OVCB, ba lần “Ngôi Lời”), Giăng 3:16 (OVCB, “yêu thương”), và câu ghép 4 Maccabees 8:28-29 (WEB).

## Bố cục VIE1934 G2

Bản văn đọc và vị trí ghi chú luôn lấy từ VPL VIE1934. Bộ nhập riêng tạo 66 tệp `assets/layout/vie1934/<book>.json`, bao phủ 1.189 chương và 31.102 câu. Ba chương G1 giữ nguyên các mốc đã duyệt. Phần còn lại dùng tiêu đề, đoạn văn và cách chia dòng thơ chuyển thể từ [Kinh Thánh Cựu Ước và Tân Ước 1925 trên Wikisource tiếng Việt](https://vi.wikisource.org/wiki/Kinh_Th%C3%A1nh_C%E1%BB%B1u_%C6%AF%E1%BB%9Bc_v%C3%A0_T%C3%A2n_%C6%AF%E1%BB%9Bc_1925). Có thể đối chiếu [ảnh quét trên Wikimedia Commons](https://commons.wikimedia.org/wiki/File:Kinh_Thanh_Cuu_Uoc_Va_Tan_Uoc_1925.pdf).

Ghi công các thành viên Wikisource tiếng Việt, gồm Tranminh360, Lcsnes, Baokhang48812002 và AdrikIvanov. Xem lịch sử từng trang từ [trang 13](https://vi.wikisource.org/wiki/Trang:Kinh_Thanh_Cuu_Uoc_Va_Tan_Uoc_1925.pdf/13) đến trang 1415. Phần bố cục chuyển thể được chia sẻ theo [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). Đã chọn tiêu đề, bỏ chú thích, điều chỉnh số câu và mốc ngắt theo VIE1934. Ghi nguồn có trong ứng dụng tại **Aa → Nguồn và bản quyền**. Quyền sử dụng bản văn từng ấn bản nêu riêng ở đầu tài liệu.

| Mốc trong gói G2 | Số lượng |
| --- | ---: |
| Tiêu đề | 2.047 |
| Đầu đoạn văn | 6.441 |
| Đầu dòng thơ | 11.497 |
| Khoảng trống giữa khổ thơ | 223 |

Trong các mốc đầu đoạn và đầu dòng, 6.575 mốc nằm giữa câu. Mỗi mốc này có điểm neo trong chính chuỗi VIE1934. Khoảng cách dòng và ngắt theo bề ngang màn hình do Flutter quyết định.

### Quy tắc đối chiếu và giới hạn

- Bộ nhập lấy 31.052 mốc đánh số từ bản chép. Tách đoạn theo dòng trắng và dấu `{{nop}}`, giữ từng dòng trong `<poem>`, nối dòng xuống do hết trang. Nếu có nhiều cấp tiêu đề tại một vị trí, ưu tiên tiêu đề trực tiếp của đoạn.
- Đối chiếu theo thứ tự đọc từng sách, tính cả câu ghép, câu bị tách và thay đổi ranh giới chương. Ví dụ Gióp 39 câu 1–2 của bản chép ứng với Gióp 38 câu 40 và 39 trong VIE1934. 14 câu Tân Ước không có mốc trong thân bản chép được giữ liền đoạn trong VIE1934. Danh sách nằm ở `INLINE_ONLY` trong `tool/import_layout.py`.
- Bộ nhập so sánh từ sau khi bỏ dấu để tìm mốc, rồi tính vị trí trên chuỗi gốc. Nếu tỷ lệ khớp dưới 60% hoặc điểm ngắt thiếu ngữ cảnh, bộ nhập dừng. Bốn ngoại lệ đã đối chiếu do lỗi mã hóa trong VPL gồm Sáng thế 40 câu 12 và 18, Ê-sai 55 câu 8 và Ma-thi-ơ 6 câu 10. G2 giữ nguyên các ký tự nguồn.
- Định dạng phiên bản 1 chỉ cho đặt tiêu đề và dòng trống trước số câu. Ba tiêu đề bắt đầu giữa câu ở 2 Các Vua 5 câu 19, 25 câu 21 và Công vụ 9 câu 19 chỉ giữ ngắt đoạn. Năm chỗ cách khổ giữa câu chỉ xuống dòng đơn. Hai chỗ xuống dòng trong Hê-bơ-rơ 10 câu 7 trùng dấu gạch nối của VIE1934, nên giữ liền để không mất chữ hoặc dấu.
- Bộ kiểm tra phát hiện sai phiên bản, thiếu chương và điểm neo sai. Chưa đối chiếu thủ công từng trang với ảnh quét. Nếu cần sửa riêng một chương, xác nhận mốc trên văn bản hiện hành trước khi cập nhật dữ liệu đầu vào của bộ nhập.

### Hai điểm cần duyệt về văn bản

Khi kiểm tra giao diện G2, nhóm ghi nhận chữ “Aáy” trong [Sáng thế 2 câu 1 và 4 trên eBible](https://ebible.org/vie1934/GEN02.htm) và chữ “vãi” ở cuối [Thi Thiên 2 câu 8 trên eBible](https://ebible.org/vie1934/PSA002.htm). Các chữ này có sẵn trong gói VPL. [Bản chép trang 649](https://vi.wikisource.org/wiki/Trang:Kinh_Thanh_Cuu_Uoc_Va_Tan_Uoc_1925.pdf/649) kết thúc câu 8 ở “của-cải.”. G2 giữ nguyên văn bản eBible. Nếu thay đổi văn bản, cần duyệt riêng phiên bản mới và đối chiếu vị trí ghi chú, vùng tô đã lưu.

## Bố cục mẫu G1

Ba tệp `tool/layout_overrides/{GEN,PSA,JHN}.json` được biên tập riêng để thử bố cục trên điện thoại. Văn bản câu lấy nguyên từ VIE1934. Tiêu đề mẫu được soạn riêng, đặt ngoài câu. G1 chưa xác nhận bố cục trùng khớp với một ấn bản giấy cụ thể.

| Chương | Mốc đã chọn | Nguồn đối chiếu |
| --- | --- | --- |
| Sáng thế 1 | Đầu đoạn ở câu 1, 2, 6, 9, 14, 20, 24, 26, 29. Câu 12 nằm trong đoạn 9–13. | [YouVersion](https://www.bible.com/vi/bible/193/GEN.1.VIE1925) và [bản chép trang đầu trên Wikisource](https://vi.wikisource.org/wiki/Trang:Kinh_Thanh_Cuu_Uoc_Va_Tan_Uoc_1925.pdf/13) |
| Thi Thiên 23 | Câu 1 mở đầu. Câu 2–6 lần lượt gồm 2, 2, 3, 4, 4 dòng thơ. | [YouVersion](https://www.bible.com/vi/bible/193/PSA.23.VIE1925) và [Wikisource](https://vi.wikisource.org/wiki/Thi_thi%C3%AAn/23) |
| Giăng 1 | Đầu đoạn ở câu 1, 6, 14, 19, 29, 35, 40, 43. | [YouVersion](https://www.bible.com/vi/bible/193/JHN.1.VIE1925) và [Wikisource](https://vi.wikisource.org/wiki/Gi%C4%83ng/1) |

Mỗi tệp phiên bản 1 khai báo `edition`, `revision`, `book` và `chapters`. Mỗi chương chứa các mốc theo thứ tự đọc, gắn với nhãn `verse`. Các loại mốc gồm `heading` (tiêu đề), `blank_line` (dòng trống), `paragraph` (đầu đoạn) và `poetry` (dòng thơ). Thuộc tính `indent` điều khiển độ thụt từ 0 đến 3 cấp.

Vị trí `offset` tính theo đơn vị UTF-16 từ đầu câu gốc, mặc định bằng 0. Mốc giữa câu phải nằm sau dấu cách và có cụm chữ `anchor` khớp tại vị trí đó. Ví dụ trong Thi Thiên 23 câu 2, “Dẫn tôi đến” bắt đầu tại 46. Màn hình thay khoảng trắng trước chữ này bằng ngắt dòng và khoảng thụt. Một vùng chọn vắt qua hai dòng vẫn lưu theo chuỗi gốc, gồm cả khoảng trắng.

Khi chương không có bố cục riêng, ứng dụng dùng mốc trong danh mục. Nếu dữ liệu bố cục không hợp lệ hoặc sai phiên bản, ứng dụng báo lỗi bố cục và dùng lại cách trình bày mặc định. `tool/import_scripture.py` chỉ xử lý `assets/scripture/`. Khi đổi nội dung cần đối chiếu lại các mốc trước khi cập nhật `revision` cho bố cục.

## Tái tạo và kiểm tra

Chạy các lệnh dưới đây từ thư mục gốc dự án với Python 3.9 trở lên. Sáu tệp ZIP chỉ dùng lúc chuẩn bị dữ liệu. Ứng dụng đọc tài sản được đóng gói trên thiết bị.

```sh
mkdir -p /tmp/bible-note-sources
for edition in vie1934 vieovcb eng-web; do
  for format in vpl usfx; do
    archive="${edition}_${format}.zip"
    curl --fail --location --output "/tmp/bible-note-sources/$archive" "https://ebible.org/Scriptures/$archive"
  done
done
python3 tool/import_scripture.py /tmp/bible-note-sources --check
```

Lệnh kiểm tra đối chiếu cả 214 tệp JSON với nguồn mà không ghi dữ liệu. Để tái tạo gói, chạy `python3 tool/import_scripture.py /tmp/bible-note-sources`. Công cụ kiểm tra mã băm của văn bản VPL, dữ liệu tên sách và thông báo quyền sử dụng trước khi tạo đầu ra. Nếu nguồn phát hành bản mới, công cụ dừng để nhóm rà soát thay đổi và quyết định cách bảo toàn vùng tô.

### Tái tạo bố cục VIE1934

Dùng [gói Wikisource ngày 01/12/2026](https://dumps.wikimedia.org/viwikisource/20261201/) với Python 3.9 trở lên. Gói này chỉ cần trong môi trường tạo dữ liệu. Ứng dụng không tải gói trên điện thoại.

```sh
mkdir -p /tmp/bible-note-sources
archive=viwikisource-20261201-pages-articles.xml.bz2
curl --fail --location --output "/tmp/bible-note-sources/$archive" "https://dumps.wikimedia.org/viwikisource/20261201/$archive"
python3 tool/test_import_layout.py
python3 tool/import_layout.py "/tmp/bible-note-sources/$archive" --check
flutter test --no-pub test/scripture/chapter_layout_corpus_test.dart
```

Bỏ `--check` để tạo lại các tệp bố cục. Công cụ khóa SHA-256 của gói Wikisource và toàn bộ nội dung VIE1934. Nếu gói ngày này không còn trên máy chủ, dùng bản lưu đúng mã băm. Khi đổi nguồn, cần rà soát đối chiếu và các ngoại lệ trước khi thay mã băm.

## Kiểm toán văn bản G3

[Mở danh sách duyệt ngoại tuyến](../output/g3/vie1934.html). Đây là kết quả kiểm tra gói VIE1934 có `revision` bằng `0f302f389ca3ff68c9cf80b3a4bd0015b6d1e63c8c56e8ba81b2cbc7998927ba`. Công cụ kiểm tra xem 66 tệp sách có khớp từng byte với đầu ra nhập từ VPL và USFX của eBible hay không. Không có chênh lệch ở bước nhập. Phần so chữ dùng bản chép 1925 trên Wikisource tiếng Việt, có ghi công và giấy phép ở [mục G2](#bố-cục-vie1934-g2).

### Đọc kết quả

- Đã kiểm tra 31.102 câu thuộc 1.189 chương. Có 75 câu cần ghép thành 35 nhóm để so với nguồn 1925. Tổng số đơn vị đối chiếu là 31.062. Mỗi nhãn câu xuất hiện đúng một lần. Đối với 14 câu nằm trong chú thích và hai câu có một phần nằm trong chú thích, công cụ trích phần liên quan để so.
- Có 7.749 đơn vị khác chữ sau khi bỏ qua cách viết hoa, khoảng trắng, dấu câu, gạch nối và các nhãn số câu phụ. Trong số này, 3.880 mục chỉ mang nhãn biến thể thường gặp. Ví dụ, “nhân” và “nhơn” có thể phản ánh quy ước từng ấn bản. Còn 223 mục chỉ khác về cấu trúc được giữ lại để truy vết. Tổng cộng danh sách có 7.972 mục.
- Bộ lọc có 2.239 mục mang dấu hiệu mã hóa, 275 mục ít chữ hơn và 174 mục nhiều chữ hơn bản chép. Các nhãn có thể cùng xuất hiện. Số chữ dựa trên cụm ký tự ngăn bằng dấu câu, gạch nối hoặc khoảng trắng. Chênh lệch chưa đủ để kết luận bên nào sai. Công cụ không kiểm tra toàn bộ dấu câu, cách viết hoa hay mọi lỗi giống nhau ở hai nguồn.
- Mức ưu tiên 1 gồm đoạn khác nhau từ ba đơn vị chữ, khác từ phủ định, ký tự lặp bất thường và các trường hợp chọn riêng trong `FOCUS`. Đã xem ảnh cho cả 43 mục ưu tiên cùng Sáng thế 2 câu 1, 4 và Gióp 29 câu 25. Dấu “Đã xem ảnh” chỉ xác nhận đã kiểm tra vị trí được ghi chú trong bản in 1925. Các mục còn lại là kết quả so sánh tự động.
- Khi xem trực tuyến, **Trang** dẫn đến trang bắt đầu trong bản chép và **Ảnh in** mở ảnh quét của trang đã kiểm tra. Dùng số trang PDF, không dùng số trang in ở chân trang. Đối chiếu [I Các Vua 11 câu 2 trên eBible](https://ebible.org/vie1934/1KI11.htm) với [ảnh trang 424](https://upload.wikimedia.org/wikipedia/commons/thumb/2/2e/Kinh_Thanh_Cuu_Uoc_Va_Tan_Uoc_1925.pdf/page424-1280px-Kinh_Thanh_Cuu_Uoc_Va_Tan_Uoc_1925.pdf.jpg) để kiểm tra cụm phủ định. Ở Gióp 6 câu 19 và Ma-thi-ơ 7 câu 29, ảnh in không có phần dư của bản chép. Không nên bổ sung phần đó vào VIE1934.
- Trình duyệt có thể giữ bản nháp cục bộ. **Tải ý kiến duyệt** xuất các mục đã chọn kèm mã băm hai nguồn. Bản nháp có thể mất khi đổi trình duyệt, đổi đường dẫn hoặc xóa dữ liệu trình duyệt. Tệp ý kiến không tự cập nhật ứng dụng. Mọi sửa đổi cần xác nhận cách đọc và đánh giá lại phiên bản văn bản, điểm neo bố cục, vùng tô và ghi chú trước khi nhập.

### Chạy lại G3

Dùng hai tệp `vie1934_vpl.zip`, `vie1934_usfx.zip` và gói Wikisource theo hướng dẫn ở trên. Không cần tải OVCB hoặc WEB để chạy riêng G3.

```sh
python3 -m unittest discover -s tool -p 'test_*.py'
python3 tool/audit_vie1934.py /tmp/bible-note-sources /tmp/bible-note-sources/viwikisource-20261201-pages-articles.xml.bz2 --check
```

Bỏ `--check` để tạo lại `output/g3/vie1934.html`. Chương trình dùng thư viện chuẩn của Python, đọc từ các tệp cục bộ và không truy cập SQLite. Chỉ các ghi nhận đã xem ảnh trong `SCANS` và `OBSERVATIONS` được lưu cùng mã nguồn. Chạy lại chương trình không thay thế việc đọc ảnh.
