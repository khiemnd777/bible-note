import 'package:bible_note/annotations/highlight_store.dart';
import 'package:bible_note/reader/chapter_text.dart';
import 'package:bible_note/scripture/library.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _gold = Color(0xFFF0DDA3);

Future<void> _showVerse(
  WidgetTester tester, {
  required String text,
  required Future<void> Function(int, int, String?) onPaint,
  Future<void> Function(Verse, int, int)? onNotes,
  List<NoteAnchor> notes = const [],
  List<VerseHighlight> highlights = const [],
  double width = 320,
  bool englishUi = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: width,
            child: ChapterText(
              verses: [Verse('16', text)],
              highlights: {'16': highlights},
              emptyText: 'Trống',
              notes: {'16': notes},
              onNotes: onNotes ?? (_, _, _) async {},
              fontSize: 20,
              colorFor: (_) => _gold,
              onPaint: (verse, a, b, c) => onPaint(a, b, c),
              englishUi: englishUi,
            ),
          ),
        ),
      ),
    ),
  );
}

Offset _positionOf(WidgetTester tester, int offset) {
  final render = tester
      .state<EditableTextState>(find.byType(EditableText))
      .renderEditable;
  offset += '(16)\u00a0'.length;
  final boxes = render.getBoxesForSelection(
    TextSelection(baseOffset: offset, extentOffset: offset + 1),
  );
  return render.localToGlobal(boxes.first.toRect().center);
}

