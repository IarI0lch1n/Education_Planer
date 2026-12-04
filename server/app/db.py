# SQLite database for the EduPlan monolith.
#
# Final project domain:
# - users and roles;
# - academic groups;
# - courses;
# - course <-> group relations;
# - recurring schedule;
# - lecture / seminar / laboratory sessions;
# - schedule replacements;
# - lesson swaps;
# - assignments;
# - assignment completion tracking.

import sqlite3

from datetime import (
    datetime,
    timezone,
)

from pathlib import Path


BASE_DIR = Path(__file__).resolve().parent.parent


_SCHEMA = """
CREATE TABLE IF NOT EXISTS groups (
  id             INTEGER PRIMARY KEY AUTOINCREMENT,
  name           TEXT    NOT NULL UNIQUE,
  faculty        TEXT    NOT NULL,
  department     TEXT    NOT NULL,
  study_year     INTEGER NOT NULL,
  admission_year INTEGER,
  created_at     TEXT    NOT NULL
);

CREATE TABLE IF NOT EXISTS users (
  id             INTEGER PRIMARY KEY AUTOINCREMENT,
  email          TEXT    NOT NULL UNIQUE,
  password_hash  TEXT    NOT NULL,
  name           TEXT    NOT NULL,

  role           TEXT    NOT NULL DEFAULT 'student',

  group_id       INTEGER
    REFERENCES groups (id),

  faculty        TEXT    NOT NULL DEFAULT '',
  department     TEXT    NOT NULL DEFAULT '',
  admission_year INTEGER,

  created_at     TEXT    NOT NULL
);

CREATE TABLE IF NOT EXISTS notes (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,

  user_id    INTEGER NOT NULL
    REFERENCES users (id),

  title      TEXT    NOT NULL,
  content    TEXT    NOT NULL DEFAULT '',
  created_at TEXT    NOT NULL
);

CREATE TABLE IF NOT EXISTS courses (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,

  -- Legacy Lab 5 owner.
  user_id    INTEGER NOT NULL
    REFERENCES users (id),

  name       TEXT    NOT NULL,

  -- Legacy Lab 5 fields.
  teacher    TEXT    NOT NULL DEFAULT '',
  room       TEXT    NOT NULL DEFAULT '',
  weekday    TEXT    NOT NULL DEFAULT '',
  start_time TEXT    NOT NULL DEFAULT '',

  -- Final project fields.
  code       TEXT    NOT NULL DEFAULT '',

  teacher_id INTEGER
    REFERENCES users (id),

  created_at TEXT    NOT NULL
);

CREATE TABLE IF NOT EXISTS course_groups (
  course_id INTEGER NOT NULL
    REFERENCES courses (id)
    ON DELETE CASCADE,

  group_id  INTEGER NOT NULL
    REFERENCES groups (id)
    ON DELETE CASCADE,

  PRIMARY KEY (
    course_id,
    group_id
  )
);

CREATE TABLE IF NOT EXISTS schedule_entries (
  id           INTEGER PRIMARY KEY AUTOINCREMENT,

  course_id    INTEGER NOT NULL
    REFERENCES courses (id)
    ON DELETE CASCADE,

  -- Legacy / primary group.
  --
  -- The final model uses schedule_entry_groups
  -- because lectures may contain several groups.
  group_id     INTEGER NOT NULL
    REFERENCES groups (id)
    ON DELETE CASCADE,

  -- Teacher for this specific lesson.
  --
  -- It may be different from courses.teacher_id.
  teacher_id   INTEGER
    REFERENCES users (id),

  -- lecture / seminar / laboratory
  session_type TEXT NOT NULL DEFAULT 'lecture',

  weekday      TEXT NOT NULL,
  start_time   TEXT NOT NULL,
  end_time     TEXT NOT NULL,
  room         TEXT NOT NULL,

  -- all / odd / even
  week_type    TEXT NOT NULL DEFAULT 'all',

  created_at   TEXT NOT NULL,

  UNIQUE (
    course_id,
    group_id,
    weekday,
    start_time,
    week_type
  )
);

CREATE TABLE IF NOT EXISTS schedule_entry_groups (
  schedule_entry_id INTEGER NOT NULL
    REFERENCES schedule_entries (id)
    ON DELETE CASCADE,

  group_id INTEGER NOT NULL
    REFERENCES groups (id)
    ON DELETE CASCADE,

  PRIMARY KEY (
    schedule_entry_id,
    group_id
  )
);

CREATE TABLE IF NOT EXISTS schedule_replacements (
  id                INTEGER PRIMARY KEY AUTOINCREMENT,

  schedule_entry_id INTEGER NOT NULL
    REFERENCES schedule_entries (id)
    ON DELETE CASCADE,

  replacement_date  TEXT NOT NULL,

  course_id          INTEGER NOT NULL
    REFERENCES courses (id)
    ON DELETE CASCADE,

  teacher_id         INTEGER
    REFERENCES users (id),

  session_type       TEXT NOT NULL DEFAULT 'lecture',

  start_time         TEXT NOT NULL,
  end_time           TEXT NOT NULL,
  room               TEXT NOT NULL,

  reason             TEXT NOT NULL DEFAULT '',

  -- Non-null when replacement belongs to a
  -- paired lesson swap.
  swap_id            TEXT,

  created_at         TEXT NOT NULL,

  UNIQUE (
    schedule_entry_id,
    replacement_date
  )
);

CREATE TABLE IF NOT EXISTS app_settings (
  key   TEXT PRIMARY KEY,
  value TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS assignments (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,

  user_id     INTEGER NOT NULL
    REFERENCES users (id),

  course_id   INTEGER NOT NULL
    REFERENCES courses (id)
    ON DELETE CASCADE,

  title       TEXT NOT NULL,
  deadline    TEXT NOT NULL,

  -- Legacy field.
  status      TEXT NOT NULL,

  priority    TEXT NOT NULL,

  teacher_id  INTEGER
    REFERENCES users (id),

  description TEXT NOT NULL DEFAULT '',

  created_at  TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS assignment_recipients (
  assignment_id INTEGER NOT NULL
    REFERENCES assignments (id)
    ON DELETE CASCADE,

  student_id INTEGER NOT NULL
    REFERENCES users (id)
    ON DELETE CASCADE,

  status       TEXT NOT NULL DEFAULT 'assigned',

  completed_at TEXT,

  created_at   TEXT NOT NULL,

  PRIMARY KEY (
    assignment_id,
    student_id
  )
);

CREATE TABLE IF NOT EXISTS files (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,

  user_id    INTEGER NOT NULL
    REFERENCES users (id),

  name       TEXT NOT NULL,
  mime_type  TEXT NOT NULL,
  size       INTEGER NOT NULL,
  path       TEXT NOT NULL,
  created_at TEXT NOT NULL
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


# =========================================================
# MIGRATION HELPERS
# =========================================================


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


# =========================================================
# USERS
# =========================================================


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

_ensure_column(
    "users",
    "admission_year INTEGER",
)


# =========================================================
# GROUPS
# =========================================================


_ensure_column(
    "groups",
    "admission_year INTEGER",
)


# =========================================================
# COURSES
# =========================================================


_ensure_column(
    "courses",
    "code TEXT NOT NULL DEFAULT ''",
)

_ensure_column(
    "courses",
    "teacher_id INTEGER REFERENCES users(id)",
)


# =========================================================
# SCHEDULE
# =========================================================


_ensure_column(
    "schedule_entries",
    "teacher_id INTEGER REFERENCES users(id)",
)

_ensure_column(
    "schedule_entries",
    "session_type TEXT NOT NULL DEFAULT 'lecture'",
)


# =========================================================
# REPLACEMENTS
# =========================================================


_ensure_column(
    "schedule_replacements",
    "swap_id TEXT",
)

_ensure_column(
    "schedule_replacements",
    "session_type TEXT NOT NULL DEFAULT 'lecture'",
)


# =========================================================
# ASSIGNMENTS
# =========================================================


_ensure_column(
    "assignments",
    "teacher_id INTEGER REFERENCES users(id)",
)

_ensure_column(
    "assignments",
    "description TEXT NOT NULL DEFAULT ''",
)


# =========================================================
# INDEXES
# =========================================================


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

conn.execute(
    """
    CREATE INDEX IF NOT EXISTS
    idx_schedule_teacher_id
    ON schedule_entries(teacher_id)
    """
)

conn.execute(
    """
    CREATE INDEX IF NOT EXISTS
    idx_schedule_session_type
    ON schedule_entries(session_type)
    """
)

conn.execute(
    """
    CREATE INDEX IF NOT EXISTS
    idx_schedule_entry_groups_group
    ON schedule_entry_groups(group_id)
    """
)

conn.execute(
    """
    CREATE INDEX IF NOT EXISTS
    idx_schedule_replacements_date
    ON schedule_replacements(replacement_date)
    """
)

conn.execute(
    """
    CREATE INDEX IF NOT EXISTS
    idx_schedule_replacements_entry
    ON schedule_replacements(schedule_entry_id)
    """
)

conn.execute(
    """
    CREATE INDEX IF NOT EXISTS
    idx_schedule_replacements_teacher
    ON schedule_replacements(teacher_id)
    """
)

conn.execute(
    """
    CREATE INDEX IF NOT EXISTS
    idx_schedule_replacements_swap
    ON schedule_replacements(swap_id)
    """
)

conn.execute(
    """
    CREATE INDEX IF NOT EXISTS
    idx_assignments_teacher_id
    ON assignments(teacher_id)
    """
)

conn.execute(
    """
    CREATE INDEX IF NOT EXISTS
    idx_assignment_recipients_student_id
    ON assignment_recipients(student_id)
    """
)

conn.execute(
    """
    CREATE INDEX IF NOT EXISTS
    idx_assignment_recipients_assignment_id
    ON assignment_recipients(assignment_id)
    """
)


# =========================================================
# INITIAL DATA
# =========================================================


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
          admission_year,
          created_at
        )
        VALUES (?, ?, ?, ?, ?, ?)
        """,
        (
            "TI-236",
            "FCIM",
            "Software Engineering and Automation",
            3,
            2023,
            now_iso(),
        ),
    )


