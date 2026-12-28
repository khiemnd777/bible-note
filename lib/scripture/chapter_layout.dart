import 'dart:convert';

import 'package:characters/characters.dart';

import 'verse.dart';

enum LayoutKind { paragraph, poetry, heading, blankLine }

class LayoutMarker {
  const LayoutMarker({
    required this.kind,
    this.offset = 0,
    this.indent = 0,
    this.text,
  });

  final LayoutKind kind;

  /// UTF-16 offset of the first source character on the new line.
  final int offset;
  final int indent;
  final String? text;

  static LayoutMarker _parse(Map<String, dynamic> row, Verse verse) {
    final kind = switch (row['type']) {
      'paragraph' => LayoutKind.paragraph,
      'poetry' => LayoutKind.poetry,
      'heading' => LayoutKind.heading,
      'blank_line' => LayoutKind.blankLine,
      _ => throw const FormatException('Unknown layout marker'),
    };
    final offset = row.containsKey('offset') ? row['offset'] : 0;
    final indent = row.containsKey('indent') ? row['indent'] : 0;
    if (offset is! int ||
        offset < 0 ||
        offset >= verse.text.length ||
        indent is! int ||
        indent < 0 ||
        indent > 3) {
      throw const FormatException('Invalid layout offset or indentation');
    }
    final line = kind == LayoutKind.paragraph || kind == LayoutKind.poetry;
    final fields = {
      'verse',
      'type',
      'offset',
      if (line) 'indent',
      if (offset > 0) 'anchor',
      if (kind == LayoutKind.heading) 'text',
    };
    if (row.keys.any((key) => !fields.contains(key))) {
      throw const FormatException('Unexpected layout field');
    }
    final text = row['text'];
    if (kind == LayoutKind.heading &&
        (text is! String ||
            text.isEmpty ||
            text.trim() != text ||
            text.contains(RegExp(r'[\r\n]')))) {
      throw const FormatException('Invalid layout heading');
    }
    if (offset > 0) {
      // The reader replaces exactly one source space with a visual break.
      // Never search for a similar phrase if a translation revision drifts.
      final anchor = row['anchor'];
      final source = verse.text;
      if (!line ||
          anchor is! String ||
          anchor.isEmpty ||
          anchor.trim() != anchor ||
          source[offset - 1] != ' ' ||
          !source.startsWith(anchor, offset) ||
          CharacterRange.at(source, offset).stringBeforeLength != offset) {
        throw FormatException(
          'Invalid layout anchor at ${verse.label}:$offset',
        );
      }
    }
    return LayoutMarker(kind: kind, offset: offset, indent: indent, text: text);
  }
}

class ChapterLayout {
  const ChapterLayout(this.markers);

  /// Ordered by source verse label, then by position inside the verse.
  final Map<String, List<LayoutMarker>> markers;

  static ChapterLayout parse(
    String json, {
    required String edition,
    required String revision,
    required String book,
    required int chapter,
    required List<Verse> verses,
  }) => BookLayout.decode(json).chapter(
    edition: edition,
    revision: revision,
    book: book,
    chapter: chapter,
    verses: verses,
  );
}

/// The book can be decoded off the UI isolate. Only the requested chapter
/// is interpreted, always against the verses actually being displayed.
class BookLayout {
  BookLayout._(this._data);
  final Map<String, dynamic> _data;

  static BookLayout decode(String json) {
    final data = jsonDecode(json);
    if (data is! Map<String, dynamic> ||
        data['version'] is! int ||
        data['version'] != 1 ||
        data['chapters'] is! Map<String, dynamic>) {
      throw const FormatException('Unsupported book layout');
    }
    return BookLayout._(data);
  }

  ChapterLayout chapter({
    required String edition,
    required String revision,
    required String book,
    required int chapter,
    required List<Verse> verses,
  }) {
    if (_data['edition'] != edition ||
        _data['revision'] != revision ||
        _data['book'] != book) {
      throw FormatException('Unsupported layout for $edition/$book');
    }
    final chapters = _data['chapters'] as Map<String, dynamic>;
    if (!chapters.containsKey('$chapter')) return const ChapterLayout({});
    final rows = chapters['$chapter'];
    if (rows is! List || rows.isEmpty) {
      throw FormatException('Invalid layout for $book $chapter');
    }

    // Source order also works for nonnumeric labels, e.g. a verse bridge.
    final order = {for (final (i, v) in verses.indexed) v.label: i};
    final markers = <String, List<LayoutMarker>>{};
    var previous = -1;
    for (final row in rows) {
      if (row is! Map<String, dynamic>) {
        throw const FormatException('Invalid layout marker');
      }
      final index = order[row['verse']];
      if (index == null || index < previous) {
        throw FormatException(
          'Unknown or out-of-order verse in $book $chapter',
        );
      }
      previous = index;
      final verse = verses[index];
      final marker = LayoutMarker._parse(row, verse);
      final group = markers.putIfAbsent(verse.label, () => []);
      if (group.isNotEmpty) {
        final last = group.last;
        final prefix =
            last.kind == LayoutKind.heading ||
            last.kind == LayoutKind.blankLine;
        if (prefix
            ? marker.offset != 0 || group.any((m) => m.kind == marker.kind)
            : marker.offset <= last.offset) {
          throw FormatException(
            'Duplicate or unordered marker at ${verse.label}',
          );
        }
      }
      group.add(marker);
    }
    for (final group in markers.values) {
      final last = group.last.kind;
      if (last == LayoutKind.heading || last == LayoutKind.blankLine) {
        throw const FormatException('Missing line after layout heading or gap');
      }
    }
    return ChapterLayout(markers);
  }
}
