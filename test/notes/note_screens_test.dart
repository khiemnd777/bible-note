import 'dart:convert';
import 'dart:io';

import 'package:bible_note/annotations/highlight_presentation.dart';
import 'package:bible_note/annotations/highlight_store.dart';
import 'package:bible_note/l10n/strings.dart';
import 'package:bible_note/notes/note_screens.dart';
import 'package:bible_note/reader/reader_model.dart';
import 'package:bible_note/scripture/library.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _text = 'Ban đầu có Ngôi Lời';

NoteAnchor _anchor(int start, int end, {String edition = 'vie1934'}) =>
    NoteAnchor(
      edition: edition,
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

  testWidgets('chia sẻ PNG từ ghi chú trên một cụm và giữ toàn bộ câu', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 650);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    final temp = Directory.systemTemp.createTempSync('bible-note-share-test');
    addTearDown(() => temp.deleteSync(recursive: true));
    final messenger = tester.binding.defaultBinaryMessenger;
    const tempChannel = MethodChannel('plugins.flutter.io/path_provider');
    const shareChannel = MethodChannel('dev.fluttercommunity.plus/share');
    messenger.setMockMethodCallHandler(
      tempChannel,
      (_) => SynchronousFuture(temp.path),
    );
    MethodCall? shareCall;
    messenger.setMockMethodCallHandler(shareChannel, (call) {
      shareCall = call;
      return SynchronousFuture('');
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(tempChannel, null);
      messenger.setMockMethodCallHandler(shareChannel, null);
    });

    final body = List.filled(
      14,
      'Ghi chú dòng dài để kiểm tra xuất ảnh.',
    ).join('\n');
    final note = BibleNote(
      id: 1,
      anchor: _anchor(11, _text.length, edition: 'ovcb'),
      body: jsonEncode({
        'v': 1,
        'text': body,
        'runs': [
          [0, 7, 7],
        ],
      }),
      updatedAt: DateTime.utc(2026),
    );

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('vi'),
        localizationsDelegates: Strings.localizationsDelegates,
        supportedLocales: Strings.supportedLocales,
        home: NoteListScreen(
          model: _Model([note]),
          anchor: _anchor(0, _text.length, edition: 'ovcb'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('note-1')));
    await tester.pumpAndSettle();
    expect(find.text(_text), findsNothing);
    expect(find.text('Ngôi Lời'), findsOneWidget);
    await tester.tap(find.byTooltip('Chia sẻ ảnh'));
    await tester.pumpAndSettle();

    expect(shareCall, isNull);
    expect(find.text('Xem trước ảnh'), findsOneWidget);
    expect(find.text(_text), findsOneWidget);
    expect(find.text('JHN 1:1  ·  ovcb'), findsOneWidget);
    expect(
      find.textContaining('creativecommons.org/licenses/by-sa/4.0/'),
      findsOneWidget,
    );
    final rich = tester.widget<Text>(find.text(body)).textSpan as TextSpan;
    final first = rich.children!.first as TextSpan;
    expect(first.style?.fontWeight, FontWeight.bold);
    expect(first.style?.fontStyle, FontStyle.italic);
    expect(first.style?.decoration, TextDecoration.underline);

    await tester.runAsync(
      () => tester.tap(find.widgetWithText(FilledButton, 'Chia sẻ ảnh')),
    );
    for (var i = 0; i < 100 && shareCall == null; i++) {
      // PNG rasterization and file I/O run outside the widget test clock.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    expect(shareCall, isNotNull);
    final shared = shareCall!;
    expect(shared.method, 'share');
    expect(shared.arguments['mimeTypes'], ['image/png']);
    expect(shared.arguments['text'], isNull);
    expect(shared.arguments['originWidth'], greaterThan(0));
    final path = (shared.arguments['paths'] as List).single as String;
    expect(path, endsWith('bible-note.png'));
    final png = File(path).readAsBytesSync();
    expect(png.take(8), [137, 80, 78, 71, 13, 10, 26, 10]);
    final header = ByteData.sublistView(png);
    expect(header.getUint32(16), 1080);
    expect(header.getUint32(20), greaterThan(1300));
    await tester.pumpAndSettle();
    expect(find.text('Xem trước ảnh'), findsOneWidget);
  });
}
