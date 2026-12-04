"""Small time value object used for event start and end times."""

def validate_time(hour, minute):
    """Validates the given hour and minute values. Raises a ValueError
    if any of the values are out of their valid ranges."""

    if not (0 <= hour <= 23):
        raise ValueError(
            f"Invalid hour: {hour}. Hour must be between 0 and 23."
        )
    if not (0 <= minute <= 59):
        raise ValueError(
            f"Invalid minute: {minute}. Minute must be between 0 and 59."
        )


class TimePoint:
    """Represents a specific point in time with hour and
    minute attributes."""

    def __init__(self, hour, minute):
        validate_time(
            hour, minute
        )  # Validate the input values before assigning them to the attributes
        self.hour = hour
        self.minute = minute

    def __str__(self):
        """Returns a string representation of the TimePoint instance
        in the format HH:MM."""

        return f"{self.hour:02d}:{self.minute:02d}"

    def __getattribute__(self, name):
        if name in ["hour", "minute"]:
            value = super().__getattribute__(name)
            return int(value)  # ← was f"{value}"
        else:
            return super().__getattribute__(name)

    def __eq__(self, other):
        """Checks if two TimePoint instances are equal based
        on their hour and minute attributes."""

        if isinstance(other, TimePoint):
            return self.hour == other.hour and self.minute == other.minute
        return NotImplemented

    def __precedes__(self, other):
        """Checks if this TimePoint instance precedes another TimePoint
        instance based on their hour and minute attributes."""

        if isinstance(other, TimePoint):
            return (self.hour, self.minute) < (other.hour, other.minute)
        return NotImplemented
