# EduPlan schedule.
#
# Schedule is a separate domain entity.
#
# Each entry connects:
#
# Course -> Group -> weekday/time/room -> week type
#
# week_type:
# - all
# - odd
# - even

import sqlite3
import re

from datetime import (
    date,
    datetime,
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


WEEK_TYPES = {
    "all",
    "odd",
    "even",
}


TIME_PATTERN = re.compile(
    r"^(?:[01]\d|2[0-3]):[0-5]\d$"
)


# ---------------------------------------------------------
# Helpers
# ---------------------------------------------------------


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


def _int_field(
    body,
    key: str,
):
    value = body.get(
        key
    )

    if (
        isinstance(value, int)
        and not isinstance(value, bool)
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
        result = int(value)

        return (
            result
            if result > 0
            else None
        )

    except ValueError:
        return None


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


def _validate_entry_fields(
    body,
):
    course_id = _int_field(
        body,
        "courseId",
    )

    group_id = _int_field(
        body,
        "groupId",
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

    week_type = string_field(
        body,
        "weekType",
    )

    if course_id is None:
        raise validation_error(
            "courseId is required"
        )

    if group_id is None:
        raise validation_error(
            "groupId is required"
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

    course = _find_course(
        course_id
    )

    if course is None:
        raise validation_error(
            "courseId does not reference "
            "an existing course"
        )

    group = _find_group(
        group_id
    )

    if group is None:
        raise validation_error(
            "groupId does not reference "
            "an existing group"
        )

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
            "This course is not assigned "
            "to the selected group"
        )

    return (
        course_id,
        group_id,
        weekday,
        start_time,
        end_time,
        room,
        week_type,
    )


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
    }


def _entry_to_json(
    row,
):
    course = conn.execute(
        """
        SELECT *
        FROM courses
        WHERE id = ?
        """,
        (
            row["course_id"],
        ),
    ).fetchone()

    group = conn.execute(
        """
        SELECT *
        FROM groups
        WHERE id = ?
        """,
        (
            row["group_id"],
        ),
    ).fetchone()

    teacher = None

    if (
        course is not None
        and course["teacher_id"]
        is not None
    ):
        teacher = conn.execute(
            """
            SELECT
              id,
              name
            FROM users
            WHERE id = ?
            """,
            (
                course["teacher_id"],
            ),
        ).fetchone()

    return {
        "id": row["id"],

        "courseId": (
            row["course_id"]
        ),

        "course": (
            {
                "id": course["id"],
                "name": course["name"],
                "code": (
                    course["code"] or ""
                ),
            }
            if course is not None
            else None
        ),

        "teacher": (
            {
                "id": teacher["id"],
                "name": teacher["name"],
            }
            if teacher is not None
            else None
        ),

        "group": (
            _group_to_json(group)
            if group is not None
            else None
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
    }


# ---------------------------------------------------------
# Academic week
# ---------------------------------------------------------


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
    raw = request.query_params.get(
        "date"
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


# ---------------------------------------------------------
# Query builders
# ---------------------------------------------------------


def _schedule_rows(
    *,
    role: str,
    user_id: int,
    group_id,
    week_type,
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
            "se.group_id = ?"
        )

        args.append(
            student_group
        )

    elif role == "teacher":
        filters.append(
            "c.teacher_id = ?"
        )

        args.append(
            user_id
        )

        if group_id is not None:
            filters.append(
                "se.group_id = ?"
            )

            args.append(
                group_id
            )

    elif role == "admin":
        if group_id is not None:
            filters.append(
                "se.group_id = ?"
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
        " AND ".join(filters)
        if filters
        else "1 = 1"
    )

    return conn.execute(
        """
        SELECT se.*
        FROM schedule_entries se
        JOIN courses c
          ON c.id = se.course_id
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
          se.start_time
        """,
        tuple(args),
    ).fetchall()


# ---------------------------------------------------------
# Current schedule
# ---------------------------------------------------------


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

    context = _week_context(
        target_date
    )

    group_id = _query_int(
        request,
        "groupId",
    )

    rows = _schedule_rows(
        role=user["role"],
        user_id=user_id,
        group_id=group_id,
        week_type=context[
            "weekType"
        ],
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

            **context,

            "group": group_data,

            "items": [
                _entry_to_json(row)
                for row in rows
            ],
        }
    )


# ---------------------------------------------------------
# Generic schedule listing
# ---------------------------------------------------------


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
        .get("weekType")
    )

    if (
        week_type is not None
        and week_type not in WEEK_TYPES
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
                _entry_to_json(row)
                for row in rows
            ],
            "total": len(rows),
        }
    )


# ---------------------------------------------------------
# Admin create schedule entry
# ---------------------------------------------------------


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
        group_id,
        weekday,
        start_time,
        end_time,
        room,
        week_type,
    ) = _validate_entry_fields(
        body
    )

    try:
        cursor = conn.execute(
            """
            INSERT INTO schedule_entries (
              course_id,
              group_id,
              weekday,
              start_time,
              end_time,
              room,
              week_type,
              created_at
            )
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                course_id,
                group_id,
                weekday,
                start_time,
                end_time,
                room,
                week_type,
                now_iso(),
            ),
        )

    except sqlite3.IntegrityError:
        raise conflict(
            "SCHEDULE_EXISTS",
            "This schedule entry already exists",
        )

    row = _find_entry(
        cursor.lastrowid
    )

    return json_response(
        _entry_to_json(row),
        status=201,
    )


# ---------------------------------------------------------
# Admin update schedule entry
# ---------------------------------------------------------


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
        group_id,
        weekday,
        start_time,
        end_time,
        room,
        week_type,
    ) = _validate_entry_fields(
        body
    )

    try:
        conn.execute(
            """
            UPDATE schedule_entries
            SET
              course_id = ?,
              group_id = ?,
              weekday = ?,
              start_time = ?,
              end_time = ?,
              room = ?,
              week_type = ?
            WHERE id = ?
            """,
            (
                course_id,
                group_id,
                weekday,
                start_time,
                end_time,
                room,
                week_type,
                entry_id,
            ),
        )

    except sqlite3.IntegrityError:
        raise conflict(
            "SCHEDULE_EXISTS",
            "This schedule entry already exists",
        )

    updated = _find_entry(
        entry_id
    )

    return json_response(
        _entry_to_json(updated)
    )


# ---------------------------------------------------------
# Admin delete
# ---------------------------------------------------------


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