"""Flask API entrypoint for authentication, users, messages, events, and
media."""

import os
import time
from datetime import datetime, timedelta

from flask import jsonify, request, send_from_directory
from flask_bcrypt import Bcrypt
from flask_jwt_extended import (
    create_access_token,
    current_user,
    get_jwt,
    jwt_required,
)
from Models.EventActivity import EventActivity
from Models.models import (
    Comment,
    Event,
    JWTBlocklist,
    Message,
    User,
    app,
    db,
    jwt,
)
from Models.TimePoint import TimePoint
from Models.TimeSpan import TimeSpan as TimeSpanClass
from tools import (
    check_email,
    check_event,
    check_message,
    check_user,
    user_can_view_event,
)
from werkzeug.utils import secure_filename

# ---------- CONFIGURATION ---------
# Load JWT secret key from environment variable or .env.local file,
# with validation
BASE_DIR = os.path.abspath(os.path.dirname(__file__))
LOCAL_ENV_FILE = os.path.join(BASE_DIR, ".env.local")


def load_local_env_file(path):
    """Load local key=value overrides without requiring python-dotenv."""
    if not os.path.exists(path):
        return

    # utf-8-sig handles Windows-created files that may include a UTF-8 BOM.
    with open(path, "r", encoding="utf-8-sig") as env_file:
        for line in env_file:
            stripped = line.strip()

            if not stripped or stripped.startswith("#") or "=" not in stripped:
                continue

            key, value = stripped.split("=", 1)

            # Real environment variables still win over local defaults.
            os.environ.setdefault(
                key.strip(), value.strip().strip('"').strip("'")
            )


# Local development reads JWT_SECRET_KEY from .env.local, which is git-ignored.
load_local_env_file(LOCAL_ENV_FILE)

jwt_secret_key = os.environ.get("JWT_SECRET_KEY")

if not jwt_secret_key:
    raise RuntimeError(
        "JWT_SECRET_KEY must be set in the environment or .env.local!"
    )

if len(jwt_secret_key) < 32:
    raise RuntimeError("JWT_SECRET_KEY must be at least 32 characters long!")

app.config["JWT_SECRET_KEY"] = jwt_secret_key
app.config["JWT_ACCESS_TOKEN_EXPIRES"] = timedelta(minutes=30)
bcrypt = Bcrypt(app)

UPLOAD_FOLDER = os.path.join(BASE_DIR, "uploads", "profile_pictures")
ALLOWED_EXTENSIONS = {"png", "jpg", "jpeg", "webp"}

os.makedirs(UPLOAD_FOLDER, exist_ok=True)

app.config["UPLOAD_FOLDER"] = UPLOAD_FOLDER


def allowed_file(filename):
    """Return whether an uploaded profile picture uses an accepted
    extension."""
    return (
        "." in filename
        and filename.rsplit(".", 1)[1].lower() in ALLOWED_EXTENSIONS
    )


@jwt.user_lookup_loader
def user_lookup_callback(_jwt_header, jwt_data):
    """Resolve the authenticated user from the username stored in the JWT."""
    identity = jwt_data["sub"]  # This is the username
    return User.query.filter_by(name=identity).first()


# ---------- DATABASE SETUP ---------


@app.route("/", methods=["GET"])
def home():
    """Return a small availability message for the API root."""
    return jsonify({"message": "Welcome to the Message API!"}), 200


def _ensure_message_schema():
    """Add direct-message columns when starting with an older local
    database."""
    inspector = db.inspect(db.engine)
    columns = {column["name"] for column in inspector.get_columns("message")}

    # Existing development databases predate recipients and timestamps.
    with db.engine.begin() as connection:
        if "recipient_id" not in columns:
            connection.exec_driver_sql(
                "ALTER TABLE message ADD COLUMN recipient_id INTEGER"
            )
        if "created_at" not in columns:
            connection.exec_driver_sql(
                "ALTER TABLE message ADD COLUMN created_at VARCHAR(32)"
            )
            connection.exec_driver_sql(
                "UPDATE message SET created_at = CURRENT_TIMESTAMP "
                "WHERE created_at IS NULL OR created_at = ''"
            )


def _get_authenticated_user():
    """Load the authenticated user account from the database."""
    return db.session.get(User, current_user.id)


def _get_friend_request_users(other_user_id):
    """Load the current user and the other user in a friend request."""
    return (
        _get_authenticated_user(),
        db.session.get(User, other_user_id),
    )


