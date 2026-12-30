import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import 'reading_plan.dart';

typedef ReadingProgress = ({DateTime startDate, Map<int, int> chapterMasks});

class _ProgressDatabase extends GeneratedDatabase {
  _ProgressDatabase(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];

  Future<void> _createProgressTables() async {
    await customStatement('''
      CREATE TABLE IF NOT EXISTS canonical_365_chapters (
        day INTEGER PRIMARY KEY CHECK (day BETWEEN 1 AND 365),
        chapter_mask INTEGER CHECK (chapter_mask BETWEEN 0 AND 15)
      )
    ''');
    await customStatement('''
      CREATE TABLE IF NOT EXISTS reading_plan_start (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        start_date INTEGER NOT NULL
      )
    ''');
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (_) => transaction(_createProgressTables),
    onUpgrade: (_, from, to) async {
      if (from != 1 || to != 2) {
        throw StateError('Unsupported plan schema migration: $from to $to');
      }
      await transaction(() async {
        await _createProgressTables();
        // A row with no mask came from the previous "whole day read" setting.
        await customStatement('''
          INSERT INTO canonical_365_chapters (day)
          SELECT day FROM canonical_365_v1 WHERE true
          ON CONFLICT (day) DO NOTHING
        ''');
      });
    },
  );
}

class ReadingProgressStore {
  ReadingProgressStore(QueryExecutor executor)
    : _db = _ProgressDatabase(executor);

  factory ReadingProgressStore.local() => ReadingProgressStore(
    LazyDatabase(() async {
      final directory = await getApplicationSupportDirectory();
      return NativeDatabase.createInBackground(
        File(path.join(directory.path, 'reading_plan.sqlite')),
      );
    }),
  );

  final _ProgressDatabase _db;

  Future<ReadingProgress> load(DateTime today) => _db.transaction(() async {
    await _db.customStatement(
      '''
      INSERT INTO reading_plan_start (id, start_date) VALUES (1, ?)
      ON CONFLICT (id) DO NOTHING
      ''',
      [ReadingPlan.calendarDate(today).millisecondsSinceEpoch],
    );
    final start = await _db
        .customSelect('SELECT start_date FROM reading_plan_start WHERE id = 1')
        .getSingle();
    final rows = await _db
        .customSelect('SELECT day, chapter_mask FROM canonical_365_chapters')
        .get();
    return (
      startDate: DateTime.fromMillisecondsSinceEpoch(
        start.read<int>('start_date'),
        isUtc: true,
      ),
      chapterMasks: {
        for (final row in rows)
          row.read<int>('day'):
              row.readNullable<int>('chapter_mask') ??
              ReadingPlan.completedMask(row.read<int>('day')),
      },
    );
  });

  Future<int> setChapterRead(int day, int chapterIndex, bool isRead) async {
    RangeError.checkValueInInterval(day, 1, ReadingPlan.dayCount, 'day');
    RangeError.checkValueInInterval(
      chapterIndex,
      0,
      ReadingPlan.chaptersOn(day) - 1,
      'chapterIndex',
    );
    final flag = 1 << chapterIndex;
    final all = ReadingPlan.completedMask(day);
    // Keep the mask read in the write transaction on SQLite versions without RETURNING.
    return _db.transaction(() async {
      await _db.customStatement(
        '''
        INSERT INTO canonical_365_chapters (day, chapter_mask) VALUES (?, ?)
        ON CONFLICT (day) DO UPDATE SET chapter_mask =
          (COALESCE(chapter_mask, ?) & ?) | excluded.chapter_mask
        ''',
        [day, isRead ? flag : 0, all, isRead ? all : all ^ flag],
      );
      final row = await _db
          .customSelect(
            'SELECT chapter_mask FROM canonical_365_chapters WHERE day = ?',
            variables: [Variable(day)],
          )
          .getSingle();
      return row.read<int>('chapter_mask');
    });
  }

  Future<void> close() => _db.close();
}
