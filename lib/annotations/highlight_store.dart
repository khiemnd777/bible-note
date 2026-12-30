import 'dart:io';

import 'package:characters/characters.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import 'notes.dart';

export 'notes.dart';

/// A half-open UTF-16 range in the immutable source text of one verse.
class VerseHighlight {
  const VerseHighlight({
    required this.verse,
    required this.start,
    required this.end,
    required this.color,
  });

  final String verse;
  final int start;
  final int end;
  final String color;
}

typedef ArchivedPassage = ({String edition, String book, int chapter});

class ArchivedVerse {
  const ArchivedVerse({
    required this.revision,
    required this.verse,
    required this.text,
    required this.highlights,
  });

  final String revision;
  final String verse;
  final String text;
  final List<VerseHighlight> highlights;
}

class _AnnotationDatabase extends GeneratedDatabase {
  _AnnotationDatabase(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  Iterable<TableInfo<Table, dynamic>> get allTables => const [];

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (_) => transaction(() async {
      await customStatement('''
        CREATE TABLE annotated_verse (
          id INTEGER PRIMARY KEY,
          edition TEXT NOT NULL,
          revision TEXT NOT NULL,
          book TEXT NOT NULL,
          chapter INTEGER NOT NULL CHECK (chapter >= 0),
          verse TEXT NOT NULL,
          source_text TEXT NOT NULL,
          UNIQUE (edition, book, chapter, revision, verse)
        )
      ''');
      await customStatement('''
        CREATE TABLE highlight_span (
          verse_id INTEGER NOT NULL REFERENCES annotated_verse(id) ON DELETE CASCADE,
          start_offset INTEGER NOT NULL CHECK (start_offset >= 0),
          end_offset INTEGER NOT NULL CHECK (end_offset > start_offset),
          color TEXT NOT NULL CHECK (length(trim(color)) > 0),
          PRIMARY KEY (verse_id, start_offset)
        ) WITHOUT ROWID
      ''');
      await _createNotes();
    }),
    onUpgrade: (_, from, to) async {
      if (from != 1 || to != 2) {
        throw StateError(
          'Unsupported annotation schema migration: $from to $to',
        );
      }
      await transaction(_createNotes);
    },
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await customStatement('PRAGMA busy_timeout = 5000');
    },
  );

  Future<void> _createNotes() async {
    // A retired note id must not identify a new note in stale editors or pages.
    await customStatement('''
      CREATE TABLE IF NOT EXISTS verse_note (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        verse_id INTEGER NOT NULL REFERENCES annotated_verse(id) ON DELETE RESTRICT,
        start_offset INTEGER NOT NULL CHECK (start_offset >= 0),
        end_offset INTEGER NOT NULL CHECK (end_offset > start_offset),
        body TEXT NOT NULL CHECK (length(trim(body)) > 0),
        updated_at INTEGER NOT NULL
      )
    ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS verse_note_ranges
      ON verse_note (verse_id, start_offset, end_offset)
    ''');
  }
}

class HighlightStore {
  HighlightStore._(QueryExecutor executor)
    : _db = _AnnotationDatabase(executor);

  factory HighlightStore.memory() => HighlightStore._(NativeDatabase.memory());

  /// Opens the private annotation database. Tests can supply a temporary file.
  static Future<HighlightStore> open({File? file}) async {
    final location =
        file ??
        File(
          path.join(
            (await getApplicationSupportDirectory()).path,
            'annotations.sqlite',
          ),
        );
    final store = HighlightStore._(NativeDatabase.createInBackground(location));
    try {
      await store._db.customSelect('SELECT 1').getSingle();
      return store;
    } catch (_) {
      await store.close();
      rethrow;
    }
  }

  final _AnnotationDatabase _db;

