import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../reader/reader_model.dart';
import 'reading_plan.dart';

typedef PlannedReading = ({
  int day,
  List<Passage> chapters,
  bool Function(int chapterIndex) isRead,
  Future<void> Function(int chapterIndex) markRead,
});

class ReadingPlanScreen extends StatefulWidget {
  const ReadingPlanScreen({
    super.key,
    required this.model,
    required this.readerBuilder,
  });

  final ReaderModel model;
  final Widget Function(PlannedReading) readerBuilder;

  @override
  State<ReadingPlanScreen> createState() => _ReadingPlanScreenState();
}

class _ReadingPlanScreenState extends State<ReadingPlanScreen> {
  final _dayScroll = ScrollController();
  List<List<Passage>> _schedule = const [];
  Map<int, int> _chapterMasks = {};
  late DateTime _startDate;
  int _selectedDay = 1;
  bool _isLoading = true;
  bool _loadFailed = false;
  bool _isSaving = false;
  bool _isOpeningChapter = false;

  ReaderModel get _model => widget.model;
  bool get _busy => _isSaving || _isOpeningChapter;
  DateTime get _today => ReadingPlan.calendarDate(DateTime.now());
  DateTime _dateOf(int day) => _startDate.add(Duration(days: day - 1));
  int _maskOf(int day) => _chapterMasks[day] ?? 0;
  bool _isRead(int day, int chapterIndex) =>
      (_maskOf(day) & (1 << chapterIndex)) != 0;
  bool _dayComplete(int day) => _maskOf(day) == ReadingPlan.completedMask(day);