# ---------- USER ENDPOINTS ---------
@app.route("/user/register", methods=["POST"])
def register_user():
    """Register a user after validating required data and uniqueness."""
    data = request.get_json()
    if (
        not data
        or "username" not in data
        or "password" not in data
        or "email" not in data
    ):
        return {"error": "Missing username, password or email."}, 400

    # Validera att email inte är tom
    if not data["email"] or data["email"].strip() == "":
        return {"error": "Email cannot be empty."}, 400

    # Validera att email är i korrekt format
    email_check = check_email(data["email"])
    if email_check:
        return email_check

    # Kolla om användarnamn redan finns
    existing_user = User.query.filter_by(name=data["username"]).first()
    if existing_user:
        return {"error": "Username already exists."}, 400

    # Kolla om email redan finns
    existing_email = User.query.filter_by(email=data["email"]).first()
    if existing_email:
        return {"error": "Email already in use."}, 400

    # Hash the password before storing it in the database for security
    hashed_pass = bcrypt.generate_password_hash(data["password"]).decode(
        "utf-8"
    )

    # Create the user with the hashed password and store it in the database
    user = User(
        name=data["username"], password=hashed_pass, email=data["email"]
    )

    db.session.add(user)
    db.session.commit()

    return jsonify(
        {
            "message": f"User {user.name} registered successfully.",
            "user_id": user.id,
        }
    ), 201


@app.route("/user/login", methods=["POST"])
def user_login():
    """Authenticate a user and issue a short-lived access token."""
    data = request.get_json()
    if not data or "username" not in data or "password" not in data:
        return {"error": "Missing username or password."}, 400

    user_name = data["username"]
    password = data["password"]

    # Verify the submitted password against the hash stored for the username.
    user = User.query.filter_by(name=user_name).first()
    if user is None or not bcrypt.check_password_hash(user.password, password):
        return {"error": "Invalid username or password."}, 401
    else:
        # Issue a token only after the user's credentials are accepted.
        access_token = create_access_token(identity=user_name)
        return jsonify(
            {
                "message": f"User {user_name} logged in successfully.",
                "access_token": access_token,
            }
        ), 200


@app.route("/user/logout", methods=["POST"])
@jwt_required()
def logout():
    """Log out the current user by revoking the presented JWT."""
    jti = get_jwt()["jti"]

    revoked_token = JWTBlocklist(jti=jti)
    db.session.add(revoked_token)
    db.session.commit()

    return {"message": "Logged out successfully"}, 200


@app.route("/users/<user_id>", methods=["GET"])
@jwt_required()
def get_user(user_id):
    """Return the public profile data for a user by ID."""
    user = db.session.get(User, user_id)

    resp = check_user(user=user, user_id=user_id)
    if resp:
        return resp

    user_data = user.to_dict()
    return jsonify(user_data), 200


@app.route("/user", methods=["GET"])
@jwt_required()
def get_current_user():
    """Return profile data for the authenticated user."""
    user = _get_authenticated_user()
    if not user:
        return jsonify({"error": "User not found."}), 404

    return jsonify(user.to_dict()), 200


@app.route("/user/friends", methods=["GET"])
@jwt_required()
def get_user_friends():
    """Return the authenticated user's accepted friends."""
    user = _get_authenticated_user()
    if not user:
        return jsonify({"error": "User not found."}), 404

    friends = user.friends
    friends_data = [friend.to_dict() for friend in friends]
    return jsonify({"friends": friends_data}), 200


@app.route("/users", methods=["GET"])
@jwt_required()
def get_all_users():
    """Return all registered users visible to an authenticated client."""
    users = User.query.all()
    users_data = [user.to_dict() for user in users]
    return jsonify({"users": users_data}), 200


@app.route("/users/<int:user_id>", methods=["DELETE"])
@jwt_required()
def user_remove(user_id):
    """Delete a user account identified by ID."""
    user = db.session.get(User, int(user_id))

    # Confirm the requested user exists before attempting deletion.
    resp = check_user(user=user, user_id=user_id)
    if resp:
        return resp

    # Commit the account removal once validation has succeeded.
    db.session.delete(user)
    db.session.commit()

    return jsonify({"message": f"User {user.name} deleted."}), 200


