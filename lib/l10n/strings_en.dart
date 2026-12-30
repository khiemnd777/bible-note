// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'strings.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class StringsEn extends Strings {
  StringsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Bible Notes';

  @override
  String get settings => 'Reading settings';

  @override
  String get translations => 'Translations';

  @override
  String get book => 'Book';

  @override
  String get chapter => 'Chapter';

  @override
  String get choosePassage => 'Choose a passage';

  @override
  String get chooseBook => 'Choose a book';

  @override
  String get previous => 'Previous chapter';

  @override
  String get next => 'Next chapter';

  @override
  String get fontSize => 'Text size';

  @override
  String get smaller => 'Smaller text';

  @override
  String get larger => 'Larger text';

  @override
  String get interfaceLanguage => 'Interface language';

  @override
  String get sourceInfo => 'Sources and copyright';

  @override
  String get vie1934LayoutNotice =>
      'VIE1934 layout\nHeadings, paragraphs and poetry adapted from Kinh Thánh Cựu Ước và Tân Ước 1925 by Vietnamese Wikisource contributors. Aligned to the VIE1934 text, with separate edits for Genesis 1, Psalm 23 and John 1.\nhttps://vi.wikisource.org/wiki/Kinh_Thánh_Cựu_Ước_và_Tân_Ước_1925\nCC BY-SA 4.0 · https://creativecommons.org/licenses/by-sa/4.0/';

  @override
  String get tip =>
      'Tap a verse number to view notes. Hold a word to highlight and add a note if needed.';

  @override
  String get retry => 'Retry';

  @override
  String get loadError => 'Could not open reading data.';

  @override
  String get layoutUnavailable =>
      'This chapter’s layout is unavailable. Showing the default layout.';

  @override
  String get saveError => 'Could not save the change.';

  @override
  String get close => 'Close';

  @override
  String get archive => 'Highlights from earlier editions';

  @override
  String get noText => 'This verse is empty in this edition.';

  @override
  String get goBack => 'Back';

  @override
  String get searchBook => 'Find a book';

  @override
  String get noBooks => 'No matching books.';

  @override
  String get readingLocation => 'Reading position';

  @override
  String get editionChangedBook =>
      'Opened the first book because this edition does not contain the previous passage.';

  @override
  String get archiveEmpty => 'No highlights from earlier editions.';

  @override
  String get notes => 'Notes';

  @override
  String get allNotes => 'All notes';

  @override
  String get addNote => 'Add note';

  @override
  String get editNote => 'Edit note';

  @override
  String get shareNoteImage => 'Share image';

  @override
  String get noteImagePreview => 'Image preview';

  @override
  String get noteImageHeading => 'Note';

  @override
  String get noteImageEmptyVerse =>
      'This translation leaves the verse text blank.';

  @override
  String get noteImageTooLong => 'This note is too long to share in one image.';

  @override
  String get noteImageShareError =>
      'Could not share the image. Please try again.';

  @override
  String get saveNote => 'Save';

  @override
  String get deleteNote => 'Delete note';

  @override
  String get deleteQuestion => 'Delete this note?';

  @override
  String get discardQuestion => 'Discard unsaved changes?';

  @override
  String get discard => 'Discard';

  @override
  String get cancel => 'Cancel';

  @override
  String get verseNotes => 'Whole verse';

  @override
  String get wordNotes => 'Selection';

  @override
  String get emptyNotes => 'No notes yet.';

  @override
  String get noteHint =>
      'Tap a verse number or hold a word while reading to add a note.';

  @override
  String get moreNotes => 'Show more';

  @override
  String get singleVerse => 'Select text within one verse.';

  @override
  String get oldNote => 'Earlier edition';

  @override
  String get readingPlan => 'Read the Bible in a year';

  @override
  String get planScope => '66 books · 3–4 chapters a day';

  @override
  String planDay(int day) {
    return 'Day $day';
  }

  @override
  String planDayOf(int day, int total) {
    return 'Day $day of $total';
  }

  @override
  String planProgress(int completed, int total) {
    return '$completed/$total days read';
  }

  @override
  String planChapter(int index, int total) {
    return 'Chapter $index/$total for this day';
  }

  @override
  String get planPickDate => 'Jump to date';

  @override
  String planMissedDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count missed days',
      one: '1 missed day',
    );
    return '$_temp0';
  }

  @override
  String get planStart => 'Start reading';

  @override
  String get planContinue => 'Continue reading';

  @override
  String get planReread => 'Read again';

  @override
  String get planMarkRead => 'Mark as read';

  @override
  String planToggleChapter(String chapter) {
    return 'Mark or unmark $chapter as read';
  }

  @override
  String get planCompleted => 'You’ve completed the Bible reading plan.';
}
