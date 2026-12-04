"""Event activity enum used to classify event subjects."""

from Models.TimeSpan import TimeSpan


class EventActivity:
    """Represents an event performed by a user,
    including the subject, content, and timespan of the event."""

    def __init__(
        self,
        subject: str,
        content: str,
        timespan: TimeSpan,
        date=None,
        location=None,
    ):
        self.subject = subject
        self.content = content
        self.timespan = timespan
        self.date = date
        self.location = location
        self.time_start = timespan.start_time
        self.time_end = timespan.end_time

    def __str__(self):
        """Returns a string representation of the Event instance,
        including the subject, content, and timespan."""
        return (
            f"Event for user : {self.subject} -"
            + f" {self.content} ({self.timespan.__str__()})"
        )

    def __eq__(self, other):
        """Checks if two Event instances are equal based on
        their subject, content, and timespan."""

        if isinstance(other, EventActivity):
            return (
                self.subject == other.subject
                and self.content == other.content
                and self.timespan == other.timespan
            )
        return NotImplemented

    def __getattribute__(self, attribute):
        """Customizes the string representation of
        certain attributes when accessed."""

        if attribute == "timespan":
            value = super().__getattribute__(attribute)
            return str(value)
        else:
            return super().__getattribute__(attribute)
