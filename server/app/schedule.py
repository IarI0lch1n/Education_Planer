import re
import sqlite3
import uuid

from datetime import (
    date,
    timedelta,
)

from fastapi import (
    APIRouter,
    Depends,
    Request,
    Response,
)

from .auth import (
    require_admin,
    require_auth,
)

from .db import (
    conn,
    now_iso,
)

from .errors import (
    conflict,
    json_response,
    not_found,
    read_json_body,
    string_field,
    validation_error,
)


router = APIRouter()


WEEKDAYS = {
    "Monday",
    "Tuesday",
    "Wednesday",
    "Thursday",
    "Friday",
    "Saturday",
    "Sunday",
}


WEEKDAY_INDEX = {
    "Monday": 0,
    "Tuesday": 1,
    "Wednesday": 2,
    "Thursday": 3,
    "Friday": 4,
    "Saturday": 5,
    "Sunday": 6,
}


WEEK_TYPES = {
    "all",
    "odd",
    "even",
}


SESSION_TYPES = {
    "lecture",
    "seminar",
    "laboratory",
}


TIME_PATTERN = re.compile(
    r"^(?:[01]\d|2[0-3]):[0-5]\d$"
)


# =========================================================
# DATABASE HELPERS
# =========================================================


def _user(
    user_id: int,
):
    return conn.execute(
        """
        SELECT *
        FROM users
        WHERE id = ?
        """,
        (
            user_id,
        ),
    ).fetchone()


def _find_course(
    course_id: int,
):
    return conn.execute(
        """
        SELECT *
        FROM courses
        WHERE id = ?
        """,
        (
            course_id,
        ),
    ).fetchone()


def _find_teacher(
    teacher_id: int,
):
    return conn.execute(
        """
        SELECT *
        FROM users
        WHERE id = ?
          AND role = 'teacher'
        """,
        (
            teacher_id,
        ),
    ).fetchone()


def _find_group(
    group_id: int,
):
    return conn.execute(
        """
        SELECT *
        FROM groups
        WHERE id = ?
        """,
        (
            group_id,
        ),
    ).fetchone()


def _find_entry(
    entry_id: int,
):
    return conn.execute(
        """
        SELECT *
        FROM schedule_entries
        WHERE id = ?
        """,
        (
            entry_id,
        ),
    ).fetchone()


def _find_replacement(
    replacement_id: int,
):
    return conn.execute(
        """
        SELECT *
        FROM schedule_replacements
        WHERE id = ?
        """,
        (
            replacement_id,
        ),
    ).fetchone()


def _replacement_for_date(
    entry_id: int,
    occurrence_date: date,
):
    return conn.execute(
        """
        SELECT *
        FROM schedule_replacements
        WHERE schedule_entry_id = ?
          AND replacement_date = ?
        """,
        (
            entry_id,
            occurrence_date.isoformat(),
        ),
    ).fetchone()


def _swap_rows(
    swap_id: str,
):
    return conn.execute(
        """
        SELECT *
        FROM schedule_replacements
        WHERE swap_id = ?
        ORDER BY
          replacement_date,
          id
        """,
        (
            swap_id,
        ),
    ).fetchall()


def _entry_group_rows(
    entry_id: int,
):
    return conn.execute(
        """
        SELECT g.*
        FROM schedule_entry_groups seg
        JOIN groups g
          ON g.id = seg.group_id
        WHERE seg.schedule_entry_id = ?
        ORDER BY g.name
        """,
        (
            entry_id,
        ),
    ).fetchall()


def _entry_group_ids(
    entry_id: int,
):
    return [
        row["id"]
        for row in _entry_group_rows(
            entry_id
        )
    ]


# =========================================================
# PARSING
# =========================================================


def _int_field(
    body,
    key: str,
):
    value = body.get(
        key
    )

    if (
        isinstance(value, int)
        and not isinstance(
            value,
            bool,
        )
        and value > 0
    ):
        return value

    return None


def _query_int(
    request: Request,
    key: str,
):
    value = request.query_params.get(
        key
    )

    if value is None:
        return None

    try:
        result = int(
            value
        )

        return (
            result
            if result > 0
            else None
        )

    except ValueError:
        return None


def _optional_string(
    body,
    key: str,
):
    value = body.get(
        key
    )

    if value is None:
        return None

    if not isinstance(
        value,
        str,
    ):
        raise validation_error(
            f"{key} must be a string"
        )

    value = value.strip()

    return value or None


def _validate_time(
    value: str,
    field_name: str,
):
    if not TIME_PATTERN.match(
        value
    ):
        raise validation_error(
            f"{field_name} must use HH:MM format"
        )


def _parse_date(
    value,
    field_name="date",
):
    if not isinstance(
        value,
        str,
    ):
        raise validation_error(
            f"{field_name} is required"
        )

    try:
        return date.fromisoformat(
            value
        )

    except ValueError:
        raise validation_error(
            f"{field_name} must use YYYY-MM-DD format"
        )


