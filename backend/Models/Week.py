"""Week helper model used by calendar calculations."""

import datetime


def get_week_number(year: int, month: int, day: int):
    """Returns the ISO week number for the given year,
    month, and day."""

    date = datetime.date(year, month, day)
    return date.isocalendar()[1]


class Week:
    """Represents a specific week of a given year, identified by
    the week number and year."""

    def __init__(
        self,
        year: int,
        month: int = None,
        day: int = None,
        week_number: int = None,
    ):
        self.year = year
        self.week_number = (
            week_number
            if week_number is not None
            else get_week_number(year, month, day)
        )

    def __str__(self):
        """Returns a string representation of the Week instance,
        including the week number and year."""

        return f"Week {self.week_number} of {self.year}"

    def __eq__(self, other):
        """Checks if two Week instances are equal based
        on their year and week number."""

        if isinstance(other, Week):
            return (
                self.year == other.year
                and self.week_number == other.week_number
            )
        return NotImplemented

    def __getattribute__(self, name):
        """ "Customizes the string representation of certain attributes
        when accessed."""

        if name == "year":
            value = super().__getattribute__(name)
            return f"Year {value}"
        elif name == "week_number":
            value = super().__getattribute__(name)
            return f"Week {value}"
        else:
            return super().__getattribute__(name)

    def __precedes__(self, other):
        """Checks if this Week instance precedes another Week instance
        based on their year and week number."""

        if isinstance(other, Week):
            if self.year < other.year:
                return True
            elif self.year == other.year:
                return self.week_number < other.week_number
        return NotImplemented

    def week_range(self):
        """Calculates and returns the start and end dates of the week
        as datetime.date objects."""

        # Calculate the date of the first day of the year and the
        # first day of the first week
        first_day_of_year = datetime.date(self.year, 1, 1)
        first_week_start = first_day_of_year - datetime.timedelta(
            days=first_day_of_year.weekday()
        )

        # Calculate the start and end dates of the specified week
        week_start = first_week_start + datetime.timedelta(
            weeks=self.week_number - 1
        )
        week_end = week_start + datetime.timedelta(days=6)

        return week_start, week_end

    def weekdays(self):
        """Returns a list of datetime.date objects representing the
        weekdays of the week."""

        week_start, _ = self.week_range()
        return [week_start + datetime.timedelta(days=i) for i in range(7)]

    def get_weekend_days(self):
        """Returns a list of datetime.date objects representing the
        weekend days of the week."""
        week_start, _ = self.week_range()
        return [week_start + datetime.timedelta(days=i) for i in range(5, 7)]

    def get_week_simple_dates(self):
        """Returns a list of SimpleDate objects representing the
        weekdays of the week."""
        from Models.SimpleDate import SimpleDate

        week_start, _ = self.week_range()
        return [
            SimpleDate(week_start.year, week_start.month, week_start.day + i)
            for i in range(7)
        ]
