# EduPlan assignments.
#
# Final architecture:
#
# Teacher
#   -> Assignment
#       -> assignment_recipients
#           -> Student
#               -> assigned / completed
#
# Legacy Lab 5 CRUD is preserved for regression compatibility.

from typing import Optional

from fastapi import (
    APIRouter,
    Depends,
    Request,
    Response,
)

from .auth import (
    require_auth,
    require_role,
)

from .db import (
    conn,
    now_iso,
)

from .errors import (
    forbidden,
    json_response,
    not_found,
    read_json_body,
    string_field,
    validation_error,
)


router = APIRouter()


require_teacher = require_role(
    "teacher"
)


PRIORITIES = {
    "Low",
    "Medium",
    "High",
}


# ---------------------------------------------------------
# Generic helpers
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


def _find_assignment(
    assignment_id: int,
):
    return conn.execute(
        """
        SELECT *
        FROM assignments
        WHERE id = ?
        """,
        (
            assignment_id,
        ),
    ).fetchone()


def _find_legacy_assignment(
    user_id: int,
    assignment_id: int,
):
    return conn.execute(
        """
        SELECT *
        FROM assignments
        WHERE id = ?
          AND user_id = ?
          AND teacher_id IS NULL
        """,
        (
            assignment_id,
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


def _find_student(
    student_id: int,
):
    return conn.execute(
        """
        SELECT *
        FROM users
        WHERE id = ?
          AND role = 'student'
        """,
        (
            student_id,
        ),
    ).fetchone()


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


def _int_list_field(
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
        list,
    ):
        return None

    result = []

    for item in value:
        if (
            not isinstance(item, int)
            or isinstance(item, bool)
            or item <= 0
        ):
            return None

        result.append(item)

    return result


def _course_id_field(
    body,
):
    value = _int_field(
        body,
        "courseId",
    )

    if value is None:
        raise validation_error(
            "courseId is required"
        )

    return value


def _course_group_ids(
    course_id: int,
) -> set[int]:
    rows = conn.execute(
        """
        SELECT group_id
        FROM course_groups
        WHERE course_id = ?
        """,
        (
            course_id,
        ),
    ).fetchall()

    return {
        row["group_id"]
        for row in rows
    }


def _student_can_receive_course(
    student,
    course_id: int,
) -> bool:
    group_id = student[
        "group_id"
    ]

    if group_id is None:
        return False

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

    return relation is not None


# ---------------------------------------------------------
# JSON helpers
# ---------------------------------------------------------


def _student_json(
    student,
):
    group = None

    if student["group_id"] is not None:
        group = conn.execute(
            """
            SELECT *
            FROM groups
            WHERE id = ?
            """,
            (
                student[
                    "group_id"
                ],
            ),
        ).fetchone()

    return {
        "id": student["id"],
        "fullName": student["name"],
        "email": student["email"],

        "group": (
            {
                "id": group["id"],
                "name": group["name"],
            }
            if group is not None
            else None
        ),
    }


def _course_json(
    course,
):
    return {
        "id": course["id"],
        "name": course["name"],
        "code": (
            course["code"] or ""
        ),
    }


def _recipient(
    assignment_id: int,
    student_id: int,
):
    return conn.execute(
        """
        SELECT *
        FROM assignment_recipients
        WHERE assignment_id = ?
          AND student_id = ?
        """,
        (
            assignment_id,
            student_id,
        ),
    ).fetchone()


def _recipients_json(
    assignment_id: int,
):
    rows = conn.execute(
        """
        SELECT
          ar.*,
          u.name,
          u.email,
          u.group_id
        FROM assignment_recipients ar
        JOIN users u
          ON u.id = ar.student_id
        WHERE ar.assignment_id = ?
        ORDER BY u.name
        """,
        (
            assignment_id,
        ),
    ).fetchall()

    result = []

    for row in rows:
        group = None

        if row["group_id"] is not None:
            group = conn.execute(
                """
                SELECT id, name
                FROM groups
                WHERE id = ?
                """,
                (
                    row[
                        "group_id"
                    ],
                ),
            ).fetchone()

        result.append(
            {
                "student": {
                    "id": (
                        row[
                            "student_id"
                        ]
                    ),
                    "fullName": (
                        row["name"]
                    ),
                    "email": (
                        row["email"]
                    ),
                    "group": (
                        {
                            "id": (
                                group["id"]
                            ),
                            "name": (
                                group["name"]
                            ),
                        }
                        if group
                        is not None
                        else None
                    ),
                },

                "status": (
                    row["status"]
                ),

                "completedAt": (
                    row[
                        "completed_at"
                    ]
                ),
            }
        )

    return result


def _teacher_assignment_json(
    row,
):
    course = _find_course(
        row["course_id"]
    )

    recipients = _recipients_json(
        row["id"]
    )

    completed_count = sum(
        1
        for recipient
        in recipients
        if recipient["status"]
        == "completed"
    )

    return {
        "id": row["id"],

        "courseId": (
            row["course_id"]
        ),

        "course": (
            _course_json(course)
            if course is not None
            else None
        ),

        "teacherId": (
            row["teacher_id"]
        ),

        "title": row["title"],

        "description": (
            row["description"] or ""
        ),

        "deadline": (
            row["deadline"]
        ),

        "priority": (
            row["priority"]
        ),

        "assignedCount": (
            len(recipients)
        ),

        "completedCount": (
            completed_count
        ),

        "recipients": recipients,
    }


def _student_assignment_json(
    row,
    student_id: int,
):
    course = _find_course(
        row["course_id"]
    )

    recipient = _recipient(
        row["id"],
        student_id,
    )

    if recipient is not None:
        completed = (
            recipient["status"]
            == "completed"
        )

        status = (
            "Completed"
            if completed
            else "New"
        )

        completed_at = (
            recipient[
                "completed_at"
            ]
        )

    else:
        # Legacy assignment.
        completed = (
            row["status"]
            == "Completed"
        )

        status = row["status"]

        completed_at = None

    return {
        "id": row["id"],

        "courseId": (
            row["course_id"]
        ),

        "course": (
            _course_json(course)
            if course is not None
            else None
        ),

        "teacherId": (
            row["teacher_id"]
        ),

        "title": row["title"],

        "description": (
            row["description"] or ""
        ),

        "deadline": (
            row["deadline"]
        ),

        # Compatibility with old Flutter model.
        "status": status,

        "priority": (
            row["priority"]
        ),

        "isCompleted": completed,

        "completedAt": (
            completed_at
        ),
    }


def _legacy_json(
    row,
):
    return {
        "id": row["id"],
        "courseId": (
            row["course_id"]
        ),
        "title": row["title"],
        "deadline": (
            row["deadline"]
        ),
        "status": row["status"],
        "priority": (
            row["priority"]
        ),
    }


# ---------------------------------------------------------
# Legacy Lab 5 validation
# ---------------------------------------------------------


def _find_legacy_course(
    user_id: int,
    course_id: int,
):
    return conn.execute(
        """
        SELECT *
        FROM courses
        WHERE id = ?
          AND user_id = ?
        """,
        (
            course_id,
            user_id,
        ),
    ).fetchone()


def _read_legacy_fields(
    body,
    user_id: int,
):
    course_id = _course_id_field(
        body
    )

    course = _find_legacy_course(
        user_id,
        course_id,
    )

    if course is None:
        raise validation_error(
            "courseId does not reference "
            "an existing course"
        )

    title = string_field(
        body,
        "title",
    )

    deadline = string_field(
        body,
        "deadline",
    )

    status = string_field(
        body,
        "status",
    )

    priority = string_field(
        body,
        "priority",
    )

    if title is None:
        raise validation_error(
            "title is required"
        )

    if deadline is None:
        raise validation_error(
            "deadline is required"
        )

    if status is None:
        raise validation_error(
            "status is required"
        )

    if priority is None:
        raise validation_error(
            "priority is required"
        )

    if status not in {
        "New",
        "In progress",
        "Completed",
    }:
        raise validation_error(
            "status is invalid"
        )

    if priority not in PRIORITIES:
        raise validation_error(
            "priority is invalid"
        )

    return (
        course_id,
        title,
        deadline,
        status,
        priority,
    )


# ---------------------------------------------------------
# Role-aware student/legacy listing
# ---------------------------------------------------------


@router.get(
    "/assignments"
)
async def list_assignments(
    request: Request,
    user_id: int = Depends(
        require_auth
    ),
):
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
        .get(
            "search",
            "",
        )
        .strip()
    )

    pattern = (
        "%"
        + search
        + "%"
    )

    if user["role"] == "teacher":
        where = """
            a.teacher_id = ?
            AND (
              a.title LIKE ?
              OR a.deadline LIKE ?
              OR a.priority LIKE ?
              OR a.status LIKE ?
            )
        """

        args = (
            user_id,
            pattern,
            pattern,
            pattern,
            pattern,
        )

    elif user["role"] == "admin":
        where = """
            (
              a.title LIKE ?
              OR a.deadline LIKE ?
              OR a.priority LIKE ?
              OR a.status LIKE ?
            )
        """

        args = (
            pattern,
            pattern,
            pattern,
            pattern,
        )

    else:
        # Student:
        # - old Lab 5 assignments owned directly by the student;
        # - new final-project assignments where the student is a recipient.
        where = """
            (
              (
                a.user_id = ?
                AND a.teacher_id IS NULL
              )
              OR EXISTS (
                SELECT 1
                FROM assignment_recipients ar
                WHERE ar.assignment_id = a.id
                  AND ar.student_id = ?
              )
            )
            AND (
              a.title LIKE ?
              OR a.deadline LIKE ?
              OR a.priority LIKE ?
              OR a.status LIKE ?
              OR EXISTS (
                SELECT 1
                FROM assignment_recipients ar2
                WHERE ar2.assignment_id = a.id
                  AND ar2.student_id = ?
                  AND ar2.status LIKE ?
              )
            )
        """

        args = (
            user_id,
            user_id,
            pattern,
            pattern,
            pattern,
            pattern,
            user_id,
            pattern,
        )

    total = conn.execute(
        """
        SELECT COUNT(*) AS n
        FROM assignments a
        WHERE
        """
        + where,
        args,
    ).fetchone()["n"]

    rows = conn.execute(
        """
        SELECT a.*
        FROM assignments a
        WHERE
        """
        + where
        + """
        ORDER BY a.id DESC
        LIMIT ? OFFSET ?
        """,
        args
        + (
            limit,
            (
                page - 1
            ) * limit,
        ),
    ).fetchall()

    if user["role"] == "student":
        items = [
            _student_assignment_json(
                row,
                user_id,
            )
            for row in rows
        ]

    elif user["role"] == "teacher":
        items = [
            _teacher_assignment_json(
                row
            )
            for row in rows
        ]

    else:
        items = [
            (
                _teacher_assignment_json(
                    row
                )
                if row["teacher_id"]
                is not None
                else _legacy_json(
                    row
                )
            )
            for row in rows
        ]

    return json_response(
        {
            "items": items,
            "page": page,
            "limit": limit,
            "total": total,
        }
    )


# ---------------------------------------------------------
# Legacy Lab 5 create
# ---------------------------------------------------------


@router.post(
    "/assignments"
)
async def create_legacy_assignment(
    request: Request,
    user_id: int = Depends(
        require_auth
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
        title,
        deadline,
        status,
        priority,
    ) = _read_legacy_fields(
        body,
        user_id,
    )

    cursor = conn.execute(
        """
        INSERT INTO assignments (
          user_id,
          course_id,
          title,
          deadline,
          status,
          priority,
          teacher_id,
          description,
          created_at
        )
        VALUES (
          ?, ?, ?, ?, ?, ?,
          NULL, '', ?
        )
        """,
        (
            user_id,
            course_id,
            title,
            deadline,
            status,
            priority,
            now_iso(),
        ),
    )

    row = _find_legacy_assignment(
        user_id,
        cursor.lastrowid,
    )

    return json_response(
        _legacy_json(row),
        status=201,
    )


# ---------------------------------------------------------
# Assignment details
# ---------------------------------------------------------


@router.get(
    "/assignments/{assignment_id}"
)
async def get_assignment(
    assignment_id: int,
    user_id: int = Depends(
        require_auth
    ),
):
    row = _find_assignment(
        assignment_id
    )

    if row is None:
        raise not_found(
            "Assignment not found"
        )

    user = _user(
        user_id
    )

    if user["role"] == "admin":
        if row["teacher_id"] is not None:
            return json_response(
                _teacher_assignment_json(
                    row
                )
            )

        return json_response(
            _legacy_json(row)
        )

    if (
        user["role"] == "teacher"
        and row["teacher_id"]
        == user_id
    ):
        return json_response(
            _teacher_assignment_json(
                row
            )
        )

    if user["role"] == "student":
        recipient = _recipient(
            assignment_id,
            user_id,
        )

        legacy_owned = (
            row["user_id"]
            == user_id
            and row["teacher_id"]
            is None
        )

        if (
            recipient is not None
            or legacy_owned
        ):
            return json_response(
                _student_assignment_json(
                    row,
                    user_id,
                )
            )

    raise not_found(
        "Assignment not found"
    )


# ---------------------------------------------------------
# Legacy update
# ---------------------------------------------------------


@router.put(
    "/assignments/{assignment_id}"
)
async def update_legacy_assignment(
    assignment_id: int,
    request: Request,
    user_id: int = Depends(
        require_auth
    ),
):
    row = _find_legacy_assignment(
        user_id,
        assignment_id,
    )

    if row is None:
        raise not_found(
            "Assignment not found"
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
        title,
        deadline,
        status,
        priority,
    ) = _read_legacy_fields(
        body,
        user_id,
    )

    conn.execute(
        """
        UPDATE assignments
        SET
          course_id = ?,
          title = ?,
          deadline = ?,
          status = ?,
          priority = ?
        WHERE id = ?
        """,
        (
            course_id,
            title,
            deadline,
            status,
            priority,
            assignment_id,
        ),
    )

    updated = (
        _find_legacy_assignment(
            user_id,
            assignment_id,
        )
    )

    return json_response(
        _legacy_json(updated)
    )


# ---------------------------------------------------------
# Legacy delete
# ---------------------------------------------------------


@router.delete(
    "/assignments/{assignment_id}"
)
async def delete_legacy_assignment(
    assignment_id: int,
    user_id: int = Depends(
        require_auth
    ),
):
    row = _find_legacy_assignment(
        user_id,
        assignment_id,
    )

    if row is None:
        raise not_found(
            "Assignment not found"
        )

    conn.execute(
        """
        DELETE FROM assignments
        WHERE id = ?
        """,
        (
            assignment_id,
        ),
    )

    return Response(
        status_code=204
    )


# ---------------------------------------------------------
# Final-project recipient selection
# ---------------------------------------------------------


def _recipient_ids_from_body(
    body,
    course_id: int,
) -> list[int]:
    student_ids = (
        _int_list_field(
            body,
            "studentIds",
        )
    )

    group_id = _int_field(
        body,
        "groupId",
    )

    recipient_ids = set()

    if group_id is not None:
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
                "The course is not assigned "
                "to this group"
            )

        rows = conn.execute(
            """
            SELECT id
            FROM users
            WHERE role = 'student'
              AND group_id = ?
            """,
            (
                group_id,
            ),
        ).fetchall()

        recipient_ids.update(
            row["id"]
            for row in rows
        )

    if student_ids is not None:
        for student_id in student_ids:
            student = _find_student(
                student_id
            )

            if student is None:
                raise validation_error(
                    f"Student {student_id} "
                    "does not exist"
                )

            if not _student_can_receive_course(
                student,
                course_id,
            ):
                raise validation_error(
                    f"Student {student_id} "
                    "does not belong to a group "
                    "assigned to this course"
                )

            recipient_ids.add(
                student_id
            )

    if not recipient_ids:
        raise validation_error(
            "At least one assignment recipient "
            "is required"
        )

    return sorted(
        recipient_ids
    )


def _validate_teacher_assignment(
    body,
    teacher_id: int,
):
    course_id = _course_id_field(
        body
    )

    course = _find_course(
        course_id
    )

    if course is None:
        raise validation_error(
            "Course not found"
        )

    if (
        course["teacher_id"]
        != teacher_id
    ):
        raise forbidden(
            "You can create assignments "
            "only for your own courses"
        )

    title = string_field(
        body,
        "title",
    )

    description = (
        string_field(
            body,
            "description",
        )
        or ""
    )

    deadline = string_field(
        body,
        "deadline",
    )

    priority = string_field(
        body,
        "priority",
    )

    if title is None:
        raise validation_error(
            "title is required"
        )

    if deadline is None:
        raise validation_error(
            "deadline is required"
        )

    if priority not in PRIORITIES:
        raise validation_error(
            "priority must be "
            "Low, Medium or High"
        )

    recipient_ids = (
        _recipient_ids_from_body(
            body,
            course_id,
        )
    )

    return (
        course_id,
        title,
        description,
        deadline,
        priority,
        recipient_ids,
    )


def _set_recipients(
    assignment_id: int,
    recipient_ids: list[int],
):
    current_rows = conn.execute(
        """
        SELECT student_id
        FROM assignment_recipients
        WHERE assignment_id = ?
        """,
        (
            assignment_id,
        ),
    ).fetchall()

    current_ids = {
        row["student_id"]
        for row in current_rows
    }

    target_ids = set(
        recipient_ids
    )

    # Remove students that are no longer recipients.
    for student_id in (
        current_ids
        - target_ids
    ):
        conn.execute(
            """
            DELETE FROM assignment_recipients
            WHERE assignment_id = ?
              AND student_id = ?
            """,
            (
                assignment_id,
                student_id,
            ),
        )

    # Add only new recipients.
    # Existing completion status is preserved.
    for student_id in (
        target_ids
        - current_ids
    ):
        conn.execute(
            """
            INSERT INTO assignment_recipients (
              assignment_id,
              student_id,
              status,
              completed_at,
              created_at
            )
            VALUES (?, ?, 'assigned', NULL, ?)
            """,
            (
                assignment_id,
                student_id,
                now_iso(),
            ),
        )


# ---------------------------------------------------------
# Teacher creates final assignment
# ---------------------------------------------------------


@router.post(
    "/teacher/assignments"
)
async def teacher_create_assignment(
    request: Request,
    teacher_id: int = Depends(
        require_teacher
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
        title,
        description,
        deadline,
        priority,
        recipient_ids,
    ) = _validate_teacher_assignment(
        body,
        teacher_id,
    )

    cursor = conn.execute(
        """
        INSERT INTO assignments (
          user_id,
          course_id,
          title,
          deadline,
          status,
          priority,
          teacher_id,
          description,
          created_at
        )
        VALUES (
          ?, ?, ?, ?, 'New', ?,
          ?, ?, ?
        )
        """,
        (
            teacher_id,
            course_id,
            title,
            deadline,
            priority,
            teacher_id,
            description,
            now_iso(),
        ),
    )

    assignment_id = (
        cursor.lastrowid
    )

    _set_recipients(
        assignment_id,
        recipient_ids,
    )

    row = _find_assignment(
        assignment_id
    )

    return json_response(
        _teacher_assignment_json(
            row
        ),
        status=201,
    )


# ---------------------------------------------------------
# Teacher assignment list
# ---------------------------------------------------------


@router.get(
    "/teacher/assignments"
)
async def teacher_list_assignments(
    request: Request,
    teacher_id: int = Depends(
        require_teacher
    ),
):
    search = (
        request.query_params
        .get(
            "search",
            "",
        )
        .strip()
    )

    pattern = (
        "%"
        + search
        + "%"
    )

    course_id_raw = (
        request.query_params
        .get(
            "courseId"
        )
    )

    course_id = None

    if course_id_raw is not None:
        try:
            course_id = int(
                course_id_raw
            )
        except ValueError:
            raise validation_error(
                "courseId must be an integer"
            )

    sql = """
        SELECT *
        FROM assignments
        WHERE teacher_id = ?
          AND (
            title LIKE ?
            OR deadline LIKE ?
            OR priority LIKE ?
          )
    """

    args = [
        teacher_id,
        pattern,
        pattern,
        pattern,
    ]

    if course_id is not None:
        sql += """
          AND course_id = ?
        """

        args.append(
            course_id
        )

    sql += """
        ORDER BY id DESC
    """

    rows = conn.execute(
        sql,
        tuple(args),
    ).fetchall()

    return json_response(
        {
            "items": [
                _teacher_assignment_json(
                    row
                )
                for row in rows
            ],
            "total": len(rows),
        }
    )


@router.get(
    "/teacher/assignments/{assignment_id}"
)
async def teacher_get_assignment(
    assignment_id: int,
    teacher_id: int = Depends(
        require_teacher
    ),
):
    row = _find_assignment(
        assignment_id
    )

    if (
        row is None
        or row["teacher_id"]
        != teacher_id
    ):
        raise not_found(
            "Assignment not found"
        )

    return json_response(
        _teacher_assignment_json(
            row
        )
    )


# ---------------------------------------------------------
# Teacher updates assignment
# ---------------------------------------------------------


@router.put(
    "/teacher/assignments/{assignment_id}"
)
async def teacher_update_assignment(
    assignment_id: int,
    request: Request,
    teacher_id: int = Depends(
        require_teacher
    ),
):
    row = _find_assignment(
        assignment_id
    )

    if (
        row is None
        or row["teacher_id"]
        != teacher_id
    ):
        raise not_found(
            "Assignment not found"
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
        title,
        description,
        deadline,
        priority,
        recipient_ids,
    ) = _validate_teacher_assignment(
        body,
        teacher_id,
    )

    conn.execute(
        """
        UPDATE assignments
        SET
          course_id = ?,
          title = ?,
          description = ?,
          deadline = ?,
          priority = ?
        WHERE id = ?
        """,
        (
            course_id,
            title,
            description,
            deadline,
            priority,
            assignment_id,
        ),
    )

    _set_recipients(
        assignment_id,
        recipient_ids,
    )

    updated = _find_assignment(
        assignment_id
    )

    return json_response(
        _teacher_assignment_json(
            updated
        )
    )


# ---------------------------------------------------------
# Teacher deletes assignment
# ---------------------------------------------------------


@router.delete(
    "/teacher/assignments/{assignment_id}"
)
async def teacher_delete_assignment(
    assignment_id: int,
    teacher_id: int = Depends(
        require_teacher
    ),
):
    row = _find_assignment(
        assignment_id
    )

    if (
        row is None
        or row["teacher_id"]
        != teacher_id
    ):
        raise not_found(
            "Assignment not found"
        )

    conn.execute(
        """
        DELETE FROM assignments
        WHERE id = ?
        """,
        (
            assignment_id,
        ),
    )

    return Response(
        status_code=204
    )


# ---------------------------------------------------------
# Student marks assignment as completed
# ---------------------------------------------------------


@router.post(
    "/assignments/{assignment_id}/complete"
)
async def complete_assignment(
    assignment_id: int,
    student_id: int = Depends(
        require_role(
            "student"
        )
    ),
):
    row = _find_assignment(
        assignment_id
    )

    if row is None:
        raise not_found(
            "Assignment not found"
        )

    recipient = _recipient(
        assignment_id,
        student_id,
    )

    if recipient is None:
        raise not_found(
            "Assignment not found"
        )

    if (
        recipient["status"]
        != "completed"
    ):
        conn.execute(
            """
            UPDATE assignment_recipients
            SET
              status = 'completed',
              completed_at = ?
            WHERE assignment_id = ?
              AND student_id = ?
            """,
            (
                now_iso(),
                assignment_id,
                student_id,
            ),
        )

    updated = _find_assignment(
        assignment_id
    )

    return json_response(
        _student_assignment_json(
            updated,
            student_id,
        )
    )