@app.route("/users/<int:receiver_id>/friend-request", methods=["POST"])
@jwt_required()
def send_friend_request(receiver_id):
    """Create a pending friend request from the current user."""
    current_user_id = current_user.id

    # A friend relationship requires two different user accounts.
    if current_user_id == receiver_id:
        return jsonify({"error": "You cannot send a request to yourself"}), 400

    # Load both endpoints of the requested friendship before checking state.
    sender, receiver = _get_friend_request_users(receiver_id)

    if sender is None or receiver is None:
        return jsonify({"error": "User not found"}), 404

    # Do not duplicate accepted, pending, or reciprocal requests.
    if receiver in sender.friends:
        return jsonify({"error": "You are already friends"}), 400

    if receiver in sender.sent_friend_requests:
        return jsonify({"error": "Friend request already sent"}), 400

    if sender in receiver.sent_friend_requests:
        return jsonify({"error": "This user already sent you a request"}), 400

    # Store the request until the receiver accepts or declines it.
    sender.sent_friend_requests.append(receiver)
    db.session.commit()

    return jsonify({"message": "Friend request sent"}), 201


@app.route("/user/friend-requests", methods=["GET"])
@jwt_required()
def get_friend_requests():
    """List incoming and outgoing requests for the current user."""
    # Both request lists are relationships on the authenticated account.
    user = _get_authenticated_user()

    if user is None:
        return jsonify({"error": "User not found"}), 404

    return jsonify(
        {
            "incoming": [
                sender.to_dict() for sender in user.received_friend_requests
            ],
            "outgoing": [
                receiver.to_dict() for receiver in user.sent_friend_requests
            ],
        }
    ), 200


@app.route("/users/<int:sender_id>/friend-request/accept", methods=["POST"])
@jwt_required()
def accept_friend_request(sender_id):
    """Accept an incoming friend request and create the friendship."""
    # Load both users and require a pending request addressed to the receiver.
    receiver, sender = _get_friend_request_users(sender_id)

    if receiver is None or sender is None:
        return jsonify({"error": "User not found"}), 404

    if receiver not in sender.sent_friend_requests:
        return jsonify({"error": "Friend request not found"}), 404

    # Accepted friendships are represented in both directions.
    if sender not in receiver.friends:
        receiver.friends.append(sender)

    if receiver not in sender.friends:
        sender.friends.append(receiver)

    # The pending request is no longer needed after acceptance.
    sender.sent_friend_requests.remove(receiver)

    db.session.commit()

    return jsonify({"message": "Friend request accepted"}), 200


@app.route("/users/<int:sender_id>/friend-request/decline", methods=["POST"])
@jwt_required()
def decline_friend_request(sender_id):
    """Decline and remove an incoming friend request."""
    # Only an existing request directed to the current user can be declined.
    receiver, sender = _get_friend_request_users(sender_id)

    if receiver is None or sender is None:
        return jsonify({"error": "User not found"}), 404

    if receiver not in sender.sent_friend_requests:
        return jsonify({"error": "Friend request not found"}), 404

    # Remove the pending request without establishing a friendship.
    sender.sent_friend_requests.remove(receiver)

    db.session.commit()

    return jsonify({"message": "Friend request declined"}), 200


@app.route("/users/<int:friend_id>/friend", methods=["DELETE"])
@jwt_required()
def remove_friend(friend_id):
    """Remove an accepted friendship for both users."""
    user = current_user
    friend = db.session.get(User, friend_id)

    if friend is None:
        return jsonify({"error": "User not found"}), 404

    if friend not in user.friends and user not in friend.friends:
        return jsonify({"error": "You are not friends with this user"}), 400

    # Accepted friendships are stored in both users' friend lists, so removal
    # must clean both sides to keep future friend/event checks consistent.
    if friend in user.friends:
        user.friends.remove(friend)

    if user in friend.friends:
        friend.friends.remove(user)

    db.session.commit()

    return jsonify({"message": "Friend removed"}), 200


