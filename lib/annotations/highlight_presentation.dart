import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'highlight_store.dart';

const highlightSwatches = [
  (id: 'gold', vi: 'Tô vàng', en: 'Highlight in yellow'),
  (id: 'mint', vi: 'Tô xanh lá', en: 'Highlight in green'),
  (id: 'rose', vi: 'Tô hồng', en: 'Highlight in pink'),
  (id: 'blue', vi: 'Tô xanh dương', en: 'Highlight in blue'),
];

Color highlightColor(String id) => switch (id) {
  'mint' => const Color(0xffb6d8ab),
  'rose' => const Color(0xfff1b9ba),
  'blue' => const Color(0xffbcd7ec),
  _ => const Color(0xfff4d77e),
};

// Record the glyph that was touched before iOS snaps the caret to a word
// boundary. SelectableText still owns the tap, drag and long-press gestures.
class AnnotationTapSpan extends TextSpan {
  const AnnotationTapSpan({
    required super.text,
    required super.style,
    required this.onHit,
  });

  final ValueChanged<int> onHit;

  @override
  void handleEvent(PointerEvent event, HitTestEntry entry) {
    super.handleEvent(event, entry);
    if (event is PointerDownEvent) onHit(event.pointer);
  }
}

TextSpan highlightedVerseText({
  required String text,
  required String label,
  required List<VerseHighlight> highlights,
  required Color Function(String) colorFor,
  int from = 0,
  int? to,
  List<NoteAnchor> notes = const [],
  void Function(int pointer, NoteAnchor note)? onHit,
}) {
  final limit = to ?? text.length;
  if (highlights.isEmpty && notes.isEmpty) {
    return TextSpan(text: text.substring(from, limit));
  }
  final marks = highlights.where((h) => h.verse == label);
  final words = notes.where((n) => n.start != 0 || n.end != text.length);
  // Each run may carry a color, a note underline, or both.
  final cuts = <int>{
    from,
    limit,
    for (final h in marks) ...[h.start, h.end],
    for (final n in words) ...[n.start, n.end],
  }.where((cut) => from <= cut && cut <= limit).toList()..sort();
  final spans = <TextSpan>[];
  for (var i = 1; i < cuts.length; i++) {
    final start = cuts[i - 1];
    final end = cuts[i];
    final mark = marks
        .where((h) => h.start <= start && h.end >= end)
        .firstOrNull;
    final covering = words.where((n) => n.start <= start && n.end >= end);
    final style = TextStyle(
      backgroundColor: mark == null ? null : colorFor(mark.color),
      decoration: covering.isEmpty ? null : TextDecoration.underline,
      decorationColor: const Color(0xff688050),
      decorationStyle: TextDecorationStyle.dotted,
    );
    final content = text.substring(start, end);
    if (covering.isEmpty || onHit == null) {
      spans.add(TextSpan(text: content, style: style));
    } else {
      final closest = covering.reduce(
        (a, b) => a.end - a.start <= b.end - b.start ? a : b,
      );
      spans.add(
        AnnotationTapSpan(
          text: content,
          style: style,
          onHit: (pointer) => onHit(pointer, closest),
        ),
      );
    }
  }
  return TextSpan(children: spans);
}
