import 'package:flutter/material.dart';

import '../annotations/highlight_presentation.dart';
import '../annotations/highlight_store.dart';
import '../l10n/strings.dart';
import '../scripture/chapter_layout.dart';
import '../scripture/library.dart';

// A line is a contiguous slice of the original verse. Indents, headings and
// line separators consume display positions but never enter an annotation.
typedef _Line = ({int display, int source, int length});
typedef _Run = ({
  Verse verse,
  int marker,
  int start,
  int end,
  List<_Line> lines,
});
typedef _Selection = ({Verse verse, int start, int end});

class ChapterText extends StatefulWidget {
  const ChapterText({
    super.key,
    required this.verses,
    required this.highlights,
    required this.colorFor,
    required this.onPaint,
    required this.onNotes,
    required this.fontSize,
    required this.emptyText,
    this.notes = const {},
    this.paragraphs = const {},
    this.layout = const ChapterLayout({}),
    this.englishUi = false,
  });
  final List<Verse> verses;
  final Map<String, List<VerseHighlight>> highlights;
  final Map<String, List<NoteAnchor>> notes;
  final Set<String> paragraphs;
  final ChapterLayout layout;
  final Color Function(String color) colorFor;
  final Future<void> Function(Verse verse, int start, int end, String? color)
  onPaint;
  final Future<void> Function(Verse verse, int start, int end) onNotes;
  final double fontSize;
  final bool englishUi;
  final String emptyText;

  @override
  State<ChapterText> createState() => _ChapterTextState();
}

class _ChapterTextState extends State<ChapterText> {
  final _runs = <_Run>[];
  ({int pointer, _Selection target})? _tap;
  ({BuildContext context, EditableTextState editor})? _toolbar;
  Future<void>? _pendingPaint;

