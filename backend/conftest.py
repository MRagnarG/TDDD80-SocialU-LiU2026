"""Pytest fixtures that isolate backend database state between tests."""

import os

import pytest

from app import app as flask_app
from app import bcrypt, db
from Models.models import Message, User

url = ""  # No prefix needed since routes don't have /api/v1/


@pytest.fixture
def app(tmp_path):
    """Configure an isolated application and database for one test."""
    # Redirect uploads and database writes away from development resources.
    original_upload_folder = flask_app.config["UPLOAD_FOLDER"]
    flask_app.config["TESTING"] = True
    flask_app.config["SQLALCHEMY_DATABASE_URI"] = "sqlite:///:memory:"
    flask_app.config["UPLOAD_FOLDER"] = str(tmp_path / "profile_pictures")
    os.makedirs(flask_app.config["UPLOAD_FOLDER"], exist_ok=True)

    with flask_app.app_context():
        # Build clean tables for the test, then remove them after it finishes.
        db.create_all()
        yield flask_app
        db.session.remove()
        db.drop_all()
        flask_app.config["UPLOAD_FOLDER"] = original_upload_folder


# ----------- FIXTURES -----------------
@pytest.fixture()
def client(app):
    """Return a test client bound to the isolated Flask application."""
    return app.test_client()


@pytest.fixture
def username():
    return "testuser"


@pytest.fixture
def username1():
    return "testuser1"


@pytest.fixture
def username2():
    return "testuser2"


@pytest.fixture
def email():
    return "test@example.com"


@pytest.fixture
def email1():
    return "test1@example.com"


@pytest.fixture
def email2():
    return "test2@example.com"


@pytest.fixture
def password():
    return "password123"


def _create_user(app, name, email):
    """Create a password-protected user and return its database ID."""
    with app.app_context():
        hashed = bcrypt.generate_password_hash("password123").decode("utf-8")
        user = User(name=name, password=hashed, email=email)
        db.session.add(user)
        db.session.commit()
        return user.id


@pytest.fixture
def id(app):
    """Create a user and return their ID"""
    return _create_user(app, "fixture_user", "fixture@example.com")


@pytest.fixture
def user_id(app):
    """Create a user and return their ID for message tests"""
    return _create_user(app, "msg_user", "msguser@example.com")


@pytest.fixture
def subject():
    return "Test Subject"


@pytest.fixture
def content():
    return "Test Content"


@pytest.fixture
def recipient_id(app):
    """Create a second user that can send or receive messages."""
    return _create_user(app, "recipient_user", "recipient@example.com")


@pytest.fixture
def message_id(app, user_id, recipient_id):
    """Create an incoming message for the authenticated user."""
    with app.app_context():
        message = Message(
            subject="Test Subject",
            content="Test Content",
            user_id=recipient_id,
            recipient_id=user_id,
        )
        db.session.add(message)
        db.session.commit()
        return message.id


@pytest.fixture
def create_event_data():
    """Return a valid event request payload without initial participants."""
    return {
        "subject": "Test Event",
        "description": "This is a test event.",
        "date": "2024-12-25",
        "time_start": "10:00",
        "time_end": "11:00",
        "location": "Test location",
        "participants": [],
    }


@pytest.fixture
def create_event_data_with_participants(user_id1, user_id2):
    """Return a valid event request payload containing participants."""
    return {
        "subject": "Test Event with Participants",
        "description": "This is a test event with participants.",
        "date": "2024-12-25",
        "time_start": "10:00",
        "time_end": "11:00",
        "location": "Test location",
        "participants": [user_id1, user_id2],
    }


@pytest.fixture
def access_token(client, app, user_id):
    """Login as the user created by user_id fixture and return access token"""
    # Retrieve the generated username before sending login credentials.
    with app.app_context():
        user = db.session.get(User, user_id)
        username = user.name

    # Authenticate the fixture user to provide a usable JWT to route tests.
    response = client.post(
        "/user/login",
        json={"username": username, "password": "password123"},
    )
    return response.get_json()["access_token"]


@pytest.fixture
def user_id1(app):
    """Create the first participant account and return its ID."""
    return _create_user(app, "participant1", "p1@example.com")


@pytest.fixture
def user_id2(app):
    """Create the second participant account and return its ID."""
    return _create_user(app, "participant2", "p2@example.com")


@pytest.fixture
def participant_access_token(client, app, user_id1):
    """Login as a participant in order to exercise leave-event behavior."""
    # Use the participant identity created for event relationship tests.
    with app.app_context():
        username = db.session.get(User, user_id1).name

    # Return an authenticated token for participant-only route actions.
    response = client.post(
        "/user/login",
        json={"username": username, "password": "password123"},
    )
    return response.get_json()["access_token"]


def call(client, method, url, access_token=None, **kwargs):
    """Issue an HTTP request with an optional authorization token."""
    method = method.upper()

    # Add authorization header if token provided
    headers = kwargs.pop("headers", {})
    if access_token:
        headers["Authorization"] = f"Bearer {access_token}"

    # Dispatch only the request methods used by this test suite.
    if method == "GET":
        return client.get(url, headers=headers, **kwargs)
    elif method == "POST":
        return client.post(url, headers=headers, **kwargs)
    elif method == "DELETE":
        return client.delete(url, headers=headers, **kwargs)
    else:
        raise ValueError(f"Unsupported HTTP method: {method}")


def _text(response):
    """Decode an HTTP response body for string assertions."""
    return response.data.decode("utf-8")