  Future<List<VerseHighlight>> loadChapter({
    required String edition,
    required String revision,
    required String book,
    required int chapter,
  }) async {
    final rows = await _db
        .customSelect(
          '''
      SELECT v.verse, s.start_offset, s.end_offset, s.color
      FROM annotated_verse v JOIN highlight_span s ON s.verse_id = v.id
      WHERE v.edition = ? AND v.revision = ? AND v.book = ? AND v.chapter = ?
      ORDER BY CAST(v.verse AS INTEGER), v.verse, s.start_offset
    ''',
          variables: [
            Variable(edition),
            Variable(revision),
            Variable(book),
            Variable(chapter),
          ],
        )
        .get();
    return rows.map(_readHighlight).toList();
  }

  /// Loads the colors for the verses displayed by one page of notes.
  Future<Map<VerseAddress, List<VerseHighlight>>> loadVerseHighlights(
    Iterable<VerseAddress> addresses,
  ) async {
    final verses = addresses.toSet();
    if (verses.isEmpty) return {};
    final values = List.filled(verses.length, '(?, ?, ?, ?, ?)').join(', ');
    final rows = await _db
        .customSelect(
          '''
      WITH requested(edition, book, chapter, revision, verse) AS (VALUES $values)
      SELECT v.edition, v.book, v.chapter, v.revision, v.verse,
             s.start_offset, s.end_offset, s.color
      FROM requested r JOIN annotated_verse v
        ON v.edition = r.edition AND v.book = r.book AND v.chapter = r.chapter
        AND v.revision = r.revision AND v.verse = r.verse
      JOIN highlight_span s ON s.verse_id = v.id
      ORDER BY s.start_offset
      ''',
          variables: [
            for (final verse in verses) ...[
              Variable(verse.edition),
              Variable(verse.book),
              Variable(verse.chapter),
              Variable(verse.revision),
              Variable(verse.verse),
            ],
          ],
        )
        .get();
    final grouped = <VerseAddress, List<VerseHighlight>>{};
    for (final row in rows) {
      final address = (
        edition: row.read<String>('edition'),
        revision: row.read<String>('revision'),
        book: row.read<String>('book'),
        chapter: row.read<int>('chapter'),
        verse: row.read<String>('verse'),
      );
      (grouped[address] ??= []).add(_readHighlight(row));
    }
    return grouped;
  }

  /// The archive index reads addresses only, when the reader opens history.
  Future<List<ArchivedPassage>> listArchivedPassages(
    Map<String, String> installedRevisions,
  ) async {
    final pairs = List.filled(installedRevisions.length, '(?, ?)').join(', ');
    final filter = installedRevisions.isEmpty
        ? ''
        : 'AND (edition, revision) NOT IN (VALUES $pairs)';
    final rows = await _db
        .customSelect(
          '''
      SELECT DISTINCT edition, book, chapter FROM annotated_verse
      WHERE EXISTS (SELECT 1 FROM highlight_span WHERE verse_id = annotated_verse.id)
      $filter
      ORDER BY edition, book, chapter
      ''',
          variables: [
            for (final pair in installedRevisions.entries) ...[
              Variable(pair.key),
              Variable(pair.value),
            ],
          ],
        )
        .get();
    return [
      for (final row in rows)
        (
          edition: row.read<String>('edition'),
          book: row.read<String>('book'),
          chapter: row.read<int>('chapter'),
        ),
    ];
  }

  /// Earlier snapshots remain readable after their original bundle is removed.
  Future<List<ArchivedVerse>> loadEarlierRevisions({
    required String edition,
    required String? revision,
    required String book,
    required int chapter,
  }) async {
    final rows = await _db
        .customSelect(
          '''
      SELECT v.id, v.revision, v.verse, v.source_text,
             s.start_offset, s.end_offset, s.color
      FROM annotated_verse v JOIN highlight_span s ON s.verse_id = v.id
      WHERE v.edition = ? AND v.book = ? AND v.chapter = ?
        ${revision == null ? '' : 'AND v.revision <> ?'}
      ORDER BY v.revision, CAST(v.verse AS INTEGER), v.verse, s.start_offset
    ''',
          variables: [
            Variable(edition),
            Variable(book),
            Variable(chapter),
            if (revision != null) Variable(revision),
          ],
        )
        .get();
    final archived = <int, ArchivedVerse>{};
    for (final row in rows) {
      final verse = archived.putIfAbsent(
        row.read<int>('id'),
        () => ArchivedVerse(
          revision: row.read<String>('revision'),
          verse: row.read<String>('verse'),
          text: row.read<String>('source_text'),
          highlights: [],
        ),
      );
      verse.highlights.add(_readHighlight(row));
    }
    return archived.values.toList();
  }

