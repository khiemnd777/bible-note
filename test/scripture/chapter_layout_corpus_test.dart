import 'dart:convert';

import 'package:bible_note/scripture/chapter_layout.dart';
import 'package:bible_note/scripture/library.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Giữ đúng ranh giới đoạn, khổ thơ và câu khác số trong bản in',
    () async {
      final library = await ScriptureLibrary.open();
      final edition = library.defaultEdition;
      Future<Map<String, List<LayoutMarker>>> read(
        String code,
        int chapter,
      ) async {
        final book = edition.books.singleWhere((book) => book.id == code);
        final verses = await library.read(edition, book, chapter);
        return (await library.readLayout(
          edition,
          book,
          chapter,
          verses,
        )).markers;
      }

      final genesis = await read('GEN', 2);
      expect(genesis.keys, ['1', '4', '5', '8', '10', '15', '18', '25']);
      final psalm = await read('PSA', 2);
      expect(
        psalm.keys.where((v) => psalm[v]!.first.kind == LayoutKind.blankLine),
        ['7', '10'],
      );
      // The transcription repeats label 20. Only the second occurrence (29)
      // starts a stanza. Print 39:1–2 appear in reverse order in VPL 38:39–40.
      final job20 = await read('JOB', 20);
      expect(job20['20']!.first.kind, LayoutKind.poetry);
      expect(job20['29']!.first.kind, LayoutKind.blankLine);
      final job38 = await read('JOB', 38);
      expect(job38['39']!.last.offset, 48);
      expect(job38['40']!.last.offset, 44);
      final matthew = await read('MAT', 17);
      expect(matthew.containsKey('21'), isFalse);
      expect(matthew['22']!.first.kind, LayoutKind.heading);
      expect(
        (await read('REV', 2))['1']!.first.text,
        'Thơ gởi cho Hội-thánh Ê-phê-sô',
      );
      expect((await read('HEB', 10))['7']!.single.offset, 0);
    },
  );

  test('Bố cục VIE1934 khớp 66 sách, 1.189 chương và 31.102 câu', () async {
    final library = await ScriptureLibrary.open();
    final edition = library.defaultEdition;
    expect(edition.id, 'vie1934');
    expect(edition.books.map((book) => book.id).toSet(), hasLength(66));

    const folder = 'assets/layout/vie1934/';
    final assets = await AssetManifest.loadFromAssetBundle(rootBundle);
    expect(
      assets.listAssets().where((path) => path.startsWith(folder)),
      unorderedEquals(edition.books.map((book) => '$folder${book.id}.json')),
    );

    var chapterCount = 0;
    var verseCount = 0;
    for (final book in edition.books) {
      final json = await rootBundle.loadString('$folder${book.id}.json');
      final document = jsonDecode(json) as JsonObject;
      final chapters = document['chapters'] as JsonObject;
      expect(
        chapters.keys,
        unorderedEquals(book.chapters.map((chapter) => '$chapter')),
        reason: book.id,
      );

      for (final chapter in book.chapters) {
        final reference = '${book.id} $chapter';
        final verses = await library.read(edition, book, chapter);
        expect(
          verses.map((verse) => verse.label),
          List.generate(verses.length, (i) => '${i + 1}'),
          reason: reference,
        );
        final ChapterLayout layout;
        try {
          layout = await library.readLayout(edition, book, chapter, verses);
        } on FormatException catch (error) {
          fail('$reference — ${error.message}');
        }

        // Each chapter starts a new block. Later verses may flow together.
        final first = layout.markers['1'];
        expect(
          first?.any(
            (m) =>
                m.offset == 0 &&
                (m.kind == LayoutKind.paragraph || m.kind == LayoutKind.poetry),
          ),
          isTrue,
          reason: reference,
        );
        for (final entry in layout.markers.entries) {
          expect(
            entry.value.last.kind,
            anyOf(LayoutKind.paragraph, LayoutKind.poetry),
            reason: '$reference:${entry.key}',
          );
        }
        chapterCount++;
        verseCount += verses.length;
      }
    }
    expect(chapterCount, 1189);
    expect(verseCount, 31102);
  });
}
