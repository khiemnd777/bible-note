import 'package:bible_note/main.dart' as app;
import 'package:bible_note/annotations/highlight_presentation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

const _vie1934Verse = 'Ban đầu Đức Chúa Trời dựng nên trời đất.';
const _psalmLine = 'Dẫn tôi đến mé nước bình tịnh.';
const _johnVerse =
    'Ban đầu có Ngôi Lời, Ngôi Lời ở cùng Đức Chúa Trời, và Ngôi Lời là Đức Chúa Trời.';
const _ovcbVerse = 'Ban đầu, Đức Chúa Trời sáng tạo trời đất.';
const _webVerse = 'In the beginning, God created the heavens and the earth.';
const _boldText = 'Công trình';
const _noteText = '$_boldText sáng tạo';

Finder _chapter(String verse) => find.byWidgetPredicate(
  (widget) =>
      widget is SelectableText &&
      widget.key == const ValueKey('chapter-text') &&
      widget.textSpan!.toPlainText().contains(verse),
);

Future<void> _waitUntil(
  WidgetTester tester,
  bool Function() ready,
  String description,
) async {
  final deadline = DateTime.now().add(const Duration(seconds: 20));
  while (!ready()) {
    if (DateTime.now().isAfter(deadline)) {
      fail('Timed out waiting for $description');
    }
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Iterable<String> _styledText(
  TextSpan span,
  bool Function(TextStyle?) matches,
) sync* {
  if (matches(span.style)) {
    yield span.toPlainText();
    return;
  }
  for (final child
      in span.children?.whereType<TextSpan>() ?? const <TextSpan>[]) {
    yield* _styledText(child, matches);
  }
}

List<String> _paintedWords(
  WidgetTester tester,
  Finder chapter, {
  Color? color,
}) {
  final span = tester.widget<SelectableText>(chapter).textSpan!;
  return _styledText(
    span,
    (style) => color == null
        ? style?.backgroundColor != null
        : style?.backgroundColor == color,
  ).toList();
}

Future<void> _tap(WidgetTester tester, String key) async {
  final button = find.byKey(ValueKey(key));
  await _waitUntil(tester, () => button.evaluate().isNotEmpty, key);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> _chooseEdition(WidgetTester tester, String id, String text) async {
  await _tap(tester, 'translations');
  await _tap(tester, 'edition-$id');
  await _waitUntil(
    tester,
    () => _chapter(text).evaluate().isNotEmpty,
    '$id GEN 1',
  );
  await tester.pumpAndSettle();
}

Future<String> _chooseChapter(
  WidgetTester tester,
  String book,
  int chapter,
  String expectedText,
) async {
  await _tap(tester, 'passage');
  await tester.enterText(find.byKey(const ValueKey('book-search')), book);
  await tester.pumpAndSettle();
  await _tap(tester, 'book-$book');
  await _tap(tester, 'chapter-$chapter');
  final target = _chapter(expectedText);
  await _waitUntil(
    tester,
    () => target.evaluate().isNotEmpty,
    '$book $chapter',
  );
  await tester.pumpAndSettle();
  return tester.widget<SelectableText>(target).textSpan!.toPlainText();
}

// Soft wrapping on the device must not be mistaken for an editorial break.
Iterable<int> _paragraphStarts(String text) => RegExp(
  r'(?:^|\n)\s*\((\d+)\)',
).allMatches(text).map((match) => int.parse(match[1]!));

Offset _pointAt(WidgetTester tester, String verse, String target) {
  final editable = tester.state<EditableTextState>(
    find.descendant(of: _chapter(verse), matching: find.byType(EditableText)),
  );
  final chapterText = editable.textEditingValue.text;
  // A heading can contain the same word as the verse below it.
  final verseStart = chapterText.indexOf(verse);
  expect(verseStart, isNonNegative, reason: verse);
  final inVerse = verse.indexOf(target);
  final start = inVerse >= 0
      ? verseStart + inVerse
      : chapterText.lastIndexOf(target, verseStart);
  expect(start, isNonNegative, reason: target);
  final boxes = editable.renderEditable.getBoxesForSelection(
    TextSelection(baseOffset: start, extentOffset: start + target.length),
  );
  return editable.renderEditable.localToGlobal(boxes.first.toRect().center);
}

Future<void> _applyToWord(
  WidgetTester tester,
  String verse,
  String word, {
  required String tooltip,
}) async {
  await tester.longPressAt(_pointAt(tester, verse, word));
  await tester.pumpAndSettle();
  final button = find.byTooltip(tooltip);
  expect(button, findsOneWidget);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> _cancelHighlightedNote(WidgetTester tester) async {
  await _applyToWord(tester, _vie1934Verse, 'dựng', tooltip: 'Tô vàng');
  final chapter = _chapter(_vie1934Verse);
  await _waitUntil(
    tester,
    () => _paintedWords(
      tester,
      chapter,
      color: highlightColor('gold'),
    ).contains('dựng'),
    'the yellow highlight before opening notes',
  );
  expect(find.byTooltip('Ghi chú'), findsOneWidget);
  expect(find.byTooltip('Tô vàng'), findsOneWidget);
  expect(find.byKey(const ValueKey('note-field')), findsNothing);
  await tester.tap(find.byTooltip('Ghi chú'));
  await tester.pumpAndSettle();
  await _tap(tester, 'new-note');
  final field = find.byKey(const ValueKey('note-field'));
  final save = tester.widget<TextButton>(
    find.byKey(const ValueKey('save-note')),
  );
  expect(save.onPressed, isNull);
  await tester.enterText(field, 'Bản nháp chưa lưu');
  await tester.tap(find.byType(BackButton));
  await tester.pumpAndSettle();
  await _tap(tester, 'confirm-discard');
  await _waitUntil(tester, () => field.evaluate().isEmpty, 'closing the draft');
  await _tap(tester, 'notes-back');
  expect(_paintedWords(tester, chapter), ['dựng']);
  await tester.tapAt(_pointAt(tester, _vie1934Verse, '(1)'));
  await tester.pumpAndSettle();
  await _waitUntil(
    tester,
    () => find.text('Chưa có ghi chú nào.').evaluate().isNotEmpty,
    'the empty verse notes after discarding',
  );
  await _tap(tester, 'notes-back');
}

Future<void> _addWordNote(WidgetTester tester) async {
  await _applyToWord(tester, _vie1934Verse, 'dựng', tooltip: 'Tô xanh lá');
  await _waitUntil(
    tester,
    () => _paintedWords(
      tester,
      _chapter(_vie1934Verse),
      color: highlightColor('mint'),
    ).contains('dựng'),
    'the changed highlight color',
  );
  await tester.tap(find.byTooltip('Tô vàng'));
  await tester.pumpAndSettle();
  await _waitUntil(
    tester,
    () => _paintedWords(
      tester,
      _chapter(_vie1934Verse),
      color: highlightColor('gold'),
    ).contains('dựng'),
    'the second color from the same selection',
  );
  await tester.tap(find.byTooltip('Ghi chú'));
  await tester.pumpAndSettle();
  await _waitUntil(
    tester,
    () => find.text('dựng').evaluate().isNotEmpty,
    'the selected quote',
  );
  final quote = tester.widget<Text>(find.text('dựng'));
  expect(
    _styledText(
      quote.textSpan! as TextSpan,
      (s) => s?.backgroundColor == highlightColor('gold'),
    ),
    ['dựng'],
  );
  await _tap(tester, 'new-note');
  final field = find.byKey(const ValueKey('note-field'));
  await tester.enterText(field, _noteText);
  tester.widget<TextField>(field).controller!.selection = TextSelection(
    baseOffset: 0,
    extentOffset: _boldText.length,
  );
  await tester.pump();
  await _tap(tester, 'note-bold');
  await _tap(tester, 'save-note');
  await _waitUntil(
    tester,
    () => find.text(_noteText).evaluate().isNotEmpty,
    'the saved note',
  );
  await _tap(tester, 'notes-back');

  await tester.tapAt(_pointAt(tester, _vie1934Verse, '(1)'));
  await tester.pumpAndSettle();
  await _waitUntil(
    tester,
    () => find.text(_noteText).evaluate().isNotEmpty,
    'word note in the full verse list',
  );
  expect(find.text(_vie1934Verse), findsOneWidget);
  expect(find.text('“dựng”'), findsOneWidget);
  expect(find.byKey(const ValueKey('highlight-dot-gold')), findsOneWidget);
  const wholeNote = 'Ghi chú trên cả câu';
  await _tap(tester, 'new-note');
  expect(find.text(_vie1934Verse), findsOneWidget);
  await _tap(tester, 'note-italic');
  await tester.enterText(field, wholeNote);
  await tester.pump();
  await _tap(tester, 'save-note');
  await _waitUntil(
    tester,
    () =>
        field.evaluate().isEmpty && find.text(wholeNote).evaluate().isNotEmpty,
    'the new note for the entire verse',
  );
  expect(find.text(_noteText), findsOneWidget);
  expect(find.text('Cả câu'), findsOneWidget);
  await _tap(tester, 'notes-back');

  await tester.tapAt(_pointAt(tester, _vie1934Verse, 'dựng'));
  await tester.pumpAndSettle();
  await _waitUntil(
    tester,
    () => find.text(_noteText).evaluate().isNotEmpty,
    'reopening the underlined word',
  );
  expect(find.text('dựng'), findsOneWidget);
  expect(find.text(wholeNote), findsOneWidget);
  await tester.tap(find.text(wholeNote));
  await tester.pumpAndSettle();
  expect(find.text(_vie1934Verse), findsOneWidget);
  await _tap(tester, 'delete-note');
  await _tap(tester, 'confirm-delete');
  await _waitUntil(
    tester,
    () =>
        find.text(_noteText).evaluate().isNotEmpty &&
        find.text(wholeNote).evaluate().isEmpty,
    'removing only the whole-verse note',
  );
  await _tap(tester, 'notes-back');
}

Future<void> _checkAndDeleteWordNote(WidgetTester tester) async {
  await _tap(tester, 'all-notes');
  final preview = find.text(_noteText);
  await _waitUntil(tester, () => preview.evaluate().isNotEmpty, 'saved note');
  final previewSpan = tester.widget<Text>(preview).textSpan! as TextSpan;
  expect(
    _styledText(previewSpan, (s) => s?.fontWeight == FontWeight.bold).join(),
    _boldText,
  );
  await tester.tap(preview);
  await tester.pumpAndSettle();
  final field = find.byKey(const ValueKey('note-field'));
  final controller = tester.widget<TextField>(field).controller!;
  expect(controller.text, _noteText);
  final span = controller.buildTextSpan(
    context: tester.element(field),
    style: const TextStyle(),
    withComposing: false,
  );
  final bold = _styledText(
    span,
    (style) => style?.fontWeight == FontWeight.bold,
  );
  expect(bold.join(), _boldText);
  await _tap(tester, 'delete-note');
  await _tap(tester, 'confirm-delete');
  await _waitUntil(
    tester,
    () => preview.evaluate().isEmpty && field.evaluate().isEmpty,
    'note deletion',
  );
  await _tap(tester, 'notes-back');
}

Future<void> _checkPoetryAndHeadings(WidgetTester tester) async {
  final psalm = await _chooseChapter(tester, 'PSA', 23, _psalmLine);
  expect(_paragraphStarts(psalm), [1, 2, 3, 4, 5, 6]);
  expect(psalm, matches(RegExp(r'Đấng chăn giữ tôi\s+\(1\)')));
  expect(psalm, matches(RegExp(r'xanh tươi,\s*\n\s*Dẫn tôi đến')));
  final fifth = psalm.substring(psalm.indexOf('(5)'), psalm.indexOf('(6)'));
  expect(fifth.trim().split('\n').map((line) => line.trim()), [
    '(5)\u00a0Chúa dọn bàn cho tôi',
    'Trước mặt kẻ thù nghịch tôi;',
    'Chúa xức dầu cho đầu tôi,',
    'Chén tôi đầy tràn.',
  ]);
  await _applyToWord(tester, _psalmLine, 'Dẫn', tooltip: 'Tô vàng');
  final poetry = _chapter(_psalmLine);
  await _waitUntil(
    tester,
    () => _paintedWords(tester, poetry).contains('Dẫn'),
    'the highlight on the second line of PSA 23:2',
  );

  final john = await _chooseChapter(tester, 'JHN', 1, _johnVerse);
  expect(_paragraphStarts(john), [1, 6, 14, 19, 29, 35, 40, 43]);
  expect(john, matches(RegExp(r'Lời chứng của Giăng\s+\(19\)')));
  expect(john, matches(RegExp(r'Những môn đồ đầu tiên\s+\(35\)')));
  expect(_paintedWords(tester, _chapter(_johnVerse)), isEmpty);

  await _chooseChapter(tester, 'PSA', 23, _psalmLine);
  expect(_paintedWords(tester, poetry), ['Dẫn']);
  await _applyToWord(tester, _psalmLine, 'Dẫn', tooltip: 'Xóa màu tô');
  await _waitUntil(
    tester,
    () => _paintedWords(tester, poetry).isEmpty,
    'removing the highlight from PSA 23:2',
  );
  await _chooseChapter(tester, 'GEN', 1, _vie1934Verse);
}

Future<void> _checkAdditionalParagraphsAndPoetry(WidgetTester tester) async {
  const creation = 'trời đất và muôn vật đã dựng nên xong rồi.';
  final genesis = await _chooseChapter(tester, 'GEN', 2, creation);
  expect(_paragraphStarts(genesis).take(3), [1, 4, 5]);
  expect(genesis, contains('$creation (2)'));
  expect(_paintedWords(tester, _chapter(creation)), isEmpty);

  const secondLine = 'Chẳng đứng trong đường tội nhân,';
  final psalm = await _chooseChapter(tester, 'PSA', 1, secondLine);
  final first = psalm.substring(psalm.indexOf('(1)'), psalm.indexOf('(2)'));
  expect(first.trim().split('\n').map((line) => line.trim()), [
    '(1)\u00a0Phước cho người nào chẳng theo mưu kế của kẻ dữ,',
    secondLine,
    'Không ngồi chỗ của kẻ nhạo báng;',
  ]);
  final poetry = _chapter(secondLine);
  expect(_paintedWords(tester, poetry), isEmpty);
  await tester.ensureVisible(poetry);
  await tester.pumpAndSettle();
  await _applyToWord(tester, secondLine, 'Chẳng', tooltip: 'Tô xanh lá');
  await _waitUntil(
    tester,
    () => _paintedWords(tester, poetry).contains('Chẳng'),
    'the highlight on the second line of PSA 1:1',
  );
  expect(_paintedWords(tester, poetry, color: highlightColor('mint')), [
    'Chẳng',
  ]);
  await _applyToWord(tester, secondLine, 'Chẳng', tooltip: 'Xóa màu tô');
  await _waitUntil(
    tester,
    () => _paintedWords(tester, poetry).isEmpty,
    'removing only the highlight from PSA 1:1',
  );

  // Scrolling the poem to the top takes the chapter picker offstage.
  await tester.dragUntilVisible(
    find.byKey(const ValueKey('passage')).hitTestable(),
    find.byType(CustomScrollView),
    const Offset(0, 260),
  );
  await tester.pumpAndSettle();
  await _chooseChapter(tester, 'GEN', 1, _vie1934Verse);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Dàn câu, lưu ghi chú định dạng và giữ vùng tô riêng theo bản dịch',
    (tester) async {
      app.main();
      final vi = _chapter(_vie1934Verse);
      final ov = _chapter(_ovcbVerse);
      final en = _chapter(_webVerse);
      await _waitUntil(tester, () => vi.evaluate().isNotEmpty, 'VIE1934 GEN 1');
      await tester.pumpAndSettle();
      final text = tester.widget<SelectableText>(vi).textSpan!.toPlainText();
      expect(_paragraphStarts(text), [1, 2, 6, 9, 14, 20, 24, 26, 29]);
      expect(text, startsWith('Sự sáng tạo trời đất\n(1)'));
      expect(text, contains('trên mặt nước. (3)'));

      await _cancelHighlightedNote(tester);
      await _addWordNote(tester);
      expect(_paintedWords(tester, vi), ['dựng']);
      await _checkPoetryAndHeadings(tester);
      expect(_paintedWords(tester, vi), ['dựng']);
      await _checkAdditionalParagraphsAndPoetry(tester);
      expect(_paintedWords(tester, vi, color: highlightColor('gold')), [
        'dựng',
      ]);

      await _chooseEdition(tester, 'web', _webVerse);
      expect(_paintedWords(tester, en), isEmpty);
      await _chooseEdition(tester, 'ovcb', _ovcbVerse);
      expect(_paintedWords(tester, ov), isEmpty);
      await _applyToWord(tester, _ovcbVerse, 'đầu', tooltip: 'Tô vàng');
      await _waitUntil(
        tester,
        () => _paintedWords(tester, ov).contains('đầu'),
        'OVCB mark',
      );

      // Close the database owner and re-enter through the production entry point.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      app.main();
      await _waitUntil(
        tester,
        () =>
            ov.evaluate().isNotEmpty &&
            _paintedWords(tester, ov).contains('đầu'),
        'the highlight after reopening the reader',
      );

      await _applyToWord(tester, _ovcbVerse, 'đầu', tooltip: 'Xóa màu tô');
      await _waitUntil(
        tester,
        () => _paintedWords(tester, ov).isEmpty,
        'OVCB highlight removal',
      );
      await _chooseEdition(tester, 'vie1934', _vie1934Verse);
      expect(_paintedWords(tester, vi), ['dựng']);
      await _checkAndDeleteWordNote(tester);
      expect(_paintedWords(tester, vi), ['dựng']);
      await _applyToWord(tester, _vie1934Verse, 'dựng', tooltip: 'Xóa màu tô');
      await _waitUntil(
        tester,
        () => _paintedWords(tester, vi).isEmpty,
        'the highlight removal',
      );
    },
  );
}