  static VerseHighlight _readHighlight(QueryRow row) => VerseHighlight(
    verse: row.read<String>('verse'),
    start: row.read<int>('start_offset'),
    end: row.read<int>('end_offset'),
    color: row.read<String>('color'),
  );

  static const _anchorColumns = '''
    v.edition, v.revision, v.book, v.chapter, v.verse, v.source_text,
    n.start_offset, n.end_offset
  ''';

  static NoteAnchor _readAnchor(QueryRow row) => NoteAnchor(
    edition: row.read<String>('edition'),
    revision: row.read<String>('revision'),
    book: row.read<String>('book'),
    chapter: row.read<int>('chapter'),
    verse: row.read<String>('verse'),
    text: row.read<String>('source_text'),
    start: row.read<int>('start_offset'),
    end: row.read<int>('end_offset'),
  );

  Future<List<NoteAnchor>> loadNoteAnchors({
    required String edition,
    required String revision,
    required String book,
    required int chapter,
  }) async {
    final rows = await _db
        .customSelect(
          '''
      SELECT DISTINCT $_anchorColumns
      FROM annotated_verse v JOIN verse_note n ON n.verse_id = v.id
      WHERE v.edition = ? AND v.revision = ? AND v.book = ? AND v.chapter = ?
      ORDER BY v.verse, n.start_offset, n.end_offset
      ''',
          variables: [
            Variable(edition),
            Variable(revision),
            Variable(book),
            Variable(chapter),
          ],
        )
        .get();
    return rows.map(_readAnchor).toList();
  }

  /// An unfiltered page includes snapshots whose edition is no longer installed.
  Future<List<BibleNote>> loadNotes({
    String? edition,
    String? revision,
    String? book,
    int? chapter,
    String? verse,
    int? start,
    int? end,
    int? beforeId,
    int? limit,
  }) async {
    if ((start == null) != (end == null) ||
        (start != null && (start < 0 || end! <= start))) {
      throw ArgumentError('Invalid note selection');
    }
    if (limit != null && limit <= 0) throw ArgumentError.value(limit, 'limit');
    final filters = {
      if (edition != null) 'v.edition = ?': Variable(edition),
      if (revision != null) 'v.revision = ?': Variable(revision),
      if (book != null) 'v.book = ?': Variable(book),
      if (chapter != null) 'v.chapter = ?': Variable(chapter),
      if (verse != null) 'v.verse = ?': Variable(verse),
      if (start != null) 'n.end_offset > ?': Variable(start),
      if (end != null) 'n.start_offset < ?': Variable(end),
      if (beforeId != null) 'n.id < ?': Variable(beforeId),
    };
    final rows = await _db
        .customSelect(
          '''
      SELECT n.id, n.body, n.updated_at, $_anchorColumns
      FROM verse_note n JOIN annotated_verse v ON n.verse_id = v.id
      ${filters.isEmpty ? '' : 'WHERE ${filters.keys.join(' AND ')}'}
      ORDER BY n.id DESC
      ${limit == null ? '' : 'LIMIT ?'}
      ''',
          variables: [...filters.values, if (limit != null) Variable(limit)],
        )
        .get();
    return rows.map(_readNote).toList();
  }

