"""Local development utility for seeding mock users."""

#!/usr/bin/env python3
"""
Setup script to create mock users in the SQLite database for testing the
login screen. Run once with: python setup_mock_users.py
"""
import os

from flask_bcrypt import Bcrypt
from Models.models import User, app, db

# Set the JWT secret key (required for the app to run)
os.environ.setdefault("JWT_SECRET_KEY", "local-mock-setup-placeholder-key-not-secret")

bcrypt = Bcrypt(app)

# Mock users for testing
MOCK_USERS = [
    {
        "username": "alice",
        "password": "password123",
        "email": "alice@example.com",
        "bio": "Test user Alice",
    },
    {
        "username": "bob",
        "password": "password123",
        "email": "bob@example.com",
        "bio": "Test user Bob",
    },
    {
        "username": "charlie",
        "password": "password123",
        "email": "charlie@example.com",
        "bio": "Test user Charlie",
    },
    {
        "username": "diana",
        "password": "password123",
        "email": "diana@example.com",
        "bio": "Test user Diana",
    },
]


def setup_mock_users():
    """Create mock users in the database."""
    with app.app_context():
        # Create all tables
        db.create_all()

        for user_data in MOCK_USERS:
            # Check if user already exists
            existing_user = User.query.filter_by(
                name=user_data["username"]
            ).first()
            if existing_user:
                print(
                    f"User '{user_data['username']}' already exists, "
                    "skipping..."
                )
                continue

            # Hash the password
            hashed_password = bcrypt.generate_password_hash(
                user_data["password"]
            ).decode("utf-8")

            # Create new user
            user = User(
                name=user_data["username"],
                password=hashed_password,
                email=user_data["email"],
                bio=user_data["bio"],
            )

            db.session.add(user)
            db.session.commit()

            print(f"✓ Created user: {user_data['username']} (ID: {user.id})")


if __name__ == "__main__":
    # Seed accounts and print their development login credentials.
    print("Creating mock users for testing...")
    setup_mock_users()
    print(
        "\n Setup complete! You can now test login with these "
        "credentials:"
    )
    for user in MOCK_USERS:
        print(
            f"  - Username: {user['username']}, Password: {user['password']}"
        )
