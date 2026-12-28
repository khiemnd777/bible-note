import '../scripture/library.dart';

typedef ChapterReference = ({String bookId, int chapter});

class ReadingDay {
  const ReadingDay(this.number, this.chapters);

  final int number;
  final List<ChapterReference> chapters;
}

class ReadingPlan {
  ReadingPlan._(this.days);

  static const dayCount = 365;
  static const sourceEditionId = 'vie1934';
  static const _chapterCount = 1189;
  final List<ReadingDay> days;

  static int _boundary(int day) => day * _chapterCount ~/ dayCount;

  static int chaptersOn(int day) => _boundary(day) - _boundary(day - 1);

  static int completedMask(int day) => (1 << chaptersOn(day)) - 1;

  // Use UTC as a date-only representation so adding a day also works across DST.
  static DateTime calendarDate(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day);

  factory ReadingPlan.canonical(Edition edition) {
    final chapters = [
      for (final book in edition.books)
        for (final chapter in book.chapters)
          (bookId: book.id, chapter: chapter),
    ];
    if (edition.id != sourceEditionId ||
        edition.books.length != 66 ||
        chapters.length != _chapterCount) {
      throw StateError(
        'The VIE1934 reading plan requires 66 books and 1189 chapters',
      );
    }

    // Day numbers are persisted as part of the canonical schedule v1.
    // Keep this partition and the source chapter order stable for that version.
    return ReadingPlan._(
      List.unmodifiable(
        List.generate(dayCount, (index) {
          final start = _boundary(index);
          final end = _boundary(index + 1);
          return ReadingDay(
            index + 1,
            List.unmodifiable(chapters.getRange(start, end)),
          );
        }),
      ),
    );
  }
}
