import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../annotations/highlight_presentation.dart';
import '../annotations/highlight_store.dart';
import '../l10n/strings.dart';
import '../reader/reader_model.dart';
import 'note_share_screen.dart';
import 'rich_note.dart';

const _olive = Color(0xff495b40);
const _ink = Color(0xff28352d);

String _reference(ReaderModel model, NoteAnchor anchor) {
  final edition = model.library.editions
      .where((e) => e.id == anchor.edition)
      .firstOrNull;
  final book = edition?.books.where((b) => b.id == anchor.book).firstOrNull;
  return '${book?.name ?? anchor.book} ${anchor.chapter}:${anchor.verse}  ·  ${edition?.shortName ?? anchor.edition}';
}

class _Quote extends StatelessWidget {
  const _Quote(this.model, this.anchor, {required this.highlights});
  final ReaderModel model;
  final NoteAnchor anchor;
  final List<VerseHighlight> highlights;

  @override
  Widget build(BuildContext context) {
    final current = model.library.editions.any(
      (e) => e.id == anchor.edition && e.revision == anchor.revision,
    );
    final label = _reference(model, anchor);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          current ? label : '$label  ·  ${Strings.of(context)!.oldNote}',
          style: const TextStyle(
            color: _olive,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text.rich(
          highlightedVerseText(
            text: anchor.text,
            label: anchor.verse,
            from: anchor.start,
            to: anchor.end,
            highlights: highlights,
            colorFor: highlightColor,
          ),
          style: TextStyle(
            color: _ink,
            height: 1.35,
            fontSize: 18,
            fontFamily: Theme.of(context).platform == TargetPlatform.iOS
                ? 'Georgia'
                : 'serif',
          ),
        ),
      ],
    );
  }
}

class NoteListScreen extends StatefulWidget {
  const NoteListScreen({super.key, required this.model, this.anchor});
  final ReaderModel model;
  final NoteAnchor? anchor;
  @override
  State<NoteListScreen> createState() => _NoteListScreenState();
}

class _NoteListScreenState extends State<NoteListScreen> {
  static const _pageSize = 30;
  final _notes = <BibleNote>[];
  final _highlights = <VerseAddress, List<VerseHighlight>>{};
  bool _more = false;
  bool _loading = false;
  bool _failed = false;
  int _request = 0;
  bool _whole = false;

  bool get _groupByRange => widget.anchor?.isWholeVerse ?? false;

  @override
  void initState() {
    super.initState();
    _whole = _groupByRange;
    _load();
  }

