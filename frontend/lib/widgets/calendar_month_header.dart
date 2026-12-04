// Reusable calendar header for changing the visible month.
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// A widget that displays the month and year at the top of the calendar,
///  along with buttons to navigate to the previous and next months.
class MonthHeader extends StatelessWidget {
  final DateTime month;
  // Callbacks for when the previous and next buttons are pressed.
  final VoidCallback onPrev;
  final VoidCallback onNext;

  const MonthHeader({
    super.key,
    required this.month,
    required this.onPrev,
    required this.onNext,
  });

  // The build method creates a Row with three children: an IconButton for the previous month,
  // a Text widget displaying the current month and year, and an IconButton for the next month.
  // The IconButtons call the onPrev and onNext callbacks when pressed, allowing the parent
  // widget to update the displayed month accordingly.

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(icon: Icon(Icons.arrow_left_rounded), onPressed: onPrev),
        Text(
          DateFormat('MMMM yyyy').format(month),
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        IconButton(icon: Icon(Icons.arrow_right_rounded), onPressed: onNext),
      ],
    );
  }
}
