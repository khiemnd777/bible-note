import 'package:flutter/material.dart';

import '../annotations/highlight_presentation.dart';
import '../annotations/highlight_store.dart';
import '../l10n/strings.dart';
import '../scripture/library.dart';
import 'reader_model.dart';

const _paper = Color(0xFFFBF9F2);
const _olive = Color(0xFF495B40);
const _pale = Color(0xFFE7EBDD);
const _margin = EdgeInsets.fromLTRB(20, 0, 20, 20);

Future<T?> _sheet<T>(BuildContext context, WidgetBuilder builder) {
  return showModalBottomSheet<T>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: _paper,
    clipBehavior: Clip.antiAlias,
    constraints: const BoxConstraints(maxWidth: 640),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .78,
          ),
          child: builder(context),
        ),
      ),
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header(this.title, {this.back});
  final String title;
  final VoidCallback? back;

  @override
  Widget build(BuildContext context) {
    final l = Strings.of(context)!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          if (back != null)
            IconButton(
              onPressed: back,
              icon: const Icon(Icons.arrow_back),
              tooltip: l.goBack,
            ),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontFamily: 'serif',
                  color: _olive,
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            tooltip: l.close,
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    );
  }
}

String _language(String code) => switch (code) {
  'vi' => 'Tiếng Việt',
  'en' => 'English',
  _ => code,
};

Future<Edition?> chooseEdition(BuildContext context, ReaderModel model) {
  return _sheet<Edition>(
    context,
    (context) => ListView(
      shrinkWrap: true,
      padding: _margin,
      children: [
        _Header(Strings.of(context)!.translations),
        for (final edition in model.library.editions)
          ListTile(
            key: ValueKey('edition-${edition.id}'),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            selected: edition.id == model.passage.edition.id,
            selectedTileColor: _pale,
            selectedColor: _olive,
            title: Text(edition.name),
            subtitle: Text(
              '${edition.shortName} · ${_language(edition.language)}',
            ),
            trailing: edition.id == model.passage.edition.id
                ? const Icon(Icons.check)
                : null,
            onTap: () => Navigator.pop(context, edition),
          ),
      ],
    ),
  );
}

Future<Passage?> choosePassage(BuildContext context, ReaderModel model) =>
    _sheet<Passage>(context, (_) => _PassagePicker(current: model.passage));

String _bookQuery(String value) {
  // Fold only the search key. The original title remains the display name.
  return value
      .toLowerCase()
      .replaceAll(RegExp('[àáảãạăằắẳẵặâầấẩẫậ]'), 'a')
      .replaceAll(RegExp('[èéẻẽẹêềếểễệ]'), 'e')
      .replaceAll(RegExp('[ìíỉĩị]'), 'i')
      .replaceAll(RegExp('[òóỏõọôồốổỗộơờớởỡợ]'), 'o')
      .replaceAll(RegExp('[ùúủũụưừứửữự]'), 'u')
      .replaceAll(RegExp('[ỳýỷỹỵ]'), 'y')
      .replaceAll('đ', 'd')
      .replaceAll(RegExp(r'[\u0300-\u036f\s-]+'), '');
}

class _PassagePicker extends StatefulWidget {
  const _PassagePicker({required this.current});
  final Passage current;
  @override
  State<_PassagePicker> createState() => _PassagePickerState();
}

