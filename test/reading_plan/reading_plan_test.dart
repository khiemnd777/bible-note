import 'dart:io';

import 'package:bible_note/reading_plan/reading_plan.dart';
import 'package:bible_note/reading_plan/reading_progress_store.dart';
import 'package:bible_note/scripture/library.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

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
      CREATE TABLE canonical_365_v1 (
        day INTEGER PRIMARY KEY CHECK (day BETWEEN 1 AND 365)
      )
    ''');
    await executor.runCustom('INSERT INTO canonical_365_v1 VALUES (1), (4)');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('365 consecutive days cover all 1189 canonical chapters once', () async {
    final library = await ScriptureLibrary.open();
    final source = library.editions.singleWhere((e) => e.id == 'vie1934');
    final plan = ReadingPlan.canonical(source);
    final chapters = plan.days.expand((day) => day.chapters).toList();

    expect(
      plan.days.map((day) => day.number),
      List.generate(365, (i) => i + 1),
    );
    expect(plan.days.where((day) => day.chapters.length == 3), hasLength(271));
    expect(plan.days.where((day) => day.chapters.length == 4), hasLength(94));
    expect(chapters.toSet(), hasLength(1189));
    expect(chapters, [
      for (final book in source.books)
        for (final chapter in book.chapters)
          (bookId: book.id, chapter: chapter),
    ]);
    expect(plan.days.first.chapters.first, (bookId: 'GEN', chapter: 1));
    expect(plan.days.first.chapters.last, (bookId: 'GEN', chapter: 3));
    expect(plan.days.last.chapters.first, (bookId: 'REV', chapter: 19));
    expect(chapters.last, (bookId: 'REV', chapter: 22));

    for (final edition in library.editions) {
      final available = {
        for (final book in edition.books)
          for (final chapter in book.chapters)
            (bookId: book.id, chapter: chapter),
      };
      expect(available, containsAll(chapters), reason: edition.id);
    }
  });

  test('chapter progress and the start date persist across reopen', () async {
    final directory = await Directory.systemTemp.createTemp('reading-plan-');
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/reading_plan.sqlite');
    final today = DateTime(2028, 2, 28, 17);
    final initial = ReadingProgressStore(NativeDatabase(file));
    try {
      final fresh = await initial.load(today);
      expect(fresh.startDate, DateTime.utc(2028, 2, 28));
      expect(fresh.chapterMasks, isEmpty);
      final masks = await Future.wait([
        initial.setChapterRead(1, 0, true),
        initial.setChapterRead(1, 2, true),
        initial.setChapterRead(365, 3, true),
        initial.setChapterRead(1, 0, true),
      ]);
      expect(masks[0], anyOf(1, 5));
      expect(masks[1], anyOf(4, 5));
      expect(masks[2], 8);
      expect(masks[3], anyOf(1, 5));
    } finally {
      await initial.close();
    }

    final reopened = ReadingProgressStore(NativeDatabase(file));
    addTearDown(reopened.close);
    final saved = await reopened.load(DateTime(2028, 3, 1));
    expect(
      saved.startDate.add(const Duration(days: 1)),
      DateTime.utc(2028, 2, 29),
    );
    expect(saved.chapterMasks, {1: 5, 365: 8});
    expect(await reopened.setChapterRead(1, 2, false), 1);
    expect(await reopened.setChapterRead(1, 2, false), 1);
    await expectLater(reopened.setChapterRead(0, 0, true), throwsRangeError);
    await expectLater(reopened.setChapterRead(1, 3, true), throwsRangeError);
  });

  test(
    'upgrade keeps legacy completion for both three and four chapters',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'reading-plan-v1-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final file = File('${directory.path}/reading_plan.sqlite');
      final legacy = NativeDatabase(file);
      await legacy.ensureOpen(_VersionOne());
      await legacy.close();

      final store = ReadingProgressStore(NativeDatabase(file));
      addTearDown(store.close);
      final today = DateTime(2028, 2, 28);
      expect((await store.load(today)).chapterMasks, {1: 7, 4: 15});
      expect(await store.setChapterRead(4, 3, false), 7);
      expect(await store.setChapterRead(1, 1, false), 5);
      expect((await store.load(today)).chapterMasks, {1: 5, 4: 7});
    },
  );
}