void main() {
  testWidgets(
    'Chạm vào đúng chữ có ghi chú giữa từ, phân biệt hai chữ liền nhau',
    (tester) async {
      const source = 'dựng';
      final opened = <(int, int)>[];
      await _showVerse(
        tester,
        text: source,
        onPaint: (_, _, _) async {},
        notes: [
          for (final i in [1, 2])
            NoteAnchor(
              edition: 'vie1934',
              revision: 'r1',
              book: 'GEN',
              chapter: 1,
              verse: '16',
              text: source,
              start: i,
              end: i + 1,
            ),
        ],
        onNotes: (_, start, end) async => opened.add((start, end)),
      );
      for (final offset in [1, 2, 3]) {
        await tester.tapAt(_positionOf(tester, offset));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(milliseconds: 400));
      }
      expect(opened, [(1, 2), (2, 3)]);
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'Chỉ chọn số câu thì không được xóa màu của cả câu',
    (tester) async {
      final calls = <(int, int, String?)>[];
      await _showVerse(
        tester,
        text: 'đời đời',
        highlights: [
          VerseHighlight(verse: '16', start: 4, end: 7, color: 'gold'),
        ],
        onPaint: (a, b, color) async => calls.add((a, b, color)),
      );
      final state = tester.state<EditableTextState>(find.byType(EditableText));
      state.userUpdateTextEditingValue(
        state.textEditingValue.copyWith(
          selection: const TextSelection(baseOffset: 1, extentOffset: 3),
        ),
        SelectionChangedCause.longPress,
      );
      await tester.pump();
      state.showToolbar();
      await tester.pumpAndSettle();
      expect(find.byTooltip('Ghi chú'), findsOneWidget);
      final remove = find.byTooltip('Xóa màu tô');
      if (remove.evaluate().isNotEmpty) {
        await tester.tap(remove);
        await tester.pumpAndSettle();
      }
      expect(calls, isEmpty);
      expect(find.byTooltip('Tô vàng'), findsNothing);
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'Các câu nối tiếp, xuống dòng ở đoạn mới và lưu đúng vị trí câu sau',
    (tester) async {
      final actions = <(String, int, int)>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ChapterText(
              verses: const [
                Verse('1', 'Đời đời.'),
                Verse('2', 'Đời đời.'),
                Verse('3', 'Đời đời.'),
              ],
              paragraphs: const {'3'},
              emptyText: '',
              fontSize: 20,
              colorFor: (_) => _gold,
              highlights: const {},
              onPaint: (v, a, b, _) async => actions.add((v.label, a, b)),
              onNotes: (v, a, b) async => actions.add((v.label, a, b)),
            ),
          ),
        ),
      );
      final state = tester.state<EditableTextState>(find.byType(EditableText));
      final text = state.textEditingValue.text;
      expect(text, '(1)\u00a0Đời đời. (2)\u00a0Đời đời.\n(3)\u00a0Đời đời.');
      Offset point(int offset) {
        final rect = state.renderEditable
            .getBoxesForSelection(
              TextSelection(baseOffset: offset, extentOffset: offset + 1),
            )
            .first;
        return state.renderEditable.localToGlobal(rect.toRect().center);
      }

      final first = point(1);
      final second = point(text.indexOf('(2)') + 1);
      expect(first.dy, second.dy);
      expect(point(text.indexOf('(3)') + 1).dy, greaterThan(first.dy));
      await tester.tapAt(second);
      await tester.pumpAndSettle();
      expect(actions, [('2', 0, 8)]);
      await tester.longPressAt(point(text.lastIndexOf('đời') + 1));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Ghi chú'));
      await tester.pumpAndSettle();
      expect(actions.last, ('3', 4, 7));
      state.userUpdateTextEditingValue(
        TextEditingValue(
          text: text,
          selection: TextSelection(
            baseOffset: 6,
            extentOffset: text.indexOf('(3)') - 1,
          ),
        ),
        SelectionChangedCause.longPress,
      );
      await tester.pump();
      state.showToolbar();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Tô vàng'));
      await tester.pumpAndSettle();
      expect(actions, hasLength(2));
      expect(find.text('Hãy chọn chữ trong một câu.'), findsOneWidget);
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'đổi màu và mở ghi chú từ cùng vùng chọn sau khi tô',
    (tester) async {
      final calls = <(int, int, String?)>[];
      final opened = <(int, int)>[];
      final marks = ValueNotifier<List<VerseHighlight>>([]);
      addTearDown(marks.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder(
              valueListenable: marks,
              builder: (_, rows, _) => ChapterText(
                verses: const [Verse('16', 'đời đời')],
                highlights: {'16': rows},
                colorFor: (id) => id == 'gold' ? _gold : Colors.pink,
                emptyText: '',
                fontSize: 20,
                onPaint: (_, a, b, color) async {
                  calls.add((a, b, color));
                  marks.value = [
                    VerseHighlight(
                      verse: '16',
                      start: a,
                      end: b,
                      color: color!,
                    ),
                  ];
                },
                onNotes: (_, a, b) async => opened.add((a, b)),
              ),
            ),
          ),
        ),
      );
      await tester.longPressAt(_positionOf(tester, 5));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Tô vàng'));
      await tester.pumpAndSettle();
      expect(calls, [(4, 7, 'gold')]);
      expect(find.byTooltip('Tô vàng'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsOneWidget);
      await tester.tap(find.byTooltip('Tô hồng'));
      await tester.pumpAndSettle();
      expect(calls, [(4, 7, 'gold'), (4, 7, 'rose')]);
      expect(find.byIcon(Icons.check), findsOneWidget);
      await tester.tap(find.byTooltip('Ghi chú'));
      await tester.pumpAndSettle();
      expect(opened, [(4, 7)]);
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets(
    'drag across a line wrap and remove just the selection',
    (tester) async {
      const text = 'One two three four five six seven.';
      final calls = <(int, int, String?)>[];
      await _showVerse(
        tester,
        text: text,
        englishUi: true,
        width: 190,
        onPaint: (a, b, c) async => calls.add((a, b, c)),
        highlights: [
          VerseHighlight(
            verse: '16',
            start: 0,
            end: text.length,
            color: 'gold',
          ),
        ],
      );
      final start = _positionOf(tester, 5);
      final end = _positionOf(tester, 15);
      expect(end.dy, greaterThan(start.dy));
      final drag = await tester.startGesture(start);
      await tester.pump(const Duration(milliseconds: 700));
      await drag.moveTo(end);
      await tester.pump();
      await drag.up();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Remove highlight'));
      await tester.pumpAndSettle();
      expect(calls, [(text.indexOf('two'), text.indexOf(' five'), null)]);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'partial platform selection keeps Vietnamese combining marks together',
    (tester) async {
      const text = 'a\u0306\u0301n';
      final calls = <(int, int, String?)>[];
      await _showVerse(
        tester,
        text: text,
        onPaint: (a, b, c) async => calls.add((a, b, c)),
      );
      final editable = tester.state<EditableTextState>(
        find.byType(EditableText),
      );
      editable.userUpdateTextEditingValue(
        const TextEditingValue(
          text: '(16)\u00a0$text',
          selection: TextSelection(baseOffset: 7, extentOffset: 6),
        ),
        SelectionChangedCause.longPress,
      );
      await tester.pump();
      editable.showToolbar();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Tô hồng'));
      await tester.pumpAndSettle();
      expect(calls, [(0, 3, 'rose')]);
    },
  );

  testWidgets(
    'the inline verse number is excluded from stored offsets and color spans',
    (tester) async {
      await _showVerse(
        tester,
        text: 'đời đời',
        highlights: [
          VerseHighlight(verse: '16', start: 4, end: 7, color: 'gold'),
        ],
        onPaint: (_, _, _) async {},
      );
      final rich = tester.widget<SelectableText>(find.byType(SelectableText));
      expect(rich.textSpan!.toPlainText(), '(16)\u00a0đời đời');
      expect(rich.textSpan!.children!.first.style?.backgroundColor, isNull);
      final spans = (rich.textSpan!.children!.last as TextSpan).children!
          .cast<TextSpan>();
      expect(spans.map((s) => (s.text, s.style?.backgroundColor)), [
        ('đời ', null),
        ('đời', _gold),
      ]);
    },
  );
}
