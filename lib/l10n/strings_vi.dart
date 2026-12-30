// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'strings.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class StringsVi extends Strings {
  StringsVi([String locale = 'vi']) : super(locale);

  @override
  String get appTitle => 'Ghi Chú Kinh Thánh';

  @override
  String get settings => 'Tuỳ chọn đọc';

  @override
  String get translations => 'Bản dịch';

  @override
  String get book => 'Sách';

  @override
  String get chapter => 'Chương';

  @override
  String get choosePassage => 'Chọn sách và chương';

  @override
  String get chooseBook => 'Chọn sách';

  @override
  String get previous => 'Chương trước';

  @override
  String get next => 'Chương sau';

  @override
  String get fontSize => 'Cỡ chữ';

  @override
  String get smaller => 'Giảm cỡ chữ';

  @override
  String get larger => 'Tăng cỡ chữ';

  @override
  String get interfaceLanguage => 'Ngôn ngữ giao diện';

  @override
  String get sourceInfo => 'Nguồn và bản quyền';

  @override
  String get vie1934LayoutNotice =>
      'Bố cục VIE1934\nChuyển thể tiêu đề, đoạn văn và dòng thơ từ bản chép Kinh Thánh Cựu Ước và Tân Ước 1925 của các thành viên Wikisource tiếng Việt. Đã điều chỉnh mốc theo văn bản VIE1934 và biên tập riêng Sáng thế 1, Thi Thiên 23, Giăng 1.\nhttps://vi.wikisource.org/wiki/Kinh_Thánh_Cựu_Ước_và_Tân_Ước_1925\nCC BY-SA 4.0 · https://creativecommons.org/licenses/by-sa/4.0/';

  @override
  String get tip =>
      'Chạm số câu để xem ghi chú. Nhấn giữ chữ để tô màu và thêm ghi chú nếu cần.';

  @override
  String get retry => 'Thử lại';

  @override
  String get loadError => 'Chưa mở được dữ liệu đọc.';

  @override
  String get layoutUnavailable =>
      'Không thể áp dụng bố cục của chương này. Đang dùng bố cục mặc định.';

  @override
  String get saveError => 'Chưa lưu được thay đổi.';

  @override
  String get close => 'Đóng';

  @override
  String get archive => 'Vùng tô ở phiên bản trước';

  @override
  String get noText => 'Ấn bản này để trống câu này.';

  @override
  String get goBack => 'Quay lại';

  @override
  String get searchBook => 'Tìm sách';

  @override
  String get noBooks => 'Không tìm thấy sách.';

  @override
  String get readingLocation => 'Vị trí đang đọc';

  @override
  String get editionChangedBook =>
      'Bản dịch này mở tại sách đầu tiên vì không có sách hoặc chương vừa đọc.';

  @override
  String get archiveEmpty => 'Chưa có vùng tô ở phiên bản trước.';

  @override
  String get notes => 'Ghi chú';

  @override
  String get allNotes => 'Tất cả ghi chú';

  @override
  String get addNote => 'Thêm ghi chú';

  @override
  String get editNote => 'Sửa ghi chú';

  @override
  String get shareNoteImage => 'Chia sẻ ảnh';

  @override
  String get noteImagePreview => 'Xem trước ảnh';

  @override
  String get noteImageHeading => 'Ghi chú';

  @override
  String get noteImageEmptyVerse => 'Bản dịch này để trống nội dung câu.';

  @override
  String get noteImageTooLong => 'Ghi chú quá dài để chia sẻ trong một ảnh.';

  @override
  String get noteImageShareError => 'Không thể chia sẻ ảnh. Vui lòng thử lại.';

  @override
  String get saveNote => 'Lưu';

  @override
  String get deleteNote => 'Xóa ghi chú';

  @override
  String get deleteQuestion => 'Xóa ghi chú này?';

  @override
  String get discardQuestion => 'Bỏ các thay đổi chưa lưu?';

  @override
  String get discard => 'Bỏ thay đổi';

  @override
  String get cancel => 'Hủy';

  @override
  String get verseNotes => 'Cả câu';

  @override
  String get wordNotes => 'Phần đã chọn';

  @override
  String get emptyNotes => 'Chưa có ghi chú nào.';

  @override
  String get noteHint =>
      'Chạm số câu hoặc nhấn giữ một chữ trong khi đọc để thêm ghi chú.';

  @override
  String get moreNotes => 'Xem thêm';

  @override
  String get singleVerse => 'Hãy chọn chữ trong một câu.';

  @override
  String get oldNote => 'Phiên bản trước';

  @override
  String get readingPlan => 'Đọc Kinh Thánh trong một năm';

  @override
  String get planScope => '66 sách · 3–4 chương mỗi ngày';

  @override
  String planDay(int day) {
    return 'Ngày $day';
  }

  @override
  String planDayOf(int day, int total) {
    return 'Ngày $day / $total';
  }

  @override
  String planProgress(int completed, int total) {
    return 'Đã đọc $completed/$total ngày';
  }

  @override
  String planChapter(int index, int total) {
    return 'Chương $index/$total trong ngày';
  }

  @override
  String get planPickDate => 'Chọn ngày';

  @override
  String planMissedDays(int count) {
    return '$count ngày cần đọc bù';
  }

  @override
  String get planStart => 'Bắt đầu đọc';

  @override
  String get planContinue => 'Đọc tiếp';

  @override
  String get planReread => 'Đọc lại';

  @override
  String get planMarkRead => 'Đánh dấu đã đọc';

  @override
  String planToggleChapter(String chapter) {
    return 'Đánh dấu hoặc bỏ đánh dấu $chapter';
  }

  @override
  String get planCompleted => 'Bạn đã hoàn thành kế hoạch đọc Kinh Thánh.';
}