class _PassagePickerState extends State<_PassagePicker> {
  BibleBook? book;
  final _search = TextEditingController();
  String query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = Strings.of(context)!;
    final chosen = book;
    final current = widget.current;
    if (chosen != null) {
      return CustomScrollView(
        key: const ValueKey('chapters'),
        shrinkWrap: true,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverToBoxAdapter(
              child: _Header(
                '${chosen.name} · ${l.chapter}',
                back: () => setState(() => book = null),
              ),
            ),
          ),
          SliverPadding(
            padding: _margin,
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 72,
                mainAxisExtent: 48,
                crossAxisSpacing: 6,
                mainAxisSpacing: 6,
              ),
              itemCount: chosen.chapters.length,
              itemBuilder: (context, index) {
                final chapter = chosen.chapters[index];
                final selected =
                    current.book.id == chosen.id && current.chapter == chapter;
                return Semantics(
                  selected: selected,
                  label: l.chapter,
                  child: TextButton(
                    key: ValueKey('chapter-$chapter'),
                    style: TextButton.styleFrom(
                      backgroundColor: selected ? _olive : _pale,
                      foregroundColor: selected ? Colors.white : _olive,
                    ),
                    onPressed: () => Navigator.pop(context, (
                      edition: current.edition,
                      book: chosen,
                      chapter: chapter,
                    )),
                    child: Text('$chapter'),
                  ),
                );
              },
            ),
          ),
        ],
      );
    }
    final books = current.edition.books
        .where(
          (b) =>
              _bookQuery(b.name).contains(query) ||
              b.id.toLowerCase().contains(query),
        )
        .toList();
    return CustomScrollView(
      key: const ValueKey('books'),
      shrinkWrap: true,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverToBoxAdapter(
            child: Column(
              children: [
                _Header(l.choosePassage),
                TextField(
                  key: const ValueKey('book-search'),
                  controller: _search,
                  onChanged: (value) =>
                      setState(() => query = _bookQuery(value)),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: l.searchBook,
                    filled: true,
                    fillColor: const Color(0xFFF1F0E7),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
        if (books.isEmpty)
          SliverToBoxAdapter(
            child: Padding(padding: _margin, child: Text(l.noBooks)),
          )
        else
          SliverPadding(
            padding: _margin,
            sliver: SliverList.builder(
              itemCount: books.length,
              itemBuilder: (context, index) {
                final b = books[index];
                return ListTile(
                  key: ValueKey('book-${b.id}'),
                  selected: b.id == current.book.id,
                  selectedTileColor: _pale,
                  selectedColor: _olive,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  title: Text(b.name),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    setState(() => book = b);
                  },
                );
              },
            ),
          ),
      ],
    );
  }
}

Future<void> _changeAppearance(
  BuildContext context,
  ReaderModel model, {
  String? locale,
  double? size,
}) async {
  try {
    await model.appearance(language: locale, size: size);
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(Strings.of(context)!.saveError)));
  }
}

Future<void> showReaderSettings(
  BuildContext context,
  ReaderModel model,
  Color Function(String) colorFor,
) async {
  await _sheet<void>(
    context,
    (context) => ListenableBuilder(
      listenable: model,
      builder: (context, _) {
        final l = Strings.of(context)!;
        return ListView(
          shrinkWrap: true,
          padding: _margin,
          children: [
            _Header(l.settings),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l.fontSize),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    key: const ValueKey('font-smaller'),
                    tooltip: l.smaller,
                    icon: const Icon(Icons.remove),
                    onPressed: model.fontSize > 16
                        ? () => _changeAppearance(
                            context,
                            model,
                            size: model.fontSize - 1,
                          )
                        : null,
                  ),
                  Text(
                    '${model.fontSize.round()}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  IconButton(
                    key: const ValueKey('font-larger'),
                    tooltip: l.larger,
                    icon: const Icon(Icons.add),
                    onPressed: model.fontSize < 32
                        ? () => _changeAppearance(
                            context,
                            model,
                            size: model.fontSize + 1,
                          )
                        : null,
                  ),
                ],
              ),
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                l.interfaceLanguage,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final code in ['vi', 'en'])
                  ChoiceChip(
                    key: ValueKey('ui-$code'),
                    label: Text(_language(code)),
                    selected: model.locale == code,
                    selectedColor: _pale,
                    onSelected: (on) {
                      if (on) _changeAppearance(context, model, locale: code);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(),
            ListTile(
              key: const ValueKey('archive-index'),
              contentPadding: EdgeInsets.zero,
              title: Text(l.archive),
              trailing: const Icon(Icons.history),
              onTap: () => _showArchiveIndex(context, model, colorFor),
            ),
            ListTile(
              key: const ValueKey('source-info'),
              contentPadding: EdgeInsets.zero,
              title: Text(l.sourceInfo),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showSources(context, model.library.editions),
            ),
          ],
        );
      },
    ),
  );
}

