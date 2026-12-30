import 'dart:io';

import 'package:bible_note/annotations/highlight_store.dart';
import 'package:drift/drift.dart';
import 'package:drift/isolate.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

const _text = 'đời đời';
const _body = '{"ops":[{"insert":"Bình an","attributes":{"bold":true}}]}';

NoteAnchor _anchor({
  String edition = 'vie1934',
  String revision = 'r1',
  int chapter = 3,
  String text = _text,
  int start = 4,
  int end = 7,
}) => NoteAnchor(
  edition: edition,
  revision: revision,
  book: 'JHN',
  chapter: chapter,
  verse: '16',
  text: text,
  start: start,
  end: end,
);

/// Frozen version 1 schema, independent of the current create/migration code.
class _VersionOne implements QueryExecutorUser {
  @override
  int get schemaVersion => 1;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {
    await executor.ensureOpen(this);
    await executor.runCustom('''
      CREATE TABLE annotated_verse (
        id INTEGER PRIMARY KEY, edition TEXT NOT NULL, revision TEXT NOT NULL,
        book TEXT NOT NULL, chapter INTEGER NOT NULL CHECK (chapter >= 0),
        verse TEXT NOT NULL, source_text TEXT NOT NULL,
        UNIQUE (edition, book, chapter, revision, verse)
      )
    ''');
    await executor.runCustom('''
      CREATE TABLE highlight_span (
        verse_id INTEGER NOT NULL REFERENCES annotated_verse(id) ON DELETE CASCADE,
        start_offset INTEGER NOT NULL CHECK (start_offset >= 0),
        end_offset INTEGER NOT NULL CHECK (end_offset > start_offset),
        color TEXT NOT NULL CHECK (length(trim(color)) > 0),
        PRIMARY KEY (verse_id, start_offset)
      ) WITHOUT ROWID
    ''');
    await executor.runCustom(
      "INSERT INTO annotated_verse VALUES (1, 'vie1934', 'r1', 'JHN', 3, '16', 'đời đời')",
    );
    await executor.runCustom(
      "INSERT INTO highlight_span VALUES (1, 4, 7, 'gold')",
    );
  }
}

