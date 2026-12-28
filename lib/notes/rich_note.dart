import 'dart:convert';

import 'package:flutter/material.dart';

enum _Format {
  bold(1, Icons.format_bold, 'In đậm', 'Bold'),
  italic(2, Icons.format_italic, 'In nghiêng', 'Italic'),
  underline(4, Icons.format_underline, 'Gạch chân', 'Underline');

  const _Format(this.bit, this.icon, this.vi, this.en);
  final int bit;
  final IconData icon;
  final String vi;
  final String en;
}

typedef _StyleRun = ({int start, int end, int style});

class RichNoteController extends TextEditingController {
  RichNoteController({String? body}) {
    if (body == null) return;
    final (content, runs) = _decode(body);
    _styles.addAll(List.filled(content.length, 0));
    for (final run in runs) {
      _styles.fillRange(run.start, run.end, run.style);
    }
    super.value = TextEditingValue(
      text: content,
      selection: TextSelection.collapsed(offset: content.length),
    );
  }

  // Match Flutter's UTF-16 selection offsets while editing. Persist only
  // contiguous formatted runs so a plain note needs no extra style data.
  final _styles = <int>[];
  int? _typingStyle;

  static (String, List<_StyleRun>) _decode(String body) {
    final document = jsonDecode(body);
    if (document is! Map<String, dynamic> ||
        document['v'] != 1 ||
        document['text'] is! String ||
        document['runs'] is! List) {
      throw const FormatException('Unsupported note format');
    }
    final text = document['text'] as String;
    final runs = <_StyleRun>[];
    var offset = 0;
    for (final run in document['runs'] as List) {
      if (run case [int start, int end, int style]
          when offset <= start &&
              start < end &&
              end <= text.length &&
              style > 0 &&
              style <= 7) {
        runs.add((start: start, end: end, style: style));
        offset = end;
      } else {
        throw const FormatException('Invalid note format range');
      }
    }
    return (text, runs);
  }

  // Preview only the saved runs, without allocating an editing controller
  // and a per-character style buffer for every row in the list.
  static TextSpan preview(String body) {
    final (text, runs) = _decode(body);
    final spans = <TextSpan>[];
    var offset = 0;
    for (final run in runs) {
      if (offset < run.start) {
        spans.add(TextSpan(text: text.substring(offset, run.start)));
      }
      spans.add(_formattedSpan(text, run));
      offset = run.end;
    }
    if (offset < text.length) spans.add(TextSpan(text: text.substring(offset)));
    return TextSpan(children: spans);
  }

  String encode() {
    final runs = <List<int>>[];
    for (final run in _runs()) {
      if (run.style != 0) runs.add([run.start, run.end, run.style]);
    }
    return jsonEncode({'v': 1, 'text': text, 'runs': runs});
  }

  TextRange get _selection {
    if (!selection.isValid) return TextRange.collapsed(text.length);
    if (selection.isCollapsed) return selection;
    return _wholeCharacters(text, selection.start, selection.end);
  }

  TextRange _wholeCharacters(String source, int start, int end) {
    final range = CharacterRange.at(source, start, end);
    return TextRange(
      start: range.stringBeforeLength,
      end: source.length - range.stringAfterLength,
    );
  }

  int _styleAtCursor(int offset) {
    if (_styles.isEmpty) return 0;
    return _styles[offset == 0 ? 0 : offset - 1];
  }

  int get _activeStyle {
    final range = _selection;
    if (range.isCollapsed) return _typingStyle ?? _styleAtCursor(range.start);
    return _styles.getRange(range.start, range.end).reduce((a, b) => a & b);
  }

  void _toggle(_Format format) {
    final range = _selection;
    final active = _activeStyle;
    if (range.isCollapsed) {
      _typingStyle = active ^ format.bit;
    } else {
      final remove = active & format.bit != 0;
      for (var i = range.start; i < range.end; i++) {
        _styles[i] = remove
            ? _styles[i] & ~format.bit
            : _styles[i] | format.bit;
      }
    }
    notifyListeners();
  }

  @override
  set value(TextEditingValue next) {
    if (next.text != text) {
      _applyEdit(next);
    } else if (next.selection != selection) {
      _typingStyle = null;
    }
    super.value = next;
  }

