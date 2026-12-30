import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'strings_en.dart';
import 'strings_vi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of Strings
/// returned by `Strings.of(context)`.
///
/// Applications need to include `Strings.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/strings.dart';
///
/// return MaterialApp(
///   localizationsDelegates: Strings.localizationsDelegates,
///   supportedLocales: Strings.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the Strings.supportedLocales
/// property.
abstract class Strings {
  Strings(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static Strings? of(BuildContext context) {
    return Localizations.of<Strings>(context, Strings);
  }

  static const LocalizationsDelegate<Strings> delegate = _StringsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('vi'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In vi, this message translates to:
  /// **'Ghi Chú Kinh Thánh'**
  String get appTitle;

  /// No description provided for @settings.
  ///
  /// In vi, this message translates to:
  /// **'Tuỳ chọn đọc'**
  String get settings;

  /// No description provided for @translations.
  ///
  /// In vi, this message translates to:
  /// **'Bản dịch'**
  String get translations;

  /// No description provided for @book.
  ///
  /// In vi, this message translates to:
  /// **'Sách'**
  String get book;

  /// No description provided for @chapter.
  ///
  /// In vi, this message translates to:
  /// **'Chương'**
  String get chapter;

  /// No description provided for @choosePassage.
  ///
  /// In vi, this message translates to:
  /// **'Chọn sách và chương'**
  String get choosePassage;

  /// No description provided for @chooseBook.
  ///
  /// In vi, this message translates to:
  /// **'Chọn sách'**
  String get chooseBook;

  /// No description provided for @previous.
  ///
  /// In vi, this message translates to:
  /// **'Chương trước'**
  String get previous;

  /// No description provided for @next.
  ///
  /// In vi, this message translates to:
  /// **'Chương sau'**
  String get next;

  /// No description provided for @fontSize.
  ///
  /// In vi, this message translates to:
  /// **'Cỡ chữ'**
  String get fontSize;

  /// No description provided for @smaller.
  ///
  /// In vi, this message translates to:
  /// **'Giảm cỡ chữ'**
  String get smaller;

  /// No description provided for @larger.
  ///
  /// In vi, this message translates to:
  /// **'Tăng cỡ chữ'**
  String get larger;

  /// No description provided for @interfaceLanguage.
  ///
  /// In vi, this message translates to:
  /// **'Ngôn ngữ giao diện'**
  String get interfaceLanguage;

  /// No description provided for @sourceInfo.
  ///
  /// In vi, this message translates to:
  /// **'Nguồn và bản quyền'**
  String get sourceInfo;

  /// No description provided for @vie1934LayoutNotice.
  ///
  /// In vi, this message translates to:
  /// **'Bố cục VIE1934\nChuyển thể tiêu đề, đoạn văn và dòng thơ từ bản chép Kinh Thánh Cựu Ước và Tân Ước 1925 của các thành viên Wikisource tiếng Việt. Đã điều chỉnh mốc theo văn bản VIE1934 và biên tập riêng Sáng thế 1, Thi Thiên 23, Giăng 1.\nhttps://vi.wikisource.org/wiki/Kinh_Thánh_Cựu_Ước_và_Tân_Ước_1925\nCC BY-SA 4.0 · https://creativecommons.org/licenses/by-sa/4.0/'**
  String get vie1934LayoutNotice;

  /// No description provided for @tip.
  ///
  /// In vi, this message translates to:
  /// **'Chạm số câu để xem ghi chú. Nhấn giữ chữ để tô màu và thêm ghi chú nếu cần.'**
  String get tip;

  /// No description provided for @retry.
  ///
  /// In vi, this message translates to:
  /// **'Thử lại'**
  String get retry;

  /// No description provided for @loadError.
  ///
  /// In vi, this message translates to:
  /// **'Chưa mở được dữ liệu đọc.'**
  String get loadError;

  /// No description provided for @layoutUnavailable.
  ///
  /// In vi, this message translates to:
  /// **'Không thể áp dụng bố cục của chương này. Đang dùng bố cục mặc định.'**
  String get layoutUnavailable;

  /// No description provided for @saveError.
  ///
  /// In vi, this message translates to:
  /// **'Chưa lưu được thay đổi.'**
  String get saveError;

  /// No description provided for @close.
  ///
  /// In vi, this message translates to:
  /// **'Đóng'**
  String get close;

  /// No description provided for @archive.
  ///
  /// In vi, this message translates to:
  /// **'Vùng tô ở phiên bản trước'**
  String get archive;

  /// No description provided for @noText.
  ///
  /// In vi, this message translates to:
  /// **'Ấn bản này để trống câu này.'**
  String get noText;

  /// No description provided for @goBack.
  ///
  /// In vi, this message translates to:
  /// **'Quay lại'**
  String get goBack;

  /// No description provided for @searchBook.
  ///
  /// In vi, this message translates to:
  /// **'Tìm sách'**
  String get searchBook;

  /// No description provided for @noBooks.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy sách.'**
  String get noBooks;

  /// No description provided for @readingLocation.
  ///
  /// In vi, this message translates to:
  /// **'Vị trí đang đọc'**
  String get readingLocation;

  /// No description provided for @editionChangedBook.
  ///
  /// In vi, this message translates to:
  /// **'Bản dịch này mở tại sách đầu tiên vì không có sách hoặc chương vừa đọc.'**
  String get editionChangedBook;

  /// No description provided for @archiveEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có vùng tô ở phiên bản trước.'**
  String get archiveEmpty;

  /// No description provided for @notes.
  ///
  /// In vi, this message translates to:
  /// **'Ghi chú'**
  String get notes;

  /// No description provided for @allNotes.
  ///
  /// In vi, this message translates to:
  /// **'Tất cả ghi chú'**
  String get allNotes;

  /// No description provided for @addNote.
  ///
  /// In vi, this message translates to:
  /// **'Thêm ghi chú'**
  String get addNote;

  /// No description provided for @editNote.
  ///
  /// In vi, this message translates to:
  /// **'Sửa ghi chú'**
  String get editNote;

  /// No description provided for @shareNoteImage.
  ///
  /// In vi, this message translates to:
  /// **'Chia sẻ ảnh'**
  String get shareNoteImage;

  /// No description provided for @noteImagePreview.
  ///
  /// In vi, this message translates to:
  /// **'Xem trước ảnh'**
  String get noteImagePreview;

  /// No description provided for @noteImageHeading.
  ///
  /// In vi, this message translates to:
  /// **'Ghi chú'**
  String get noteImageHeading;

  /// No description provided for @noteImageEmptyVerse.
  ///
  /// In vi, this message translates to:
  /// **'Bản dịch này để trống nội dung câu.'**
  String get noteImageEmptyVerse;

  /// No description provided for @noteImageTooLong.
  ///
  /// In vi, this message translates to:
  /// **'Ghi chú quá dài để chia sẻ trong một ảnh.'**
  String get noteImageTooLong;

  /// No description provided for @noteImageShareError.
  ///
  /// In vi, this message translates to:
  /// **'Không thể chia sẻ ảnh. Vui lòng thử lại.'**
  String get noteImageShareError;

  /// No description provided for @saveNote.
  ///
  /// In vi, this message translates to:
  /// **'Lưu'**
  String get saveNote;

  /// No description provided for @deleteNote.
  ///
  /// In vi, this message translates to:
  /// **'Xóa ghi chú'**
  String get deleteNote;

  /// No description provided for @deleteQuestion.
  ///
  /// In vi, this message translates to:
  /// **'Xóa ghi chú này?'**
  String get deleteQuestion;

  /// No description provided for @discardQuestion.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ các thay đổi chưa lưu?'**
  String get discardQuestion;

  /// No description provided for @discard.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ thay đổi'**
  String get discard;

  /// No description provided for @cancel.
  ///
  /// In vi, this message translates to:
  /// **'Hủy'**
  String get cancel;

  /// No description provided for @verseNotes.
  ///
  /// In vi, this message translates to:
  /// **'Cả câu'**
  String get verseNotes;

  /// No description provided for @wordNotes.
  ///
  /// In vi, this message translates to:
  /// **'Phần đã chọn'**
  String get wordNotes;

  /// No description provided for @emptyNotes.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có ghi chú nào.'**
  String get emptyNotes;

  /// No description provided for @noteHint.
  ///
  /// In vi, this message translates to:
  /// **'Chạm số câu hoặc nhấn giữ một chữ trong khi đọc để thêm ghi chú.'**
  String get noteHint;

  /// No description provided for @moreNotes.
  ///
  /// In vi, this message translates to:
  /// **'Xem thêm'**
  String get moreNotes;

  /// No description provided for @singleVerse.
  ///
  /// In vi, this message translates to:
  /// **'Hãy chọn chữ trong một câu.'**
  String get singleVerse;

  /// No description provided for @oldNote.
  ///
  /// In vi, this message translates to:
  /// **'Phiên bản trước'**
  String get oldNote;

  /// No description provided for @readingPlan.
  ///
  /// In vi, this message translates to:
  /// **'Đọc Kinh Thánh trong một năm'**
  String get readingPlan;

  /// No description provided for @planScope.
  ///
  /// In vi, this message translates to:
  /// **'66 sách · 3–4 chương mỗi ngày'**
  String get planScope;

  /// No description provided for @planDay.
  ///
  /// In vi, this message translates to:
  /// **'Ngày {day}'**
  String planDay(int day);

  /// No description provided for @planDayOf.
  ///
  /// In vi, this message translates to:
  /// **'Ngày {day} / {total}'**
  String planDayOf(int day, int total);

  /// No description provided for @planProgress.
  ///
  /// In vi, this message translates to:
  /// **'Đã đọc {completed}/{total} ngày'**
  String planProgress(int completed, int total);

  /// No description provided for @planChapter.
  ///
  /// In vi, this message translates to:
  /// **'Chương {index}/{total} trong ngày'**
  String planChapter(int index, int total);

  /// No description provided for @planPickDate.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ngày'**
  String get planPickDate;

  /// No description provided for @planMissedDays.
  ///
  /// In vi, this message translates to:
  /// **'{count} ngày cần đọc bù'**
  String planMissedDays(int count);

  /// No description provided for @planStart.
  ///
  /// In vi, this message translates to:
  /// **'Bắt đầu đọc'**
  String get planStart;

  /// No description provided for @planContinue.
  ///
  /// In vi, this message translates to:
  /// **'Đọc tiếp'**
  String get planContinue;

  /// No description provided for @planReread.
  ///
  /// In vi, this message translates to:
  /// **'Đọc lại'**
  String get planReread;

  /// No description provided for @planMarkRead.
  ///
  /// In vi, this message translates to:
  /// **'Đánh dấu đã đọc'**
  String get planMarkRead;

  /// No description provided for @planToggleChapter.
  ///
  /// In vi, this message translates to:
  /// **'Đánh dấu hoặc bỏ đánh dấu {chapter}'**
  String planToggleChapter(String chapter);

  /// No description provided for @planCompleted.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã hoàn thành kế hoạch đọc Kinh Thánh.'**
  String get planCompleted;
}

class _StringsDelegate extends LocalizationsDelegate<Strings> {
  const _StringsDelegate();

  @override
  Future<Strings> load(Locale locale) {
    return SynchronousFuture<Strings>(lookupStrings(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'vi'].contains(locale.languageCode);

  @override
  bool shouldReload(_StringsDelegate old) => false;
}

Strings lookupStrings(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return StringsEn();
    case 'vi':
      return StringsVi();
  }

  throw FlutterError(
    'Strings.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