def _group_ids_from_body(
    body,
):
    raw = body.get(
        "groupIds"
    )

    values = []

    if raw is not None:
        if not isinstance(
            raw,
            list,
        ):
            raise validation_error(
                "groupIds must be an array"
            )

        for item in raw:
            if (
                not isinstance(
                    item,
                    int,
                )
                or isinstance(
                    item,
                    bool,
                )
                or item <= 0
            ):
                raise validation_error(
                    "groupIds must contain positive integers"
                )

            if item not in values:
                values.append(
                    item
                )

    else:
        legacy = _int_field(
            body,
            "groupId",
        )

        if legacy is not None:
            values.append(
                legacy
            )

    if not values:
        raise validation_error(
            "At least one group is required"
        )

    return values


# =========================================================
# JSON
# =========================================================


def _group_to_json(
    row,
):
    return {
        "id": row["id"],
        "name": row["name"],
        "faculty": row["faculty"],
        "department": (
            row["department"]
        ),
        "studyYear": (
            row["study_year"]
        ),
        "admissionYear": (
            row["admission_year"]
        ),
    }


def _course_to_json(
    course,
):
    if course is None:
        return None

    return {
        "id": course["id"],
        "name": course["name"],
        "code": (
            course["code"]
            or ""
        ),
    }


def _teacher_to_json(
    teacher,
):
    if teacher is None:
        return None

    return {
        "id": teacher["id"],
        "name": teacher["name"],
    }


def _entry_teacher(
    row,
    course,
):
    teacher_id = (
        row["teacher_id"]
    )

    if (
        teacher_id is None
        and course is not None
    ):
        teacher_id = (
            course["teacher_id"]
        )

    if teacher_id is None:
        return None

    return _find_teacher(
        teacher_id
    )


def _base_entry_to_json(
    row,
):
    course = _find_course(
        row["course_id"]
    )

    groups = _entry_group_rows(
        row["id"]
    )

    teacher = _entry_teacher(
        row,
        course,
    )

    group_list = [
        _group_to_json(
            group
        )
        for group in groups
    ]

    return {
        "id": row["id"],

        "courseId": (
            row["course_id"]
        ),

        "course": _course_to_json(
            course
        ),

        "teacher": _teacher_to_json(
            teacher
        ),

        # Kept for old Flutter code.
        "group": (
            group_list[0]
            if group_list
            else None
        ),

        "groups": group_list,

        "sessionType": (
            row["session_type"]
            or "lecture"
        ),

        "weekday": (
            row["weekday"]
        ),

        "startTime": (
            row["start_time"]
        ),

        "endTime": (
            row["end_time"]
        ),

        "room": row["room"],

        "weekType": (
            row["week_type"]
        ),

        "isReplacement": False,

        "replacementId": None,

        "replacementDate": None,

        "replacementReason": "",

        "replacementKind": None,

        "swapId": None,

        "original": None,
    }


def _effective_entry_to_json(
    row,
    occurrence_date: date,
):
    base = _base_entry_to_json(
        row
    )

    replacement = (
        _replacement_for_date(
            row["id"],
            occurrence_date,
        )
    )

    if replacement is None:
        return base

    replacement_course = (
        _find_course(
            replacement[
                "course_id"
            ]
        )
    )

    teacher_id = (
        replacement[
            "teacher_id"
        ]
    )

    if (
        teacher_id is None
        and replacement_course
        is not None
    ):
        teacher_id = (
            replacement_course[
                "teacher_id"
            ]
        )

    replacement_teacher = None

    if teacher_id is not None:
        replacement_teacher = (
            _find_teacher(
                teacher_id
            )
        )

    original = {
        "courseId": (
            base["courseId"]
        ),

        "course": (
            base["course"]
        ),

        "teacher": (
            base["teacher"]
        ),

        "groups": (
            base["groups"]
        ),

        "sessionType": (
            base["sessionType"]
        ),

        "startTime": (
            base["startTime"]
        ),

        "endTime": (
            base["endTime"]
        ),

        "room": (
            base["room"]
        ),
    }

    swap_id = (
        replacement["swap_id"]
    )

    return {
        **base,

        "courseId": (
            replacement[
                "course_id"
            ]
        ),

        "course": (
            _course_to_json(
                replacement_course
            )
        ),

        "teacher": (
            _teacher_to_json(
                replacement_teacher
            )
        ),

        "sessionType": (
            replacement[
                "session_type"
            ]
            or base["sessionType"]
        ),

        "startTime": (
            replacement[
                "start_time"
            ]
        ),

        "endTime": (
            replacement[
                "end_time"
            ]
        ),

        "room": (
            replacement["room"]
        ),

        "isReplacement": True,

        "replacementId": (
            replacement["id"]
        ),

        "replacementDate": (
            replacement[
                "replacement_date"
            ]
        ),

        "replacementReason": (
            replacement["reason"]
            or ""
        ),

        "replacementKind": (
            "swap"
            if swap_id
            else "single"
        ),

        "swapId": swap_id,

        "original": original,
    }


def _replacement_to_json(
    replacement,
):
    entry = _find_entry(
        replacement[
            "schedule_entry_id"
        ]
    )

    if entry is None:
        return None

    replacement_date = (
        date.fromisoformat(
            replacement[
                "replacement_date"
            ]
        )
    )

    return {
        "id": (
            replacement["id"]
        ),

        "scheduleEntryId": (
            replacement[
                "schedule_entry_id"
            ]
        ),

        "date": (
            replacement[
                "replacement_date"
            ]
        ),

        "reason": (
            replacement["reason"]
            or ""
        ),

        "kind": (
            "swap"
            if replacement[
                "swap_id"
            ]
            else "single"
        ),

        "swapId": (
            replacement[
                "swap_id"
            ]
        ),

        "original": (
            _base_entry_to_json(
                entry
            )
        ),

        "effective": (
            _effective_entry_to_json(
                entry,
                replacement_date,
            )
        ),
    }


