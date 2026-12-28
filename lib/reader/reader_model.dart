import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../annotations/highlight_store.dart';
import '../reading_plan/reading_progress_store.dart';
import '../scripture/chapter_layout.dart';
import '../scripture/library.dart';

typedef Passage = ({Edition edition, BibleBook book, int chapter});

class ReaderModel extends ChangeNotifier {
  ReaderModel._(
    this.library,
    this.store,
    this._preferences,
    this.passage,
    this.locale,
    this.fontSize,
  );
  final ScriptureLibrary library;
  final HighlightStore store;
  final readingProgress = ReadingProgressStore.local();
  final SharedPreferencesAsync _preferences;
  Passage passage;
  String locale;
  double fontSize;
  List<Verse> verses = const [];
  ChapterLayout layout = const ChapterLayout({});
  bool layoutUnavailable = false;
  Map<String, List<VerseHighlight>> highlights = const {};
  Map<String, List<NoteAnchor>> notes = const {};
  List<ArchivedVerse> archive = const [];
  bool loading = true;
  bool failed = false;
  int _generation = 0;
  int _highlightsRequest = 0;
  Future<void> _pendingSettings = Future.value();
  bool _disposed = false;

  static Future<ReaderModel> open() async {
    final library = await ScriptureLibrary.open();
    final prefs = SharedPreferencesAsync();
    final saved = await prefs.getString('reader.v1');
    var data = <String, dynamic>{};
    if (saved != null) {
      try {
        final decoded = jsonDecode(saved);
        if (decoded is Map<String, dynamic>) data = decoded;
      } on FormatException {
        // Reading preferences can be rebuilt independently of highlights.
      }
    }
    final edition =
        library.editions.where((e) => e.id == data['edition']).firstOrNull ??
        library.defaultEdition;
    final book =
        edition.books.where((b) => b.id == data['book']).firstOrNull ??
        edition.books.first;
    final chapter =
        book.chapters.where((c) => c == data['chapter']).firstOrNull ??
        book.chapters.first;
    final size = data['size'];
    final model = ReaderModel._(
      library,
      await HighlightStore.open(),
      prefs,
      (edition: edition, book: book, chapter: chapter),
      data['locale'] == 'en' ? 'en' : 'vi',
      size is num ? size.toDouble().clamp(16, 32) : 21.0,
    );
    await model.reload();
    return model;
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    store.close();
    readingProgress.close();
    super.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> _savePreferences() {
    final json = jsonEncode({
      'edition': passage.edition.id,
      'book': passage.book.id,
      'chapter': passage.chapter,
      'size': fontSize,
      'locale': locale,
    });
    final save = _pendingSettings.then(
      (_) => _preferences.setString('reader.v1', json),
    );
    _pendingSettings = save.catchError((Object _) {});
    return save;
  }

  Future<void> appearance({String? language, double? size}) async {
    if (language != null) locale = language;
    if (size != null) fontSize = size.clamp(16, 32);
    _notify();
    await _savePreferences();
  }

  Passage? adjacent(int step) {
    final (:edition, :book, :chapter) = passage;
    final index = book.chapters.indexOf(chapter) + step;
    if (index >= 0 && index < book.chapters.length) {
      return (edition: edition, book: book, chapter: book.chapters[index]);
    }
    final bookIndex = edition.books.indexOf(book) + step;
    if (bookIndex < 0 || bookIndex >= edition.books.length) return null;
    final next = edition.books[bookIndex];
    return (
      edition: edition,
      book: next,
      chapter: step > 0 ? next.chapters.first : next.chapters.last,
    );
  }

  Future<void> go(Passage target) async {
    if (passage == target) return;
    passage = target;
    await Future.wait([reload(), _savePreferences()]);
  }

  Future<void> reload() async {
    final generation = ++_generation;
    final highlightRequest = _highlightsRequest;
    final p = passage;
    loading = true;
    failed = false;
    layout = const ChapterLayout({});
    layoutUnavailable = false;
    highlights = const {};
    _notify();
    try {
      final (rows, marks, history, anchors) = await (
        library.read(p.edition, p.book, p.chapter),
        _loadHighlights(p),
        store.loadEarlierRevisions(
          edition: p.edition.id,
          revision: p.edition.revision,
          book: p.book.id,
          chapter: p.chapter,
        ),
        _loadNotes(p),
      ).wait;
      if (generation != _generation) return;
      // A damaged or out-of-date optional layout must not hide the scripture.
      try {
        final loaded = await library.readLayout(
          p.edition,
          p.book,
          p.chapter,
          rows,
        );
        if (generation != _generation) return;
        layout = loaded;
      } catch (error) {
        if (generation != _generation) return;
        debugPrint(
          'Layout unavailable for ${p.edition.id}/${p.book.id}/${p.chapter}: $error',
        );
        layoutUnavailable = true;
      }
      verses = rows;
      // A saved selection may have refreshed this chapter while its book was decoding.
      if (highlightRequest == _highlightsRequest) highlights = marks;
      archive = history;
      notes = anchors;
    } catch (_) {
      if (generation == _generation) failed = true;
    } finally {
      if (generation == _generation) {
        loading = false;
        _notify();
      }
    }
  }

  Future<Map<String, List<NoteAnchor>>> _loadNotes(Passage p) async {
    final anchors = await store.loadNoteAnchors(
      edition: p.edition.id,
      revision: p.edition.revision,
      book: p.book.id,
      chapter: p.chapter,
    );
    final grouped = <String, List<NoteAnchor>>{};
    for (final anchor in anchors) {
      (grouped[anchor.verse] ??= []).add(anchor);
    }
    return grouped;
  }

  Future<void> refreshNotes() async {
    if (_disposed) return;
    final generation = _generation;
    final updatedNotes = await _loadNotes(passage);
    if (generation != _generation) return;
    notes = updatedNotes;
    _notify();
  }

  Future<Map<String, List<VerseHighlight>>> _loadHighlights(Passage p) async {
    final marks = await store.loadChapter(
      edition: p.edition.id,
      revision: p.edition.revision,
      book: p.book.id,
      chapter: p.chapter,
    );
    final grouped = <String, List<VerseHighlight>>{};
    for (final m in marks) {
      (grouped[m.verse] ??= []).add(m);
    }
    return grouped;
  }

  Future<void> paint(
    Passage p,
    Verse verse,
    int start,
    int end,
    String? color,
  ) async {
    await store.paint(
      edition: p.edition.id,
      revision: p.edition.revision,
      book: p.book.id,
      chapter: p.chapter,
      verse: verse.label,
      text: verse.text,
      start: start,
      end: end,
      color: color,
    );
    if (p != passage || _disposed) return;
    final generation = _generation;
    final request = ++_highlightsRequest;
    final updated = await _loadHighlights(p);
    if (generation == _generation && request == _highlightsRequest) {
      highlights = updated;
      _notify();
    }
  }
}
