"""Backend route tests for auth, users, messages, events, and friendships."""

from io import BytesIO

import pytest
from conftest import _text, call, url

# -------------------------------------------------------------------------- #
#                              TEST EDGE POINTS                              #
# -------------------------------------------------------------------------- #


# ---------- TEST USER ENDPOINTS ---------
def test_register_user(client, username, email, password="password123"):
    r = call(
        client,
        "POST",
        url + "/user/register",
        json={
            "username": username,
            "email": email,
            "password": password,
        },
    )
    assert r.status_code == 201
    assert f"User {username} registered successfully." in _text(r)


def test_login_user(client, username, email, password="password123"):
    # First register the user
    call(
        client,
        "POST",
        url + "/user/register",
        json={
            "username": username,
            "email": email,
            "password": password,
        },
    )
    # Then login
    r = call(
        client,
        "POST",
        url + "/user/login",
        json={"username": username, "password": password},
    )
    assert r.status_code == 200
    assert "access_token" in _text(r)


def test_logout_user(client, access_token):
    r = call(client, "POST", url + "/user/logout", access_token=access_token)
    assert r.status_code == 200
    assert "Logged out successfully" in _text(r)


def test_logout_revokes_token(client, access_token):
    call(client, "POST", url + "/user/logout", access_token=access_token)

    r = call(client, "GET", url + "/user", access_token=access_token)
    assert r.status_code == 401
    assert "Token has been revoked" in _text(r)


def test_get_user(client, id, access_token):
    r = call(client, "GET", url + f"/users/{id}", access_token=access_token)
    assert r.status_code == 200
    assert f'"id":{id}' in _text(r)


def test_remove_user(client, id, access_token):
    r = call(client, "DELETE", url + f"/users/{id}", access_token=access_token)
    assert r.status_code == 200
    assert "deleted" in _text(r)


def test_send_and_list_friend_request(client, user_id1, access_token):
    r = call(
        client,
        "POST",
        url + f"/users/{user_id1}/friend-request",
        access_token=access_token,
    )
    assert r.status_code == 201
    assert "Friend request sent" in _text(r)

    requests = call(
        client, "GET", url + "/user/friend-requests", access_token=access_token
    )
    assert requests.status_code == 200
    assert f'"id":{user_id1}' in _text(requests)


def test_accept_and_remove_friend_request(
    client, user_id, user_id1, access_token, participant_access_token
):
    # First send the friend request
    call(
        client,
        "POST",
        url + f"/users/{user_id1}/friend-request",
        access_token=access_token,
    )

    # Then accept the friend request
    accepted = call(
        client,
        "POST",
        url + f"/users/{user_id}/friend-request/accept",
        access_token=participant_access_token,
    )
    # Check that the friend request was accepted successfully
    assert accepted.status_code == 200
    assert "Friend request accepted" in _text(accepted)

    # Check that the friend appears in the friends list
    friends = call(
        client,
        "GET",
        url + "/user/friends",
        access_token=participant_access_token,
    )
    # Check that the friends list was retrieved successfully and contains
    # the new friend
    assert friends.status_code == 200
    assert f'"id":{user_id}' in _text(friends)

    # Finally, remove the friend and check that the removal was successful
    removed = call(
        client,
        "DELETE",
        url + f"/users/{user_id}/friend",
        access_token=participant_access_token,
    )
    # Check that the friend was removed successfully
    assert removed.status_code == 200
    assert "Friend removed" in _text(removed)


def test_decline_friend_request(
    client, user_id, user_id1, access_token, participant_access_token
):
    # First send the friend request
    call(
        client,
        "POST",
        url + f"/users/{user_id1}/friend-request",
        access_token=access_token,
    )
    # Then decline the friend request
    r = call(
        client,
        "POST",
        url + f"/users/{user_id}/friend-request/decline",
        access_token=participant_access_token,
    )
    # Check that the friend request was declined successfully
    assert r.status_code == 200
    assert "Friend request declined" in _text(r)