def _swap_to_json(
    swap_id: str,
):
    rows = _swap_rows(
        swap_id
    )

    if not rows:
        return None

    return {
        "id": swap_id,

        "reason": (
            rows[0]["reason"]
            or ""
        ),

        "replacements": [
            _replacement_to_json(
                row
            )
            for row in rows
        ],
    }


# =========================================================
# ACADEMIC WEEK
# =========================================================


def _semester_start_date():
    setting = conn.execute(
        """
        SELECT value
        FROM app_settings
        WHERE key = ?
        """,
        (
            "semester_start_date",
        ),
    ).fetchone()

    if setting is None:
        return date(
            2026,
            9,
            1,
        )

    try:
        return date.fromisoformat(
            setting["value"]
        )

    except ValueError:
        return date(
            2026,
            9,
            1,
        )


def _week_context(
    target_date: date,
):
    start = (
        _semester_start_date()
    )

    days = (
        target_date
        - start
    ).days

    if days < 0:
        week_number = 1

    else:
        week_number = (
            days // 7
        ) + 1

    week_type = (
        "odd"
        if week_number % 2 == 1
        else "even"
    )

    return {
        "semesterStartDate": (
            start.isoformat()
        ),

        "weekNumber": (
            week_number
        ),

        "weekType": (
            week_type
        ),
    }


def _requested_date(
    request: Request,
):
    raw = (
        request.query_params
        .get(
            "date"
        )
    )

    if raw is None:
        return date.today()

    try:
        return date.fromisoformat(
            raw
        )

    except ValueError:
        raise validation_error(
            "date must use YYYY-MM-DD format"
        )


def _monday_for(
    target_date: date,
):
    return (
        target_date
        - timedelta(
            days=target_date.weekday()
        )
    )


def _occurrence_date(
    target_date: date,
    weekday: str,
):
    monday = _monday_for(
        target_date
    )

    return (
        monday
        + timedelta(
            days=WEEKDAY_INDEX[
                weekday
            ]
        )
    )


def _validate_entry_occurrence(
    entry,
    occurrence_date: date,
):
    weekday = (
        occurrence_date
        .strftime(
            "%A"
        )
    )

    if weekday != entry["weekday"]:
        raise validation_error(
            "Selected date does not match "
            "the weekday of this schedule entry"
        )

    week = _week_context(
        occurrence_date
    )

    if (
        entry["week_type"]
        != "all"
        and entry["week_type"]
        != week["weekType"]
    ):
        raise validation_error(
            "This schedule entry is not active "
            "on the selected academic week"
        )


# =========================================================
# VALIDATION
# =========================================================


def _validate_teacher(
    teacher_id: int,
):
    teacher = _find_teacher(
        teacher_id
    )

    if teacher is None:
        raise validation_error(
            "teacherId does not reference "
            "an existing teacher"
        )

    return teacher


def _validate_groups(
    group_ids,
):
    groups = []

    for group_id in group_ids:
        group = _find_group(
            group_id
        )

        if group is None:
            raise validation_error(
                f"Group {group_id} does not exist"
            )

        groups.append(
            group
        )

    return groups


def _ensure_course_for_groups(
    course_id: int,
    group_ids,
):
    course = _find_course(
        course_id
    )

    if course is None:
        raise validation_error(
            "courseId does not reference "
            "an existing course"
        )

    for group_id in group_ids:
        relation = conn.execute(
            """
            SELECT 1
            FROM course_groups
            WHERE course_id = ?
              AND group_id = ?
            """,
            (
                course_id,
                group_id,
            ),
        ).fetchone()

        if relation is None:
            raise validation_error(
                "The selected course is not assigned "
                f"to group {group_id}"
            )

    return course


def _validate_session_groups(
    session_type: str,
    group_ids,
):
    if session_type not in SESSION_TYPES:
        raise validation_error(
            "sessionType must be lecture, "
            "seminar or laboratory"
        )

    if (
        session_type
        in {
            "seminar",
            "laboratory",
        }
        and len(group_ids) != 1
    ):
        raise validation_error(
            "Seminars and laboratories must "
            "contain exactly one group"
        )


