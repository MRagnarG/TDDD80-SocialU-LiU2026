"""Small date value object used by calendar-related helpers."""

import calendar
from calendar import Month

import Models.EventActivity as EventActivity


def validate(year: int, month: int, day: int):
    """Validates the given year, month, and day values. Raises a ValueError
    if any of the values are out of their valid ranges."""
    if not calendar.__validate_month(month):
        raise ValueError(
            f"Invalid month: {month}. Month must be between 1 and 12."
        )
    if not (1 <= day <= calendar.monthrange(year, month)[1]):
        raise ValueError(
            f"Invalid day: {day}. Day must be between 1 and"
            + f"{calendar.monthrange(year, month)[1]} for month {month}."
        )


class SimpleDate:
    """A simple date class that represents a specific date with
    year, month, and day attributes."""

    def __init__(self, year: int, month: Month, day: int):
        validate(
            year, month.value, day
        )  # Validate the input values before assigning them to the attributes
        self.year = year
        self.month = month
        self.day = day
        self.activities = []

    def __str__(self):
        """Returns a string representation of the SimpleDate instance
        in the format YYYY-MM-DD."""
        return f"{self.year:04d}-{self.month.value:02d}-{self.day:02d}"

    def __eq__(self, other):
        """Checks if two SimpleDate instances are equal based on their,
        year, month, and day attributes."""
        if isinstance(other, SimpleDate):
            return (
                self.year == other.year
                and self.month == other.month
                and self.day == other.day
            )
        return NotImplemented

    def add_activity(self, activity: EventActivity):
        """Adds an activity to the SimpleDate instance if it does not overlap
        with any existing activities. If the activity overlaps with an existing
        activity, a message is printed and the activity is not added."""
        if not self.activities:
            self.activities.append(activity)
            print("Activity added successfully.")
            return

        timespan1 = activity.__getattribute__("timespan")
        for actv in self.activities:
            timespan2 = actv.__getattribute__("timespan")
            if timespan2.overlaps_with(timespan1):
                print(
                    "This activity overlaps with "
                    + actv.__getattribute__("subject")
                    + ", please choose another time span."
                )
                return

        self.activities.append(activity)
        print("Activity added successfully.")
        return

    def which_weekday(self):
        """Returns the weekday of the SimpleDate instance as a string."""
        date = calendar.weekday(self.year, self.month.value, self.day)
        return calendar.day_name[date]
