# EduPlan courses.
#
# Final architecture:
#
# Teacher -> Course <-> Group
#
# Schedule data is no longer conceptually part of Course.
# It lives in schedule_entries.
#
# Legacy teacher/room/weekday/startTime fields are preserved
# temporarily so the Lab 5 conformance suite still passes.

from typing import Optional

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


# ---------------------------------------------------------
# Helpers
# ---------------------------------------------------------


def _int_or(
    value: Optional[str],
    default: int,
) -> int:
    try:
        return int(value)
    except (
        TypeError,
        ValueError,
    ):
        return default


def _int_field(
    body,
    key: str,
) -> Optional[int]:
    value = body.get(key)

    if (
        isinstance(value, int)
        and not isinstance(value, bool)
    ):
        return value

    return None


def _int_list_field(
    body,
    key: str,
) -> Optional[list[int]]:
    value = body.get(key)

    if not isinstance(value, list):
        return None

    result = []

    for item in value:
        if (
            not isinstance(item, int)
            or isinstance(item, bool)
        ):
            return None

        if item <= 0:
            return None

        result.append(item)

    return result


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


def _group_to_json(
    group,
) -> dict:
    return {
        "id": group["id"],
        "name": group["name"],
        "faculty": group["faculty"],
        "department": (
            group["department"]
        ),
        "studyYear": (
            group["study_year"]
        ),
    }


def _course_groups(
    course_id: int,
) -> list[dict]:
    rows = conn.execute(
        """
        SELECT g.*
        FROM groups g
        JOIN course_groups cg
          ON cg.group_id = g.id
        WHERE cg.course_id = ?
        ORDER BY g.name
        """,
        (
            course_id,
        ),
    ).fetchall()

    return [
        _group_to_json(row)
        for row in rows
    ]


def _teacher_for_course(
    row,
):
    teacher_id = row["teacher_id"]

    if teacher_id is None:
        return None

    return _find_teacher(
        teacher_id
    )


def _first_schedule(
    course_id: int,
):
    return conn.execute(
        """
        SELECT *
        FROM schedule_entries
        WHERE course_id = ?
        ORDER BY
          CASE weekday
            WHEN 'Monday' THEN 1
            WHEN 'Tuesday' THEN 2
            WHEN 'Wednesday' THEN 3
            WHEN 'Thursday' THEN 4
            WHEN 'Friday' THEN 5
            WHEN 'Saturday' THEN 6
            WHEN 'Sunday' THEN 7
            ELSE 8
          END,
          start_time
        LIMIT 1
        """,
        (
            course_id,
        ),
    ).fetchone()


def _to_json(
    row,
) -> dict:
    teacher = _teacher_for_course(
        row
    )

    groups = _course_groups(
        row["id"]
    )

    schedule = _first_schedule(
        row["id"]
    )

    if teacher is not None:
        teacher_name = teacher["name"]
        teacher_id = teacher["id"]
    else:
        teacher_name = (
            row["teacher"] or ""
        )
        teacher_id = None

    # Compatibility:
    # old Flutter/L5 expects these strings directly
    # on the Course object.
    if schedule is not None:
        room = schedule["room"]
        weekday = schedule["weekday"]
        start_time = (
            schedule["start_time"]
        )
    else:
        room = row["room"] or ""
        weekday = row["weekday"] or ""
        start_time = (
            row["start_time"] or ""
        )

    return {
        "id": row["id"],
        "name": row["name"],
        "code": row["code"] or "",

        "teacherId": teacher_id,
        "teacher": teacher_name,

        "groups": groups,

        # Legacy compatibility fields.
        "room": room,
        "weekday": weekday,
        "startTime": start_time,
    }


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


def _can_view_course(
    user,
    course,
) -> bool:
    if user["role"] == "admin":
        return True

    if user["role"] == "teacher":
        return (
            course["teacher_id"]
            == user["id"]
            or course["user_id"]
            == user["id"]
        )

    group_id = user["group_id"]

    if group_id is not None:
        relation = conn.execute(
            """
            SELECT 1
            FROM course_groups
            WHERE course_id = ?
              AND group_id = ?
            """,
            (
                course["id"],
                group_id,
            ),
        ).fetchone()

        if relation is not None:
            return True

    # Legacy L5 ownership.
    return (
        course["user_id"]
        == user["id"]
    )


