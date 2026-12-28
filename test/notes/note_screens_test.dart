import 'dart:convert';

import 'package:bible_note/annotations/highlight_presentation.dart';
import 'package:bible_note/annotations/highlight_store.dart';
import 'package:bible_note/l10n/strings.dart';
import 'package:bible_note/notes/note_screens.dart';
import 'package:bible_note/reader/reader_model.dart';
import 'package:bible_note/scripture/library.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _text = 'Ban đầu có Ngôi Lời';

NoteAnchor _anchor(int start, int end) => NoteAnchor(
  edition: 'vie1934',
  revision: 'r1',
  book: 'JHN',
  chapter: 1,
  verse: '1',
  text: _text,
  start: start,
  end: end,
);

BibleNote _note(int id, NoteAnchor anchor, String body) => BibleNote(
  id: id,
  anchor: anchor,
  body: jsonEncode({'v': 1, 'text': body, 'runs': []}),
  updatedAt: DateTime.utc(2026),
);

class _Library extends Fake implements ScriptureLibrary {
  @override
  final List<Edition> editions = [];
}

class _Store extends Fake implements HighlightStore {
  _Store(this.rows);
  final List<BibleNote> rows;

  @override
  Future<Map<VerseAddress, List<VerseHighlight>>> loadVerseHighlights(
    Iterable<VerseAddress> addresses,
  ) async => {
    addresses.single: const [
      VerseHighlight(verse: '1', start: 8, end: 10, color: 'rose'),
      VerseHighlight(verse: '1', start: 11, end: 15, color: 'gold'),
      VerseHighlight(verse: '1', start: 16, end: 19, color: 'mint'),
    ],
  };

  @override
  Future<List<BibleNote>> loadVerseNotes({
    required NoteAnchor verse,
    required int limit,
    BibleNote? after,
  }) async {
    expect(verse.isWholeVerse, isTrue);
    return rows;
  }
}

class _Model extends Fake implements ReaderModel {
  _Model(List<BibleNote> rows) : store = _Store(rows);

  @override
  final HighlightStore store;

  @override
  final ScriptureLibrary library = _Library();

  @override
  String get locale => 'vi';
}

void main() {
  for (final hasWholeNote in [false, true]) {
    testWidgets('nhóm theo cụm chữ, có ghi chú cả câu: $hasWholeNote', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(800, 1000);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final whole = _anchor(0, _text.length);
      final word = _anchor(_text.indexOf('Ngôi Lời'), _text.length);
      final model = _Model([
        _note(1, _anchor(0, 'Ban đầu'.length), 'Ý về thời điểm'),
        _note(3, word, 'Ý về danh xưng'),
        _note(2, word, 'Một ý khác'),
        if (hasWholeNote) _note(4, whole, 'Ý về cả câu'),
      ]);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('vi'),
          localizationsDelegates: Strings.localizationsDelegates,
          supportedLocales: Strings.supportedLocales,
          home: NoteListScreen(model: model, anchor: whole),
        ),
      );
      await tester.pumpAndSettle();

      final orderedLabels = [
        _text,
        '“Ban đầu”',
        'Ý về thời điểm',
        '“Ngôi Lời”',
        'Ý về danh xưng',
        'Một ý khác',
        if (hasWholeNote) ...['Cả câu', 'Ý về cả câu'],
      ];
      var previousTop = -1.0;
      for (final label in orderedLabels) {
        final item = find.text(label, findRichText: true);
        expect(item, findsOneWidget);
        final top = tester.getTopLeft(item).dy;
        expect(top, greaterThan(previousTop), reason: label);
        previousTop = top;
      }
      if (!hasWholeNote) expect(find.text('Cả câu'), findsNothing);
      final quote = tester.widget<Text>(find.text(_text));
      expect(
        (quote.textSpan! as TextSpan).children!
            .cast<TextSpan>()
            .where((span) => span.style?.backgroundColor != null)
            .map((span) => (span.text, span.style!.backgroundColor)),
        [
          ('có', highlightColor('rose')),
          ('Ngôi', highlightColor('gold')),
          ('Lời', highlightColor('mint')),
        ],
      );
      expect(find.byKey(const ValueKey('highlight-dot-gold')), findsOneWidget);
      expect(find.byKey(const ValueKey('highlight-dot-mint')), findsOneWidget);
      expect(find.byKey(const ValueKey('highlight-dot-rose')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('note-2')));
      await tester.pumpAndSettle();
      expect(find.text('Sửa ghi chú'), findsOneWidget);
      expect(find.text('Ngôi Lời'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        'Một ý khác',
      );
    });
  }
}