  /// Lists notes in reading order, with whole-verse notes at the end.
  Future<List<BibleNote>> loadVerseNotes({
    required NoteAnchor verse,
    required int limit,
    BibleNote? after,
  }) async {
    if (limit <= 0) throw ArgumentError.value(limit, 'limit');
    final cursorFilter = after == null
        ? ''
        : 'WHERE (whole_verse, start_offset, end_offset, -id) > (?, ?, ?, ?)';
    final rows = await _db
        .customSelect(
          '''
      WITH verse_notes AS (
        SELECT n.id, n.body, n.updated_at, $_anchorColumns,
               (n.start_offset = 0 AND n.end_offset = ?) AS whole_verse
        FROM verse_note n JOIN annotated_verse v ON n.verse_id = v.id
        WHERE v.edition = ? AND v.revision = ? AND v.book = ?
          AND v.chapter = ? AND v.verse = ?
      )
      SELECT * FROM verse_notes
      $cursorFilter
      ORDER BY whole_verse, start_offset, end_offset, -id
      LIMIT ?
      ''',
          variables: [
            // Dart's length matches the UTF-16 offsets stored for the note.
            Variable(verse.text.length),
            Variable(verse.edition),
            Variable(verse.revision),
            Variable(verse.book),
            Variable(verse.chapter),
            Variable(verse.verse),
            if (after != null) ...[
              Variable(after.anchor.isWholeVerse ? 1 : 0),
              Variable(after.anchor.start),
              Variable(after.anchor.end),
              Variable(-after.id),
            ],
            Variable(limit),
          ],
        )
        .get();
    return rows.map(_readNote).toList();
  }

  static BibleNote _readNote(QueryRow row) => BibleNote(
    id: row.read<int>('id'),
    anchor: _readAnchor(row),
    body: row.read<String>('body'),
    updatedAt: DateTime.fromMicrosecondsSinceEpoch(
      row.read<int>('updated_at'),
      isUtc: true,
    ),
  );

  Future<void> saveNote({
    required NoteAnchor anchor,
    required String body,
    BibleNote? existing,
  }) async {
    if (body.trim().isEmpty) throw ArgumentError('A note cannot be empty');
    await _db.transaction(() async {
      final verseId = await _snapshotId(anchor);
      final now = DateTime.now().microsecondsSinceEpoch;
      if (existing == null) {
        await _db.customStatement(
          '''
          INSERT INTO verse_note (verse_id, start_offset, end_offset, body, updated_at)
          VALUES (?, ?, ?, ?, ?)
          ''',
          [verseId, anchor.start, anchor.end, body, now],
        );
        return;
      }

      // The timestamp also acts as an edit token, even if the clock moves back.
      final changed = await _db.customUpdate(
        '''
        UPDATE verse_note SET body = ?, updated_at = max(?, updated_at + 1)
        WHERE id = ? AND updated_at = ? AND verse_id = ?
          AND start_offset = ? AND end_offset = ?
        ''',
        variables: [
          Variable(body),
          Variable(now),
          Variable(existing.id),
          Variable(existing.updatedAt.microsecondsSinceEpoch),
          Variable(verseId),
          Variable(anchor.start),
          Variable(anchor.end),
        ],
      );
      if (changed != 1) throw StateError('Note changed or no longer exists');
    });
  }

  Future<void> deleteNote(BibleNote note) async {
    await _db.transaction(() async {
      final target = await _db
          .customSelect(
            'SELECT verse_id FROM verse_note WHERE id = ? AND updated_at = ?',
            variables: [
              Variable(note.id),
              Variable(note.updatedAt.microsecondsSinceEpoch),
            ],
          )
          .getSingleOrNull();
      if (target == null) throw StateError('Note changed or no longer exists');
      await _db.customStatement('DELETE FROM verse_note WHERE id = ?', [
        note.id,
      ]);
      await _removeUnusedSnapshot(target.read<int>('verse_id'));
    });
  }

  Future<void> _removeUnusedSnapshot(int id) => _db.customStatement(
    '''
    DELETE FROM annotated_verse WHERE id = ?
      AND NOT EXISTS (SELECT 1 FROM highlight_span WHERE verse_id = ?)
      AND NOT EXISTS (SELECT 1 FROM verse_note WHERE verse_id = ?)
    ''',
    [id, id, id],
  );