  double get _dayExtent => MediaQuery.textScalerOf(context).scale(13) * 6 + 8;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _dayScroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _loadFailed = false;
    });
    try {
      final source = _model.library.editions.singleWhere(
        (edition) => edition.id == ReadingPlan.sourceEditionId,
      );
      final plan = ReadingPlan.canonical(source);
      final edition = _model.passage.edition;
      final passages = {
        for (final book in edition.books)
          for (final chapter in book.chapters)
            (bookId: book.id, chapter: chapter): (
              edition: edition,
              book: book,
              chapter: chapter,
            ),
      };
      final schedule = [
        for (final day in plan.days)
          [
            for (final chapter in day.chapters)
              passages[chapter] ??
                  (throw StateError('Missing $chapter in ${edition.id}')),
          ],
      ];
      final progress = await _model.readingProgress.load(_today);
      if (!mounted) return;
      setState(() {
        _schedule = schedule;
        _startDate = progress.startDate;
        _chapterMasks = progress.chapterMasks;
        _selectedDay = (_today.difference(_startDate).inDays + 1).clamp(
          1,
          ReadingPlan.dayCount,
        );
        _isLoading = false;
      });
      _centerDay(animate: false);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadFailed = true;
      });
    }
  }

  void _centerDay({bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_dayScroll.hasClients) return;
      final position = _dayScroll.position;
      final offset =
          (((_selectedDay - 0.5) * _dayExtent) +
                  16 -
                  position.viewportDimension / 2)
              .clamp(position.minScrollExtent, position.maxScrollExtent);
      if (animate) {
        _dayScroll.animateTo(
          offset,
          duration: const Duration(milliseconds: 230),
          curve: Curves.easeOut,
        );
      } else {
        _dayScroll.jumpTo(offset);
      }
    });
  }

  void _selectDay(int day) {
    setState(() => _selectedDay = day);
    _centerDay();
  }

  Future<void> _pickDate() async {
    final last = _dateOf(ReadingPlan.dayCount);
    final chosen = await showDatePicker(
      context: context,
      firstDate: _startDate,
      lastDate: last,
      initialDate: _dateOf(_selectedDay),
      helpText: Strings.of(context)!.planPickDate,
    );
    if (mounted && chosen != null) {
      _selectDay(
        ReadingPlan.calendarDate(chosen).difference(_startDate).inDays + 1,
      );
    }
  }

  Future<void> _showMissedDays(List<int> days) async {
    final s = Strings.of(context)!;
    final chosen = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) {
        final dates = MaterialLocalizations.of(context);
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Text(
                s.planMissedDays(days.length),
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: days.length,
                itemBuilder: (context, index) {
                  final day = days[index];
                  return ListTile(
                    title: Text(s.planDay(day)),
                    subtitle: Text(dates.formatFullDate(_dateOf(day))),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.pop(context, day),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
    if (mounted && chosen != null) _selectDay(chosen);
  }

  Future<void> _setChapterRead(int day, int index, bool isRead) async {
    setState(() => _isSaving = true);
    try {
      final mask = await _model.readingProgress.setChapterRead(
        day,
        index,
        isRead,
      );
      if (mounted) setState(() => _chapterMasks[day] = mask);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showSaveError() {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(Strings.of(context)!.saveError)));
  }

  Future<void> _openChapter(int index) async {
    if (_busy) return;
    final day = _selectedDay;
    final chapters = _schedule[day - 1];
    setState(() => _isOpeningChapter = true);
    try {
      try {
        await _model.go(chapters[index]);
      } catch (_) {
        _showSaveError();
      }
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => widget.readerBuilder((
            day: day,
            chapters: chapters,
            isRead: (index) => _isRead(day, index),
            markRead: (index) => _setChapterRead(day, index, true),
          )),
        ),
      );
    } finally {
      if (mounted) setState(() => _isOpeningChapter = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context)!;
    final ready = !_isLoading && !_loadFailed;
    final selectedIndex = ready
        ? Iterable<int>.generate(
            _schedule[_selectedDay - 1].length,
          ).where((index) => !_isRead(_selectedDay, index)).firstOrNull
        : null;
    final buttonLabel = selectedIndex == null
        ? s.planReread
        : _maskOf(_selectedDay) == 0
        ? s.planStart
        : s.planContinue;
    return Scaffold(
      appBar: AppBar(
        actions: [
          TextButton.icon(
            onPressed: ready && !_busy ? _pickDate : null,
            icon: const Icon(Icons.calendar_month_outlined),
            label: Text(s.planPickDate),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _loadFailed
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(s.loadError),
                    TextButton(onPressed: _load, child: Text(s.retry)),
                  ],
                ),
              )
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: _scheduleView(context, s),
                ),
              ),
      ),
      bottomNavigationBar: ready
          ? SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Align(
                alignment: Alignment.center,
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: const ValueKey('plan-read'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 15,
                        ),
                      ),
                      onPressed: _busy
                          ? null
                          : () => _openChapter(selectedIndex ?? 0),
                      icon: const Icon(Icons.menu_book_outlined),
                      label: Text(buttonLabel),
                    ),
                  ),
                ),
              ),
            )
          : null,
    );
  }

  Widget _scheduleView(BuildContext context, Strings s) {
    final theme = Theme.of(context);
    final dates = MaterialLocalizations.of(context);
    final completed = _chapterMasks.keys.where(_dayComplete).length;
    final today = _today;
    final missed = [
      for (
        var day = 1;
        day <= _schedule.length && _dateOf(day).isBefore(today);
        day++
      )
        if (!_dayComplete(day)) day,
    ];
    final chapters = _schedule[_selectedDay - 1];
    return ListView(
      children: [
        _PlanHeader(completed: completed, strings: s),
        const SizedBox(height: 20),
        SizedBox(
          height: MediaQuery.textScalerOf(context).scale(13) * 3.5 + 28,
          child: ListView.builder(
            controller: _dayScroll,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemExtent: _dayExtent,
            itemCount: _schedule.length,
            itemBuilder: (context, index) {
              final day = index + 1;
              return _DayTile(
                key: ValueKey('plan-day-$day'),
                number: dates.formatDecimal(day),
                date: dates.formatShortMonthDay(_dateOf(day)),
                label: s.planDay(day),
                selected: day == _selectedDay,
                complete: _dayComplete(day),
                onTap: _busy ? null : () => _selectDay(day),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 21, 20, 8),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                s.planDayOf(_selectedDay, ReadingPlan.dayCount),
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (missed.isNotEmpty)
                OutlinedButton(
                  onPressed: _busy ? null : () => _showMissedDays(missed),
                  child: Text(s.planMissedDays(missed.length)),
                ),
            ],
          ),
        ),
        for (var index = 0; index < chapters.length; index++)
          _chapterTile(s, index, chapters[index]),
      ],
    );
  }

  Widget _chapterTile(Strings s, int index, Passage chapter) {
    final title = '${chapter.book.name} ${chapter.chapter}';
    return ListTile(
      key: ValueKey('plan-chapter-$index'),
      contentPadding: const EdgeInsets.only(left: 12, right: 20),
      leading: Tooltip(
        message: s.planToggleChapter(title),
        child: Semantics(
          label: title,
          child: Checkbox(
            shape: const CircleBorder(),
            value: _isRead(_selectedDay, index),
            onChanged: _busy
                ? null
                : (checked) async {
                    if (_busy || checked == null) return;
                    try {
                      await _setChapterRead(_selectedDay, index, checked);
                    } catch (_) {
                      _showSaveError();
                    }
                  },
          ),
        ),
      ),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right),
      onTap: _busy ? null : () => _openChapter(index),
    );
  }
}