def _validate_groups(
    group_ids: list[int],
):
    if not group_ids:
        raise validation_error(
            "At least one groupId is required"
        )

    for group_id in group_ids:
        if _find_group(group_id) is None:
            raise validation_error(
                f"Group {group_id} does not exist"
            )


def _set_course_groups(
    course_id: int,
    group_ids: list[int],
):
    conn.execute(
        """
        DELETE FROM course_groups
        WHERE course_id = ?
        """,
        (
            course_id,
        ),
    )

    for group_id in group_ids:
        conn.execute(
            """
            INSERT INTO course_groups (
              course_id,
              group_id
            )
            VALUES (?, ?)
            """,
            (
                course_id,
                group_id,
            ),
        )


def _course_code_exists(
    code: str,
    ignore_id: Optional[int] = None,
) -> bool:
    if ignore_id is None:
        row = conn.execute(
            """
            SELECT id
            FROM courses
            WHERE code = ?
            """,
            (
                code,
            ),
        ).fetchone()
    else:
        row = conn.execute(
            """
            SELECT id
            FROM courses
            WHERE code = ?
              AND id != ?
            """,
            (
                code,
                ignore_id,
            ),
        ).fetchone()

    return row is not None


# ---------------------------------------------------------
# Course listing
# ---------------------------------------------------------


@router.get(
    "/courses"
)
async def list_courses(
    request: Request,
    user_id: int = Depends(
        require_auth
    ),
):
    """
    Role-aware courses.

    Student:
      courses connected to the student's group,
      plus legacy owned courses.

    Teacher:
      courses assigned to the teacher.

    Admin:
      all courses.

    Legacy conformance users without a group:
      their old user_id-owned courses.
    """
    user = _user(
        user_id
    )

    query = request.query_params

    page = max(
        _int_or(
            query.get("page"),
            1,
        ),
        1,
    )

    limit = min(
        max(
            _int_or(
                query.get("limit"),
                20,
            ),
            1,
        ),
        100,
    )

    search = (
        query
        .get("search", "")
        .strip()
    )

    pattern = (
        "%"
        + search
        + "%"
    )

    base_search = """
        (
          c.name LIKE ?
          OR c.code LIKE ?
          OR c.teacher LIKE ?
          OR EXISTS (
            SELECT 1
            FROM users t
            WHERE t.id = c.teacher_id
              AND t.name LIKE ?
          )
          OR c.room LIKE ?
          OR c.weekday LIKE ?
          OR c.start_time LIKE ?
        )
    """

    search_args = [
        pattern,
        pattern,
        pattern,
        pattern,
        pattern,
        pattern,
        pattern,
    ]

    if user["role"] == "admin":
        scope = "1 = 1"
        scope_args = []

    elif user["role"] == "teacher":
        scope = """
            (
              c.teacher_id = ?
              OR c.user_id = ?
            )
        """

        scope_args = [
            user_id,
            user_id,
        ]

    elif user["group_id"] is not None:
        scope = """
            (
              c.user_id = ?
              OR EXISTS (
                SELECT 1
                FROM course_groups cg
                WHERE cg.course_id = c.id
                  AND cg.group_id = ?
              )
            )
        """

        scope_args = [
            user_id,
            user["group_id"],
        ]

    else:
        scope = """
            c.user_id = ?
        """

        scope_args = [
            user_id,
        ]

    where = (
        scope
        + " AND "
        + base_search
    )

    args = (
        scope_args
        + search_args
    )

    total = conn.execute(
        """
        SELECT COUNT(*) AS n
        FROM courses c
        WHERE
        """
        + where,
        tuple(args),
    ).fetchone()["n"]

    rows = conn.execute(
        """
        SELECT c.*
        FROM courses c
        WHERE
        """
        + where
        + """
        ORDER BY c.id DESC
        LIMIT ? OFFSET ?
        """,
        tuple(
            args
            + [
                limit,
                (page - 1) * limit,
            ]
        ),
    ).fetchall()

    return json_response(
        {
            "items": [
                _to_json(row)
                for row in rows
            ],
            "page": page,
            "limit": limit,
            "total": total,
        }
    )


# ---------------------------------------------------------
# Legacy L5 create route
# ---------------------------------------------------------