  /// Called inside the write transaction for both highlights and notes.
  Future<int> _snapshotId(NoteAnchor anchor) async {
    final NoteAnchor(
      :edition,
      :revision,
      :book,
      :chapter,
      :verse,
      :text,
      :start,
      :end,
    ) = anchor;
    if ([edition, revision, book, verse].any((value) => value.trim().isEmpty) ||
        chapter < 0) {
      throw ArgumentError('Invalid annotation address');
    }
    RangeError.checkValidRange(start, end, text.length);
    if (start == end) throw ArgumentError('An annotation must select text');
    final wholeCharacters = CharacterRange.at(text, start, end);
    if (wholeCharacters.stringBeforeLength != start ||
        text.length - wholeCharacters.stringAfterLength != end) {
      throw ArgumentError('Selection splits a grapheme cluster');
    }

    // Reserving the write lock before reading spans prevents lost updates.
    await _db.customStatement(
      '''
      INSERT INTO annotated_verse (edition, revision, book, chapter, verse, source_text)
      VALUES (?, ?, ?, ?, ?, ?)
      ON CONFLICT (edition, book, chapter, revision, verse) DO NOTHING
      ''',
      [edition, revision, book, chapter, verse, text],
    );
    final snapshot = await _db
        .customSelect(
          '''
      SELECT id, source_text FROM annotated_verse
      WHERE edition = ? AND revision = ? AND book = ? AND chapter = ? AND verse = ?
      ''',
          variables: [
            Variable(edition),
            Variable(revision),
            Variable(book),
            Variable(chapter),
            Variable(verse),
          ],
        )
        .getSingle();
    if (snapshot.read<String>('source_text') != text) {
      throw StateError('Verse content changed without a new revision');
    }
    return snapshot.read<int>('id');
  }

  Future<void> paint({
    required String edition,
    required String revision,
    required String book,
    required int chapter,
    required String verse,
    required String text,
    required int start,
    required int end,
    required String? color,
  }) async {
    if (color != null && color.trim().isEmpty) {
      throw ArgumentError('Invalid annotation color');
    }
    await _db.transaction(() async {
      final id = await _snapshotId(
        NoteAnchor(
          edition: edition,
          revision: revision,
          book: book,
          chapter: chapter,
          verse: verse,
          text: text,
          start: start,
          end: end,
        ),
      );
      await _writeHighlight(id, start, end, color);
      if (color == null) await _removeUnusedSnapshot(id);
    });
  }

  /// Called inside a write transaction after resolving the verse snapshot.
  Future<void> _writeHighlight(
    int id,
    int start,
    int end,
    String? color,
  ) async {
    // Include neighbors so equal colors can merge at exact boundaries.
    const affected = 'verse_id = ? AND end_offset >= ? AND start_offset <= ?';
    final spans = await _db
        .customSelect(
          '''
        SELECT start_offset, end_offset, color FROM highlight_span
        WHERE $affected ORDER BY start_offset
      ''',
          variables: [Variable(id), Variable(start), Variable(end)],
        )
        .get();
    await _db.customStatement('DELETE FROM highlight_span WHERE $affected', [
      id,
      start,
      end,
    ]);

    var paintedStart = start;
    var paintedEnd = end;
    for (final span in spans) {
      final left = span.read<int>('start_offset');
      final right = span.read<int>('end_offset');
      final previous = span.read<String>('color');
      if (left < start) {
        if (previous == color) {
          paintedStart = left;
        } else {
          await _insertSpan(id, left, start, previous);
        }
      }
      if (right > end) {
        if (previous == color) {
          paintedEnd = right;
        } else {
          await _insertSpan(id, end, right, previous);
        }
      }
    }
    if (color != null) await _insertSpan(id, paintedStart, paintedEnd, color);
  }

  Future<void> _insertSpan(int verseId, int start, int end, String color) =>
      _db.customStatement(
        '''
        INSERT INTO highlight_span (verse_id, start_offset, end_offset, color)
        VALUES (?, ?, ?, ?)
      ''',
        [verseId, start, end, color],
      );

  Future<void> close() => _db.close();
}
