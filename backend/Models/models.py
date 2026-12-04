"""SQLAlchemy setup and core database models for the backend."""

import os
from datetime import datetime, timezone

from flask import Flask
from flask_cors import CORS
from flask_jwt_extended import JWTManager
from flask_sqlalchemy import SQLAlchemy
from sqlalchemy import Column, Date, ForeignKey, Integer, String, Table, Time
from sqlalchemy.orm import DeclarativeBase

# ---------- FLASK AND SQLALCHEMY SETUP ---------
class Base(DeclarativeBase):
    pass

# Flask app and database configuration
app = Flask(__name__)
CORS(app)  # Enable CORS for all routes and origins
# Configure the database from the environment or default to local SQLite.
if "AZURE_POSTGRESQL_CONNECTIONSTRING" in os.environ:
    conn = os.environ["AZURE_POSTGRESQL_CONNECTIONSTRING"]
    values = dict(item.split("=", 1) for item in conn.split() if "=" in item)

    user = values.get("user")
    host = values.get("host")
    database = values.get("dbname")
    password = values.get("password")

    # Validate that all required values are present
    if not all([user, host, database, password]):
        raise RuntimeError(
            "Bad AZURE_POSTGRESQL_CONNECTIONSTRING "
            f"(missing keys): {values.keys()}"
        )

    db_uri = f"postgresql+psycopg2://{user}:{password}@{host}/{database}"
    debug_flag = False
else:  # Default to SQLite for local development
    db_path = os.path.join(os.path.dirname(__file__), "app.db")
    db_uri = f"sqlite:///{db_path}"
    debug_flag = True

app.config["SQLALCHEMY_DATABASE_URI"] = db_uri
app.config["SQLALCHEMY_TRACK_MODIFICATIONS"] = False

# Use our custom Base class for SQLAlchemy models
db = SQLAlchemy(app, model_class=Base)
# Initialize JWTManager for handling JSON Web Tokens
jwt = JWTManager(app)


# ---------- DATABASE MODELS ---------
class JWTBlocklist(db.Model):
    """Model for storing revoked JWT tokens (for logout functionality)."""
    id = Column(Integer, primary_key=True)
    jti = Column(String(36), nullable=False, unique=True)

@jwt.token_in_blocklist_loader
def check_if_token_is_revoked(jwt_header, jwt_payload):
    """Check whether the JWT token has been stored in the blocklist."""
    jti = jwt_payload["jti"]
    token = db.session.query(JWTBlocklist.id).filter_by(jti=jti).scalar()
    return token is not None

# Association table for tracking which users have read which messages
message_read = Table(
    "message_read",
    Base.metadata,
    Column("user_id", Integer, ForeignKey("user.id"), primary_key=True),
    Column("message_id", Integer, ForeignKey("message.id"), primary_key=True),
)

# Association table for representing friendships between users
# (many-to-many self-referential)
friends_association = Table(
    "friends",
    Base.metadata,
    Column("user_id", Integer, ForeignKey("user.id"), primary_key=True),
    Column("friend_id", Integer, ForeignKey("user.id"), primary_key=True),
)

# Association table for tracking which users are participants in which events
# (many-to-many)
event_participants = Table(
    "event_participants",
    Base.metadata,
    Column("event_id", Integer, ForeignKey("event.id"), primary_key=True),
    Column("user_id", Integer, ForeignKey("user.id"), primary_key=True),
)

# Association table for tracking which users have liked which events
# (many-to-many)
event_likes = Table(
    "event_likes",
    Base.metadata,
    Column("user_id", Integer, ForeignKey("user.id"), primary_key=True),
    Column("event_id", Integer, ForeignKey("event.id"), primary_key=True),
)

# Association table for representing friend requests between users
# (many-to-many self-referential)
friend_requests = Table(
    "friend_requests",
    Base.metadata,
    Column("sender_id", Integer, ForeignKey("user.id"), primary_key=True),
    Column("receiver_id", Integer, ForeignKey("user.id"), primary_key=True),
)

# User model representing registered users in the system
class User(db.Model):
    """Model representing registered users in the system."""

    id = Column(Integer, primary_key=True)
    name = Column(String(50), unique=True, nullable=False)
    password = Column(String(255), nullable=False)
    email = Column(String(120), unique=True, nullable=False)

    # One-to-many relationship: a user can have many messages
    messages = db.relationship(
        "Message",
        backref="user",
        lazy=True,
        foreign_keys="Message.user_id",
    )
    bio = Column(String(500), nullable=True)
    profile_image_url = db.Column(db.String(500), nullable=True)

    # Many-to-many relationship: a user can participate in many events, and
    # an event can have many participants
    events = db.relationship(
        "Event",
        secondary=event_participants,
        back_populates="participants",
        lazy=True,
    )

    # Many-to-many relationship: a user can read many messages, and a message
    # can be read by many users
    read_messages = db.relationship(
        "Message",
        secondary=message_read,
        back_populates="read_by",
        lazy=True,
    )

    # Many-to-many self-referential relationship: a user can have many
    # friends, and a friend can have many users as friends
    friends = db.relationship(
        "User",
        secondary=friends_association,
        primaryjoin=id == friends_association.c.user_id,
        secondaryjoin=id == friends_association.c.friend_id,
        backref="friend_of",
        lazy=True,
    )

    # Many-to-many self-referential relationship for friend requests: a user
    # can send many friend requests, and a user can receive many friend
    # requests
    sent_friend_requests = db.relationship(
        "User",
        secondary=friend_requests,
        primaryjoin=id == friend_requests.c.sender_id,
        secondaryjoin=id == friend_requests.c.receiver_id,
        backref="received_friend_requests",
        lazy=True,
    )

    def to_dict(self):
        """Return a dictionary representation of the user,
        excluding sensitive information like the password."""
        return {
            "id": self.id,
            "name": self.name,
            "email": self.email,
            "profile_image_url": self.profile_image_url,
        }

