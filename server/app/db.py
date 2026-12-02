# SQLite database for the EduPlan monolith.
#
# Final project domain:
# - users and roles;
# - student groups;
# - courses;
# - course <-> group relations;
# - schedule entries;
# - assignments.
#
# Legacy Lab 5 course fields are temporarily preserved
# so the previous contract and conformance suite continue to work.

import sqlite3

from datetime import (
    datetime,
    timezone,
)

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

  -- Legacy L5 owner.
  -- Preserved for compatibility with the old contract.
  user_id    INTEGER NOT NULL REFERENCES users (id),

  name       TEXT    NOT NULL,

  -- Legacy fields.
  teacher    TEXT    NOT NULL DEFAULT '',
  room       TEXT    NOT NULL DEFAULT '',
  weekday    TEXT    NOT NULL DEFAULT '',
  start_time TEXT    NOT NULL DEFAULT '',

  -- Final-project fields.
  code       TEXT    NOT NULL DEFAULT '',
  teacher_id INTEGER REFERENCES users (id),

  created_at TEXT    NOT NULL
);

CREATE TABLE IF NOT EXISTS course_groups (
  course_id INTEGER NOT NULL REFERENCES courses (id) ON DELETE CASCADE,
  group_id  INTEGER NOT NULL REFERENCES groups (id) ON DELETE CASCADE,

  PRIMARY KEY (
    course_id,
    group_id
  )
);

CREATE TABLE IF NOT EXISTS schedule_entries (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,

  course_id  INTEGER NOT NULL REFERENCES courses (id) ON DELETE CASCADE,
  group_id   INTEGER NOT NULL REFERENCES groups (id) ON DELETE CASCADE,

  weekday    TEXT    NOT NULL,
  start_time TEXT    NOT NULL,
  end_time   TEXT    NOT NULL,
  room       TEXT    NOT NULL,

  week_type  TEXT    NOT NULL DEFAULT 'all',

  created_at TEXT    NOT NULL,

  UNIQUE (
    course_id,
    group_id,
    weekday,
    start_time,
    week_type
  )
);

CREATE TABLE IF NOT EXISTS app_settings (
  key   TEXT PRIMARY KEY,
  value TEXT NOT NULL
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

conn.execute(
    "PRAGMA foreign_keys = ON"
)

conn.executescript(
    _SCHEMA
)


def now_iso():
    return (
        datetime.now(timezone.utc)
        .isoformat(
            timespec="milliseconds"
        )
        .replace(
            "+00:00",
            "Z",
        )
    )


# ---------------------------------------------------------
# Generic migration helpers
# ---------------------------------------------------------


def _column_names(
    table_name: str,
) -> set[str]:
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
    column_name = (
        definition
        .split()[0]
    )

    columns = _column_names(
        table_name
    )

    if column_name in columns:
        return

    conn.execute(
        f"ALTER TABLE {table_name} "
        f"ADD COLUMN {definition}"
    )


# ---------------------------------------------------------
# Lab 5 -> Final project user migration
# ---------------------------------------------------------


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
# Course migration
# ---------------------------------------------------------


# Existing Lab 5 databases do not have these.
_ensure_column(
    "courses",
    "code TEXT NOT NULL DEFAULT ''",
)

_ensure_column(
    "courses",
    "teacher_id INTEGER REFERENCES users(id)",
)


# Course code should be unique when it is actually set.
conn.execute(
    """
    CREATE UNIQUE INDEX IF NOT EXISTS
    idx_courses_code_unique
    ON courses(code)
    WHERE code <> ''
    """
)

conn.execute(
    """
    CREATE INDEX IF NOT EXISTS
    idx_courses_teacher_id
    ON courses(teacher_id)
    """
)

conn.execute(
    """
    CREATE INDEX IF NOT EXISTS
    idx_schedule_group_id
    ON schedule_entries(group_id)
    """
)

conn.execute(
    """
    CREATE INDEX IF NOT EXISTS
    idx_schedule_course_id
    ON schedule_entries(course_id)
    """
)


# ---------------------------------------------------------
# Initial university data
# ---------------------------------------------------------


def _seed_default_group():
    existing = conn.execute(
        """
        SELECT id
        FROM groups
        WHERE name = ?
        """,
        (
            "TI-236",
        ),
    ).fetchone()

    if existing is not None:
        return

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
    group = conn.execute(
        """
        SELECT id
        FROM groups
        WHERE name = ?
        """,
        (
            "TI-236",
        ),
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


def _seed_app_settings():
    """
    Academic week 1 starts here.

    Later the admin panel will be able to change this value.
    """
    conn.execute(
        """
        INSERT OR IGNORE INTO app_settings (
          key,
          value
        )
        VALUES (?, ?)
        """,
        (
            "semester_start_date",
            "2026-09-01",
        ),
    )


# ---------------------------------------------------------
# Legacy course migration
# ---------------------------------------------------------


def _migrate_course_teachers():
    """
    Try to connect old Lab 5 courses to a real teacher
    when the legacy string teacher matches a teacher account.

    Nothing is deleted if there is no match.
    """
    rows = conn.execute(
        """
        SELECT
          id,
          teacher,
          teacher_id
        FROM courses
        """
    ).fetchall()

    for course in rows:
        if course["teacher_id"] is not None:
            continue

        teacher_name = (
            course["teacher"] or ""
        ).strip()

        if not teacher_name:
            continue

        teacher = conn.execute(
            """
            SELECT id
            FROM users
            WHERE role = 'teacher'
              AND name = ? COLLATE NOCASE
            LIMIT 1
            """,
            (
                teacher_name,
            ),
        ).fetchone()

        if teacher is None:
            continue

        conn.execute(
            """
            UPDATE courses
            SET teacher_id = ?
            WHERE id = ?
            """,
            (
                teacher["id"],
                course["id"],
            ),
        )


def _migrate_course_groups():
    """
    Old courses owned by a student are connected
    to that student's group.

    This does not create schedule entries.
    Schedule becomes a separate entity in the final project.
    """
    rows = conn.execute(
        """
        SELECT
          c.id AS course_id,
          u.group_id AS group_id
        FROM courses c
        JOIN users u
          ON u.id = c.user_id
        WHERE u.group_id IS NOT NULL
        """
    ).fetchall()

    for row in rows:
        conn.execute(
            """
            INSERT OR IGNORE INTO course_groups (
              course_id,
              group_id
            )
            VALUES (?, ?)
            """,
            (
                row["course_id"],
                row["group_id"],
            ),
        )


_seed_default_group()
_migrate_demo_student()
_seed_app_settings()

_migrate_course_teachers()
_migrate_course_groups()