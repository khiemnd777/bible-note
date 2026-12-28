import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'chapter_layout.dart';
import 'verse.dart';

export 'verse.dart';

typedef JsonObject = Map<String, dynamic>;

class BibleBook {
  BibleBook.fromJson(JsonObject data)
    : id = data['id'] as String,
      name = data['name'] as String,
      chapters = List<int>.from(data['chapters'] as List),
      paragraphs = {
        for (final entry
            in (data['paragraphs'] as JsonObject? ?? const {}).entries)
          int.parse(entry.key): Set<String>.from(entry.value as List),
      };

  final String id;
  final String name;
  final List<int> chapters;
  final Map<int, Set<String>> paragraphs;
}

class Edition {
  Edition.fromJson(JsonObject data)
    : id = data['id'] as String,
      name = data['name'] as String,
      shortName = data['shortName'] as String,
      language = data['language'] as String,
      revision = data['revision'] as String,
      source = data['source'] as String,
      notice = data['notice'] as String,
      books = (data['books'] as List)
          .cast<JsonObject>()
          .map(BibleBook.fromJson)
          .toList();

  final String id, name, shortName, language, revision, source, notice;
  final List<BibleBook> books;
}

Map<int, List<Verse>> _decodeBook(String source) {
  final chapters = (jsonDecode(source) as JsonObject)['chapters'] as JsonObject;
  return chapters.map(
    (number, verses) => MapEntry(
      int.parse(number),
      (verses as List)
          .cast<JsonObject>()
          .map((row) => Verse(row['label'] as String, row['text'] as String))
          .toList(),
    ),
  );
}

class ScriptureLibrary {
  ScriptureLibrary._(this.editions, this.defaultEdition, this._bundle);
  final List<Edition> editions;
  final Edition defaultEdition;
  final AssetBundle _bundle;
  Set<String>? _layoutAssets;
  ({String path, String revision, Future<BookLayout> future})? _layout;
  String? _cachedPath;
  Future<Map<int, List<Verse>>>? _cachedBook;

  static Future<ScriptureLibrary> open({AssetBundle? bundle}) async {
    final assets = bundle ?? rootBundle;
    final manifest =
        jsonDecode(await assets.loadString('assets/scripture/manifest.json'))
            as JsonObject;
    final editions = (manifest['editions'] as List)
        .cast<JsonObject>()
        .map(Edition.fromJson)
        .toList();
    final defaultEdition = editions.singleWhere(
      (edition) => edition.id == manifest['defaultEditionId'],
    );
    return ScriptureLibrary._(editions, defaultEdition, assets);
  }

  Future<List<Verse>> read(Edition edition, BibleBook book, int chapter) async {
    final path = 'assets/scripture/${edition.id}/${book.id}.json';
    if (_cachedPath != path) {
      _cachedPath = path;
      _cachedBook = _bundle
          .loadString(path, cache: false)
          .then((text) => compute(_decodeBook, text));
    }
    try {
      final chapters = await _cachedBook!;
      return chapters[chapter]!;
    } catch (_) {
      if (_cachedPath == path) _cachedPath = null;
      rethrow;
    }
  }

  Future<ChapterLayout> readLayout(
    Edition edition,
    BibleBook book,
    int chapter,
    List<Verse> verses,
  ) async {
    final path = 'assets/layout/${edition.id}/${book.id}.json';
    final assets = _layoutAssets ??= (await AssetManifest.loadFromAssetBundle(
      _bundle,
    )).listAssets().where((key) => key.startsWith('assets/layout/')).toSet();
    if (!assets.contains(path)) {
      _layout = null;
      return const ChapterLayout({});
    }

    var cached = _layout;
    if (cached == null ||
        cached.path != path ||
        cached.revision != edition.revision) {
      cached = (
        path: path,
        revision: edition.revision,
        future: _bundle
            .loadString(path, cache: false)
            .then((text) => compute(BookLayout.decode, text)),
      );
      _layout = cached;
    }
    try {
      final layout = await cached.future;
      return layout.chapter(
        edition: edition.id,
        revision: edition.revision,
        book: book.id,
        chapter: chapter,
        verses: verses,
      );
    } catch (_) {
      // A late failure after navigating A → B → A must not evict the new A.
      if (identical(_layout?.future, cached.future)) _layout = null;
      rethrow;
    }
  }
}