def test_upload_and_get_profile_picture(client, access_token):
    # First upload the profile picture
    uploaded = call(
        client,
        "POST",
        url + "/user/profile-picture",
        access_token=access_token,
        data={"image": (BytesIO(b"test-profile-image"), "avatar.png")},
        content_type="multipart/form-data",
    )
    # Check that the profile picture was uploaded successfully
    assert uploaded.status_code == 200
    assert "Profile picture uploaded" in _text(uploaded)

    image_url = uploaded.get_json()["profile_image_url"]
    downloaded = call(client, "GET", url + image_url)
    # Check that the profile picture was downloaded successfully
    # and has the correct content
    assert downloaded.status_code == 200
    assert downloaded.data == b"test-profile-image"


# ---------- TEST MESSAGE ENDPOINTS ---------
def test_create_message(client, recipient_id, subject, content, access_token):
    r = call(
        client,
        "POST",
        url + "/messages",
        access_token=access_token,
        json={
            "recipient_id": recipient_id,
            "subject": subject,
            "content": content,
        },
    )
    assert r.status_code == 201
    assert f'"recipient_id":{recipient_id}' in _text(r)


def test_get_message(client, message_id, access_token):
    r = call(
        client,
        "GET",
        url + f"/messages/{message_id}",
        access_token=access_token,
    )
    assert r.status_code == 200
    assert f'"id":{message_id}' in _text(r)


def test_get_all_messages(client, access_token):
    r = call(client, "GET", url + "/messages", access_token=access_token)
    assert r.status_code == 200
    assert "messages" in _text(r)


def test_get_message_for_user(client, recipient_id, access_token):
    r = call(
        client,
        "GET",
        url + f"/messages/user/{recipient_id}",
        access_token=access_token,
    )
    assert r.status_code == 200
    assert "messages" in _text(r)


def test_mark_message_as_read(client, message_id, access_token):
    r = call(
        client,
        "POST",
        url + f"/messages/{message_id}/read",
        access_token=access_token,
    )
    assert r.status_code == 200
    assert f"Message {message_id} marked as read" in _text(r)


def test_get_unread_messages_for_user(client, access_token):
    r = call(
        client,
        "GET",
        url + "/messages/unread",
        access_token=access_token,
    )
    assert r.status_code == 200
    assert "unread_messages" in _text(r)


def test_message_remove(client, message_id, access_token):
    r = call(
        client,
        "DELETE",
        url + f"/messages/{message_id}",
        access_token=access_token,
    )
    assert r.status_code == 200
    assert f"Message {message_id} deleted" in _text(r)


# ------------------------- TEST EVENT ENDPOINTS ------------------------- #


def test_create_event(client, create_event_data, access_token):
    r = call(
        client,
        "POST",
        url + "/events",
        access_token=access_token,
        json=create_event_data,
    )
    assert r.status_code == 201
    assert "Event created successfully" in _text(r)


def test_create_event_with_participants(
    client, create_event_data_with_participants, access_token
):
    r = call(
        client,
        "POST",
        url + "/events",
        access_token=access_token,
        json=create_event_data_with_participants,
    )
    assert r.status_code == 201
    assert "Event created successfully" in _text(r)


def test_add_participant_existing_event(
    client, create_event_data, access_token
):
    # First create the event
    call(
        client,
        "POST",
        url + "/events",
        access_token=access_token,
        json=create_event_data,
    )
    # Then try to add a participant to the same event again
    r = call(
        client,
        "POST",
        url + "/events",
        access_token=access_token,
        json=create_event_data,
    )
    assert r.status_code == 400
    assert "Event time overlaps with an existing event" in _text(r)


def test_leave_event(
    client,
    create_event_data_with_participants,
    access_token,
    participant_access_token,
):
    # First create the event with participants
    created = call(
        client,
        "POST",
        url + "/events",
        access_token=access_token,
        json=create_event_data_with_participants,
    )
    # Then try to leave the event
    r = call(
        client,
        "POST",
        url + f"/events/{created.get_json()['event_id']}/leave",
        access_token=participant_access_token,
    )
    assert r.status_code == 200
    assert '"left":true' in _text(r)