@app.route("/user/profile-picture", methods=["POST"])
@jwt_required()
def upload_profile_picture():
    """Store a validated profile image and update the current user's URL."""
    user = _get_authenticated_user()

    if not user:
        return jsonify({"error": "User not found."}), 404

    if "image" not in request.files:
        return jsonify({"error": "No image uploaded."}), 400

    file = request.files["image"]

    if file.filename == "":
        return jsonify({"error": "No selected file."}), 400

    # Validate the file extension to prevent storing unsupported or
    # potentially dangerous files on the server. This also helps ensure that
    # the profile_image_url points to a valid image.
    if not allowed_file(file.filename):
        return jsonify({"error": "Invalid file type."}), 400

    # Use a secure filename and include the user ID and a timestamp to avoid
    # collisions and ensure that the URL is unique for each upload.
    extension = secure_filename(file.filename).rsplit(".", 1)[1].lower()
    filename = f"user_{user.id}_{int(time.time())}.{extension}"
    filepath = os.path.join(app.config["UPLOAD_FOLDER"], filename)

    file.save(filepath)

    user.profile_image_url = f"/uploads/profile_pictures/{filename}"
    db.session.commit()

    return jsonify(
        {
            "message": "Profile picture uploaded.",
            "profile_image_url": user.profile_image_url,
            "user": user.to_dict(),
        }
    ), 200


@app.route("/uploads/profile_pictures/<filename>", methods=["GET"])
def get_profile_picture(filename):
    """Serve an uploaded profile picture by its stored filename."""
    return send_from_directory(app.config["UPLOAD_FOLDER"], filename)


# ---------- MESSAGE ENDPOINTS ---------


@app.route("/messages", methods=["POST"])
@jwt_required()
def create_message():
    """Send a direct message from the authenticated user to a recipient."""
    data = request.get_json()

    if not data or "recipient_id" not in data or "content" not in data:
        return jsonify({"error": "Missing recipient_id or content."}), 400

    # Normalize client-supplied text and load both users in the conversation.
    recipient_id = data["recipient_id"]
    content = str(data["content"]).strip()
    subject = str(data.get("subject", "")).strip()
    sender = _get_authenticated_user()
    recipient = db.session.get(User, recipient_id)

    # Validate both message endpoints before using their identifiers.
    sender_check = check_user(user=sender, user_id=current_user.id)
    if sender_check:
        return sender_check

    recipient_check = check_user(user=recipient, user_id=recipient_id)
    if recipient_check:
        return recipient_check

    # Direct messages must contain text and target another user.
    if sender.id == recipient.id:
        return jsonify({"error": "You cannot message yourself."}), 400

    if not content:
        return jsonify({"error": "Message content cannot be empty."}), 400

    # Store the message once all recipient and content checks pass.
    message = Message(
        subject=subject,
        content=content,
        user_id=sender.id,
        recipient_id=recipient.id,
    )
    db.session.add(message)
    db.session.commit()

    return jsonify(message.to_dict()), 201


@app.route("/messages/<int:message_id>", methods=["GET"])
@jwt_required()
def get_message(message_id):
    """Return one direct message when the current user belongs to it."""
    if message_id is None:
        return jsonify({"error": "Missing message ID."}), 400

    # Resolve the message before applying conversation access control.
    message = db.session.get(Message, message_id)

    resp_msg = check_message(message=message, message_id=message_id)
    if resp_msg:
        return resp_msg

    # Only its sender or recipient may retrieve a direct message.
    if current_user.id not in (message.user_id, message.recipient_id):
        return jsonify({"error": "Unauthorized."}), 401

    return jsonify(message.to_dict()), 200


@app.route("/messages", methods=["GET"])
@jwt_required()
def get_all_messages():
    """List all direct messages sent or received by the current user."""
    user_id = current_user.id
    # Only include direct conversations involving the authenticated user.
    messages = (
        Message.query.filter(
            Message.recipient_id.isnot(None),
            (Message.user_id == user_id) | (Message.recipient_id == user_id),
        )
        .order_by(Message.created_at.asc(), Message.id.asc())
        .all()
    )
    messages_data = [msg.to_dict() for msg in messages]

    return jsonify({"messages": messages_data}), 200


@app.route("/messages/user/<int:user_id>", methods=["GET"])
@jwt_required()
def get_messages_for_user(user_id):
    """List the conversation between the current user and another user."""
    # Validate the other conversation participant before querying messages.
    other_user = db.session.get(User, user_id)

    resp = check_user(user=other_user, user_id=user_id)
    if resp:
        return resp

    # Messages can have been sent in either direction in this conversation.
    current_user_id = current_user.id
    messages = (
        Message.query.filter(
            Message.recipient_id.isnot(None),
            (
                (Message.user_id == current_user_id)
                & (Message.recipient_id == user_id)
            )
            | (
                (Message.user_id == user_id)
                & (Message.recipient_id == current_user_id)
            ),
        )
        # Order messages chronologically and use the ID to break ties.
        .order_by(Message.created_at.asc(), Message.id.asc())
        .all()
    )
    # Serialize messages for the response after access checks pass.
    messages_data = [msg.to_dict() for msg in messages]

    return jsonify({"user": other_user.name, "messages": messages_data}), 200


