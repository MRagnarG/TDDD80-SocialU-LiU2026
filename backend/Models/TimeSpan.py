"""Time range helper used by event scheduling logic."""

from Models.TimePoint import TimePoint


def calculate_duration(start_time: TimePoint, end_time: TimePoint):
    """Calculates the duration between two TimePoint instances and
    returns it as a string in the format HH:MM."""

    # If the end time is the same as the start time,
    # return "00:00" to indicate a duration of zero.
    if end_time.__eq__(start_time):
        return "00:00"

    # Convert the start and end times to total minutes for easier calculation.
    start_minutes = start_time.hour * 60 + start_time.minute
    end_minutes = end_time.hour * 60 + end_time.minute
    duration_minutes = end_minutes - start_minutes

    # Convert the duration from minutes back to hours and minutes.
    hours = duration_minutes // 60
    minutes = duration_minutes % 60

    return f"{hours:02d}:{minutes:02d}"


class TimeSpan:
    """Represents a span of time between a start and end TimePoint,
    and provides methods to calculate the duration and check for overlaps
    with other TimeSpan instances."""

    def __init__(self, start_time: TimePoint, end_time: TimePoint):
        # Validate that the end time is after the start time to ensure
        # a valid TimeSpan.
        if end_time.__precedes__(start_time) or start_time == end_time:
            raise ValueError("End time must be after start time.")

        self.start_time = start_time
        self.end_time = end_time

    def duration(self):
        """Calculates and returns the duration of the TimeSpan as
        a string in the format HH:MM."""

        return calculate_duration(self.start_time, self.end_time)

    def __str__(self):
        return f"{self.start_time} - {self.end_time}"

    def __eq__(self, other):
        """Checks if two TimeSpan instances are equal based
        on their start and end times."""

        if isinstance(other, TimeSpan):
            return (
                self.start_time == other.start_time
                and self.end_time == other.end_time
            )
        return NotImplemented

    def __getattribute__(self, name):
        """Customizes the string representation of
        certain attributes when accessed."""

        if name in ["start_time", "end_time"]:
            value = super().__getattribute__(name)
            return value
        else:
            return super().__getattribute__(name)

    def overlaps_with(self, other):
        """Checks if this TimeSpan instance overlaps with another
        TimeSpan instance based on their start and end times."""

        if isinstance(other, TimeSpan):
            return not (
                self.end_time.__precedes__(other.start_time)
                or other.end_time.__precedes__(self.start_time)
            )
        return NotImplemented