def _validate_entry_fields(
    body,
):
    course_id = _int_field(
        body,
        "courseId",
    )

    teacher_id = _int_field(
        body,
        "teacherId",
    )

    group_ids = (
        _group_ids_from_body(
            body
        )
    )

    session_type = (
        string_field(
            body,
            "sessionType",
        )
        or "lecture"
    )

    weekday = string_field(
        body,
        "weekday",
    )

    start_time = string_field(
        body,
        "startTime",
    )

    end_time = string_field(
        body,
        "endTime",
    )

    room = string_field(
        body,
        "room",
    )

    week_type = (
        string_field(
            body,
            "weekType",
        )
        or "all"
    )

    if course_id is None:
        raise validation_error(
            "courseId is required"
        )

    if weekday not in WEEKDAYS:
        raise validation_error(
            "weekday is invalid"
        )

    if start_time is None:
        raise validation_error(
            "startTime is required"
        )

    if end_time is None:
        raise validation_error(
            "endTime is required"
        )

    if room is None:
        raise validation_error(
            "room is required"
        )

    if week_type not in WEEK_TYPES:
        raise validation_error(
            "weekType must be all, odd or even"
        )

    _validate_time(
        start_time,
        "startTime",
    )

    _validate_time(
        end_time,
        "endTime",
    )

    if end_time <= start_time:
        raise validation_error(
            "endTime must be later than startTime"
        )

    _validate_groups(
        group_ids
    )

    _validate_session_groups(
        session_type,
        group_ids,
    )

    course = (
        _ensure_course_for_groups(
            course_id,
            group_ids,
        )
    )

    # If no explicit lesson teacher is given,
    # use course teacher as default.
    if teacher_id is None:
        teacher_id = (
            course["teacher_id"]
        )

    if teacher_id is None:
        raise validation_error(
            "The lesson must have a teacher"
        )

    _validate_teacher(
        teacher_id
    )

    return (
        course_id,
        teacher_id,
        group_ids,
        session_type,
        weekday,
        start_time,
        end_time,
        room,
        week_type,
    )


# =========================================================
# REPLACEMENT VALIDATION
# =========================================================


def _validate_replacement_fields(
    body,
):
    entry_id = _int_field(
        body,
        "scheduleEntryId",
    )

    course_id = _int_field(
        body,
        "courseId",
    )

    teacher_id = _int_field(
        body,
        "teacherId",
    )

    if entry_id is None:
        raise validation_error(
            "scheduleEntryId is required"
        )

    if course_id is None:
        raise validation_error(
            "courseId is required"
        )

    entry = _find_entry(
        entry_id
    )

    if entry is None:
        raise validation_error(
            "scheduleEntryId does not reference "
            "an existing schedule entry"
        )

    replacement_date = (
        _parse_date(
            body.get(
                "date"
            )
        )
    )

    _validate_entry_occurrence(
        entry,
        replacement_date,
    )

    group_ids = (
        _entry_group_ids(
            entry["id"]
        )
    )

    course = (
        _ensure_course_for_groups(
            course_id,
            group_ids,
        )
    )

    session_type = (
        _optional_string(
            body,
            "sessionType",
        )
        or entry["session_type"]
        or "lecture"
    )

    _validate_session_groups(
        session_type,
        group_ids,
    )

    if teacher_id is None:
        teacher_id = (
            course["teacher_id"]
        )

    if teacher_id is None:
        raise validation_error(
            "Replacement lesson must "
            "have a teacher"
        )

    _validate_teacher(
        teacher_id
    )

    start_time = (
        _optional_string(
            body,
            "startTime",
        )
        or entry["start_time"]
    )

    end_time = (
        _optional_string(
            body,
            "endTime",
        )
        or entry["end_time"]
    )

    room = (
        _optional_string(
            body,
            "room",
        )
        or entry["room"]
    )

    reason = (
        _optional_string(
            body,
            "reason",
        )
        or ""
    )

    _validate_time(
        start_time,
        "startTime",
    )

    _validate_time(
        end_time,
        "endTime",
    )

    if end_time <= start_time:
        raise validation_error(
            "endTime must be later than startTime"
        )

    return (
        entry,
        replacement_date,
        course,
        teacher_id,
        session_type,
        start_time,
        end_time,
        room,
        reason,
    )


# =========================================================
# SWAP VALIDATION
# =========================================================


def _validate_swap_fields(
    body,
):
    first_entry_id = _int_field(
        body,
        "firstScheduleEntryId",
    )

    second_entry_id = _int_field(
        body,
        "secondScheduleEntryId",
    )

    if first_entry_id is None:
        raise validation_error(
            "firstScheduleEntryId is required"
        )

    if second_entry_id is None:
        raise validation_error(
            "secondScheduleEntryId is required"
        )

    first_entry = _find_entry(
        first_entry_id
    )

    second_entry = _find_entry(
        second_entry_id
    )

    if first_entry is None:
        raise validation_error(
            "firstScheduleEntryId does not exist"
        )

    if second_entry is None:
        raise validation_error(
            "secondScheduleEntryId does not exist"
        )

    first_date = _parse_date(
        body.get(
            "firstDate"
        ),
        "firstDate",
    )

    second_date = _parse_date(
        body.get(
            "secondDate"
        ),
        "secondDate",
    )

    if (
        first_entry_id
        == second_entry_id
        and first_date
        == second_date
    ):
        raise validation_error(
            "The two swap lessons must be different"
        )

    _validate_entry_occurrence(
        first_entry,
        first_date,
    )

    _validate_entry_occurrence(
        second_entry,
        second_date,
    )

    first_group_ids = set(
        _entry_group_ids(
            first_entry["id"]
        )
    )

    second_group_ids = set(
        _entry_group_ids(
            second_entry["id"]
        )
    )

    # Important:
    # a swap may not silently change
    # the students participating.
    if (
        first_group_ids
        != second_group_ids
    ):
        raise validation_error(
            "Lessons can only be swapped when "
            "they have the same group set"
        )

    first_course = (
        _ensure_course_for_groups(
            first_entry["course_id"],
            list(first_group_ids),
        )
    )

    second_course = (
        _ensure_course_for_groups(
            second_entry["course_id"],
            list(second_group_ids),
        )
    )

    reason = (
        _optional_string(
            body,
            "reason",
        )
        or ""
    )

    return (
        first_entry,
        first_date,
        first_course,

        second_entry,
        second_date,
        second_course,

        reason,
    )