@app.route("/messages/<int:message_id>/read", methods=["POST"])
@jwt_required()
def mark_message_as_read(message_id):
    """Record that the recipient has read a direct message."""
    user_id = current_user.id
    message = db.session.get(Message, message_id)
    user = _get_authenticated_user()

    # Verify that the resolved account is the identity authenticated by JWT.
    current_user_name = current_user.name
    if user is None or user.name != current_user_name:
        return jsonify(
            {"error": "Unauthorized: User ID does not match logged in user."}
        ), 401

    resp_msg = check_message(message=message, message_id=message_id)
    if resp_msg:
        return resp_msg

    resp = check_user(user=user, user_id=user_id)
    if resp:
        return resp

    # A read receipt may only be added by the message recipient once.
    if message.recipient_id != user.id:
        return jsonify(
            {"error": "Only the recipient can mark a message as read."}
        ), 401

    if user in message.read_by:
        return jsonify(
            {"message": f"User {user.name} has already read the message."}
        ), 400

    # Persist the new read receipt after all access checks pass.
    message.read_by.append(user)
    db.session.commit()

    return jsonify(
        {"message": f"Message {message.id} marked as read by user {user.id}."}
    ), 200


@app.route("/messages/unread", methods=["GET"])
@jwt_required()
def get_unread_messages_for_user():
    """List unread received messages for the authenticated user."""
    user_id = current_user.id
    user = _get_authenticated_user()

    resp = check_user(user=user, user_id=user_id)
    if resp:
        return resp

    # Select received messages without a read receipt from this user.
    unread_messages = (
        db.session.query(Message)
        .filter(Message.recipient_id.isnot(None))
        .filter(Message.recipient_id == user.id)
        .filter(~Message.read_by.any(User.id == user.id))
        .order_by(Message.created_at.asc(), Message.id.asc())
        .all()
    )

    # Keep unread results scoped to the identity authenticated by JWT.
    current_user_name = current_user.name
    if (
        user is None
        or user.name != current_user_name
        or user.id != current_user.id
    ):
        return jsonify(
            {"error": "Unauthorized: User ID does not match logged in user."}
        ), 401

    # Serialize the matching messages for the response payload.
    unread_data = [
        {
            **msg.to_dict(),
        }
        for msg in unread_messages
    ]

    return jsonify({"user": user.name, "unread_messages": unread_data}), 200


@app.route("/messages/<int:message_id>", methods=["DELETE"])
@jwt_required()
def message_remove(message_id):
    """Delete a message only when the current user is part of it."""
    message = db.session.get(Message, int(message_id))

    resp_msg = check_message(message=message, message_id=message_id)
    if resp_msg:
        return resp_msg

    # Only the sender or recipient may delete their direct message.
    if message is None or current_user.id not in (
        message.user_id,
        message.recipient_id,
    ):
        return jsonify(
            {"error": "Unauthorized: User ID does not match logged in user."}
        ), 401

    # Commit deletion only after the ownership check has passed.
    db.session.delete(message)
    db.session.commit()

    return jsonify({"message": f"Message {message.id} deleted."}), 200


# ---------- EVENT ENDPOINTS ---------