Future<void> _showSources(BuildContext context, List<Edition> editions) async {
  await _sheet<void>(
    context,
    (context) => ListView(
      shrinkWrap: true,
      padding: _margin,
      children: [
        _Header(Strings.of(context)!.sourceInfo),
        for (final edition in editions)
          ExpansionTile(
            key: PageStorageKey('source-${edition.id}'),
            title: Text(edition.name),
            subtitle: Text(edition.shortName),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            expandedAlignment: AlignmentDirectional.centerStart.resolve(
              Directionality.of(context),
            ),
            children: [
              SelectableText(
                [
                  edition.source,
                  edition.notice,
                  if (edition.id == 'vie1934')
                    Strings.of(context)!.vie1934LayoutNotice,
                ].join('\n\n'),
                key: PageStorageKey('notice-scroll-${edition.id}'),
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(height: 1.5),
              ),
            ],
          ),
      ],
    ),
  );
}

Future<void> _showArchiveIndex(
  BuildContext context,
  ReaderModel model,
  Color Function(String) colorFor,
) {
  final installed = {
    for (final edition in model.library.editions) edition.id: edition,
  };
  return _archiveLookup<ArchivedPassage>(
    context,
    () => model.store.listArchivedPassages(
      installed.map((id, edition) => MapEntry(id, edition.revision)),
    ),
    (context, passages) => ListView.builder(
      shrinkWrap: true,
      padding: _margin,
      itemCount: passages.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) return _Header(Strings.of(context)!.archive);
        final p = passages[index - 1];
        final edition = installed[p.edition];
        final book = edition?.books.where((b) => b.id == p.book).firstOrNull;
        final address =
            '${edition?.shortName ?? p.edition} · ${book?.name ?? p.book} ${p.chapter}';
        return ListTile(
          title: Text(address),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _archiveLookup<ArchivedVerse>(
            context,
            () => model.store.loadEarlierRevisions(
              edition: p.edition,
              revision: edition?.revision,
              book: p.book,
              chapter: p.chapter,
            ),
            (context, rows) =>
                _archiveRows(context, address, rows, model.fontSize, colorFor),
          ),
        );
      },
    ),
  );
}

Future<void> _archiveLookup<T>(
  BuildContext context,
  Future<List<T>> Function() load,
  Widget Function(BuildContext, List<T>) content,
) {
  var result = load();
  return _sheet<void>(
    context,
    (context) => StatefulBuilder(
      builder: (context, refresh) => FutureBuilder<List<T>>(
        future: result,
        builder: (context, snapshot) {
          final l = Strings.of(context)!;
          if (snapshot.hasData && snapshot.data!.isNotEmpty) {
            return content(context, snapshot.data!);
          }
          return ListView(
            shrinkWrap: true,
            padding: _margin,
            children: [
              _Header(l.archive),
              if (snapshot.hasError) ...[
                Text(l.loadError),
                TextButton(
                  onPressed: () => refresh(() => result = load()),
                  child: Text(l.retry),
                ),
              ] else if (snapshot.hasData)
                Text(l.archiveEmpty)
              else
                const Center(child: CircularProgressIndicator()),
            ],
          );
        },
      ),
    ),
  );
}

Future<void> showArchive(
  BuildContext context,
  ReaderModel model,
  Color Function(String) colorFor,
) {
  final p = model.passage;
  return _sheet<void>(
    context,
    (context) => _archiveRows(
      context,
      '${p.edition.shortName} · ${p.book.name} ${p.chapter}',
      model.archive,
      model.fontSize,
      colorFor,
    ),
  );
}

Widget _archiveRows(
  BuildContext context,
  String address,
  List<ArchivedVerse> archive,
  double fontSize,
  Color Function(String) colorFor,
) {
  final l = Strings.of(context)!;
  return ListView.builder(
    shrinkWrap: true,
    padding: _margin,
    itemCount: archive.length + 1,
    itemBuilder: (context, index) {
      if (index == 0) return _Header(l.archive);
      final row = archive[index - 1];
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$address:${row.verse}',
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(color: _olive),
            ),
            Text(row.revision, style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 4),
            Text.rich(
              highlightedVerseText(
                text: row.text,
                label: row.verse,
                highlights: row.highlights,
                colorFor: colorFor,
              ),
              style: TextStyle(
                fontFamily: 'serif',
                fontSize: fontSize,
                height: 1.5,
              ),
            ),
          ],
        ),
      );
    },
  );
}