def _effective_teacher_id(
    entry,
    course,
):
    return (
        entry["teacher_id"]
        or course["teacher_id"]
    )


def _insert_swap_rows(
    *,
    swap_id: str,

    first_entry,
    first_date: date,
    first_course,

    second_entry,
    second_date: date,
    second_course,

    reason: str,
):
    first_teacher_id = (
        _effective_teacher_id(
            first_entry,
            first_course,
        )
    )

    second_teacher_id = (
        _effective_teacher_id(
            second_entry,
            second_course,
        )
    )

    # First date receives the complete
    # second lesson.
    conn.execute(
        """
        INSERT INTO schedule_replacements (
          schedule_entry_id,
          replacement_date,
          course_id,
          teacher_id,
          session_type,
          start_time,
          end_time,
          room,
          reason,
          swap_id,
          created_at
        )
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        (
            first_entry["id"],
            first_date.isoformat(),

            second_course["id"],
            second_teacher_id,
            second_entry["session_type"],

            second_entry["start_time"],
            second_entry["end_time"],
            second_entry["room"],

            reason,
            swap_id,
            now_iso(),
        ),
    )

    # Second date receives the complete
    # first lesson.
    conn.execute(
        """
        INSERT INTO schedule_replacements (
          schedule_entry_id,
          replacement_date,
          course_id,
          teacher_id,
          session_type,
          start_time,
          end_time,
          room,
          reason,
          swap_id,
          created_at
        )
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        (
            second_entry["id"],
            second_date.isoformat(),

            first_course["id"],
            first_teacher_id,
            first_entry["session_type"],

            first_entry["start_time"],
            first_entry["end_time"],
            first_entry["room"],

            reason,
            swap_id,
            now_iso(),
        ),
    )


# =========================================================
# SCHEDULE QUERY
# =========================================================


def _schedule_rows(
    *,
    role: str,
    user_id: int,
    group_id,
    week_type,
    teacher_scope=True,
):
    filters = []
    args = []

    if role == "student":
        user = _user(
            user_id
        )

        student_group = (
            user["group_id"]
        )

        if student_group is None:
            return []

        filters.append(
            """
            EXISTS (
              SELECT 1
              FROM schedule_entry_groups seg
              WHERE seg.schedule_entry_id = se.id
                AND seg.group_id = ?
            )
            """
        )

        args.append(
            student_group
        )

    elif (
        role == "teacher"
        and teacher_scope
    ):
        filters.append(
            "se.teacher_id = ?"
        )

        args.append(
            user_id
        )

        if group_id is not None:
            filters.append(
                """
                EXISTS (
                  SELECT 1
                  FROM schedule_entry_groups seg
                  WHERE seg.schedule_entry_id = se.id
                    AND seg.group_id = ?
                )
                """
            )

            args.append(
                group_id
            )

    elif role in {
        "admin",
        "teacher",
    }:
        if group_id is not None:
            filters.append(
                """
                EXISTS (
                  SELECT 1
                  FROM schedule_entry_groups seg
                  WHERE seg.schedule_entry_id = se.id
                    AND seg.group_id = ?
                )
                """
            )

            args.append(
                group_id
            )

    if week_type is not None:
        filters.append(
            """
            (
              se.week_type = 'all'
              OR se.week_type = ?
            )
            """
        )

        args.append(
            week_type
        )

    where = (
        " AND ".join(
            filters
        )
        if filters
        else "1 = 1"
    )

    return conn.execute(
        """
        SELECT se.*
        FROM schedule_entries se
        WHERE
        """
        + where
        + """
        ORDER BY
          CASE se.weekday
            WHEN 'Monday' THEN 1
            WHEN 'Tuesday' THEN 2
            WHEN 'Wednesday' THEN 3
            WHEN 'Thursday' THEN 4
            WHEN 'Friday' THEN 5
            WHEN 'Saturday' THEN 6
            WHEN 'Sunday' THEN 7
            ELSE 8
          END,

          se.start_time,

          CASE se.session_type
            WHEN 'lecture' THEN 1
            WHEN 'seminar' THEN 2
            WHEN 'laboratory' THEN 3
            ELSE 4
          END
        """,
        tuple(
            args
        ),
    ).fetchall()


# =========================================================
# EFFECTIVE CURRENT SCHEDULE
# =========================================================


