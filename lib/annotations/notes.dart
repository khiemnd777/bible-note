typedef VerseAddress = ({
  String edition,
  String revision,
  String book,
  int chapter,
  String verse,
});

/// A half-open UTF-16 range in one edition of a verse, independent of layout.
class NoteAnchor {
  const NoteAnchor({
    required this.edition,
    required this.revision,
    required this.book,
    required this.chapter,
    required this.verse,
    required this.text,
    required this.start,
    required this.end,
  });

  final String edition;
  final String revision;
  final String book;
  final int chapter;
  final String verse;
  final String text;
  final int start;
  final int end;

  bool get isWholeVerse => start == 0 && end == text.length;

  VerseAddress get address => (
    edition: edition,
    revision: revision,
    book: book,
    chapter: chapter,
    verse: verse,
  );
}

class BibleNote {
  const BibleNote({
    required this.id,
    required this.anchor,
    required this.body,
    required this.updatedAt,
  });

  final int id;
  final NoteAnchor anchor;
  final String body;
  final DateTime updatedAt;
}
