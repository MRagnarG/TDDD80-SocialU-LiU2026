// Reusable home grid layout for compact event summaries.
import 'package:flutter/material.dart';
import 'calendar_day.dart';

/// Simple day grid retained for compact home-style calendar presentations.
class CalendarGrid extends StatelessWidget {
  final DateTime month;
  final Map<int, List<dynamic>> eventsByDay;
  final Function(DateTime) onDaySelected;

  const CalendarGrid({
    super.key,
    required this.month,
    required this.eventsByDay,
    required this.onDaySelected,
  });

  /// Creates one selectable cell for every day in the provided month.
  List<Widget> buildDays() {
    final daysInMonth = DateUtils.getDaysInMonth(month.year, month.month);

    List<Widget> days = [];

    for (int i = 1; i <= daysInMonth; i++) {
      final hasEvents = eventsByDay[i]?.isNotEmpty ?? false;

      days.add(
        GestureDetector(
          onTap: () => onDaySelected(DateTime(month.year, month.month, i)),
          child: CalendarDay(day: i, hasEvents: hasEvents),
        ),
      );
    }

    return days;
  }

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      children: buildDays(),
    );
  }
}
