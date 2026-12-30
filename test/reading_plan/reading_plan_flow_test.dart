import 'package:bible_note/annotations/highlight_store.dart';
import 'package:bible_note/l10n/strings.dart';
import 'package:bible_note/reader/reader_model.dart';
import 'package:bible_note/reader/reader_screen.dart';
import 'package:bible_note/reading_plan/reading_plan.dart';
import 'package:bible_note/reading_plan/reading_progress_store.dart';
import 'package:bible_note/scripture/chapter_layout.dart';
import 'package:bible_note/scripture/library.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Progress extends Fake implements ReadingProgressStore {
  final masks = <int, int>{};
  bool rejectWrite = false;

  @override
  Future<ReadingProgress> load(DateTime today) async => (
    startDate: ReadingPlan.calendarDate(
      today,
    ).subtract(const Duration(days: 2)),
    chapterMasks: {...masks},
  );

  @override
  Future<int> setChapterRead(int day, int chapterIndex, bool value) async {
    if (rejectWrite) throw StateError('disk unavailable');
    final current = masks[day] ?? 0;
    final flag = 1 << chapterIndex;
    return masks[day] = value ? current | flag : current & ~flag;
  }
}

class _Reader extends ChangeNotifier implements ReaderModel {
  _Reader(this.library) {
    final edition = library.editions.singleWhere((e) => e.id == 'ovcb');
    passage = (edition: edition, book: edition.books.first, chapter: 1);
  }

  @override
  final ScriptureLibrary library;
  @override
  final _Progress readingProgress = _Progress();
  @override
  late Passage passage;
  @override
  String locale = 'vi';
  @override
  double fontSize = 21;
  @override
  bool loading = false;
  @override
  bool failed = false;
  @override
  bool layoutUnavailable = false;
  @override
  List<ArchivedVerse> archive = const [];
  @override
  List<Verse> verses = const [Verse('1', 'Nội dung chương.')];
  @override
  ChapterLayout layout = const ChapterLayout({});
  @override
  Map<String, List<VerseHighlight>> highlights = const {};
  @override
  Map<String, List<NoteAnchor>> notes = const {};

  @override
  Passage? adjacent(int step) => null;

  @override
  Future<void> go(Passage target) async {
    passage = target;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ScriptureLibrary library;
  setUpAll(() async => library = await ScriptureLibrary.open());

  testWidgets('select dated days, read chapters and correct progress', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final reader = _Reader(library);
    addTearDown(reader.dispose);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('vi'),
        localizationsDelegates: Strings.localizationsDelegates,
        supportedLocales: Strings.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: ListenableBuilder(
          listenable: reader,
          builder: (_, _) => ReaderScreen(model: reader),
        ),
      ),
    );

    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.image(
          const AssetImage('assets/branding/bible-note-icon.png'),
        ),
      ),
      findsOneWidget,
    );

    Future<void> tap(Finder target) async {
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    final read = find.byKey(const ValueKey('plan-read'));
    Finder day(int day) => find.byKey(ValueKey('plan-day-$day'));
    Finder chapterCheckbox(int index) => find.descendant(
      of: find.byKey(ValueKey('plan-chapter-$index')),
      matching: find.byType(Checkbox),
    );
    final nextChapter = find.byWidgetPredicate(
      (widget) => widget is IconButton && widget.tooltip == 'Chương sau',
    );
    final complete = find.text('Đánh dấu đã đọc');
    await tap(find.byKey(const ValueKey('reading-plan')));
    expect(find.text('Đã đọc 0/365 ngày'), findsOneWidget);
    expect(find.text('Ngày 3 / 365'), findsOneWidget);
    expect(find.text('2 ngày cần đọc bù'), findsOneWidget);
    await tap(find.text('2 ngày cần đọc bù'));
    await tap(find.text('Ngày 1'));
    expect(find.text('Ngày 1 / 365'), findsOneWidget);
    await tap(day(2));
    expect(find.text('Ngày 2 / 365'), findsOneWidget);
    await tap(day(1));
    expect(find.text('Sáng Thế Ký 1'), findsOneWidget);
    await tap(chapterCheckbox(0));
    expect(tester.widget<Checkbox>(chapterCheckbox(0)).value, isTrue);
    expect(find.text('Đọc tiếp'), findsOneWidget);
    expect(find.text('Đã đọc 0/365 ngày'), findsOneWidget);
    await tap(read);
    expect(reader.passage.edition.id, 'ovcb');
    expect(reader.passage.chapter, 2);
    reader.readingProgress.rejectWrite = true;
    await tap(complete);
    expect(find.text('Chưa lưu được thay đổi.'), findsOneWidget);
    expect(reader.readingProgress.masks, {1: 1});
    expect(complete, findsOneWidget);
    reader.readingProgress.rejectWrite = false;
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tap(complete);
    expect(reader.passage.chapter, 3);
    expect(tester.widget<IconButton>(nextChapter).onPressed, isNull);
    await tap(complete);
    expect(find.text('Đã đọc 1/365 ngày'), findsOneWidget);
    expect(find.text('1 ngày cần đọc bù'), findsOneWidget);
    expect(reader.readingProgress.masks, {1: 7});
    expect(
      find.descendant(of: day(1), matching: find.byIcon(Icons.check)),
      findsOneWidget,
    );
    await tap(chapterCheckbox(0));
    expect(find.text('Đã đọc 0/365 ngày'), findsOneWidget);
    expect(reader.readingProgress.masks, {1: 6});
    await tap(day(2));
    await tap(read);
    expect(reader.passage.chapter, 4);
    expect(tester.takeException(), isNull);
  });
}