void main() {
  late HighlightStore store;

  Future<List<NoteAnchor>> anchors() => store.loadNoteAnchors(
    edition: 'vie1934',
    revision: 'r1',
    book: 'JHN',
    chapter: 3,
  );

  Future<List<VerseHighlight>> highlights() => store.loadChapter(
    edition: 'vie1934',
    revision: 'r1',
    book: 'JHN',
    chapter: 3,
  );

  Future<void> paint(String? color, {String revision = 'r1'}) => store.paint(
    edition: 'vie1934',
    revision: revision,
    book: 'JHN',
    chapter: 3,
    verse: '16',
    text: _text,
    start: 4,
    end: 7,
    color: color,
  );

  setUp(() => store = HighlightStore.memory());
  tearDown(() => store.close());

  test(
    'tệp v1 còn đúng vùng tô khi nâng cấp và mở lại ghi chú định dạng',
    () async {
      final directory = await Directory.systemTemp.createTemp('bible-note-v1-');
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/annotations.sqlite');
      final legacy = NativeDatabase(file);
      await legacy.ensureOpen(_VersionOne());
      expect(
        (await legacy.runSelect(
          'PRAGMA user_version',
          [],
        )).single.values.single,
        1,
      );
      await legacy.close();
      await store.close();

      store = await HighlightStore.open(file: file);
      expect(await store.loadNotes(), isEmpty);
      await store.saveNote(anchor: _anchor(), body: _body);
      await store.close();
      store = await HighlightStore.open(file: file);
      final saved = (await store.loadNotes()).single;
      expect(saved.body, _body);
      expect(saved.anchor.text, _text);
      expect(saved.anchor.start, 4);
      expect(saved.updatedAt.isUtc, isTrue);
      await store.deleteNote(saved);
      final mark = (await highlights()).single;
      expect(
        (mark.verse, mark.start, mark.end, mark.color),
        ('16', 4, 7, 'gold'),
      );
    },
  );

  test(
    'xóa vùng tô giữ nguyên các ghi chú nhưng không tạo lịch sử tô giả',
    () async {
      await paint('gold');
      await Future.wait([
        store.saveNote(anchor: _anchor(), body: _body),
        store.saveNote(anchor: _anchor(), body: 'ghi chú thứ hai'),
        paint(null),
      ]);
      expect(await highlights(), isEmpty);
      expect(await store.listArchivedPassages({}), isEmpty);
      expect(await anchors(), hasLength(1));
      final notes = await store.loadNotes();
      expect(notes, hasLength(2));
      await store.deleteNote(notes.first);
      expect((await store.loadNotes()).single.id, notes.last.id);
      await store.deleteNote(notes.last);
      expect(await anchors(), isEmpty);
    },
  );

  test('lỗi dọn bản chụp giữ lại ghi chú đã lưu', () async {
    final directory = await Directory.systemTemp.createTemp('note-delete-');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/annotations.sqlite');
    await store.close();
    store = await HighlightStore.open(file: file);
    await store.saveNote(anchor: _anchor(), body: _body);
    final saved = (await store.loadNotes()).single;

    final database = sqlite3.open(file.path);
    addTearDown(database.close);
    database.execute('''
      CREATE TRIGGER fail_snapshot_cleanup BEFORE DELETE ON annotated_verse
      BEGIN
        SELECT RAISE(ABORT, 'snapshot cleanup failed');
      END
    ''');

    await expectLater(
      store.deleteNote(saved),
      throwsA(
        isA<DriftRemoteException>().having(
          (error) => error.remoteCause.toString(),
          'remoteCause',
          contains('snapshot cleanup failed'),
        ),
      ),
    );
    final restored = (await store.loadNotes()).single;
    expect((restored.id, restored.body), (saved.id, saved.body));

    database.execute('DROP TRIGGER fail_snapshot_cleanup');
    await store.deleteNote(saved);
    expect(await store.loadNotes(), isEmpty);
    expect(database.select('SELECT id FROM annotated_verse'), isEmpty);
  });

  test(
    'lấy màu theo từng phiên bản câu, kể cả vùng tô chưa có ghi chú',
    () async {
      final first = _anchor().address;
      final second = _anchor(revision: 'r2').address;
      final missing = _anchor(chapter: 4).address;
      await paint('mint');
      await paint('rose', revision: 'r2');
      final marks = await store.loadVerseHighlights([
        second,
        first,
        first,
        missing,
      ]);
      expect(marks.keys, unorderedEquals([first, second]));
      expect(marks[first]!.map((m) => (m.start, m.end, m.color)), [
        (4, 7, 'mint'),
      ]);
      expect(marks[second]!.single.color, 'rose');
      expect(await store.loadNotes(), isEmpty);
    },
  );

  test(
    'ghi chú cả câu và chữ lặp được lọc theo phần giao, phiên bản và trang',
    () async {
      await store.saveNote(anchor: _anchor(start: 0), body: 'cả câu');
      await store.saveNote(anchor: _anchor(), body: 'lần hai');
      await store.saveNote(anchor: _anchor(start: 0, end: 3), body: 'lần một');
      await store.saveNote(
        anchor: _anchor(edition: 'ovcb'),
        body: 'khác bản',
      );
      await store.saveNote(
        anchor: _anchor(revision: 'r2'),
        body: 'hiệu đính',
      );
      await store.saveNote(anchor: _anchor(chapter: 4), body: 'khác chương');
      Future<List<String>> overlapping(int start, int end) async =>
          (await store.loadNotes(
            edition: 'vie1934',
            revision: 'r1',
            book: 'JHN',
            chapter: 3,
            verse: '16',
            start: start,
            end: end,
          )).map((n) => n.body).toList();
      expect(await overlapping(0, 3), ['lần một', 'cả câu']);
      expect(await overlapping(3, 4), ['cả câu']);
      expect(await overlapping(4, 7), ['lần hai', 'cả câu']);
      expect(await anchors(), hasLength(3));
      final firstPage = await store.loadNotes(limit: 2);
      expect(firstPage.map((n) => n.body), ['khác chương', 'hiệu đính']);
      final secondPage = await store.loadNotes(
        beforeId: firstPage.last.id,
        limit: 2,
      );
      expect(secondPage.map((n) => n.body), ['khác bản', 'lần một']);
      expect((await store.loadNotes()).first.anchor.revision, 'r1');
    },
  );

  test(
    'phân trang ghi chú theo vị trí UTF-16 rồi đến ghi chú cả câu',
    () async {
      const text = '🙏 đời đời';
      final whole = _anchor(text: text, start: 0, end: text.length);
      final first = _anchor(text: text, start: 3, end: 6);
      await store.saveNote(anchor: whole, body: 'cả câu');
      await store.saveNote(
        anchor: _anchor(text: text, start: 7, end: 10),
        body: 'lần hai',
      );
      await store.saveNote(anchor: first, body: 'lần một cũ');
      await store.saveNote(
        anchor: _anchor(text: text, start: 3, end: 10),
        body: 'cụm dài',
      );
      await store.saveNote(anchor: first, body: 'lần một mới');
      await store.saveNote(anchor: whole, body: 'cả câu mới');
      await store.saveNote(
        anchor: _anchor(text: text, revision: 'r2', start: 3, end: 6),
        body: 'phiên bản khác',
      );

      final page1 = await store.loadVerseNotes(verse: whole, limit: 1);
      expect(page1.map((n) => n.body), ['lần một mới']);
      final page2 = await store.loadVerseNotes(
        verse: whole,
        limit: 4,
        after: page1.single,
      );
      expect(page2.map((n) => n.body), [
        'lần một cũ',
        'cụm dài',
        'lần hai',
        'cả câu mới',
      ]);
      final page3 = await store.loadVerseNotes(
        verse: whole,
        limit: 4,
        after: page2.last,
      );
      expect(page3.map((n) => n.body), ['cả câu']);
    },
  );

  test(
    'sửa nội dung phát hiện thay đổi đồng thời và không làm mất liên kết',
    () async {
      await store.saveNote(anchor: _anchor(), body: _body);
      final old = (await store.loadNotes()).single;
      await store.saveNote(anchor: old.anchor, body: 'mới', existing: old);
      await expectLater(
        store.saveNote(anchor: old.anchor, body: 'cũ', existing: old),
        throwsStateError,
      );
      await expectLater(store.deleteNote(old), throwsStateError);
      final updated = (await store.loadNotes()).single;
      expect(updated.id, old.id);
      expect(updated.body, 'mới');
      expect(updated.updatedAt.isAfter(old.updatedAt), isTrue);
      await expectLater(
        store.saveNote(
          anchor: _anchor(start: 0),
          body: 'đổi vị trí',
          existing: updated,
        ),
        throwsStateError,
      );
      await expectLater(
        store.saveNote(
          anchor: _anchor(text: 'chữ mới'),
          body: _body,
        ),
        throwsStateError,
      );
      expect((await store.loadNotes()).single.anchor.start, 4);
    },
  );

  test(
    'từ chối cắt dấu ghép, surrogate và vị trí rỗng trước khi lưu',
    () async {
      const text = 'a\u0302\u0301 🙏';
      for (final (start, end) in [(0, 2), (4, 5), (4, 4)]) {
        await expectLater(
          store.saveNote(
            anchor: _anchor(text: text, start: start, end: end),
            body: _body,
          ),
          throwsArgumentError,
        );
      }
      await expectLater(
        store.saveNote(anchor: _anchor(), body: ' '),
        throwsArgumentError,
      );
      expect(await store.loadNotes(), isEmpty);
      await store.saveNote(
        anchor: _anchor(text: text, start: 0, end: 3),
        body: _body,
      );
      expect((await anchors()).single.text, text);
    },
  );
}
