"""Validation helpers shared by backend request handlers and tests."""

from flask import jsonify


def check_user(user, user_id):
    """Checks if a user exists and returns a 404 error response if not."""
    if user is None:
        return jsonify({"error": f"User with id {user_id} not found."}), 404


def check_message(message, message_id):
    """Checks if a message exists and returns a 404 error response if not."""
    if message is None:
        return jsonify(
            {"error": f"Message with id {message_id} not found."}
        ), 404


def check_event(event):
    """Return a 404 error response when an event does not exist."""
    if event is None:
        return jsonify({"error": "Event not found."}), 404


def user_can_view_event(event, user):
    """Check whether a user is allowed to view an event."""
    return (
        event.creator_id == user.id
        or user in event.participants
        or user in event.creator.friends
    )


def check_email(email):
    """Checks if an email is valid and returns a 400 error response if not."""
    # Reject missing separators or separators at either edge of the address.
    if (
        "@" not in email
        or "." not in email
        or email.count("@") != 1
        or email.startswith("@")
        or email.endswith("@")
        or email.startswith(".")
        or email.endswith(".")
    ):
        return jsonify({"error": "Invalid email address."}), 400
