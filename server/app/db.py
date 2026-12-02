# SQLite database for the EduPlan monolith.
#
# This file contains:
# - base PAM tables from the previous laboratory work;
# - EduPlan users and roles;
# - student groups;
# - courses and assignments.
#
# Existing Lab 5 databases are migrated automatically.

import sqlite3
from datetime import datetime, timezone
from pathlib import Path


BASE_DIR = Path(__file__).resolve().parent.parent


_SCHEMA = """
CREATE TABLE IF NOT EXISTS groups (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,
  name        TEXT    NOT NULL UNIQUE,
  faculty     TEXT    NOT NULL,
  department  TEXT    NOT NULL,
  study_year  INTEGER NOT NULL,
  created_at  TEXT    NOT NULL
);

CREATE TABLE IF NOT EXISTS users (
  id            INTEGER PRIMARY KEY AUTOINCREMENT,
  email         TEXT    NOT NULL UNIQUE,
  password_hash TEXT    NOT NULL,
  name          TEXT    NOT NULL,

  role          TEXT    NOT NULL DEFAULT 'student',
  group_id      INTEGER REFERENCES groups (id),
  faculty       TEXT    NOT NULL DEFAULT '',
  department    TEXT    NOT NULL DEFAULT '',

  created_at    TEXT    NOT NULL
);

CREATE TABLE IF NOT EXISTS notes (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id    INTEGER NOT NULL REFERENCES users (id),
  title      TEXT    NOT NULL,
  content    TEXT    NOT NULL DEFAULT '',
  created_at TEXT    NOT NULL
);

CREATE TABLE IF NOT EXISTS courses (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id    INTEGER NOT NULL REFERENCES users (id),
  name       TEXT    NOT NULL,
  teacher    TEXT    NOT NULL,
  room       TEXT    NOT NULL,
  weekday    TEXT    NOT NULL,
  start_time TEXT    NOT NULL,
  created_at TEXT    NOT NULL
);

CREATE TABLE IF NOT EXISTS assignments (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id    INTEGER NOT NULL REFERENCES users (id),
  course_id  INTEGER NOT NULL REFERENCES courses (id) ON DELETE CASCADE,
  title      TEXT    NOT NULL,
  deadline   TEXT    NOT NULL,
  status     TEXT    NOT NULL,
  priority   TEXT    NOT NULL,
  created_at TEXT    NOT NULL
);

CREATE TABLE IF NOT EXISTS files (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id    INTEGER NOT NULL REFERENCES users (id),
  name       TEXT    NOT NULL,
  mime_type  TEXT    NOT NULL,
  size       INTEGER NOT NULL,
  path       TEXT    NOT NULL,
  created_at TEXT    NOT NULL
);
"""


conn = sqlite3.connect(
    BASE_DIR / "app.db",
    check_same_thread=False,
    isolation_level=None,
)

conn.row_factory = sqlite3.Row

conn.execute("PRAGMA foreign_keys = ON")

conn.executescript(_SCHEMA)


def now_iso():
    """Current UTC time in ISO-8601 format."""
    return (
        datetime.now(timezone.utc)
        .isoformat(timespec="milliseconds")
        .replace("+00:00", "Z")
    )


# ---------------------------------------------------------
# Lab 5 -> Final project migration
# ---------------------------------------------------------


def _column_names(table_name: str) -> set[str]:
    rows = conn.execute(
        f"PRAGMA table_info({table_name})"
    ).fetchall()

    return {
        row["name"]
        for row in rows
    }


def _ensure_column(
    table_name: str,
    definition: str,
):
    """
    Add a column when an older Lab 5 database does not have it.

    Example:
        _ensure_column(
            "users",
            "role TEXT NOT NULL DEFAULT 'student'",
        )
    """
    column_name = definition.split()[0]

    columns = _column_names(table_name)

    if column_name in columns:
        return

    conn.execute(
        f"ALTER TABLE {table_name} "
        f"ADD COLUMN {definition}"
    )


# Existing Lab 5 databases have only:
# id, email, password_hash, name, created_at.
#
# Add final-project fields without deleting existing users.
_ensure_column(
    "users",
    "role TEXT NOT NULL DEFAULT 'student'",
)

_ensure_column(
    "users",
    "group_id INTEGER REFERENCES groups(id)",
)

_ensure_column(
    "users",
    "faculty TEXT NOT NULL DEFAULT ''",
)

_ensure_column(
    "users",
    "department TEXT NOT NULL DEFAULT ''",
)


# ---------------------------------------------------------
# Initial university data
# ---------------------------------------------------------


def _seed_default_group():
    """
    Create TI-236 only when it does not already exist.

    This is useful because student@test.md from Lab 5
    should immediately receive a real database profile.
    """
    existing = conn.execute(
        """
        SELECT id
        FROM groups
        WHERE name = ?
        """,
        ("TI-236",),
    ).fetchone()

    if existing is None:
        conn.execute(
            """
            INSERT INTO groups (
              name,
              faculty,
              department,
              study_year,
              created_at
            )
            VALUES (?, ?, ?, ?, ?)
            """,
            (
                "TI-236",
                "FCIM",
                "Software Engineering and Automation",
                3,
                now_iso(),
            ),
        )


def _migrate_demo_student():
    """
    Enrich the existing Lab 5 account if it exists.
    """
    group = conn.execute(
        """
        SELECT id
        FROM groups
        WHERE name = ?
        """,
        ("TI-236",),
    ).fetchone()

    if group is None:
        return

    conn.execute(
        """
        UPDATE users
        SET
          role = 'student',
          group_id = ?,
          faculty = ?,
          department = ?
        WHERE email = ?
        """,
        (
            group["id"],
            "FCIM",
            "Software Engineering and Automation",
            "student@test.md",
        ),
    )


_seed_default_group()
_migrate_demo_student()