import 'dart:convert';

import 'package:bible_note/scripture/chapter_layout.dart';
import 'package:bible_note/scripture/verse.dart';
import 'package:flutter_test/flutter_test.dart';

const _line = {'verse': '2', 'type': 'paragraph'};
const _heading = {'verse': '2', 'type': 'heading', 'text': 'Tiêu đề'};
const _continuation = {
  'verse': '2',
  'type': 'poetry',
  'offset': 3,
  'anchor': 'dấu',
  'indent': 1,
};

ChapterLayout _parse(
  List<Object?> markers, {
  Map<String, Object?> fields = const {},
}) {
  return ChapterLayout.parse(
    jsonEncode({
      'version': 1,
      'edition': 'vie1934',
      'revision': 'r1',
      'book': 'GEN',
      'chapters': {'1': markers},
      ...fields,
    }),
    edition: 'vie1934',
    revision: 'r1',
    book: 'GEN',
    chapter: 1,
    verses: const [Verse('2', '🙏 dấu ấn'), Verse('10-11', 'Đời đời')],
  );
}

void main() {
  test('Mốc UTF-16 sau emoji, dòng trống, tiêu đề và câu ghép', () {
    final layout = _parse([
      {'verse': '2', 'type': 'blank_line'},
      _heading,
      _line,
      _continuation,
      {'verse': '10-11', 'type': 'paragraph'},
    ]);
    expect(layout.markers.keys, ['2', '10-11']);
    final group = layout.markers['2']!;
    expect(group.first.kind, LayoutKind.blankLine);
    expect(group[1].text, 'Tiêu đề');
    expect(group.last.offset, 3);
  });

  test('Từ chối sai phiên bản, bản dịch, sách và cấu trúc', () {
    for (final fields in <Map<String, Object?>>[
      {'version': 2},
      {'revision': 'old'},
      {'edition': 'web'},
      {'book': 'JHN'},
      {'chapters': null},
      {
        'chapters': {'1': 'invalid'},
      },
    ]) {
      expect(() => _parse([_line], fields: fields), throwsFormatException);
    }
  });

  test('Từ chối mốc lặp, sai thứ tự hoặc thiếu dòng sau tiêu đề', () {
    for (final markers in <List<Object?>>[
      [],
      [null],
      [_heading],
      [_line, _line],
      [_line, _heading],
      [_heading, _heading, _line],
      [_heading, _continuation],
      [_line, _continuation, _continuation],
      [
        {..._continuation, 'offset': 7, 'anchor': 'ấn'},
        _continuation,
      ],
      [
        {'verse': '10-11', 'type': 'paragraph'},
        _line,
      ],
    ]) {
      expect(() => _parse(markers), throwsFormatException, reason: '$markers');
    }
  });

  test('Không tự tìm mốc gần đúng nếu nội dung hoặc vị trí lệch', () {
    for (final marker in [
      {..._line, 'type': 'other'},
      {..._line, 'verse': '1'},
      {..._line, 'indent': 4},
      {..._line, 'indent': -1},
      {..._line, 'offset': 3},
      {..._line, 'offest': 3},
      {..._continuation, 'offset': 4, 'anchor': 'ấu'},
      {..._continuation, 'offset': -1},
      {..._continuation, 'offset': 100},
      {..._continuation, 'anchor': 'ấn'},
      {..._continuation, 'anchor': ''},
      {..._heading, 'text': ' '},
      {..._heading, 'text': 'A\nB'},
    ]) {
      expect(() => _parse([marker]), throwsFormatException, reason: '$marker');
    }
  });
}
