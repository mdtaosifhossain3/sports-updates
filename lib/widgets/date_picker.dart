import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/format.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'common.dart';

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// Horizontally scrolling day selector with a calendar button.
///
/// Shows a two-week window around today (or around [selected] when it is
/// further away) and keeps the selected day in view.
class DayStrip extends StatefulWidget {
  final DateTime selected;
  final ValueChanged<DateTime> onChanged;

  const DayStrip({super.key, required this.selected, required this.onChanged});

  @override
  State<DayStrip> createState() => _DayStripState();
}

class _DayStripState extends State<DayStrip> {
  final _scroll = ScrollController();
  static const _chipWidth = 58.0;
  static const _gap = 8.0;

  List<DateTime> get _days {
    final today = _day(DateTime.now());
    final far = widget.selected.difference(today).inDays.abs() > 7;
    final centre = far ? _day(widget.selected) : today;
    return List.generate(15, (i) => centre.add(Duration(days: i - 7)));
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _reveal(animate: false),
    );
  }

  @override
  void didUpdateWidget(DayStrip old) {
    super.didUpdateWidget(old);
    if (!isSameDay(old.selected, widget.selected)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _reveal({bool animate = true}) {
    if (!_scroll.hasClients) return;
    final i = _days.indexWhere((d) => isSameDay(d, widget.selected));
    if (i < 0) return;
    final viewport = _scroll.position.viewportDimension;
    final target =
        (16 + i * (_chipWidth + _gap) + _chipWidth / 2 - viewport / 2).clamp(
          0.0,
          _scroll.position.maxScrollExtent,
        );
    if (animate) {
      _scroll.animateTo(
        target,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    } else {
      _scroll.jumpTo(target);
    }
  }

  Future<void> _openCalendar() async {
    final picked = await showMatchDatePicker(context, initial: widget.selected);
    if (picked != null) widget.onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final height = 52 + 26 * scale;
    final days = _days;

    return Container(
      decoration: BoxDecoration(
        color: p.card,
        boxShadow: cardShadow(context, strength: 0.6),
      ),
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: height,
              child: ListView.separated(
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: days.length,
                separatorBuilder: (_, _) => const SizedBox(width: _gap),
                itemBuilder: (_, i) => _DayChip(
                  date: days[i],
                  width: _chipWidth,
                  selected: isSameDay(days[i], widget.selected),
                  onTap: () => widget.onChanged(days[i]),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Material(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _openCalendar,
                child: SizedBox(
                  width: 46,
                  height: height,
                  child: Tooltip(
                    message: 'Pick a date',
                    child: Icon(
                      Icons.calendar_month_rounded,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  final DateTime date;
  final double width;
  final bool selected;
  final VoidCallback onTap;

  const _DayChip({
    required this.date,
    required this.width,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final today = _day(DateTime.now());
    final diff = _day(date).difference(today).inDays;
    final label = switch (diff) {
      0 => 'TODAY',
      -1 => 'YEST',
      1 => 'TMRW',
      _ => DateFormat('EEE').format(date).toUpperCase(),
    };
    final fg = selected ? Colors.white : p.text;
    final muted = selected ? Colors.white.withValues(alpha: 0.8) : p.textMuted;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        width: width,
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : p.cardAlt,
          borderRadius: BorderRadius.circular(16),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ]
              : null,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                  color: diff == 0 && !selected
                      ? Theme.of(context).colorScheme.primary
                      : muted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${date.day}',
                style: AppFonts.heading(
                  19,
                  weight: FontWeight.w700,
                  color: fg,
                  letterSpacing: 0,
                ),
              ),
              Text(
                DateFormat('MMM').format(date),
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  color: muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom-sheet calendar with quick shortcuts. Returns the picked day.
Future<DateTime?> showMatchDatePicker(
  BuildContext context, {
  required DateTime initial,
}) {
  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.palette.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _DateSheet(initial: _day(initial)),
  );
}

class _DateSheet extends StatelessWidget {
  final DateTime initial;
  const _DateSheet({required this.initial});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final primary = Theme.of(context).colorScheme.primary;
    final today = _day(DateTime.now());
    final saturday = today.add(
      Duration(days: (DateTime.saturday - today.weekday) % 7),
    );

    final quick = <(String, IconData, DateTime)>[
      (
        'Yesterday',
        Icons.history_rounded,
        today.subtract(const Duration(days: 1)),
      ),
      ('Today', Icons.today_rounded, today),
      ('Tomorrow', Icons.event_rounded, today.add(const Duration(days: 1))),
      ('Saturday', Icons.weekend_rounded, saturday),
    ];

    final calendarTheme = Theme.of(context).copyWith(
      datePickerTheme: DatePickerThemeData(
        backgroundColor: p.card,
        dayShape: WidgetStateProperty.all(const CircleBorder()),
        dayStyle: const TextStyle(
          fontFamily: AppFonts.body,
          fontWeight: FontWeight.w600,
        ),
        weekdayStyle: TextStyle(
          fontFamily: AppFonts.body,
          fontWeight: FontWeight.w600,
          color: p.textFaint,
          fontSize: 12,
        ),
        yearStyle: const TextStyle(
          fontFamily: AppFonts.body,
          fontWeight: FontWeight.w600,
        ),
        dayForegroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? Colors.white
              : s.contains(WidgetState.disabled)
              ? p.textFaint
              : p.text,
        ),
        dayBackgroundColor: WidgetStateProperty.resolveWith(
          (s) =>
              s.contains(WidgetState.selected) ? primary : Colors.transparent,
        ),
        todayForegroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.white : primary,
        ),
        todayBackgroundColor: WidgetStateProperty.resolveWith(
          (s) =>
              s.contains(WidgetState.selected) ? primary : Colors.transparent,
        ),
        todayBorder: const BorderSide(color: AppColors.accent, width: 2),
        dayOverlayColor: WidgetStateProperty.all(
          primary.withValues(alpha: 0.08),
        ),
      ),
      textTheme: Theme.of(
        context,
      ).textTheme.copyWith(titleSmall: AppFonts.heading(15, color: p.text)),
    );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Select a date', style: AppFonts.heading(19, color: p.text)),
            const SizedBox(height: 2),
            Text(
              'Showing ${fmtFullDate(initial)}',
              style: TextStyle(fontSize: 12.5, color: p.textMuted),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: quick.map((q) {
                final active = isSameDay(q.$3, initial);
                return Material(
                  color: active ? primary : p.cardAlt,
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => Navigator.pop(context, q.$3),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            q.$2,
                            size: 15,
                            color: active ? Colors.white : primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            q.$1,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: active ? Colors.white : p.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: p.border),
              ),
              child: Theme(
                data: calendarTheme,
                child: CalendarDatePicker(
                  initialDate: initial,
                  currentDate: today,
                  firstDate: today.subtract(const Duration(days: 365)),
                  lastDate: today.add(const Duration(days: 365)),
                  onDateChanged: (d) => Navigator.pop(context, _day(d)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