@router.post(
    "/courses"
)
async def create_legacy_course(
    request: Request,
    user_id: int = Depends(
        require_auth
    ),
):
    """
    Legacy Lab 5 endpoint.

    It is intentionally kept so the previous
    conformance contract still works.

    Final admin UI uses POST /admin/courses.
    """
    body = await read_json_body(
        request
    )

    if body is None:
        raise validation_error(
            "Body must be a JSON object"
        )

    name = string_field(
        body,
        "name",
    )

    teacher_name = string_field(
        body,
        "teacher",
    )

    room = string_field(
        body,
        "room",
    )

    weekday = string_field(
        body,
        "weekday",
    )

    start_time = string_field(
        body,
        "startTime",
    )

    if name is None:
        raise validation_error(
            "name is required"
        )

    if teacher_name is None:
        raise validation_error(
            "teacher is required"
        )

    if room is None:
        raise validation_error(
            "room is required"
        )

    if weekday is None:
        raise validation_error(
            "weekday is required"
        )

    if start_time is None:
        raise validation_error(
            "startTime is required"
        )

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

    teacher_id = (
        teacher["id"]
        if teacher is not None
        else None
    )

    cursor = conn.execute(
        """
        INSERT INTO courses (
          user_id,
          name,
          teacher,
          room,
          weekday,
          start_time,
          code,
          teacher_id,
          created_at
        )
        VALUES (?, ?, ?, ?, ?, ?, '', ?, ?)
        """,
        (
            user_id,
            name,
            teacher_name,
            room,
            weekday,
            start_time,
            teacher_id,
            now_iso(),
        ),
    )

    row = _find_course(
        cursor.lastrowid
    )

    return json_response(
        _to_json(row),
        status=201,
    )


# ---------------------------------------------------------
# Course details
# ---------------------------------------------------------


@router.get(
    "/courses/{course_id}"
)
async def get_course(
    course_id: int,
    user_id: int = Depends(
        require_auth
    ),
):
    row = _find_course(
        course_id
    )

    if row is None:
        raise not_found(
            "Course not found"
        )

    user = _user(
        user_id
    )

    if not _can_view_course(
        user,
        row,
    ):
        raise not_found(
            "Course not found"
        )

    return json_response(
        _to_json(row)
    )


# ---------------------------------------------------------
# Legacy update
# ---------------------------------------------------------


@router.put(
    "/courses/{course_id}"
)
async def update_legacy_course(
    course_id: int,
    request: Request,
    user_id: int = Depends(
        require_auth
    ),
):
    row = _find_course(
        course_id
    )

    if (
        row is None
        or (
            row["user_id"] != user_id
            and _user(user_id)["role"]
            != "admin"
        )
    ):
        raise not_found(
            "Course not found"
        )

    body = await read_json_body(
        request
    )

    if body is None:
        raise validation_error(
            "Body must be a JSON object"
        )

    name = string_field(
        body,
        "name",
    )

    teacher_name = string_field(
        body,
        "teacher",
    )

    room = string_field(
        body,
        "room",
    )

    weekday = string_field(
        body,
        "weekday",
    )

    start_time = string_field(
        body,
        "startTime",
    )

    if name is None:
        raise validation_error(
            "name is required"
        )

    if teacher_name is None:
        raise validation_error(
            "teacher is required"
        )

    if room is None:
        raise validation_error(
            "room is required"
        )

    if weekday is None:
        raise validation_error(
            "weekday is required"
        )

    if start_time is None:
        raise validation_error(
            "startTime is required"
        )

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

    teacher_id = (
        teacher["id"]
        if teacher is not None
        else None
    )

    conn.execute(
        """
        UPDATE courses
        SET
          name = ?,
          teacher = ?,
          room = ?,
          weekday = ?,
          start_time = ?,
          teacher_id = ?
        WHERE id = ?
        """,
        (
            name,
            teacher_name,
            room,
            weekday,
            start_time,
            teacher_id,
            course_id,
        ),
    )

    updated = _find_course(
        course_id
    )

    return json_response(
        _to_json(updated)
    )


# ---------------------------------------------------------
# Legacy delete
# ---------------------------------------------------------


@router.delete(
    "/courses/{course_id}"
)
async def delete_legacy_course(
    course_id: int,
    user_id: int = Depends(
        require_auth
    ),
):
    row = _find_course(
        course_id
    )

    if row is None:
        raise not_found(
            "Course not found"
        )

    user = _user(
        user_id
    )

    if (
        row["user_id"] != user_id
        and user["role"] != "admin"
    ):
        raise not_found(
            "Course not found"
        )

    conn.execute(
        """
        DELETE FROM courses
        WHERE id = ?
        """,
        (
            course_id,
        ),
    )

    return Response(
        status_code=204
    )