def test_get_created_events(client, create_event_data, access_token):
    # First create an event
    created = call(
        client,
        "POST",
        url + "/events",
        access_token=access_token,
        json=create_event_data,
    )
    event_id = created.get_json()["event_id"]

    # Then get the list of created events and check that the new event is
    # in the list
    r = call(client, "GET", url + "/events", access_token=access_token)
    assert r.status_code == 200
    assert f'"id":{event_id}' in _text(r)


def test_participate_and_get_friend_events(
    client, create_event_data, access_token,
    participant_access_token, user_id1
):
    # First create an event with the creator as the user with access_token and
    created = call(
        client,
        "POST",
        url + "/events",
        access_token=access_token,
        json=create_event_data,
    )
    event_id = created.get_json()["event_id"]

    # Then participate in the event with the participant user and check
    # that the participation was successful
    joined = call(
        client,
        "POST",
        url + f"/events/{event_id}/participate",
        access_token=participant_access_token,
    )
    assert joined.status_code == 200
    assert '"joined":true' in _text(joined)

    # Finally, get the list of friend events for the participant user and
    # check that the new event is in the list
    events = call(
        client,
        "GET",
        url + "/events/friends",
        access_token=participant_access_token,
    )
    assert events.status_code == 200
    assert f'"id":{event_id}' in _text(events)

    # Check that the creator of the event is in the list of participants for
    # the event in the friend events list
    participants = call(
        client,
        "GET",
        url + f"/events/{event_id}/participants",
        access_token=access_token,
    )
    assert participants.status_code == 200
    assert f'"id":{user_id1}' in _text(participants)


def test_get_events_by_week_and_month(client, create_event_data, access_token):
    # First create an event on a specific date and verify it is created.
    created = call(
        client,
        "POST",
        url + "/events",
        access_token=access_token,
        json=create_event_data,
    )
    event_id = created.get_json()["event_id"]

    # Then get events for the event week and month and check that the
    # new event is in both lists.
    weekly = call(
        client, "GET", url + "/events/week/2024/52", access_token=access_token
    )
    monthly = call(
        client, "GET", url + "/events/month/2024/12", access_token=access_token
    )
    assert weekly.status_code == 200
    assert monthly.status_code == 200
    assert f'"id":{event_id}' in _text(weekly)
    assert f'"id":{event_id}' in _text(monthly)


def test_like_and_unlike_event(
    client, create_event_data, access_token, participant_access_token
):
    # First create an event
    created = call(
        client,
        "POST",
        url + "/events",
        access_token=access_token,
        json=create_event_data,
    )
    event_id = created.get_json()["event_id"]

    # Then like the event with the participant user and check that the like
    # was successful
    liked = call(
        client,
        "POST",
        url + f"/events/{event_id}/like",
        access_token=participant_access_token,
    )
    assert liked.status_code == 200
    assert '"total_likes":1' in _text(liked)

    # Finally, unlike the event and check that the unlike was successful
    unliked = call(
        client,
        "DELETE",
        url + f"/events/{event_id}/like",
        access_token=participant_access_token,
    )
    assert unliked.status_code == 200
    assert '"total_likes":0' in _text(unliked)


def test_add_and_get_comment(
    client, create_event_data, access_token,
    participant_access_token, user_id1
):
    # First create an event
    created = call(
        client,
        "POST",
        url + "/events",
        access_token=access_token,
        json=create_event_data,
    )
    event_id = created.get_json()["event_id"]

    # Then add a comment to the event with the participant user and check
    # that the comment was added successfully
    added = call(
        client,
        "POST",
        url + f"/events/{event_id}/comments",
        access_token=participant_access_token,
        json={"content": "Looking forward to this event!"},
    )
    assert added.status_code == 201
    assert f"Comment added to event {event_id} by user {user_id1}." in _text(
        added
    )

    # Finally, get the list of comments for the event and check that the new
    # comment is in the list
    comments = call(
        client,
        "GET",
        url + f"/events/{event_id}/comments",
        access_token=access_token,
    )
    assert comments.status_code == 200
    assert "Looking forward to this event!" in _text(comments)
    assert f'"user_id":{user_id1}' in _text(comments)


