// Reusable calendar day cell used by the month grid.
import 'package:flutter/material.dart';
import 'package:socialu/theme/app_theme.dart';

/// A simple widget to represent a day in the calendar. It shows the day number and indicates
/// if there are events on that day.
class CalendarDay extends StatelessWidget {
  final int day;
  final bool hasEvents;
  final bool selected;

  const CalendarDay({
    super.key,
    required this.day,
    required this.hasEvents,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    // Calendar cells use semantic theme colors for light and dark modes.
    final colorScheme = Theme.of(context).colorScheme;
    final eventDayBackground = context.isDarkTheme
        ? Colors.white
        : const Color(0xFF343434);
    final eventDayText = context.isDarkTheme
        ? const Color(0xFF172033)
        : Colors.white;

    final Color bgColor = selected
        ? colorScheme.primary
        : hasEvents
        ? eventDayBackground
        : context.appSurfaceAlt;

    final Color textColor = selected
        ? colorScheme.onPrimary
        : hasEvents
        ? eventDayText
        : context.appMutedText;

    return Container(
      margin: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: bgColor,
      ),
      child: Center(
        child: Text(
          "$day",
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
      ),
    );
  }
}
