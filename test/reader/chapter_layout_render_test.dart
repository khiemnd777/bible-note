import 'package:bible_note/annotations/highlight_store.dart';
import 'package:bible_note/reader/chapter_text.dart';
import 'package:bible_note/scripture/chapter_layout.dart';
import 'package:bible_note/scripture/library.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Iterable<TextSpan> _leaves(TextSpan span) sync* {
  if (span.text != null) yield span;
  for (final child in span.children ?? const <InlineSpan>[]) {
    yield* _leaves(child as TextSpan);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Chỉ áp dụng bố cục cho đúng sách, chương và ấn bản trong gói',
    () async {
      final library = await ScriptureLibrary.open();
      Future<ChapterLayout> layout(
        String id,
        String bookId,
        int chapter,
      ) async {
        final ed = library.editions.singleWhere((e) => e.id == id);
        final book = ed.books.singleWhere((b) => b.id == bookId);
        final verses = await library.read(ed, book, chapter);
        return library.readLayout(ed, book, chapter, verses);
      }

      final genesis = await layout('vie1934', 'GEN', 1);
      expect(genesis.markers.keys, [
        '1',
        '2',
        '6',
        '9',
        '14',
        '20',
        '24',
        '26',
        '29',
      ]);
      expect(genesis.markers['1']!.first.text, 'Sự sáng tạo trời đất');
      expect(genesis.markers['26']!.first.text, 'Loài người được dựng nên');
      expect((await layout('vie1934', 'GEN', 2)).markers, isNotEmpty);
      expect((await layout('ovcb', 'GEN', 1)).markers, isEmpty);
      expect((await layout('web', 'PSA', 23)).markers, isEmpty);
      final john = await layout('vie1934', 'JHN', 1);
      expect(john.markers.keys, ['1', '6', '14', '19', '29', '35', '40', '43']);
      expect(john.markers['1']!.first.text, 'Ngôi Lời');
      expect(john.markers['19']!.first.text, 'Lời chứng của Giăng');
      expect(john.markers['35']!.first.text, 'Những môn đồ đầu tiên');
      final psa = await layout('vie1934', 'PSA', 23);
      expect(psa.markers['1']!.first.text, 'Đấng chăn giữ tôi');
      expect(
        psa.markers.map(
          (label, group) => MapEntry(
            label,
            group
                .where((m) => m.kind == LayoutKind.poetry)
                .map((m) => m.offset)
                .toList(),
          ),
        ),
        {
          '1': <int>[],
          '2': [0, 46],
          '3': [0, 26],
          '4': [0, 38, 87],
          '5': [0, 21, 50, 76],
          '6': [0, 23, 64, 97],
        },
      );
    },
  );

  testWidgets('Đổi cỡ chữ trên màn hình hẹp chỉ thay đổi ngắt dòng tự nhiên', (
    tester,
  ) async {
    const text =
        'Ngài khiến tôi an nghỉ nơi đồng cỏ xanh tươi, Dẫn tôi đến mé nước bình tịnh.';
    const layout = ChapterLayout({
      '2': [
        LayoutMarker(kind: LayoutKind.poetry),
        LayoutMarker(kind: LayoutKind.poetry, offset: 46, indent: 1),
      ],
    });
    final heights = <double>[];
    for (final size in [16.0, 32.0]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(
                width: 290,
                child: ChapterText(
                  verses: const [Verse('2', text)],
                  layout: layout,
                  highlights: const {},
                  colorFor: (_) => Colors.yellow,
                  onPaint: (_, _, _, _) async {},
                  onNotes: (_, _, _) async {},
                  fontSize: size,
                  emptyText: '',
                ),
              ),
            ),
          ),
        ),
      );
      final editable = tester.state<EditableTextState>(
        find.byType(EditableText),
      );
      expect(
        editable.textEditingValue.text,
        '(2)\u00a0${text.substring(0, 45)}\n\u2003${text.substring(46)}',
      );
      heights.add(editable.renderEditable.size.height);
      expect(tester.takeException(), isNull);
    }
    expect(heights.last, greaterThan(heights.first));
  });

  testWidgets(
    'Tiêu đề và khoảng thụt không đổi vị trí tô hoặc ghi chú qua dòng thơ',
    (tester) async {
      const verse = Verse('2', 'xanh tươi, Dẫn tôi');
      final split = verse.text.indexOf('Dẫn');
      final start = verse.text.indexOf('tươi');
      final end = split + 'Dẫn'.length;
      const color = Color(0xffffd870);
      final opened = <(String, int, int)>[];
      final painted = <(String, int, int)>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ChapterText(
              verses: const [verse, Verse('3', 'Ngài bổ lại.')],
              layout: ChapterLayout({
                '2': [
                  const LayoutMarker(kind: LayoutKind.heading, text: 'Bài thơ'),
                  const LayoutMarker(kind: LayoutKind.poetry),
                  LayoutMarker(
                    kind: LayoutKind.poetry,
                    offset: split,
                    indent: 1,
                  ),
                ],
                '3': const [
                  LayoutMarker(kind: LayoutKind.blankLine),
                  LayoutMarker(kind: LayoutKind.paragraph, indent: 1),
                ],
              }),
              highlights: {
                '2': [
                  VerseHighlight(
                    verse: '2',
                    start: start,
                    end: end,
                    color: 'gold',
                  ),
                ],
              },
              notes: {
                '2': [
                  NoteAnchor(
                    edition: 'vie1934',
                    revision: 'r',
                    book: 'PSA',
                    chapter: 23,
                    verse: '2',
                    text: verse.text,
                    start: start,
                    end: end,
                  ),
                ],
              },
              emptyText: '',
              fontSize: 21,
              colorFor: (_) => color,
              onPaint: (v, a, b, _) async => painted.add((v.label, a, b)),
              onNotes: (v, a, b) async => opened.add((v.label, a, b)),
            ),
          ),
        ),
      );
      final editable = tester.state<EditableTextState>(
        find.byType(EditableText),
      );
      final text = editable.textEditingValue.text;
      expect(
        text,
        'Bài thơ\n(2)\u00a0xanh tươi,\n\u2003Dẫn tôi\n\n\u2003(3)\u00a0Ngài bổ lại.',
      );
      final span = tester
          .widget<SelectableText>(find.byType(SelectableText))
          .textSpan!;
      final marked = _leaves(
        span,
      ).where((s) => s.style?.backgroundColor == color);
      expect(marked.map((s) => s.text), ['tươi,', 'Dẫn']);
      expect(
        marked.every((s) => s.style?.decoration == TextDecoration.underline),
        isTrue,
      );
      final second = text.indexOf('Dẫn');
      final box = editable.renderEditable
          .getBoxesForSelection(
            TextSelection(baseOffset: second, extentOffset: second + 1),
          )
          .first;
      await tester.tapAt(
        editable.renderEditable.localToGlobal(box.toRect().center),
      );
      await tester.pumpAndSettle();
      expect(opened, [('2', start, end)]);

      Future<void> select(int a, int b) async {
        editable.userUpdateTextEditingValue(
          editable.textEditingValue.copyWith(
            selection: TextSelection(baseOffset: a, extentOffset: b),
          ),
          SelectionChangedCause.longPress,
        );
        await tester.pump();
        editable.showToolbar();
        await tester.pumpAndSettle();
      }

      await select(second + 3, text.indexOf('tươi'));
      await tester.tap(find.byTooltip('Tô vàng'));
      await tester.pumpAndSettle();
      expect(painted, [('2', start, end)]);
      await select(second, second + 3);
      await tester.tap(find.byTooltip('Ghi chú'));
      await tester.pumpAndSettle();
      expect(opened.last, ('2', split, end));
      await select(text.indexOf('Ngài'), text.indexOf('Ngài') + 4);
      await tester.tap(find.byTooltip('Tô vàng'));
      await tester.pumpAndSettle();
      expect(painted.last, ('3', 0, 4));
      await select(0, 3);
      expect(find.byTooltip('Tô vàng'), findsNothing);
      expect(find.byTooltip('Ghi chú'), findsNothing);
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );
}
