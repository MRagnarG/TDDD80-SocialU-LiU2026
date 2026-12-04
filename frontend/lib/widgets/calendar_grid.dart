// Reusable month grid that lays out calendar day cells.
import 'package:flutter/material.dart';
import 'package:socialu/models/event.dart';
import 'package:socialu/theme/app_theme.dart';
import 'calendar_day.dart';

/// Month grid with weekday alignment, selection, and event-presence markers.
class CalendarGrid extends StatelessWidget {
  final DateTime month;
  final Map<int, List<Event>> eventsByDay;
  final Function(DateTime) onDaySelected;
  final DateTime? selectedDay;

  const CalendarGrid({
    super.key,
    required this.month,
    required this.eventsByDay,
    required this.onDaySelected,
    this.selectedDay,
  });

  /// Builds leading blank cells and selectable calendar day widgets.
  List<Widget> buildDays() {
    final daysInMonth = DateUtils.getDaysInMonth(month.year, month.month);
    final firstWeekday = DateTime(month.year, month.month, 1).weekday;
    final days = <Widget>[];

    // Align day one with its Monday-first weekday column.
    for (int i = 1; i < firstWeekday; i++) {
      days.add(const SizedBox());
    }

    for (int i = 1; i <= daysInMonth; i++) {
      final hasEvents = eventsByDay[i]?.isNotEmpty ?? false;
      days.add(
        GestureDetector(
          onTap: () => onDaySelected(DateTime(month.year, month.month, i)),
          child: CalendarDay(
            day: i,
            hasEvents: hasEvents,
            selected:
                selectedDay?.day == i &&
                selectedDay?.month == month.month &&
                selectedDay?.year == month.year,
          ),
        ),
      );
    }
    return days;
  }

  @override
  Widget build(BuildContext context) {
    // Weekday headers share the app's muted text color.
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return LayoutBuilder(
      builder: (context, constraints) {
        final cellSize = constraints.maxWidth / 7;
        final firstWeekday = DateTime(month.year, month.month, 1).weekday;
        final daysInMonth = DateUtils.getDaysInMonth(month.year, month.month);
        final rows = ((daysInMonth + firstWeekday - 1) / 7).ceil();
        final gridHeight = cellSize * rows;

        return Column(
          children: [
            // Weekday headers
            Row(
              children: weekdays
                  .map(
                    (d) => Expanded(
                      child: Center(
                        child: Text(
                          d,
                          style: TextStyle(
                            color: context.appMutedText,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: gridHeight,
              child: GridView.count(
                crossAxisCount: 7,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 1.0,
                children: buildDays(),
              ),
            ),
          ],
        );
      },
    );
  }
}