  Future<void> _load({bool more = false}) async {
    final request = ++_request;
    final a = widget.anchor;
    setState(() {
      if (!more) _notes.clear();
      _failed = false;
      _loading = true;
    });
    try {
      final after = more ? _notes.last : null;
      final store = widget.model.store;
      final rows = _groupByRange
          ? await store.loadVerseNotes(
              verse: a!,
              limit: _pageSize + 1,
              after: after,
            )
          : await store.loadNotes(
              edition: a?.edition,
              revision: a?.revision,
              book: a?.book,
              chapter: a?.chapter,
              verse: a?.verse,
              start: _whole ? null : a?.start,
              end: _whole ? null : a?.end,
              limit: _pageSize + 1,
              beforeId: after?.id,
            );
      if (!mounted || request != _request) return;
      final page = rows.take(_pageSize);
      final colors = await store.loadVerseHighlights(
        a == null ? page.map((note) => note.anchor.address) : [a.address],
      );
      if (!mounted || request != _request) return;
      setState(() {
        if (!more) _highlights.clear();
        _highlights.addAll(colors);
        _notes.addAll(page);
        _more = rows.length > _pageSize;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  NoteAnchor get _target {
    final a = widget.anchor!;
    if (!_whole || a.isWholeVerse) return a;
    return NoteAnchor(
      edition: a.edition,
      revision: a.revision,
      book: a.book,
      chapter: a.chapter,
      verse: a.verse,
      text: a.text,
      start: 0,
      end: a.text.length,
    );
  }

  List<VerseHighlight> _marksFor(NoteAnchor anchor) =>
      _highlights[anchor.address] ?? const [];

  Future<void> _edit([BibleNote? note]) async {
    final anchor = note?.anchor ?? _target;
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _NoteEditor(
          model: widget.model,
          anchor: anchor,
          note: note,
          highlights: _marksFor(anchor),
        ),
      ),
    );
    if (mounted && saved == true) await _load();
  }

  Widget _noteItem(int index, Strings strings) {
    final note = _notes[index];
    final anchor = note.anchor;
    final colors = {
      if (!anchor.isWholeVerse)
        for (final mark in _marksFor(anchor))
          if (mark.start < anchor.end && mark.end > anchor.start) mark.color,
    };
    final row = _NoteRow(
      model: widget.model,
      note: note,
      allNotes: widget.anchor == null,
      grouped: _groupByRange,
      colors: colors,
      onTap: () => _edit(note),
    );
    if (!_groupByRange) return row;

    final previous = index == 0 ? null : _notes[index - 1].anchor;
    if (previous?.start == anchor.start && previous?.end == anchor.end) {
      return row;
    }
    final title = anchor.isWholeVerse
        ? strings.verseNotes
        : '“${anchor.text.substring(anchor.start, anchor.end)}”';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.only(top: index == 0 ? 8 : 24, bottom: 8),
          child: Semantics(
            header: true,
            child: _NoteLabel(
              title,
              colors: colors,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: _olive,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        row,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context)!;
    final a = widget.anchor;
    final hasSelection = a != null && !a.isWholeVerse;
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(key: const ValueKey('notes-back')),
        title: Text(a == null ? s.allNotes : s.notes),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 710),
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              itemCount: _notes.length + 2,
              itemBuilder: (context, index) {
                if (index == 0) {
                  if (a == null) return const SizedBox.shrink();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (hasSelection)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: SegmentedButton<bool>(
                            showSelectedIcon: false,
                            segments: [
                              ButtonSegment(
                                value: false,
                                label: Text(s.wordNotes),
                              ),
                              ButtonSegment(
                                value: true,
                                label: Text(s.verseNotes),
                              ),
                            ],
                            selected: {_whole},
                            onSelectionChanged: (values) {
                              _whole = values.single;
                              _load();
                            },
                          ),
                        ),
                      _Quote(widget.model, _target, highlights: _marksFor(a)),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        key: const ValueKey('new-note'),
                        onPressed: () => _edit(),
                        icon: const Icon(Icons.add_rounded),
                        label: Text(s.addNote),
                      ),
                      const SizedBox(height: 16),
                    ],
                  );
                }
                if (index <= _notes.length) {
                  return _noteItem(index - 1, s);
                }
                if (_loading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (_failed) {
                  return Column(
                    children: [
                      Text(s.loadError),
                      TextButton(
                        onPressed: () => _load(more: _notes.isNotEmpty),
                        child: Text(s.retry),
                      ),
                    ],
                  );
                }
                if (_more) {
                  return TextButton(
                    onPressed: () => _load(more: true),
                    child: Text(s.moreNotes),
                  );
                }
                if (_notes.isNotEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 36,
                    horizontal: 10,
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.edit_note_rounded,
                        color: _olive,
                        size: 36,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        s.emptyNotes,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (a == null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(s.noteHint, textAlign: TextAlign.center),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _NoteLabel extends StatelessWidget {
  const _NoteLabel(
    this.label, {
    required this.colors,
    this.style,
    this.maxLines,
    this.overflow,
  });

  final String label;
  final Set<String> colors;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      label,
      style: style,
      maxLines: maxLines,
      overflow: overflow,
    );
    if (colors.isEmpty) return text;
    final english = Localizations.localeOf(context).languageCode == 'en';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: text),
        for (final color in colors)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 6),
            child: Tooltip(
              message: english
                  ? (highlightSwatches
                            .where((s) => s.id == color)
                            .firstOrNull
                            ?.en ??
                        'Highlight')
                  : (highlightSwatches
                            .where((s) => s.id == color)
                            .firstOrNull
                            ?.vi ??
                        'Màu tô'),
              child: Container(
                key: ValueKey('highlight-dot-$color'),
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: highlightColor(color),
                  shape: BoxShape.circle,
                  border: Border.all(color: _olive.withValues(alpha: .45)),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _NoteRow extends StatelessWidget {
  const _NoteRow({
    required this.model,
    required this.note,
    required this.allNotes,
    required this.grouped,
    required this.colors,
    required this.onTap,
  });
  final ReaderModel model;
  final BibleNote note;
  final bool allNotes;
  final bool grouped;
  final Set<String> colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context)!;
    final anchor = note.anchor;
    final quote = '“${anchor.text.substring(anchor.start, anchor.end)}”';
    final label = allNotes
        ? _reference(model, anchor)
        : anchor.isWholeVerse
        ? s.verseNotes
        : quote;
    TextSpan? preview;
    try {
      preview = RichNoteController.preview(note.body);
    } on FormatException {
      // Keep other notes accessible and never overwrite an unreadable body.
      preview = null;
    }
    final date = Text(
      DateFormat.yMMMd(model.locale).format(note.updatedAt.toLocal()),
      style: Theme.of(context).textTheme.bodySmall,
    );
    return Column(
      children: [
        const Divider(height: 1),
        InkWell(
          key: ValueKey('note-${note.id}'),
          onTap: preview == null ? null : onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: grouped ? 12 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!grouped)
                  Row(
                    children: [
                      Expanded(
                        child: _NoteLabel(
                          label,
                          colors: allNotes ? const {} : colors,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: _olive,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      date,
                    ],
                  ),
                if (allNotes) ...[
                  const SizedBox(height: 8),
                  _NoteLabel(
                    quote,
                    colors: colors,
                    style: const TextStyle(
                      color: _olive,
                      fontStyle: FontStyle.italic,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                if (!grouped) const SizedBox(height: 5),
                Text.rich(
                  preview ?? TextSpan(text: s.loadError),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    color: _ink,
                    height: 1.4,
                  ),
                ),
                if (grouped) ...[const SizedBox(height: 4), date],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _NoteEditor extends StatefulWidget {
  const _NoteEditor({
    required this.model,
    required this.anchor,
    this.note,
    required this.highlights,
  });
  final ReaderModel model;
  final NoteAnchor anchor;
  final BibleNote? note;
  final List<VerseHighlight> highlights;
  @override
  State<_NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<_NoteEditor> {
  late final _controller = RichNoteController(body: widget.note?.body);
  late final String _initial;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _initial = _controller.encode();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<bool> _confirm({required bool delete}) async {
    final s = Strings.of(context)!;
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(delete ? s.deleteQuestion : s.discardQuestion),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(s.cancel),
              ),
              TextButton(
                key: ValueKey(delete ? 'confirm-delete' : 'confirm-discard'),
                onPressed: () => Navigator.pop(ctx, true),
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(ctx).colorScheme.error,
                ),
                child: Text(delete ? s.deleteNote : s.discard),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _back() async {
    if (_saving) return;
    if (_initial != _controller.encode() && !await _confirm(delete: false)) {
      return;
    }
    if (mounted) Navigator.pop(context, false);
  }

  Future<void> _commit({bool delete = false}) async {
    if (_saving) return;
    if (delete && !await _confirm(delete: true)) return;
    if (!mounted || _saving) return;
    setState(() => _saving = true);
    try {
      if (delete) {
        await widget.model.store.deleteNote(widget.note!);
      } else {
        await widget.model.store.saveNote(
          anchor: widget.anchor,
          body: _controller.encode(),
          existing: widget.note,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(Strings.of(context)!.saveError)));
    }
  }

  void _previewShare() {
    final note = widget.note!;
    FocusScope.of(context).unfocus();
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => NoteShareScreen(
          note: note,
          reference: _reference(widget.model, note.anchor),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context)!;
    return PopScope<bool>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: _back),
          title: Text(
            widget.note == null ? s.addNote : s.editNote,
            style: const TextStyle(fontSize: 18),
          ),
          actions: [
            if (widget.note != null)
              ListenableBuilder(
                listenable: _controller,
                builder: (context, _) => IconButton(
                  tooltip: s.shareNoteImage,
                  icon: const Icon(Icons.ios_share_rounded),
                  onPressed: _saving || _controller.encode() != _initial
                      ? null
                      : _previewShare,
                ),
              ),
            if (widget.note != null)
              IconButton(
                key: const ValueKey('delete-note'),
                tooltip: s.deleteNote,
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: _saving ? null : () => _commit(delete: true),
              ),
            ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => TextButton(
                key: const ValueKey('save-note'),
                onPressed: _saving || _controller.text.trim().isEmpty
                    ? null
                    : () => _commit(),
                child: Text(
                  s.saveNote,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(width: 6),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 710),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: LayoutBuilder(
                  builder: (context, box) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (box.maxHeight > 200)
                        Container(
                          margin: const EdgeInsets.only(top: 6, bottom: 10),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xffeff1e6),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxHeight: box.maxHeight * .26,
                            ),
                            child: SingleChildScrollView(
                              child: _Quote(
                                widget.model,
                                widget.anchor,
                                highlights: widget.highlights,
                              ),
                            ),
                          ),
                        ),
                      Expanded(
                        child: AbsorbPointer(
                          absorbing: _saving,
                          child: RichNoteEditor(
                            controller: _controller,
                            englishUi: widget.model.locale == 'en',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
