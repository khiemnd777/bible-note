import 'dart:io';

import 'package:bible_note/annotations/highlight_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late HighlightStore store;
  const sample = 'đời đời và yêu thương';

  Future<void> paint(
    int start,
    int end,
    String? color, {
    String edition = 'ovcb',
    String revision = 'r1',
    String book = 'JHN',
    int chapter = 3,
    String verse = '16',
    String text = sample,
  }) => store.paint(
    edition: edition,
    revision: revision,
    book: book,
    chapter: chapter,
    verse: verse,
    text: text,
    start: start,
    end: end,
    color: color,
  );

  Future<List<(String, int, int, String)>> load({
    String edition = 'ovcb',
    String revision = 'r1',
    String book = 'JHN',
    int chapter = 3,
  }) async {
    final highlights = await store.loadChapter(
      edition: edition,
      revision: revision,
      book: book,
      chapter: chapter,
    );
    return highlights.map((h) => (h.verse, h.start, h.end, h.color)).toList();
  }

  setUp(() => store = HighlightStore.memory());
  tearDown(() => store.close());

  test('chỉ tô lần xuất hiện được chọn và giữ theo địa chỉ ấn bản', () async {
    await paint(4, 7, 'gold');
    await paint(0, 3, 'mint', verse: '2-3');
    expect(await load(), [('2-3', 0, 3, 'mint'), ('16', 4, 7, 'gold')]);
    expect(await load(edition: 'web'), isEmpty);
    expect(await load(revision: 'r2'), isEmpty);
    expect(await load(book: 'MRK'), isEmpty);
    expect(await load(chapter: 4), isEmpty);
  });

  test(
    'đổi màu phần giao, thao tác lặp, nối phần liền kề và xóa một phần',
    () async {
      await paint(0, 12, 'gold');
      await paint(4, 7, 'mint');
      await paint(4, 7, 'mint');
      expect(await load(), [
        ('16', 0, 4, 'gold'),
        ('16', 4, 7, 'mint'),
        ('16', 7, 12, 'gold'),
      ]);
      await paint(4, 7, 'gold');
      expect(await load(), [('16', 0, 12, 'gold')]);
      await paint(4, 7, null);
      await paint(4, 7, null);
      expect(await load(), [('16', 0, 4, 'gold'), ('16', 7, 12, 'gold')]);
      await paint(0, 12, null);
      expect(await load(), isEmpty);
      expect(
        await store.loadEarlierRevisions(
          edition: 'ovcb',
          revision: 'r2',
          book: 'JHN',
          chapter: 3,
        ),
        isEmpty,
      );
    },
  );

  test('tô đồng thời không ghi mất vùng tô đã có', () async {
    await Future.wait([
      paint(0, 3, 'gold'),
      paint(4, 7, 'mint'),
      paint(0, 3, 'gold'),
    ]);
    expect(await load(), [('16', 0, 3, 'gold'), ('16', 4, 7, 'mint')]);
  });

  test(
    'kiểm tra biên cụm ký tự trước khi ghi kể cả dấu ghép và emoji',
    () async {
      const text = 'a\u0302\u0301 🙏';
      await paint(0, 3, 'gold', text: text);
      await expectLater(paint(0, 2, 'mint', text: text), throwsArgumentError);
      await expectLater(paint(2, 3, null, text: text), throwsArgumentError);
      await expectLater(paint(5, 6, 'mint', text: text), throwsArgumentError);
      await expectLater(paint(0, 7, 'mint', text: text), throwsRangeError);
      await expectLater(paint(2, 2, null, text: text), throwsArgumentError);
      expect(await load(), [('16', 0, 3, 'gold')]);
    },
  );

  test('lưu nguyên văn cũ và ngăn gắn vùng tô vào bản sửa sai mã', () async {
    await paint(4, 7, 'gold');
    await paint(0, 3, 'mint');
    const revised = 'Câu đã sửa';
    await expectLater(paint(0, 3, 'rose', text: revised), throwsStateError);
    await paint(0, 3, 'rose', revision: 'r2', text: revised);
    expect(await load(revision: 'r2'), [('16', 0, 3, 'rose')]);
    final archives = await store.loadEarlierRevisions(
      edition: 'ovcb',
      revision: 'r2',
      book: 'JHN',
      chapter: 3,
    );
    expect(archives, hasLength(1));
    expect(archives.single.text, sample);
    expect(archives.single.revision, 'r1');
    expect(archives.single.verse, '16');
    expect(archives.single.highlights.map((h) => h.start), [0, 4]);
  });

  test('mở kho vùng tô kể cả khi chương hoặc ấn bản đã bị gỡ', () async {
    await paint(0, 3, 'gold', revision: 'installed');
    await paint(0, 3, 'gold', revision: 'earlier', book: 'LOST', chapter: 9);
    await paint(
      4,
      7,
      'mint',
      revision: 'earlier',
      book: 'LOST',
      chapter: 9,
      verse: '17',
    );
    await paint(0, 3, 'rose', edition: 'removed', revision: 'installed');
    expect(await store.listArchivedPassages({'ovcb': 'installed'}), [
      (edition: 'ovcb', book: 'LOST', chapter: 9),
      (edition: 'removed', book: 'JHN', chapter: 3),
    ]);
    expect(await store.listArchivedPassages({}), hasLength(3));
    final rows = await store.loadEarlierRevisions(
      edition: 'removed',
      revision: null,
      book: 'JHN',
      chapter: 3,
    );
    expect(rows.single.text, sample);
    expect(rows.single.highlights.single.color, 'rose');
  });

  test('đóng và mở lại tệp SQLite vẫn đọc đúng vùng chọn', () async {
    final directory = await Directory.systemTemp.createTemp('bible-note-test-');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/annotations.sqlite');
    await store.close();
    store = await HighlightStore.open(file: file);
    await paint(4, 7, 'gold');
    await store.close();
    store = await HighlightStore.open(file: file);
    expect(await load(), [('16', 4, 7, 'gold')]);
  });
}