# ---------------------------------------------------------
# Final-project admin course creation
# ---------------------------------------------------------


@router.post(
    "/admin/courses"
)
async def admin_create_course(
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

    name = string_field(
        body,
        "name",
    )

    code = string_field(
        body,
        "code",
    )

    teacher_id = _int_field(
        body,
        "teacherId",
    )

    group_ids = _int_list_field(
        body,
        "groupIds",
    )

    if name is None:
        raise validation_error(
            "name is required"
        )

    if code is None:
        raise validation_error(
            "code is required"
        )

    if teacher_id is None:
        raise validation_error(
            "teacherId is required"
        )

    if group_ids is None:
        raise validation_error(
            "groupIds must be an array of integers"
        )

    teacher = _find_teacher(
        teacher_id
    )

    if teacher is None:
        raise validation_error(
            "teacherId does not reference "
            "an existing teacher"
        )

    _validate_groups(
        group_ids
    )

    if _course_code_exists(code):
        raise conflict(
            "COURSE_CODE_EXISTS",
            "A course with this code "
            "already exists",
        )

    cursor = conn.execute(
        """
        INSERT INTO courses (
          user_id,
          name,
          teacher,
          room,
          weekday,
          start_time,
          code,
          teacher_id,
          created_at
        )
        VALUES (?, ?, ?, '', '', '', ?, ?, ?)
        """,
        (
            teacher_id,
            name,
            teacher["name"],
            code,
            teacher_id,
            now_iso(),
        ),
    )

    course_id = (
        cursor.lastrowid
    )

    _set_course_groups(
        course_id,
        group_ids,
    )

    row = _find_course(
        course_id
    )

    return json_response(
        _to_json(row),
        status=201,
    )


# ---------------------------------------------------------
# Final-project admin course update
# ---------------------------------------------------------


@router.put(
    "/admin/courses/{course_id}"
)
async def admin_update_course(
    course_id: int,
    request: Request,
    admin_id: int = Depends(
        require_admin
    ),
):
    row = _find_course(
        course_id
    )

    if row is None:
        raise not_found(
            "Course not found"
        )

    body = await read_json_body(
        request
    )

    if body is None:
        raise validation_error(
            "Body must be a JSON object"
        )

    name = string_field(
        body,
        "name",
    )

    code = string_field(
        body,
        "code",
    )

    teacher_id = _int_field(
        body,
        "teacherId",
    )

    group_ids = _int_list_field(
        body,
        "groupIds",
    )

    if name is None:
        raise validation_error(
            "name is required"
        )

    if code is None:
        raise validation_error(
            "code is required"
        )

    if teacher_id is None:
        raise validation_error(
            "teacherId is required"
        )

    if group_ids is None:
        raise validation_error(
            "groupIds must be an array of integers"
        )

    teacher = _find_teacher(
        teacher_id
    )

    if teacher is None:
        raise validation_error(
            "teacherId does not reference "
            "an existing teacher"
        )

    _validate_groups(
        group_ids
    )

    if _course_code_exists(
        code,
        ignore_id=course_id,
    ):
        raise conflict(
            "COURSE_CODE_EXISTS",
            "A course with this code "
            "already exists",
        )

    conn.execute(
        """
        UPDATE courses
        SET
          user_id = ?,
          name = ?,
          teacher = ?,
          code = ?,
          teacher_id = ?
        WHERE id = ?
        """,
        (
            teacher_id,
            name,
            teacher["name"],
            code,
            teacher_id,
            course_id,
        ),
    )

    _set_course_groups(
        course_id,
        group_ids,
    )

    updated = _find_course(
        course_id
    )

    return json_response(
        _to_json(updated)
    )


@router.delete(
    "/admin/courses/{course_id}"
)
async def admin_delete_course(
    course_id: int,
    admin_id: int = Depends(
        require_admin
    ),
):
    row = _find_course(
        course_id
    )

    if row is None:
        raise not_found(
            "Course not found"
        )

    conn.execute(
        """
        DELETE FROM courses
        WHERE id = ?
        """,
        (
            course_id,
        ),
    )

    return Response(
        status_code=204
    )