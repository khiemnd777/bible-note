import 'dart:async';

import 'package:bible_note/scripture/chapter_layout.dart';
import 'package:bible_note/scripture/library.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _genesis = 'assets/layout/vie1934/GEN.json';
const _psalms = 'assets/layout/vie1934/PSA.json';

class _CountingBundle extends CachingAssetBundle {
  final reads = <String>[];
  bool failManifest = false;
  Future<String> Function()? nextLayout;

  @override
  Future<ByteData> load(String key) async {
    if (failManifest) {
      failManifest = false;
      throw StateError('Asset manifest unavailable');
    }
    return rootBundle.load(key);
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) {
    if (key.startsWith('assets/layout/')) {
      expect(cache, isFalse);
      reads.add(key);
      final override = nextLayout;
      nextLayout = null;
      if (override != null) return override();
    }
    return rootBundle.loadString(key, cache: cache);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _CountingBundle bundle;
  late ScriptureLibrary library;
  late Edition edition;
  late BibleBook genesis;
  late BibleBook psalms;

  setUp(() async {
    bundle = _CountingBundle();
    library = await ScriptureLibrary.open(bundle: bundle);
    edition = library.defaultEdition;
    genesis = edition.books.singleWhere((book) => book.id == 'GEN');
    psalms = edition.books.singleWhere((book) => book.id == 'PSA');
  });

  Future<ChapterLayout> read(BibleBook book, int chapter) async {
    final verses = await library.read(edition, book, chapter);
    return library.readLayout(edition, book, chapter, verses);
  }

  test(
    'Các chương đọc đồng thời chỉ tải một lần và chỉ giữ sách mới nhất',
    () async {
      final layouts = await Future.wait([read(genesis, 1), read(genesis, 2)]);
      expect(layouts.first.markers, isNotEmpty);
      expect(bundle.reads, [_genesis]);
      await read(psalms, 23);
      await read(genesis, 1);
      expect(bundle.reads, [_genesis, _psalms, _genesis]);
    },
  );

  test(
    'Kiểm tra lại điểm neo của sách trong bộ nhớ theo văn bản hiện tại',
    () async {
      await read(psalms, 23);
      final verses = [...await library.read(edition, psalms, 23)];
      verses[1] = Verse(
        '2',
        verses[1].text.replaceFirst('Dẫn tôi đến', 'Đổi tôi đến'),
      );
      await expectLater(
        library.readLayout(edition, psalms, 23, verses),
        throwsFormatException,
      );
      expect(bundle.reads, [_psalms]);
      expect((await read(psalms, 23)).markers, isNotEmpty);
      expect(bundle.reads, [_psalms, _psalms]);
    },
  );

  test(
    'Cho tải lại khi lỗi danh sách tài nguyên, sai JSON hoặc nhầm sách',
    () async {
      bundle.failManifest = true;
      await expectLater(read(genesis, 1), throwsStateError);
      bundle.nextLayout = () async => '{';
      await expectLater(read(genesis, 1), throwsFormatException);
      bundle.nextLayout = () => rootBundle.loadString(_psalms);
      await expectLater(read(genesis, 1), throwsFormatException);
      expect((await read(genesis, 1)).markers, isNotEmpty);
      expect(bundle.reads, [_genesis, _genesis, _genesis]);
    },
  );

  test('Lỗi trả về muộn không xóa lần tải mới của cùng sách', () async {
    final started = Completer<void>();
    final pending = Completer<String>();
    bundle.nextLayout = () {
      started.complete();
      return pending.future;
    };
    final first = expectLater(read(genesis, 1), throwsFormatException);
    await started.future;
    await read(psalms, 23);
    await read(genesis, 1);
    pending.complete('{');
    await first;
    await read(genesis, 1);
    expect(bundle.reads, [_genesis, _psalms, _genesis]);
  });
}
