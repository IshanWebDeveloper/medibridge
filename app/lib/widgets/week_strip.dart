import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

class WeekStrip extends StatefulWidget {
  const WeekStrip({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.onToday,
  });

  final DateTime selected;
  final ValueChanged<DateTime> onSelected;
  final VoidCallback onToday;

  @override
  State<WeekStrip> createState() => _WeekStripState();
}

class _WeekStripState extends State<WeekStrip> {
  late DateTime _focused = widget.selected;

  @override
  void didUpdateWidget(WeekStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!isSameDay(oldWidget.selected, widget.selected)) {
      _focused = widget.selected;
    }
  }

  String _title() {
    final monday = _focused.subtract(Duration(days: _focused.weekday - 1));
    final sunday = monday.add(const Duration(days: 6));
    if (monday.month == sunday.month) {
      return DateFormat('MMMM yyyy').format(monday);
    }
    return '${DateFormat('MMM').format(monday)} – '
        '${DateFormat('MMM yyyy').format(sunday)}';
  }

  void _moveWeek(int weeks) {
    setState(() => _focused = _focused.add(Duration(days: 7 * weeks)));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final isToday = isSameDay(widget.selected, DateTime.now());
    final dayOfWeekStyle = text.bodySmall!.copyWith(
      color: scheme.onSurfaceVariant,
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _title(),
                  style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
                ),
              ),
              if (!isToday)
                TextButton(
                  onPressed: widget.onToday,
                  child: const Text('Today'),
                ),
              IconButton(
                tooltip: 'Previous week',
                visualDensity: VisualDensity.compact,
                onPressed: () => _moveWeek(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                tooltip: 'Next week',
                visualDensity: VisualDensity.compact,
                onPressed: () => _moveWeek(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          TableCalendar(
            firstDay: DateTime(2024),
            lastDay: DateTime(2030, 12, 31),
            focusedDay: _focused,
            calendarFormat: CalendarFormat.week,
            availableCalendarFormats: const {CalendarFormat.week: 'Week'},
            startingDayOfWeek: StartingDayOfWeek.monday,
            headerVisible: false,
            availableGestures: AvailableGestures.horizontalSwipe,
            daysOfWeekHeight: 24,
            rowHeight: 44,
            daysOfWeekStyle: DaysOfWeekStyle(
              weekdayStyle: dayOfWeekStyle,
              weekendStyle: dayOfWeekStyle,
            ),
            selectedDayPredicate: (day) => isSameDay(day, widget.selected),
            onDaySelected: (selected, focused) {
              setState(() => _focused = focused);
              widget.onSelected(selected);
            },
            onPageChanged: (focused) => setState(() => _focused = focused),
            calendarBuilders: CalendarBuilders(
              defaultBuilder: (context, day, _) => _Day(day: day),
              outsideBuilder: (context, day, _) => _Day(day: day),
              todayBuilder: (context, day, _) => _Day(day: day, today: true),
              selectedBuilder: (context, day, _) =>
                  _Day(day: day, selected: true),
            ),
          ),
        ],
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.day, this.selected = false, this.today = false});

  final DateTime day;
  final bool selected;
  final bool today;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w500,
      color: selected ? scheme.onPrimary : scheme.onSurface,
    );

    return Center(
      child: Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? scheme.primary : null,
          border: today && !selected
              ? Border.all(color: scheme.primary, width: 1.5)
              : null,
        ),
        child: Text('${day.day}', style: style),
      ),
    );
  }
}