# Model for representing messages sent between users
class Message(db.Model):
    """Model for representing messages sent between users."""

    id = Column(Integer, primary_key=True)
    subject = Column(String(100), nullable=True)
    content = Column(String(200), nullable=False)
    user_id = Column(Integer, ForeignKey("user.id"), nullable=False)
    recipient_id = Column(Integer, ForeignKey("user.id"), nullable=True)
    recipient = db.relationship("User", foreign_keys=[recipient_id], lazy=True)
    created_at = Column(String(32), nullable=False)

    # Many-to-many relationship: a message can be read by many users,
    # and a user can read many messages
    read_by = db.relationship(
        "User",
        secondary=message_read,
        back_populates="read_messages",
        lazy=True,
    )

    # Initialize a new Message instance with the given data, setting created_at
    # to the current time if not provided and allowing an optional recipient
    # for direct messages.
    def __init__(
        self,
        subject,
        content,
        user_id,
        recipient_id=None,
        created_at=None,
    ):
        self.subject = subject
        self.content = content
        self.user_id = user_id
        self.recipient_id = recipient_id
        self.created_at = created_at or datetime.now(timezone.utc).isoformat()

    def to_dict(self):
        """Return message data, including which users have read it."""
        return {
            "id": self.id,
            "subject": self.subject,
            "content": self.content,
            "user_id": self.user_id,
            "recipient_id": self.recipient_id,
            "created_at": self.created_at,
            "read_by": [user.id for user in self.read_by],
        }

# Model for events created by users with participants, likes, and comments.
class Event(db.Model):
    """Represent an event with participants, likes, and comments."""
    id = Column(Integer, primary_key=True)
    subject = Column(String(200), nullable=False)
    description = Column(String(500), nullable=False)
    creator_id = Column(Integer, ForeignKey("user.id"), nullable=False)
    creator = db.relationship("User", foreign_keys=[creator_id], lazy=True)
    date = Column(Date, nullable=False)
    time_start = Column(Time, nullable=False)
    time_end = Column(Time, nullable=False)
    location = Column(String(200), nullable=True)

    # Many-to-many relationship: an event can have many participants,
    # and a user can participate in many events
    participants = db.relationship(
        "User",
        secondary=event_participants,
        back_populates="events",
        lazy=True,
    )

    # Many-to-many relationship: an event can be liked by many users,
    # and a user can like many events
    likes = db.relationship(
        "User", secondary=event_likes, backref="liked_events", lazy=True
    )

    # One-to-many relationship: an event can have many comments, but a
    # comment belongs to one event
    comments = db.relationship("Comment", backref="event", lazy=True)

    def __init__(self, creator_id, event, participants=None):
        """Initialize a new Event instance with the given data,
        converting date and time strings to appropriate types."""
        self.subject = event.subject
        self.description = event.content
        self.creator_id = creator_id
        self.time_start = datetime.strptime(
            str(event.time_start), "%H:%M"
        ).time()
        self.time_end = datetime.strptime(str(event.time_end), "%H:%M").time()
        self.date = datetime.strptime(event.date, "%Y-%m-%d").date()
        self.location = event.location
        if participants:
            self.participants = participants

    def to_dict(self):
        """Return a dictionary representation of the event, including
        participant IDs, likes, and comments."""
        participant_ids = [u.id for u in self.participants]
        # Lägg till creator om den inte redan är med
        if self.creator_id not in participant_ids:
            participant_ids = [self.creator_id] + participant_ids

        return {
            "id": self.id,
            "subject": self.subject,
            "description": self.description,
            # Format date and time for JSON serialization
            "date": self.date.strftime("%Y-%m-%d") if self.date else None,
            "time_start": self.time_start.strftime("%H:%M")
            if self.time_start  # Check if time_start is not None
            else None,
            "time_end": self.time_end.strftime("%H:%M")
            if self.time_end  # Check if time_end is not None
            else None,
            "location": self.location,
            "creator_id": self.creator_id,
            "creator": self.creator.to_dict() if self.creator else None,
            "participant_ids": participant_ids,
            # Include list of user IDs who liked the event
            "likes": [u.id for u in self.likes],
            # Include list of comments as dictionaries
            "comments": [c.to_dict() for c in self.comments],
        }


class Comment(db.Model):
    """Model for representing comments made by users on events."""
    id = Column(Integer, primary_key=True)
    content = Column(String(500), nullable=False)
    user_id = Column(Integer, ForeignKey("user.id"), nullable=False)
    event_id = Column(Integer, ForeignKey("event.id"), nullable=False)
    created_at = Column(String(32), nullable=False)

    def __init__(self, content, user_id, event_id, created_at=None):
        """Initialize a new Comment instance with the given data,
        setting created_at to the current time if not provided."""
        self.content = content
        self.user_id = user_id
        self.event_id = event_id
        # Set created_at to the current time in ISO format if not provided
        self.created_at = created_at or datetime.now(timezone.utc).isoformat()

    def to_dict(self):
        """Return a dictionary representation of the comment."""
        return {
            "id": self.id,
            "content": self.content,
            "user_id": self.user_id,
            "event_id": self.event_id,
            "created_at": self.created_at,
        }