# -------------------------------------------------------------------------- #
#                               TEST EDGE CASES                              #
# -------------------------------------------------------------------------- #


# ------ USER EDGE CASES ---------
def test_register_two_users_same_name(
    client, username, email1, email2, password="password123"
):
    # First register a user with the given username and email1
    r1 = call(
        client,
        "POST",
        url + "/user/register",
        json={
            "username": username,
            "email": email1,
            "password": password,
        },
    )

    # Then try to register another user with the same username but
    # different email2
    r2 = call(
        client,
        "POST",
        url + "/user/register",
        json={
            "username": username,
            "email": email2,
            "password": password,
        },
    )
    # Check that the first registration was successful and the second
    # registration failed with the correct error message about the
    # username already existing
    assert r1.status_code == 201
    assert f"User {username} registered successfully." in _text(r1)
    assert r2.status_code == 400
    assert "Username already exists" in _text(r2)


def test_register_two_users_same_email(
    client, username1, username2, email, password="password123"
):
    # First register a user with the given username1 and email
    r1 = call(
        client,
        "POST",
        url + "/user/register",
        json={
            "username": username1,
            "email": email,
            "password": password,
        },
    )

    # Then try to register another user with a different username2 but
    r2 = call(
        client,
        "POST",
        url + "/user/register",
        json={
            "username": username2,
            "email": email,
            "password": password,
        },
    )
    # Check that the first registration was successful and the second
    # registration failed with the correct error message about the email
    assert r1.status_code == 201
    assert f"User {username1} registered successfully." in _text(r1)
    assert r2.status_code == 400
    assert "Email already in use" in _text(r2)


def test_login_inexistent_user(client, username, password="password123"):
    r = call(
        client,
        "POST",
        url + "/user/login",
        json={"username": username, "password": password},
    )
    assert r.status_code == 401
    assert "Invalid username or password." in _text(r)


def test_login_wrong_password(client, username, email, password="password123"):
    # First register user
    call(
        client,
        "POST",
        url + "/user/register",
        json={
            "username": username,
            "email": email,
            "password": password,
        },
    )
    # Then try wrong password
    r = call(
        client,
        "POST",
        url + "/user/login",
        json={"username": username, "password": "wrongpassword"},
    )
    assert r.status_code == 401
    assert "Invalid username or password." in _text(r)


def test_logout_without_token(client):
    r = call(client, "POST", url + "/user/logout")
    assert r.status_code == 401
    assert "Missing Authorization Header" in _text(r)


def test_remove_inexistent_user(client, access_token):
    non_existent_id = 99999
    r = call(
        client,
        "DELETE",
        url + f"/users/{non_existent_id}",
        access_token=access_token,
    )
    assert r.status_code == 404
    assert f"User with id {non_existent_id} not found." in _text(r)


def test_register_user_invalid_email(client, username, password="password123"):
    invalid_email = "invalid-email"
    r = call(
        client,
        "POST",
        url + "/user/register",
        json={
            "username": username,
            "email": invalid_email,
            "password": password,
        },
    )
    assert r.status_code == 400
    assert "Invalid email address." in _text(r)


# ------ MESSAGE EDGE CASES ---------


def test_create_message_inexistent_user(
    client, subject, content, access_token
):
    non_existent_user_id = 99999
    r = call(
        client,
        "POST",
        url + "/messages",
        access_token=access_token,
        json={
            "recipient_id": non_existent_user_id,
            "subject": subject,
            "content": content,
        },
    )
    assert r.status_code == 404
    assert f"User with id {non_existent_user_id} not found." in _text(r)


def test_get_inexistent_message(client, access_token):
    non_existent_message_id = 99999
    r = call(
        client,
        "GET",
        url + f"/messages/{non_existent_message_id}",
        access_token=access_token,
    )
    assert r.status_code == 404
    assert f"Message with id {non_existent_message_id} not found." in _text(r)


def test_mark_message_as_read_inexistent_message(
    client, user_id, access_token
):
    non_existent_message_id = 99999
    r = call(
        client,
        "POST",
        url + f"/messages/{non_existent_message_id}/read",
        access_token=access_token,
    )
    assert r.status_code == 404
    assert f"Message with id {non_existent_message_id} not found." in _text(r)