  void _applyEdit(TextEditingValue next) {
    final after = next.text;
    // A caret disambiguates inserting/deleting identical adjacent letters.
    // IMEs may replace text before the caret while composing a Vietnamese word.
    var start = _selection.start;
    var oldEnd = _selection.end;
    var newEnd = oldEnd + after.length - text.length;
    if (newEnd < start ||
        !after.startsWith(text.substring(0, start)) ||
        !after.endsWith(text.substring(oldEnd))) {
      start = 0;
      final cursor = next.selection.isValid
          ? next.selection.start
          : after.length;
      while (start < text.length &&
          start < cursor &&
          text.codeUnitAt(start) == after.codeUnitAt(start)) {
        start++;
      }
      oldEnd = text.length;
      newEnd = after.length;
      while (oldEnd > start &&
          newEnd > start &&
          text.codeUnitAt(oldEnd - 1) == after.codeUnitAt(newEnd - 1)) {
        newEnd--;
        oldEnd--;
      }
    }
    final style =
        _typingStyle ??
        (oldEnd > start ? _styles[start] : _styleAtCursor(start));
    _styles.replaceRange(start, oldEnd, List.filled(newEnd - start, style));
    // Replacing a code unit can join it to the preceding glyph.
    if (newEnd > start) {
      final whole = _wholeCharacters(after, start, newEnd);
      if (whole.start < start) {
        final first = _wholeCharacters(after, start, start + 1);
        _styles.fillRange(first.start, first.end, _styles[first.start]);
      }
      if (whole.end > newEnd) {
        _styles.fillRange(newEnd, whole.end, _styles[newEnd - 1]);
      }
    }
  }

  Iterable<_StyleRun> _runs({TextRange composing = TextRange.empty}) sync* {
    var start = 0;
    while (start < _styles.length) {
      var end = start + 1;
      while (end < _styles.length &&
          _styles[end] == _styles[start] &&
          end != composing.start &&
          end != composing.end) {
        end++;
      }
      final composingHere = start >= composing.start && start < composing.end;
      final style =
          _styles[start] | (composingHere ? _Format.underline.bit : 0);
      yield (start: start, end: end, style: style);
      start = end;
    }
  }

  static TextSpan _formattedSpan(String text, _StyleRun run) => TextSpan(
    text: text.substring(run.start, run.end),
    style: TextStyle(
      fontWeight: run.style & _Format.bold.bit != 0 ? FontWeight.bold : null,
      fontStyle: run.style & _Format.italic.bit != 0 ? FontStyle.italic : null,
      decoration: run.style & _Format.underline.bit != 0
          ? TextDecoration.underline
          : null,
    ),
  );

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final composing =
        withComposing &&
            value.isComposingRangeValid &&
            !value.composing.isCollapsed
        ? _wholeCharacters(text, value.composing.start, value.composing.end)
        : TextRange.empty;
    return TextSpan(
      style: style,
      children: [
        for (final run in _runs(composing: composing))
          _formattedSpan(text, run),
      ],
    );
  }
}

class RichNoteEditor extends StatelessWidget {
  const RichNoteEditor({
    super.key,
    required this.controller,
    required this.englishUi,
  });

  final RichNoteController controller;
  final bool englishUi;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextField(
            key: const ValueKey('note-field'),
            controller: controller,
            autofocus: true,
            expands: true,
            minLines: null,
            maxLines: null,
            textAlignVertical: TextAlignVertical.top,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(fontSize: 18, height: 1.5),
            decoration: InputDecoration(
              hintText: englishUi ? 'Write a note…' : 'Viết ghi chú…',
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: InputBorder.none,
            ),
          ),
        ),
        const Divider(height: 1),
        TextFieldTapRegion(
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              final active = controller._activeStyle;
              return Row(
                children: [
                  for (final format in _Format.values)
                    IconButton(
                      key: ValueKey('note-${format.name}'),
                      tooltip: englishUi ? format.en : format.vi,
                      isSelected: active & format.bit != 0,
                      style: IconButton.styleFrom(
                        foregroundColor: const Color(0xff495b40),
                        backgroundColor: active & format.bit != 0
                            ? const Color(0xffe2e9d8)
                            : Colors.transparent,
                      ),
                      icon: Icon(format.icon),
                      onPressed: () => controller._toggle(format),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