@app.route("/events", methods=["POST"])
@jwt_required()
def create_event():
    """Create an event unless it conflicts with another created event."""
    creator_id = current_user.id
    data = request.get_json()
    print("Received data:", data)
    if (
        not data
        or "subject" not in data
        or "time_start" not in data
        or "time_end" not in data
        or "date" not in data
        or "location" not in data
    ):
        return jsonify(
            {
                "error": (
                    "Missing subject, description, time_start, time_end "
                    "or location."
                )
            }
        ), 400

    # Parse the submitted date and reject values outside the expected format.
    try:
        datetime.strptime(data["date"], "%Y-%m-%d")
    except (TypeError, ValueError):
        return jsonify({"error": "Invalid date format. Use YYYY-MM-DD."}), 400

    # Convert start and end text into a timespan that enforces valid ordering.
    try:
        h_start, m_start = map(int, data["time_start"].split(":"))
        h_end, m_end = map(int, data["time_end"].split(":"))
        time_start_tp = TimePoint(h_start, m_start)
        time_end_tp = TimePoint(h_end, m_end)
        time_span = TimeSpanClass(time_start_tp, time_end_tp)
    except ValueError:
        return jsonify(
            {"error": "Event end time must be after start time."}
        ), 400

    # Extract optional event information after required data is validated.
    subject = data["subject"]
    description = data["description"] if "description" in data else ""
    date = data["date"]
    location = data["location"] if "location" in data else None

    # Resolve optional participant IDs into User model instances.
    participant_ids = data.get("participants")
    participants = None
    if participant_ids:
        participants = User.query.filter(User.id.in_(participant_ids)).all()

    # Check whether the creator already owns an overlapping event that day.
    existing_events = Event.query.filter_by(
        creator_id=creator_id,
        date=date,
    ).all()
    for existing_event in existing_events:  # ← renamed from 'event'
        existing_time_span = TimeSpanClass(
            TimePoint(
                existing_event.time_start.hour,
                existing_event.time_start.minute,
            ),
            TimePoint(
                existing_event.time_end.hour, existing_event.time_end.minute
            ),
        )
        if time_span.overlaps_with(existing_time_span):
            return jsonify(
                {
                    "error": (
                        "Event time overlaps with an existing event "
                        "created by the user."
                    )
                }
            ), 400

    # Build and persist the event after time and conflict validation succeeds.
    event = Event(
        creator_id=creator_id,
        event=EventActivity(
            subject=subject,
            content=description,
            timespan=TimeSpanClass(time_start_tp, time_end_tp),
            date=date,
            location=location,
        ),
        participants=participants,
    )

    db.session.add(event)
    db.session.commit()

    return jsonify(
        {
            "message": "Event created successfully.",
            "event_id": event.id,
            "event": event.to_dict(),
        }
    ), 201


@app.route("/events/<int:event_id>", methods=["GET"])
@jwt_required()
def get_event(event_id):
    """Return an event visible to the current user's social context."""
    if event_id is None or event_id <= 0:
        return jsonify({"error": "Invalid event ID."}), 400

    event = db.session.get(Event, event_id)

    resp_event = check_event(event)
    if resp_event:
        return resp_event

    # Visibility is limited to creators, participants, and creator friends.
    if not user_can_view_event(event, current_user):
        return jsonify(
            {
                "error": (
                    "Unauthorized: User is neither the creator nor a "
                    "participant nor friend with"
                    "the creator of the event."
                )
            }
        ), 401

    return jsonify(event.to_dict()), 200


@app.route("/events/<int:event_id>", methods=["DELETE"])
@jwt_required()
def delete_event(event_id):
    """Delete an event when requested by its creator."""
    if event_id is None or event_id <= 0:
        return jsonify({"error": "Invalid event ID."}), 400

    event = db.session.get(Event, event_id)

    resp_event = check_event(event)
    if resp_event:
        return resp_event

    # Only the creator owns the event and is permitted to delete it.
    current_user_id = current_user.id
    if event.creator_id != current_user_id:
        return jsonify(
            {
                "error": (
                    "Unauthorized: Only the creator of the event can "
                    "delete it."
                )
            }
        ), 401

    # Remove the event after the ownership check has succeeded.
    db.session.delete(event)
    db.session.commit()

    return jsonify({"message": f"Event {event_id} deleted."}), 200


@app.route("/events", methods=["GET"])
@jwt_required()
def get_user_events():
    """List events created by the current user."""
    user_id = current_user.id
    if user_id is None or user_id <= 0:
        return jsonify({"error": "Invalid user ID."}), 400

    # Confirm the authenticated account still exists before querying its data.
    if _get_authenticated_user() is None:
        return jsonify({"error": "User not found."}), 404

    # This route lists only events owned by the current user.
    events = Event.query.filter_by(creator_id=user_id).all()
    events_data = [event.to_dict() for event in events]

    return jsonify({"events": events_data}), 200


@app.route("/events/friends", methods=["GET"])
@jwt_required()
def get_friends_events():
    """List visible events in the current user's social event feed."""
    current_user_id = current_user.id
    if current_user_id is None or current_user_id <= 0:
        return jsonify({"error": "Invalid user ID."}), 400

    # Confirm the authenticated account still exists before building its feed.
    if _get_authenticated_user() is None:
        return jsonify({"error": "User not found."}), 404

    events = Event.query.all()
    events_data = []
    for event in events:
        # Retain the feed's scope while applying shared visibility rules.
        can_view_event = user_can_view_event(event, current_user)
        keeps_existing_friends_route_scope = (
            event.creator_id != current_user_id
            or current_user in event.participants
            or current_user in event.creator.friends
        )

        if can_view_event and keeps_existing_friends_route_scope:
            events_data.append(event.to_dict())

    return jsonify({"events": events_data}), 200


