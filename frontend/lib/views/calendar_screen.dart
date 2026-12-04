// Calendar view for browsing events by month and selected day.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:socialu/providers/auth_provider.dart';
import 'package:socialu/providers/event_provider.dart';
import 'package:socialu/widgets/calendar_grid.dart';
import 'package:socialu/widgets/calendar_event_list.dart';
import 'package:socialu/widgets/calendar_month_header.dart';

/// Lets the user browse events by month and select a day's event list.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => CalendarScreenState();
}

/// Owns visible-month selection while [EventProvider] supplies event data.
class CalendarScreenState extends State<CalendarScreen> {
  DateTime selectedMonth = DateTime.now();
  DateTime? selectedDay;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      if (auth.isLoggedIn) {
        _fetchCalendar();
      }
    });
  }

  /// Retrieves events for the currently displayed month.
  Future<void> _fetchCalendar() async {
    await context.read<EventProvider>().fetchEventsForMonth(
      selectedMonth.year,
      selectedMonth.month,
    );
  }

  /// Moves the calendar by [offset] months and clears the previous day choice.
  void _changeMonth(int offset) {
    setState(() {
      selectedMonth = DateTime(
        selectedMonth.year,
        selectedMonth.month + offset,
      );
      selectedDay = null;
    });
    _fetchCalendar();
  }

  /// Selects a date whose matching events are rendered beside or below the grid.
  void _onDaySelected(DateTime day) {
    setState(() => selectedDay = day);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<EventProvider>(
      builder: (context, eventProvider, _) {
        // Determine if the device is in landscape orientation to adjust the layout accordingly.
        final isLandscape =
            MediaQuery.of(context).orientation == Orientation.landscape;

        final calendarPanel = Column(
          children: [
            MonthHeader(
              month: selectedMonth,
              onPrev: () => _changeMonth(-1),
              onNext: () => _changeMonth(1),
            ),
            const SizedBox(height: 16),
            CalendarGrid(
              month: selectedMonth,
              eventsByDay: eventProvider.eventsByDay,
              onDaySelected: _onDaySelected,
              selectedDay: selectedDay,
            ),
          ],
        );

        final eventPanel = EventList(
          day: selectedDay,
          eventsByDay: eventProvider.eventsByDay,
        );

        // Landscape places the event list beside the calendar; portrait stacks it.
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: eventProvider.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      // Adjust the layout based on orientation: side-by-side in landscape, stacked in portrait.
                      : isLandscape
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 6,
                              child: SingleChildScrollView(
                                child: calendarPanel,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              flex: 5,
                              child: Container(
                                height: double.infinity,
                                alignment: Alignment.topCenter,
                                child: eventPanel,
                              ),
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            calendarPanel,
                            const SizedBox(height: 16),
                            Expanded(child: eventPanel),
                          ],
                        ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
