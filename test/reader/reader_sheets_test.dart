import 'package:bible_note/annotations/highlight_store.dart';
import 'package:bible_note/l10n/strings.dart';
import 'package:bible_note/reader/reader_model.dart';
import 'package:bible_note/reader/reader_sheets.dart';
import 'package:bible_note/scripture/library.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Library extends Fake implements ScriptureLibrary {
  _Library(this.editions);
  @override
  final List<Edition> editions;
}

class _ArchiveStore extends Fake implements HighlightStore {
  var indexReads = 0;
  var detailReads = 0;

  @override
  Future<List<ArchivedPassage>> listArchivedPassages(
    Map<String, String> installedRevisions,
  ) async {
    indexReads++;
    expect(installedRevisions, {'ovcb': 'r1'});
    return [(edition: 'removed', book: 'LOST', chapter: 4)];
  }

  @override
  Future<List<ArchivedVerse>> loadEarlierRevisions({
    required String edition,
    required String? revision,
    required String book,
    required int chapter,
  }) async {
    detailReads++;
    expect((edition, revision, book, chapter), ('removed', null, 'LOST', 4));
    return [
      const ArchivedVerse(
        revision: 'old',
        verse: '2',
        text: 'Bản cũ',
        highlights: [
          VerseHighlight(verse: '2', start: 0, end: 3, color: 'gold'),
        ],
      ),
    ];
  }
}

class _Model extends ChangeNotifier implements ReaderModel {
  _Model(this.library) {
    final edition = library.editions.single;
    passage = (edition: edition, book: edition.books.first, chapter: 1);
  }

  @override
  final ScriptureLibrary library;
  @override
  final _ArchiveStore store = _ArchiveStore();
  @override
  late Passage passage;
  @override
  double fontSize = 21;
  @override
  String locale = 'vi';

  @override
  Future<void> appearance({String? language, double? size}) async {
    locale = language ?? locale;
    fontSize = size ?? fontSize;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _launch(
  WidgetTester tester,
  Future<void> Function(BuildContext, _Model) show, {
  String editionId = 'ovcb',
}) async {
  final model = _Model(
    _Library([
      Edition.fromJson({
        'id': editionId,
        'name': 'Bản thử',
        'shortName': editionId.toUpperCase(),
        'language': 'vi',
        'revision': 'r1',
        'source': 'https://example.org/source',
        'notice': 'A complete source notice.',
        'books': [
          {
            'id': 'GEN',
            'name': 'Sáng Thế Ký',
            'chapters': [1, 2],
          },
          {
            'id': 'EXO',
            'name': 'Xuất Ai Cập',
            'chapters': [1, 2],
          },
        ],
      }),
    ]),
  );
  await tester.pumpWidget(
    ListenableBuilder(
      listenable: model,
      builder: (context, _) => MaterialApp(
        localizationsDelegates: Strings.localizationsDelegates,
        supportedLocales: Strings.supportedLocales,
        locale: Locale(model.locale),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              child: const Text('Open'),
              onPressed: () => show(context, model),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('VIE1934 ghi nguồn bố cục riêng với nguồn văn bản', (
    tester,
  ) async {
    await _launch(
      tester,
      (context, model) =>
          showReaderSettings(context, model, (_) => Colors.amber),
      editionId: 'vie1934',
    );
    final info = find.byKey(const ValueKey('source-info'));
    await tester.ensureVisible(info);
    await tester.tap(info);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bản thử'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Wikisource tiếng Việt'), findsOneWidget);
    expect(find.textContaining('CC BY-SA 4.0'), findsOneWidget);
    expect(find.textContaining('A complete source notice.'), findsOneWidget);
  });

  testWidgets('find an accented Vietnamese book and choose its chapter', (
    tester,
  ) async {
    Passage? chosen;
    await _launch(tester, (context, model) async {
      chosen = await choosePassage(context, model);
    });
    await tester.enterText(
      find.byKey(const ValueKey('book-search')),
      'xuat ai',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('book-GEN')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('book-EXO')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('chapter-2')));
    await tester.pumpAndSettle();
    expect(chosen?.book.id, 'EXO');
    expect(chosen?.chapter, 2);
  });

  testWidgets('kho lưu giữ câu và màu của ấn bản đã gỡ', (tester) async {
    late _Model owner;
    await _launch(tester, (context, model) {
      owner = model;
      return showReaderSettings(context, model, (_) => Colors.amber);
    });
    expect(owner.store.indexReads, 0);
    final index = find.byKey(const ValueKey('archive-index'));
    await tester.ensureVisible(index);
    await tester.tap(index);
    await tester.pumpAndSettle();
    expect(owner.store.indexReads, 1);
    expect(owner.store.detailReads, 0);
    await tester.tap(find.text('removed · LOST 4'));
    await tester.pumpAndSettle();
    expect(owner.store.detailReads, 1);
    expect(find.text('removed · LOST 4:2'), findsOneWidget);
    final rich = tester.widget<Text>(
      find.byWidgetPredicate(
        (w) => w is Text && w.textSpan?.toPlainText() == 'Bản cũ',
      ),
    );
    final highlighted =
        ((rich.textSpan! as TextSpan).children!.first as TextSpan);
    expect(highlighted.text, 'Bản');
    expect(highlighted.style?.backgroundColor, Colors.amber);
  });

  testWidgets(
    'settings update live in a narrow viewport and show source notice',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 550);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await _launch(
        tester,
        (context, model) =>
            showReaderSettings(context, model, (_) => Colors.amber),
      );
      await tester.tap(find.byKey(const ValueKey('font-larger')));
      await tester.pumpAndSettle();
      expect(find.text('22'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('ui-en')));
      await tester.pumpAndSettle();
      expect(find.text('Reading settings'), findsOneWidget);
      final source = find.byKey(const ValueKey('source-info'));
      await tester.dragUntilVisible(
        source,
        find.byType(ListView).last,
        const Offset(0, -100),
      );
      await tester.tap(source);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bản thử'));
      await tester.pumpAndSettle();
      expect(
        find.text('https://example.org/source\n\nA complete source notice.'),
        findsOneWidget,
      );
      expect(find.textContaining('Wikisource'), findsNothing);
    },
  );
}