@app.route("/events/week/<int:year>/<int:week>", methods=["GET"])
@jwt_required()
def get_events_by_week(year, week):
    """Return visible events occurring in an ISO calendar week."""
    if year < 1 or week < 1 or week > 53:
        return jsonify({"error": "Invalid year or week number."}), 400

    # Validate the authenticated account before returning calendar data.
    current_user_id = current_user.id
    if current_user_id is None or current_user_id <= 0:
        return jsonify({"error": "Invalid user ID."}), 400

    if _get_authenticated_user() is None:
        return jsonify({"error": "User not found."}), 404

    # Filter visible events by ISO year and week number.
    events = Event.query.all()
    events_data = []
    for event in events:
        if not user_can_view_event(event, current_user):
            # Hide events outside the user's social visibility scope.
            continue

        event_date = event.date
        if (
            event_date.isocalendar()[0] == year
            and event_date.isocalendar()[1] == week
        ):
            events_data.append(event.to_dict())

    return jsonify({"events": events_data}), 200


@app.route("/events/<int:event_id>/participate", methods=["POST"])
@jwt_required()
def participate_in_event(event_id):
    """Add the current user as a participant in an existing event."""
    # Verify both the joining user and the target event exist.
    current_user_id = current_user.id
    if _get_authenticated_user() is None:
        return jsonify({"error": "User not found.", "joined": False}), 404

    event = db.session.get(Event, event_id)
    if not event:
        return jsonify({"error": "Event not found.", "joined": False}), 404

    # Creators and existing participants cannot join the same event again.
    if (
        current_user in event.participants
        or current_user_id == event.creator_id
    ):
        return jsonify(
            {
                "error": "User is already participating in the event.",
                "joined": False,
            }
        ), 400

    # Persist the new event participation after validation succeeds.
    event.participants.append(current_user)
    db.session.commit()

    return jsonify(
        {
            "message": (
                f"User {current_user_id} is now participating in the "
                f"event {event_id}."
            ),
            "joined": True,
        }
    ), 200


@app.route("/events/<int:event_id>/leave", methods=["POST"])
@jwt_required()
def leave_event(event_id):
    """Remove the current participant from an event they do not own."""
    # Verify both the leaving user and the target event exist.
    current_user_id = current_user.id
    if _get_authenticated_user() is None:
        return jsonify({"error": "User not found.", "left": False}), 404

    event = db.session.get(Event, event_id)
    if not event:
        return jsonify({"error": "Event not found.", "left": False}), 404

    # Event creators must delete owned events instead of leaving them.
    if current_user_id == event.creator_id:
        return jsonify(
            {
                "error": (
                    "The creator of the event cannot leave it. "
                    "Consider deleting the event instead."
                ),
                "left": False,
            }
        ), 400

    # A user can only leave an event in which they participate.
    if current_user not in event.participants:
        return jsonify(
            {
                "error": "User is not participating in the event.",
                "left": False,
            }
        ), 400

    # Persist removal from the participant relationship.
    event.participants.remove(current_user)
    db.session.commit()

    return jsonify(
        {
            "message": (
                f"User {current_user_id} has left the event {event_id}."
            ),
            "left": True,
        }
    ), 200


@app.route("/events/month/<int:year>/<int:month>", methods=["GET"])
@jwt_required()
def get_events_by_month(year, month):
    """Return events visible to the user for a calendar month."""
    # First restrict candidate events to the requested calendar month.
    events = Event.query.filter(
        db.extract("year", Event.date) == year,
        db.extract("month", Event.date) == month,
    ).all()

    # Apply event visibility rules before returning matching events.
    visible_events = []
    for event in events:
        if user_can_view_event(event, current_user):
            visible_events.append(event.to_dict())

    return jsonify({"events": visible_events}), 200


@app.route("/events/<int:event_id>/participants", methods=["GET"])
@jwt_required()
def get_event_participants(event_id):
    """Return the participants explicitly joined to an event."""
    event = db.session.get(Event, event_id)
    resp_event = check_event(event)
    if resp_event:
        return resp_event

    return jsonify([p.to_dict() for p in event.participants]), 200


