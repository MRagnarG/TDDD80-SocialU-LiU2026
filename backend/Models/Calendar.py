"""Calendar helper model for grouping weeks and days."""

import calendar

from Models.Week import Week, get_week_number


class Calendar(calendar.Calendar):
    """ "A calendar class that provides methods to get the days and
    weeks of a month."""

    def __init__(self, firstweekday=0):
        super().__init__(firstweekday)

    def month_days(self, year: int, month: int):
        """Returns a list of weeks in the specified month,
        where each week is a list of day numbers. Days outside
        the month are represented by zeros."""
        return self.monthdayscalendar(year, month)

    def month_weeks(self, year: int, month: int):
        """Returns a list of Week objects for the specified month."""
        month_days = self.month_days(year, month)
        weeks = []
        for week in month_days:
            # Find the first real day in order to determine the week number.
            first_day = next((day for day in week if day != 0), None)
            if first_day is not None:
                week_number = get_week_number(year, month, first_day)
                weeks.append(Week(year, week_number=week_number))
        return weeks

    def month_range(self, year: int, month: int):
        """Returns a tuple containing the weekday of the first day of
        the month and the number of days in the month."""
        return calendar.monthrange(year, month)

    def get_today(self):
        """Returns a SimpleDate object representing today's date."""
        from Models.SimpleDate import SimpleDate

        today = calendar.datetime.date.today()
        return SimpleDate(today.year, today.month, today.day)

    def get_this_weekdays(self):
        """Returns a list of SimpleDate objects representing the
        weekdays of the current week."""

        today = calendar.datetime.date.today()
        current_week = Week(
            today.year,
            week_number=get_week_number(
                today.year, today.month, today.day
            ),
        )
        return current_week.get_week_simple_dates()