class _PlanHeader extends StatelessWidget {
  const _PlanHeader({required this.completed, required this.strings});

  final int completed;
  final Strings strings;

  @override
  Widget build(BuildContext context) {
    final title = Theme.of(context).textTheme.headlineMedium;
    final scope = Theme.of(context).textTheme.bodyMedium;
    const ink = Color(0xfff8f5df);
    const accent = Color(0xffe1c887);
    final progress = strings.planProgress(completed, ReadingPlan.dayCount);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      decoration: BoxDecoration(
        color: const Color(0xff2f4736),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.auto_stories_rounded, color: accent, size: 24),
          const SizedBox(height: 6),
          Text(
            strings.readingPlan,
            style: title?.copyWith(
              color: ink,
              fontFamily: Theme.of(context).platform == TargetPlatform.iOS
                  ? 'Georgia'
                  : 'serif',
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(strings.planScope, style: scope?.copyWith(color: ink)),
          const SizedBox(height: 16),
          LinearProgressIndicator(
            value: completed / ReadingPlan.dayCount,
            borderRadius: BorderRadius.circular(3),
            color: accent,
            backgroundColor: const Color(0xff536757),
            semanticsLabel: progress,
          ),
          const SizedBox(height: 6),
          Text(
            completed == ReadingPlan.dayCount
                ? strings.planCompleted
                : progress,
            style: scope?.copyWith(color: accent, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _DayTile extends StatelessWidget {
  const _DayTile({
    super.key,
    required this.number,
    required this.date,
    required this.label,
    required this.selected,
    required this.complete,
    required this.onTap,
  });

  final String number;
  final String date;
  final String label;
  final bool selected;
  final bool complete;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(13),
      side: BorderSide(
        color: selected ? colors.primary : colors.outlineVariant,
        width: selected ? 2 : 1,
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Semantics(
        label: '$label, $date',
        button: true,
        selected: selected,
        checked: complete,
        enabled: onTap != null,
        onTap: onTap,
        child: Material(
          color: selected
              ? colors.primaryContainer
              : colors.surfaceContainerLow,
          shape: shape,
          child: InkWell(
            customBorder: shape,
            onTap: onTap,
            excludeFromSemantics: true,
            child: ExcludeSemantics(
              child: Stack(
                children: [
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          number,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          date,
                          style: theme.textTheme.labelMedium,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  if (complete)
                    Positioned(
                      top: 5,
                      right: 6,
                      child: Icon(Icons.check, size: 15, color: colors.primary),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