# -------------------- LIKE AND COMMENT ENDPOINTS -------------------- #


@app.route("/events/<int:event_id>/like", methods=["POST"])
@jwt_required()
def like_event(event_id):
    """Add the current user's like to an event they did not create."""
    # Validate the event and authenticated user before changing likes.
    event = db.session.get(Event, event_id)
    resp_event = check_event(event)
    if resp_event:
        return resp_event

    current_user_id = current_user.id
    liker = _get_authenticated_user()
    if not liker:
        return jsonify({"error": "User not found."}), 404

    # Event owners cannot like their own events or add duplicate likes.
    if current_user_id == event.creator_id:
        return jsonify(
            {"error": "The creator of the event cannot like their own event."}
        ), 400

    if liker in event.likes:
        return jsonify({"error": "User has already liked this event."}), 400

    # Persist the new like relationship after validation succeeds.
    event.likes.append(liker)
    db.session.commit()

    return jsonify(
        {
            "message": f"User {current_user_id} liked event {event_id}.",
            "total_likes": len(event.likes),
        }
    ), 200


@app.route("/events/<int:event_id>/like", methods=["DELETE"])
@jwt_required()
def unlike_event(event_id):
    """Remove the current user's existing like from an event."""
    # Validate the event and authenticated user before changing likes.
    event = db.session.get(Event, event_id)
    resp_event = check_event(event)
    if resp_event:
        return resp_event

    current_user_id = current_user.id
    liker = _get_authenticated_user()
    if not liker:
        return jsonify({"error": "User not found.", "joined": False}), 404

    # Removing a like is valid only when the relationship already exists.
    if liker not in event.likes:
        return jsonify(
            {"error": "User has not liked this event.", "joined": False}
        ), 400

    # Persist removal of the user's like from the event.
    event.likes.remove(liker)
    db.session.commit()

    return jsonify(
        {
            "message": f"User {current_user_id} unliked event {event_id}.",
            "total_likes": len(event.likes),
        }
    ), 200


@app.route("/events/<int:event_id>/comments", methods=["POST"])
@jwt_required()
def add_comment(event_id):
    """Create a comment by the current user on an existing event."""
    # Comments require both an existing parent event and submitted content.
    event = db.session.get(Event, event_id)
    resp_event = check_event(event)
    if resp_event:
        return resp_event

    data = request.get_json()
    if not data or "content" not in data:
        return jsonify({"error": "Missing comment content."}), 400

    # Confirm that the authenticated comment author still exists.
    content = data["content"]
    current_user_id = current_user.id
    if _get_authenticated_user() is None:
        return jsonify({"error": "User not found."}), 404

    # Store the comment with its author and event relationship.
    comment = Comment(
        content=content, user_id=current_user_id, event_id=event_id
    )
    db.session.add(comment)
    db.session.commit()

    return jsonify(
        {
            "message": (
                f"Comment added to event {event_id} by user "
                f"{current_user_id}."
            ),
            "comment_id": comment.id,
        }
    ), 201


@app.route("/events/<int:event_id>/comments", methods=["GET"])
@jwt_required()
def get_comments(event_id):
    """List comments attached to an existing event."""
    # Resolve the parent event before returning any associated comments.
    event = db.session.get(Event, event_id)
    resp_event = check_event(event)
    if resp_event:
        return resp_event

    # Serialize only comments belonging to the requested event.
    comments = Comment.query.filter_by(event_id=event_id).all()
    comments_data = [
        {
            "id": comment.id,
            "content": comment.content,
            "user_id": comment.user_id,
        }
        for comment in comments
    ]

    return jsonify({"event_id": event_id, "comments": comments_data}), 200


@app.route("/users/search", methods=["GET"])
@jwt_required()
def search_users():
    """Search for users whose name contains the requested text."""
    # Require a search value before applying a partial name match.
    query = request.args.get("q", "")
    if not query:
        return jsonify({"error": "Missing search query parameter 'q'."}), 400

    # Return only the identity fields required by user-search results.
    users = User.query.filter(User.name.ilike(f"%{query}%")).all()
    users_data = [{"id": user.id, "name": user.name} for user in users]

    return jsonify({"results": users_data}), 200


if __name__ == "__main__":
    with app.app_context():
        db.create_all()
        _ensure_message_schema()
    app.run(port=5000, debug=False)
