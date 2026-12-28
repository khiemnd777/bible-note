import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show Bidi;

import '../annotations/highlight_presentation.dart';
import '../annotations/highlight_store.dart';
import '../l10n/strings.dart';
import '../notes/note_screens.dart';
import '../reading_plan/reading_plan_screen.dart';
import '../scripture/verse.dart';
import 'chapter_text.dart';
import 'reader_model.dart';
import 'reader_sheets.dart';

const _ink = Color(0xff28352d);
const _olive = Color(0xff495b40);
const _rule = Color(0xffd8d9c9);

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key, required this.model, this.plannedReading});
  final ReaderModel model;
  final PlannedReading? plannedReading;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  ReaderModel get model => widget.model;
  bool _savingChapter = false;

  Future<void> _openPlan(BuildContext context) => Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (_) => ReadingPlanScreen(
        model: model,
        readerBuilder: (reading) => ListenableBuilder(
          listenable: model,
          builder: (_, _) =>
              ReaderScreen(model: model, plannedReading: reading),
        ),
      ),
    ),
  );

  Future<void> _markChapterRead(PlannedReading reading, int index) async {
    if (_savingChapter) return;
    setState(() => _savingChapter = true);
    try {
      await reading.markRead(index);
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      final next = Iterable<int>.generate(reading.chapters.length)
          .skip(index + 1)
          .where((nextIndex) => !reading.isRead(nextIndex))
          .firstOrNull;
      if (next == null) {
        Navigator.pop(context);
      } else {
        await _go(context, reading.chapters[next]);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(Strings.of(context)!.saveError)));
      }
    } finally {
      if (mounted) setState(() => _savingChapter = false);
    }
  }

  Future<void> _go(BuildContext context, Passage target) async {
    try {
      await model.go(target);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(Strings.of(context)!.saveError)));
      }
    }
  }

  Future<void> _openNotes(BuildContext context, {NoteAnchor? anchor}) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => NoteListScreen(model: model, anchor: anchor),
      ),
    );
    if (!context.mounted) return;
    try {
      await model.refreshNotes();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(Strings.of(context)!.loadError)));
      }
    }
  }

  Future<void> _openPassage(BuildContext context) async {
    final target = await choosePassage(context, model);
    if (target != null && context.mounted) await _go(context, target);
  }

  Future<void> _openEdition(BuildContext context) async {
    final edition = await chooseEdition(context, model);
    if (edition == null ||
        edition == model.passage.edition ||
        !context.mounted) {
      return;
    }
    final old = model.passage;
    final equivalent = edition.books
        .where((b) => b.id == old.book.id && b.chapters.contains(old.chapter))
        .firstOrNull;
    final book = equivalent ?? edition.books.first;
    if (equivalent == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(Strings.of(context)!.editionChangedBook)),
      );
    }
    await _go(context, (
      edition: edition,
      book: book,
      chapter: equivalent == null ? book.chapters.first : old.chapter,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context)!;
    final p = model.passage;
    final reading = widget.plannedReading;
    final planIndex = reading?.chapters.indexOf(p) ?? -1;
    final englishUi = model.locale == 'en';
    final prev = reading == null
        ? model.adjacent(-1)
        : planIndex > 0
        ? reading.chapters[planIndex - 1]
        : null;
    final next = reading == null
        ? model.adjacent(1)
        : planIndex >= 0 && planIndex + 1 < reading.chapters.length
        ? reading.chapters[planIndex + 1]
        : null;
    final canMarkRead =
        reading != null &&
        planIndex >= 0 &&
        !reading.isRead(planIndex) &&
        !model.loading &&
        !model.failed;
    final direction = Bidi.isRtlLanguage(p.edition.language)
        ? TextDirection.rtl
        : TextDirection.ltr;
    NoteAnchor anchorFor(Verse verse, int start, int end) => NoteAnchor(
      edition: p.edition.id,
      revision: p.edition.revision,
      book: p.book.id,
      chapter: p.chapter,
      verse: verse.label,
      text: verse.text,
      start: start,
      end: end,
    );

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _olive,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.menu_book_rounded,
                color: Color(0xfffaf5d9),
                size: 23,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                reading == null ? s.appTitle : s.planDay(reading.day),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
            ),
          ],
        ),
        actions: [
          if (reading == null)
            IconButton(
              key: const ValueKey('reading-plan'),
              tooltip: s.readingPlan,
              icon: const Icon(Icons.calendar_month_outlined, color: _ink),
              onPressed: () => _openPlan(context),
            ),
          IconButton(
            key: const ValueKey('all-notes'),
            tooltip: s.allNotes,
            icon: const Icon(Icons.sticky_note_2_outlined, color: _ink),
            onPressed: () => _openNotes(context),
          ),
          IconButton(
            key: const ValueKey('settings'),
            tooltip: s.settings,
            onPressed: () => showReaderSettings(context, model, highlightColor),
            icon: const Icon(Icons.text_fields_rounded, color: _ink),
          ),
          const SizedBox(width: 8),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: _rule),
        ),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 710),
            child: CustomScrollView(
              key: ValueKey((p.edition.id, p.book.id, p.chapter)),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 0),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (reading == null)
                          OutlinedButton.icon(
                            key: const ValueKey('translations'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _olive,
                              backgroundColor: const Color(0xffeef1e4),
                              side: const BorderSide(color: Color(0xffd7ddc9)),
                            ),
                            onPressed: () => _openEdition(context),
                            icon: const Icon(Icons.translate_rounded, size: 16),
                            label: Text(
                              '${s.translations} · ${p.edition.shortName}  ▾',
                            ),
                          )
                        else
                          Text(p.edition.shortName),
                        const SizedBox(height: 8),
                        Semantics(
                          label: reading == null ? s.choosePassage : null,
                          button: reading == null,
                          child: InkWell(
                            key: const ValueKey('passage'),
                            onTap: reading == null
                                ? () => _openPassage(context)
                                : null,
                            borderRadius: BorderRadius.circular(6),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 5),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      '${p.book.name} ${p.chapter}',
                                      style: TextStyle(
                                        fontFamily:
                                            Theme.of(context).platform ==
                                                TargetPlatform.iOS
                                            ? 'Georgia'
                                            : 'serif',
                                        fontSize: 34,
                                        height: 1.16,
                                        fontWeight: FontWeight.w600,
                                        color: _ink,
                                      ),
                                    ),
                                  ),
                                  if (reading == null) ...[
                                    const SizedBox(width: 6),
                                    const Icon(
                                      Icons.expand_more_rounded,
                                      color: _olive,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(
                              Icons.gesture_rounded,
                              size: 16,
                              color: _olive,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                s.tip,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: _olive,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (model.layoutUnavailable)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(s.layoutUnavailable),
                          ),
                        if (!model.loading &&
                            !model.failed &&
                            model.archive.isNotEmpty)
                          TextButton.icon(
                            onPressed: () =>
                                showArchive(context, model, highlightColor),
                            icon: const Icon(Icons.history),
                            label: Text(s.archive),
                          ),
                        const SizedBox(height: 18),
                        const Divider(height: 1, color: _rule),
                        const SizedBox(height: 14),
                      ],
                    ),
                  ),
                ),
                if (model.loading)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (model.failed)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(s.loadError),
                          TextButton(
                            onPressed: model.reload,
                            child: Text(s.retry),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
                    sliver: SliverToBoxAdapter(
                      child: Directionality(
                        textDirection: direction,
                        child: ChapterText(
                          verses: model.verses,
                          layout: model.layout,
                          paragraphs: p.book.paragraphs[p.chapter] ?? const {},
                          highlights: model.highlights,
                          notes: model.notes,
                          colorFor: highlightColor,
                          fontSize: model.fontSize,
                          englishUi: englishUi,
                          emptyText: s.noText,
                          onPaint: (verse, start, end, color) =>
                              model.paint(p, verse, start, end, color),
                          onNotes: (verse, start, end) => _openNotes(
                            context,
                            anchor: anchorFor(verse, start, end),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: Color(0xfff3f3e9),
          border: Border(top: BorderSide(color: _rule)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 3),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      tooltip: s.previous,
                      onPressed: prev == null || _savingChapter
                          ? null
                          : () => _go(context, prev),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    Flexible(
                      child: reading == null
                          ? TextButton(
                              onPressed: () => _openPassage(context),
                              child: Text(
                                '${s.chapter} ${p.chapter} / ${p.book.chapters.last}',
                                textAlign: TextAlign.center,
                              ),
                            )
                          : Text(
                              s.planChapter(
                                planIndex + 1,
                                reading.chapters.length,
                              ),
                              textAlign: TextAlign.center,
                            ),
                    ),
                    IconButton(
                      tooltip: s.next,
                      onPressed: next == null || _savingChapter
                          ? null
                          : () => _go(context, next),
                      icon: const Icon(Icons.arrow_forward_rounded),
                    ),
                  ],
                ),
                if (canMarkRead)
                  FilledButton.icon(
                    onPressed: _savingChapter
                        ? null
                        : () => _markChapterRead(reading, planIndex),
                    icon: const Icon(Icons.check),
                    label: Text(s.planMarkRead),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