@router.get(
    "/schedule/current"
)
async def current_schedule(
    request: Request,
    user_id: int = Depends(
        require_auth
    ),
):
    user = _user(
        user_id
    )

    target_date = (
        _requested_date(
            request
        )
    )

    week_context = (
        _week_context(
            target_date
        )
    )

    group_id = _query_int(
        request,
        "groupId",
    )

    rows = _schedule_rows(
        role=user["role"],
        user_id=user_id,
        group_id=group_id,
        week_type=week_context[
            "weekType"
        ],

        # Teacher must temporarily load all
        # entries because a replacement may
        # assign another teacher.
        teacher_scope=(
            user["role"]
            != "teacher"
        ),
    )

    items = []

    for row in rows:
        occurrence = (
            _occurrence_date(
                target_date,
                row["weekday"],
            )
        )

        item = (
            _effective_entry_to_json(
                row,
                occurrence,
            )
        )

        if user["role"] == "teacher":
            teacher = (
                item["teacher"]
            )

            if (
                teacher is None
                or teacher["id"]
                != user_id
            ):
                continue

        items.append(
            item
        )

    group_data = None

    effective_group_id = None

    if user["role"] == "student":
        effective_group_id = (
            user["group_id"]
        )

    elif group_id is not None:
        effective_group_id = (
            group_id
        )

    if effective_group_id is not None:
        group = _find_group(
            effective_group_id
        )

        if group is not None:
            group_data = (
                _group_to_json(
                    group
                )
            )

    return json_response(
        {
            "date": (
                target_date
                .isoformat()
            ),

            **week_context,

            "group": group_data,

            "items": items,
        }
    )


# =========================================================
# BASE SCHEDULE LIST
# =========================================================


@router.get(
    "/schedule"
)
async def list_schedule(
    request: Request,
    user_id: int = Depends(
        require_auth
    ),
):
    user = _user(
        user_id
    )

    group_id = _query_int(
        request,
        "groupId",
    )

    week_type = (
        request.query_params
        .get(
            "weekType"
        )
    )

    if (
        week_type is not None
        and week_type
        not in WEEK_TYPES
    ):
        raise validation_error(
            "weekType must be all, odd or even"
        )

    rows = _schedule_rows(
        role=user["role"],
        user_id=user_id,
        group_id=group_id,
        week_type=week_type,
    )

    return json_response(
        {
            "items": [
                _base_entry_to_json(
                    row
                )
                for row in rows
            ],

            "total": len(
                rows
            ),
        }
    )


# =========================================================
# ADMIN SCHEDULE CRUD
# =========================================================


def _save_entry_groups(
    entry_id: int,
    group_ids,
):
    conn.execute(
        """
        DELETE FROM schedule_entry_groups
        WHERE schedule_entry_id = ?
        """,
        (
            entry_id,
        ),
    )

    for group_id in group_ids:
        conn.execute(
            """
            INSERT INTO schedule_entry_groups (
              schedule_entry_id,
              group_id
            )
            VALUES (?, ?)
            """,
            (
                entry_id,
                group_id,
            ),
        )


