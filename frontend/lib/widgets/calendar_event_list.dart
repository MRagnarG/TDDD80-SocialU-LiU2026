// Reusable event list wrapper for rendering event collections.
import 'package:flutter/material.dart';
import 'package:socialu/models/event.dart';
import 'package:socialu/theme/app_theme.dart';
import 'package:socialu/views/event_screen.dart';

/// Displays the events for the selected calendar day.
class EventList extends StatelessWidget {
  final DateTime? day;
  final Map<int, List<Event>> eventsByDay;

  const EventList({super.key, required this.day, required this.eventsByDay});

  @override
  Widget build(BuildContext context) {
    // Calendar event labels adapt to the selected app color mode.
    if (day == null) {
      return Center(
        child: Text(
          'Select a day',
          style: TextStyle(color: context.appMutedText),
        ),
      );
    }

    final events = eventsByDay[day!.day] ?? const <Event>[];

    if (events.isEmpty) {
      return Center(
        child: Text(
          'No events this day',
          style: TextStyle(color: context.appMutedText),
        ),
      );
    }

    return ListView.builder(
      itemCount: events.length,
      itemBuilder: (context, index) {
        final event = events[index];
        return ListTile(
          title: Text(
            event.subject,
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
          ),
          subtitle: Text(
            '${event.startTime} - ${event.endTime}',
            style: TextStyle(color: context.appMutedText),
          ),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => EventScreen(eventId: event.id),
              ),
            );
          },
        );
      },
    );
  }
}