def _migrate_demo_student():
    group = conn.execute(
        """
        SELECT
          id,
          admission_year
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
          department = ?,
          admission_year = COALESCE(
            admission_year,
            ?
          )
        WHERE email = ?
        """,
        (
            group["id"],
            "FCIM",
            "Software Engineering and Automation",
            group["admission_year"],
            "student@test.md",
        ),
    )


def _migrate_student_admission_years():
    conn.execute(
        """
        UPDATE users
        SET admission_year = (
          SELECT g.admission_year
          FROM groups g
          WHERE g.id = users.group_id
        )
        WHERE role = 'student'
          AND admission_year IS NULL
          AND group_id IS NOT NULL
          AND EXISTS (
            SELECT 1
            FROM groups g
            WHERE g.id = users.group_id
              AND g.admission_year IS NOT NULL
          )
        """
    )


def _seed_app_settings():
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


# =========================================================
# COURSE MIGRATION
# =========================================================


def _migrate_course_teachers():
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
            course["teacher"]
            or ""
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


# =========================================================
# SCHEDULE MIGRATION
# =========================================================


def _migrate_schedule_groups():
    rows = conn.execute(
        """
        SELECT
          id,
          group_id
        FROM schedule_entries
        """
    ).fetchall()

    for row in rows:
        conn.execute(
            """
            INSERT OR IGNORE INTO schedule_entry_groups (
              schedule_entry_id,
              group_id
            )
            VALUES (?, ?)
            """,
            (
                row["id"],
                row["group_id"],
            ),
        )


def _migrate_schedule_teachers():
    conn.execute(
        """
        UPDATE schedule_entries
        SET teacher_id = (
          SELECT c.teacher_id
          FROM courses c
          WHERE c.id = schedule_entries.course_id
        )
        WHERE teacher_id IS NULL
        """
    )


def _migrate_replacement_types():
    conn.execute(
        """
        UPDATE schedule_replacements
        SET session_type = (
          SELECT se.session_type
          FROM schedule_entries se
          WHERE se.id =
            schedule_replacements.schedule_entry_id
        )
        WHERE session_type IS NULL
           OR session_type = ''
        """
    )


# =========================================================
# RUN MIGRATIONS
# =========================================================


_seed_default_group()

_migrate_demo_student()

_migrate_student_admission_years()

_seed_app_settings()

_migrate_course_teachers()

_migrate_course_groups()

_migrate_schedule_groups()

_migrate_schedule_teachers()

_migrate_replacement_types()