@router.post(
    "/admin/schedule"
)
async def create_schedule_entry(
    request: Request,
    admin_id: int = Depends(
        require_admin
    ),
):
    body = await read_json_body(
        request
    )

    if body is None:
        raise validation_error(
            "Body must be a JSON object"
        )

    (
        course_id,
        teacher_id,
        group_ids,
        session_type,
        weekday,
        start_time,
        end_time,
        room,
        week_type,
    ) = _validate_entry_fields(
        body
    )

    primary_group_id = (
        group_ids[0]
    )

    conn.execute(
        "BEGIN"
    )

    try:
        cursor = conn.execute(
            """
            INSERT INTO schedule_entries (
              course_id,
              group_id,
              teacher_id,
              session_type,
              weekday,
              start_time,
              end_time,
              room,
              week_type,
              created_at
            )
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                course_id,
                primary_group_id,
                teacher_id,
                session_type,
                weekday,
                start_time,
                end_time,
                room,
                week_type,
                now_iso(),
            ),
        )

        entry_id = (
            cursor.lastrowid
        )

        _save_entry_groups(
            entry_id,
            group_ids,
        )

        conn.execute(
            "COMMIT"
        )

    except sqlite3.IntegrityError:
        conn.execute(
            "ROLLBACK"
        )

        raise conflict(
            "SCHEDULE_EXISTS",
            "This schedule entry already exists",
        )

    except Exception:
        conn.execute(
            "ROLLBACK"
        )

        raise

    row = _find_entry(
        entry_id
    )

    return json_response(
        _base_entry_to_json(
            row
        ),
        status=201,
    )


@router.put(
    "/admin/schedule/{entry_id}"
)
async def update_schedule_entry(
    entry_id: int,
    request: Request,
    admin_id: int = Depends(
        require_admin
    ),
):
    current = _find_entry(
        entry_id
    )

    if current is None:
        raise not_found(
            "Schedule entry not found"
        )

    body = await read_json_body(
        request
    )

    if body is None:
        raise validation_error(
            "Body must be a JSON object"
        )

    (
        course_id,
        teacher_id,
        group_ids,
        session_type,
        weekday,
        start_time,
        end_time,
        room,
        week_type,
    ) = _validate_entry_fields(
        body
    )

    primary_group_id = (
        group_ids[0]
    )

    conn.execute(
        "BEGIN"
    )

    try:
        conn.execute(
            """
            UPDATE schedule_entries
            SET
              course_id = ?,
              group_id = ?,
              teacher_id = ?,
              session_type = ?,
              weekday = ?,
              start_time = ?,
              end_time = ?,
              room = ?,
              week_type = ?
            WHERE id = ?
            """,
            (
                course_id,
                primary_group_id,
                teacher_id,
                session_type,
                weekday,
                start_time,
                end_time,
                room,
                week_type,
                entry_id,
            ),
        )

        _save_entry_groups(
            entry_id,
            group_ids,
        )

        conn.execute(
            "COMMIT"
        )

    except sqlite3.IntegrityError:
        conn.execute(
            "ROLLBACK"
        )

        raise conflict(
            "SCHEDULE_EXISTS",
            "This schedule entry already exists",
        )

    except Exception:
        conn.execute(
            "ROLLBACK"
        )

        raise

    updated = _find_entry(
        entry_id
    )

    return json_response(
        _base_entry_to_json(
            updated
        )
    )


@router.delete(
    "/admin/schedule/{entry_id}"
)
async def delete_schedule_entry(
    entry_id: int,
    admin_id: int = Depends(
        require_admin
    ),
):
    row = _find_entry(
        entry_id
    )

    if row is None:
        raise not_found(
            "Schedule entry not found"
        )

    conn.execute(
        """
        DELETE FROM schedule_entries
        WHERE id = ?
        """,
        (
            entry_id,
        ),
    )

    return Response(
        status_code=204
    )


# =========================================================
# REPLACEMENTS LIST
# =========================================================


@router.get(
    "/admin/schedule/replacements"
)
async def list_replacements(
    request: Request,
    admin_id: int = Depends(
        require_admin
    ),
):
    group_id = _query_int(
        request,
        "groupId",
    )

    date_from = (
        request.query_params
        .get(
            "from"
        )
    )

    date_to = (
        request.query_params
        .get(
            "to"
        )
    )

    filters = []
    args = []

    if group_id is not None:
        filters.append(
            """
            EXISTS (
              SELECT 1
              FROM schedule_entry_groups seg
              WHERE seg.schedule_entry_id =
                sr.schedule_entry_id
                AND seg.group_id = ?
            )
            """
        )

        args.append(
            group_id
        )

    if date_from is not None:
        parsed = _parse_date(
            date_from,
            "from",
        )

        filters.append(
            "sr.replacement_date >= ?"
        )

        args.append(
            parsed.isoformat()
        )

    if date_to is not None:
        parsed = _parse_date(
            date_to,
            "to",
        )

        filters.append(
            "sr.replacement_date <= ?"
        )

        args.append(
            parsed.isoformat()
        )

    where = (
        " AND ".join(
            filters
        )
        if filters
        else "1 = 1"
    )

    rows = conn.execute(
        """
        SELECT sr.*
        FROM schedule_replacements sr
        WHERE
        """
        + where
        + """
        ORDER BY
          sr.replacement_date,
          sr.start_time
        """,
        tuple(
            args
        ),
    ).fetchall()

    return json_response(
        {
            "items": [
                _replacement_to_json(
                    row
                )
                for row in rows
            ],

            "total": len(
                rows
            ),
        }
    )


# =========================================================
# SINGLE REPLACEMENT
# =========================================================


@router.post(
    "/admin/schedule/replacements"
)
async def create_replacement(
    request: Request,
    admin_id: int = Depends(
        require_admin
    ),
):
    body = await read_json_body(
        request
    )

    if body is None:
        raise validation_error(
            "Body must be a JSON object"
        )

    (
        entry,
        replacement_date,
        course,
        teacher_id,
        session_type,
        start_time,
        end_time,
        room,
        reason,
    ) = _validate_replacement_fields(
        body
    )

    try:
        cursor = conn.execute(
            """
            INSERT INTO schedule_replacements (
              schedule_entry_id,
              replacement_date,
              course_id,
              teacher_id,
              session_type,
              start_time,
              end_time,
              room,
              reason,
              swap_id,
              created_at
            )
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, NULL, ?)
            """,
            (
                entry["id"],
                replacement_date
                .isoformat(),

                course["id"],
                teacher_id,
                session_type,

                start_time,
                end_time,
                room,

                reason,

                now_iso(),
            ),
        )

    except sqlite3.IntegrityError:
        raise conflict(
            "REPLACEMENT_EXISTS",
            "A replacement already exists "
            "for this lesson and date",
        )

    replacement = (
        _find_replacement(
            cursor.lastrowid
        )
    )

    return json_response(
        _replacement_to_json(
            replacement
        ),
        status=201,
    )


@router.put(
    "/admin/schedule/replacements/{replacement_id}"
)
async def update_replacement(
    replacement_id: int,
    request: Request,
    admin_id: int = Depends(
        require_admin
    ),
):
    current = _find_replacement(
        replacement_id
    )

    if current is None:
        raise not_found(
            "Schedule replacement not found"
        )

    if current["swap_id"]:
        raise conflict(
            "SWAP_REPLACEMENT",
            "This replacement belongs to "
            "a lesson swap. Edit the swap instead.",
        )

    body = await read_json_body(
        request
    )

    if body is None:
        raise validation_error(
            "Body must be a JSON object"
        )

    (
        entry,
        replacement_date,
        course,
        teacher_id,
        session_type,
        start_time,
        end_time,
        room,
        reason,
    ) = _validate_replacement_fields(
        body
    )

    try:
        conn.execute(
            """
            UPDATE schedule_replacements
            SET
              schedule_entry_id = ?,
              replacement_date = ?,
              course_id = ?,
              teacher_id = ?,
              session_type = ?,
              start_time = ?,
              end_time = ?,
              room = ?,
              reason = ?
            WHERE id = ?
            """,
            (
                entry["id"],
                replacement_date
                .isoformat(),

                course["id"],
                teacher_id,
                session_type,

                start_time,
                end_time,
                room,

                reason,

                replacement_id,
            ),
        )

    except sqlite3.IntegrityError:
        raise conflict(
            "REPLACEMENT_EXISTS",
            "A replacement already exists "
            "for this lesson and date",
        )

    updated = _find_replacement(
        replacement_id
    )

    return json_response(
        _replacement_to_json(
            updated
        )
    )


@router.delete(
    "/admin/schedule/replacements/{replacement_id}"
)
async def delete_replacement(
    replacement_id: int,
    admin_id: int = Depends(
        require_admin
    ),
):
    replacement = (
        _find_replacement(
            replacement_id
        )
    )

    if replacement is None:
        raise not_found(
            "Schedule replacement not found"
        )

    if replacement["swap_id"]:
        raise conflict(
            "SWAP_REPLACEMENT",
            "This replacement belongs to "
            "a lesson swap. Delete the swap instead.",
        )

    conn.execute(
        """
        DELETE FROM schedule_replacements
        WHERE id = ?
        """,
        (
            replacement_id,
        ),
    )

    return Response(
        status_code=204
    )


# =========================================================
# SWAPS
# =========================================================


@router.get(
    "/admin/schedule/swaps"
)
async def list_swaps(
    admin_id: int = Depends(
        require_admin
    ),
):
    rows = conn.execute(
        """
        SELECT DISTINCT swap_id
        FROM schedule_replacements
        WHERE swap_id IS NOT NULL
        ORDER BY swap_id
        """
    ).fetchall()

    items = [
        _swap_to_json(
            row["swap_id"]
        )
        for row in rows
    ]

    return json_response(
        {
            "items": items,
            "total": len(
                items
            ),
        }
    )


@router.post(
    "/admin/schedule/swaps"
)
async def create_swap(
    request: Request,
    admin_id: int = Depends(
        require_admin
    ),
):
    body = await read_json_body(
        request
    )

    if body is None:
        raise validation_error(
            "Body must be a JSON object"
        )

    (
        first_entry,
        first_date,
        first_course,

        second_entry,
        second_date,
        second_course,

        reason,
    ) = _validate_swap_fields(
        body
    )

    swap_id = str(
        uuid.uuid4()
    )

    conn.execute(
        "BEGIN"
    )

    try:
        _insert_swap_rows(
            swap_id=swap_id,

            first_entry=first_entry,
            first_date=first_date,
            first_course=first_course,

            second_entry=second_entry,
            second_date=second_date,
            second_course=second_course,

            reason=reason,
        )

        conn.execute(
            "COMMIT"
        )

    except sqlite3.IntegrityError:
        conn.execute(
            "ROLLBACK"
        )

        raise conflict(
            "REPLACEMENT_EXISTS",
            "One of the selected lessons already "
            "has a replacement on that date",
        )

    except Exception:
        conn.execute(
            "ROLLBACK"
        )

        raise

    return json_response(
        _swap_to_json(
            swap_id
        ),
        status=201,
    )


@router.put(
    "/admin/schedule/swaps/{swap_id}"
)
async def update_swap(
    swap_id: str,
    request: Request,
    admin_id: int = Depends(
        require_admin
    ),
):
    existing = _swap_rows(
        swap_id
    )

    if len(existing) != 2:
        raise not_found(
            "Schedule swap not found"
        )

    body = await read_json_body(
        request
    )

    if body is None:
        raise validation_error(
            "Body must be a JSON object"
        )

    (
        first_entry,
        first_date,
        first_course,

        second_entry,
        second_date,
        second_course,

        reason,
    ) = _validate_swap_fields(
        body
    )

    conn.execute(
        "BEGIN"
    )

    try:
        conn.execute(
            """
            DELETE FROM schedule_replacements
            WHERE swap_id = ?
            """,
            (
                swap_id,
            ),
        )

        _insert_swap_rows(
            swap_id=swap_id,

            first_entry=first_entry,
            first_date=first_date,
            first_course=first_course,

            second_entry=second_entry,
            second_date=second_date,
            second_course=second_course,

            reason=reason,
        )

        conn.execute(
            "COMMIT"
        )

    except sqlite3.IntegrityError:
        conn.execute(
            "ROLLBACK"
        )

        raise conflict(
            "REPLACEMENT_EXISTS",
            "One of the selected lessons already "
            "has a replacement on that date",
        )

    except Exception:
        conn.execute(
            "ROLLBACK"
        )

        raise

    return json_response(
        _swap_to_json(
            swap_id
        )
    )


@router.delete(
    "/admin/schedule/swaps/{swap_id}"
)
async def delete_swap(
    swap_id: str,
    admin_id: int = Depends(
        require_admin
    ),
):
    rows = _swap_rows(
        swap_id
    )

    if len(rows) != 2:
        raise not_found(
            "Schedule swap not found"
        )

    conn.execute(
        """
        DELETE FROM schedule_replacements
        WHERE swap_id = ?
        """,
        (
            swap_id,
        ),
    )

    return Response(
        status_code=204
    )