def test_remove_inexistent_message(client, access_token):
    non_existent_message_id = 99999
    r = call(
        client,
        "DELETE",
        url + f"/messages/{non_existent_message_id}",
        access_token=access_token,
    )
    assert r.status_code == 404
    assert f"Message with id {non_existent_message_id} not found." in _text(r)


# --------------------------- EVENT EDGE CASES --------------------------- #


def test_create_event_invalid_date(client, create_event_data, access_token):
    create_event_data["date"] = "invalid-date"
    r = call(
        client,
        "POST",
        url + "/events",
        access_token=access_token,
        json=create_event_data,
    )
    assert r.status_code == 400
    assert "Invalid date format" in _text(r)


def test_create_event_end_time_before_start_time(
    client, create_event_data, access_token
):
    create_event_data["time_start"] = "12:00"
    create_event_data["time_end"] = "11:00"
    r = call(
        client,
        "POST",
        url + "/events",
        access_token=access_token,
        json=create_event_data,
    )
    assert r.status_code == 400
    assert "Event end time must be after start time." in _text(r)


def test_create_existing_event(client, create_event_data, access_token):
    # First create the event
    call(
        client,
        "POST",
        url + "/events",
        access_token=access_token,
        json=create_event_data,
    )
    # Then try to create the same event again
    r = call(
        client,
        "POST",
        url + "/events",
        access_token=access_token,
        json=create_event_data,
    )
    assert r.status_code == 400
    assert "Event time overlaps with an existing event" in _text(r)


def test_get_inexistent_event(client, access_token):
    non_existent_event_id = 99999
    r = call(
        client,
        "GET",
        url + f"/events/{non_existent_event_id}",
        access_token=access_token,
    )
    assert r.status_code == 404
    assert "Event not found." in _text(r)


def test_leave_inexistent_event(client, access_token):
    non_existent_event_id = 99999
    r = call(
        client,
        "POST",
        url + f"/events/{non_existent_event_id}/leave",
        access_token=access_token,
    )
    assert r.status_code == 404
    assert "Event not found." in _text(r)


def test_leave_event_user_not_participant(
    client, create_event_data, access_token, participant_access_token
):
    # First create the event
    created = call(
        client,
        "POST",
        url + "/events",
        access_token=access_token,
        json=create_event_data,
    )
    # Then try to leave the event with a user that is not a participant
    r = call(
        client,
        "POST",
        url + f"/events/{created.get_json()['event_id']}/leave",
        access_token=participant_access_token,
    )
    assert r.status_code == 400
    assert "User is not participating in the event." in _text(r)


def test_get_events_for_invalid_week(client, access_token):
    r = call(
        client, "GET", url + "/events/week/2024/54", access_token=access_token
    )
    assert r.status_code == 400
    assert "Invalid year or week number" in _text(r)


def test_creator_cannot_like_own_event(
    client, create_event_data, access_token
):
    # First create the event
    created = call(
        client,
        "POST",
        url + "/events",
        access_token=access_token,
        json=create_event_data,
    )
    event_id = created.get_json()["event_id"]

    # Then try to like the event with the creator user and check that the like
    r = call(
        client,
        "POST",
        url + f"/events/{event_id}/like",
        access_token=access_token,
    )
    # Check that the like was not successful and the correct error message
    # is returned
    assert r.status_code == 400
    assert "cannot like their own event" in _text(r).lower()


def test_add_comment_without_content(client, create_event_data, access_token):
    # First create the event
    created = call(
        client,
        "POST",
        url + "/events",
        access_token=access_token,
        json=create_event_data,
    )
    event_id = created.get_json()["event_id"]

    # Then add a comment without content and check that the correct
    # error message is returned.
    r = call(
        client,
        "POST",
        url + f"/events/{event_id}/comments",
        access_token=access_token,
        json={},
    )
    assert r.status_code == 400
    assert "Missing comment content." in _text(r)


if __name__ == "__main__":
    pytest.main()