  @override
  void didUpdateWidget(ChapterText oldWidget) {
    super.didUpdateWidget(oldWidget);
    final toolbar = _toolbar;
    if (oldWidget.highlights == widget.highlights ||
        toolbar == null ||
        !toolbar.context.mounted ||
        !toolbar.editor.mounted) {
      return;
    }
    final editable = toolbar.editor;
    final before = editable.textEditingValue;
    if (!before.selection.isValid || before.selection.isCollapsed) return;

    // SelectableText replaces its controller when the styled spans change.
    // Restore the selection after the repaint if the reader still has focus.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          !editable.mounted ||
          !editable.widget.focusNode.hasFocus) {
        return;
      }
      final current = editable.textEditingValue;
      if (current.text != before.text || current.selection.isValid) return;
      editable.userUpdateTextEditingValue(
        current.copyWith(selection: before.selection),
        SelectionChangedCause.toolbar,
      );
    });
  }

  TextSpan _chapter(BuildContext context) {
    final children = <TextSpan>[];
    final markerStyle = Theme.of(context).textTheme.labelSmall!.copyWith(
      fontSize: widget.fontSize * .66,
      fontWeight: FontWeight.w700,
      color: const Color(0xff586c47),
    );
    final headingStyle = TextStyle(
      fontSize: widget.fontSize * .94,
      height: 1.65,
      color: const Color(0xff405739),
      fontWeight: FontWeight.bold,
    );
    var offset = 0;
    void append(String value, [TextStyle? style]) {
      if (value.isEmpty) return;
      children.add(TextSpan(text: value, style: style));
      offset += value.length;
    }

    _runs.clear();
    for (final verse in widget.verses) {
      final notes = widget.notes[verse.label] ?? const <NoteAnchor>[];
      final markers = widget.layout.markers[verse.label] ?? const [];
      final inner = markers.where((m) => m.offset > 0).toList();
      final newBlock = markers.isNotEmpty && markers.first.offset == 0;
      if (offset > 0) {
        final nativeBreak =
            widget.layout.markers.isEmpty &&
            widget.paragraphs.contains(verse.label);
        append(newBlock || nativeBreak ? '\n' : ' ');
      }
      for (final marker in markers.takeWhile((m) => m.offset == 0)) {
        switch (marker.kind) {
          case LayoutKind.heading:
            if (offset > 0) append('\n');
            append('${marker.text}\n', headingStyle);
          case LayoutKind.blankLine:
            append('\n');
          case LayoutKind.paragraph:
          case LayoutKind.poetry:
            append('\u2003' * marker.indent);
        }
      }
      final marker = '(${verse.label})\u00a0';
      final markerStart = offset;
      offset += marker.length;
      final start = offset;
      children.add(
        AnnotationTapSpan(
          text: marker,
          onHit: (pointer) => _tap = (
            pointer: pointer,
            target: (verse: verse, start: 0, end: verse.text.length),
          ),
          style: notes.isEmpty
              ? markerStyle
              : markerStyle.copyWith(
                  decoration: TextDecoration.underline,
                  decorationThickness: 2,
                ),
        ),
      );
      if (verse.text.isEmpty) {
        append(widget.emptyText, const TextStyle(fontStyle: FontStyle.italic));
        continue;
      }
      final lines = <_Line>[];
      var from = 0;
      void addLine(int to) {
        lines.add((display: offset, source: from, length: to - from));
        children.add(
          highlightedVerseText(
            text: verse.text,
            label: verse.label,
            from: from,
            to: to,
            highlights: widget.highlights[verse.label] ?? const [],
            notes: notes,
            onHit: (pointer, note) => _tap = (
              pointer: pointer,
              target: (verse: verse, start: note.start, end: note.end),
            ),
            colorFor: widget.colorFor,
          ),
        );
        offset += to - from;
      }

      for (final marker in inner) {
        // Validated offsets point at the next word. Replace just the space
        // before it on screen; the stored verse still includes that space.
        addLine(marker.offset - 1);
        append('\n');
        append('\u2003' * marker.indent);
        from = marker.offset;
      }
      addLine(verse.text.length);
      _runs.add((
        verse: verse,
        marker: markerStart,
        start: start,
        end: offset,
        lines: lines,
      ));
    }
    return TextSpan(children: children);
  }

  // Chapter offsets include verse markers and paragraph breaks. The database
  // always measures from the start of one verse's original UTF-16 text.
  _Selection? _resolve(TextSelection selection, {required bool forNotes}) {
    if (!selection.isValid || selection.isCollapsed) return null;
    final run = _runs
        .where((r) => selection.start >= r.marker && selection.end <= r.end)
        .firstOrNull;
    if (run == null || run.verse.text.isEmpty) return null;
    if (selection.end <= run.start) {
      if (!forNotes) return null;
      return (verse: run.verse, start: 0, end: run.verse.text.length);
    }
    final source = run.verse.text;
    final selected = run.lines.where(
      (line) =>
          selection.start < line.display + line.length &&
          selection.end > line.display,
    );
    if (selected.isEmpty) return null;
    final first = selected.first;
    final last = selected.last;
    final range = CharacterRange.at(
      source,
      first.source + (selection.start - first.display).clamp(0, first.length),
      last.source + (selection.end - last.display).clamp(0, last.length),
    );
    return (
      verse: run.verse,
      start: range.stringBeforeLength,
      end: source.length - range.stringAfterLength,
    );
  }

  void _openAtTap() {
    final target = _tap?.target;
    _tap = null;
    if (target == null || target.verse.text.isEmpty) return;
    FocusScope.of(context).unfocus();
    widget.onNotes(target.verse, target.start, target.end);
  }

  Future<void> _apply(
    EditableTextState editable, {
    String? color,
    bool notes = false,
  }) async {
    final value = editable.textEditingValue;
    final selection = _resolve(value.selection, forNotes: notes);
    if (notes || selection == null) {
      editable.hideToolbar();
      editable.userUpdateTextEditingValue(
        value.copyWith(
          selection: TextSelection.collapsed(offset: value.selection.end),
        ),
        SelectionChangedCause.toolbar,
      );
      editable.widget.focusNode.unfocus();
    }
    if (selection == null) {
      final label =
          Strings.of(context)?.singleVerse ?? 'Hãy chọn chữ trong một câu.';
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(label)));
      return;
    }
    final (:verse, :start, :end) = selection;
    if (notes) {
      await _pendingPaint;
      if (mounted) await widget.onNotes(verse, start, end);
      return;
    }
    final pending = _paint(selection, color);
    _pendingPaint = pending;
    await pending;
    if (identical(_pendingPaint, pending)) _pendingPaint = null;
  }

  Future<void> _paint(_Selection selection, String? color) async {
    final onPaint = widget.onPaint;
    final (:verse, :start, :end) = selection;
    await _pendingPaint;
    try {
      await onPaint(verse, start, end, color);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.englishUi
                ? 'Could not save the highlight. Try again.'
                : 'Chưa lưu được vùng tô. Hãy thử lại.',
          ),
        ),
      );
    }
  }

  Widget _menu(BuildContext context, EditableTextState editable) {
    _toolbar = (context: context, editor: editable);
    final selection = editable.textEditingValue.selection;
    final touchesVerse = _runs.any(
      (r) => selection.start < r.end && selection.end > r.marker,
    );
    if (selection.isCollapsed || !touchesVerse) {
      return AdaptiveTextSelectionToolbar.editableText(
        editableTextState: editable,
      );
    }
    final onlyMarker = _runs.any(
      (r) => selection.start >= r.marker && selection.end <= r.start,
    );
    final target = _resolve(selection, forNotes: false);
    final selectedColor = target == null
        ? null
        : widget.highlights[target.verse.label]
              ?.where(
                (mark) => mark.start <= target.start && mark.end >= target.end,
              )
              .firstOrNull
              ?.color;
    final en = widget.englishUi;
    Widget button(String tooltip, Widget icon, VoidCallback onPressed) =>
        Material(
          color: const Color(0xfffcfaf4),
          child: IconButton(
            tooltip: tooltip,
            onPressed: onPressed,
            icon: icon,
            color: const Color(0xff41493d),
          ),
        );
    return AdaptiveTextSelectionToolbar(
      anchors: editable.contextMenuAnchors,
      children: [
        button(
          en ? 'Notes' : 'Ghi chú',
          const Icon(Icons.edit_note_rounded),
          () => _apply(editable, notes: true),
        ),
        if (!onlyMarker) ...[
          for (final swatch in highlightSwatches)
            button(
              en ? swatch.en : swatch.vi,
              Container(
                width: 23,
                height: 23,
                decoration: BoxDecoration(
                  color: widget.colorFor(swatch.id),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xff737b66)),
                ),
                child: swatch.id == selectedColor
                    ? const Icon(Icons.check, size: 16)
                    : null,
              ),
              () => _apply(editable, color: swatch.id),
            ),
          button(
            en ? 'Remove highlight' : 'Xóa màu tô',
            const Icon(Icons.format_color_reset_outlined, size: 21),
            () => _apply(editable),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (event) {
        // A drag or long press can leave a previous hit without an onTap.
        if (_tap?.pointer != event.pointer) _tap = null;
      },
      child: SelectableText.rich(
        _chapter(context),
        key: const ValueKey('chapter-text'),
        style: TextStyle(
          fontFamily: Theme.of(context).platform == TargetPlatform.iOS
              ? 'Georgia'
              : 'serif',
          fontSize: widget.fontSize,
          height: 1.6,
          color: const Color(0xff2c302a),
        ),
        onTap: _openAtTap,
        contextMenuBuilder: _menu,
      ),
    );
  }
}
