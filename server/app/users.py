# EduPlan students and teachers.
#
# Admin:
# - creates accounts;
# - edits student/teacher information;
# - deletes accounts.
#
# Teacher/Admin:
# - can list students.
#
# Any authenticated user:
# - can list teachers.

from typing import Optional

from fastapi import (
    APIRouter,
    Depends,
    Request,
    Response,
)

from .auth import (
    hash_password,
    require_admin,
    require_auth,
    require_teacher_or_admin,
    user_to_json,
)

from .db import (
    conn,
    now_iso,
)

from .errors import (
    conflict,
    email_taken,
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


def _int_or_none(
    value,
) -> Optional[int]:
    if (
        isinstance(value, int)
        and not isinstance(value, bool)
    ):
        return value

    if isinstance(value, str):
        try:
            return int(value)

        except ValueError:
            return None

    return None


def _find_user(
    user_id: int,
    role: Optional[str] = None,
):
    if role is None:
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

    return conn.execute(
        """
        SELECT *
        FROM users
        WHERE id = ?
          AND role = ?
        """,
        (
            user_id,
            role,
        ),
    ).fetchone()


def _validate_email(
    email: Optional[str],
):
    if (
        email is None
        or "@" not in email
    ):
        raise validation_error(
            "A valid email is required"
        )


def _validate_group(
    group_id: int,
):
    group = conn.execute(
        """
        SELECT *
        FROM groups
        WHERE id = ?
        """,
        (
            group_id,
        ),
    ).fetchone()

    if group is None:
        raise validation_error(
            "groupId does not reference "
            "an existing group"
        )

    return group


def _validate_admission_year(
    value,
) -> int:
    year = _int_or_none(
        value
    )

    if (
        year is None
        or year < 1990
        or year > 2100
    ):
        raise validation_error(
            "admissionYear must be between "
            "1990 and 2100"
        )

    return year


def _ensure_unique_email(
    email: str,
    ignore_user_id: Optional[int] = None,
):
    if ignore_user_id is None:
        existing = conn.execute(
            """
            SELECT id
            FROM users
            WHERE email = ?
            """,
            (
                email,
            ),
        ).fetchone()

    else:
        existing = conn.execute(
            """
            SELECT id
            FROM users
            WHERE email = ?
              AND id != ?
            """,
            (
                email,
                ignore_user_id,
            ),
        ).fetchone()

    if existing is not None:
        raise email_taken()


# ---------------------------------------------------------
# Students list
# ---------------------------------------------------------


@router.get(
    "/students"
)
async def list_students(
    request: Request,
    user_id: int = Depends(
        require_teacher_or_admin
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

    group_id = _int_or_none(
        request.query_params.get(
            "groupId"
        )
    )

    pattern = (
        "%"
        + search
        + "%"
    )

    sql = """
        SELECT *
        FROM users
        WHERE role = 'student'
          AND (
            name LIKE ?
            OR email LIKE ?
          )
    """

    args = [
        pattern,
        pattern,
    ]

    if group_id is not None:
        sql += """
          AND group_id = ?
        """

        args.append(
            group_id
        )

    sql += """
        ORDER BY name
    """

    rows = conn.execute(
        sql,
        tuple(args),
    ).fetchall()

    return json_response(
        {
            "items": [
                user_to_json(
                    row
                )
                for row in rows
            ],
            "total": len(
                rows
            ),
        }
    )


@router.get(
    "/students/{student_id}"
)
async def get_student(
    student_id: int,
    user_id: int = Depends(
        require_teacher_or_admin
    ),
):
    student = _find_user(
        student_id,
        "student",
    )

    if student is None:
        raise not_found(
            "Student not found"
        )

    return json_response(
        user_to_json(
            student
        )
    )


# ---------------------------------------------------------
# Teachers list
# ---------------------------------------------------------


@router.get(
    "/teachers"
)
async def list_teachers(
    request: Request,
    user_id: int = Depends(
        require_auth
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

    rows = conn.execute(
        """
        SELECT *
        FROM users
        WHERE role = 'teacher'
          AND (
            name LIKE ?
            OR email LIKE ?
          )
        ORDER BY name
        """,
        (
            pattern,
            pattern,
        ),
    ).fetchall()

    return json_response(
        {
            "items": [
                user_to_json(
                    row
                )
                for row in rows
            ],
            "total": len(
                rows
            ),
        }
    )


@router.get(
    "/teachers/{teacher_id}"
)
async def get_teacher(
    teacher_id: int,
    user_id: int = Depends(
        require_auth
    ),
):
    teacher = _find_user(
        teacher_id,
        "teacher",
    )

    if teacher is None:
        raise not_found(
            "Teacher not found"
        )

    return json_response(
        user_to_json(
            teacher
        )
    )


# ---------------------------------------------------------
# Create student
# ---------------------------------------------------------


@router.post(
    "/admin/students"
)
async def create_student(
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

    full_name = string_field(
        body,
        "fullName",
    )

    email = string_field(
        body,
        "email",
    )

    password = string_field(
        body,
        "password",
    )

    group_id = _int_or_none(
        body.get(
            "groupId"
        )
    )

    admission_year = (
        _validate_admission_year(
            body.get(
                "admissionYear"
            )
        )
    )

    if full_name is None:
        raise validation_error(
            "fullName is required"
        )

    _validate_email(
        email
    )

    if password is None:
        raise validation_error(
            "password is required"
        )

    if group_id is None:
        raise validation_error(
            "groupId is required"
        )

    group = _validate_group(
        group_id
    )

    _ensure_unique_email(
        email
    )

    faculty = (
        string_field(
            body,
            "faculty",
        )
        or group["faculty"]
    )

    department = (
        string_field(
            body,
            "department",
        )
        or group["department"]
    )

    cursor = conn.execute(
        """
        INSERT INTO users (
          email,
          password_hash,
          name,
          role,
          group_id,
          faculty,
          department,
          admission_year,
          created_at
        )
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        (
            email,
            hash_password(
                password
            ),
            full_name,
            "student",
            group_id,
            faculty,
            department,
            admission_year,
            now_iso(),
        ),
    )

    student = _find_user(
        cursor.lastrowid,
        "student",
    )

    return json_response(
        user_to_json(
            student
        ),
        status=201,
    )


# ---------------------------------------------------------
# Update student
# ---------------------------------------------------------


@router.put(
    "/admin/students/{student_id}"
)
async def update_student(
    student_id: int,
    request: Request,
    admin_id: int = Depends(
        require_admin
    ),
):
    student = _find_user(
        student_id,
        "student",
    )

    if student is None:
        raise not_found(
            "Student not found"
        )

    body = await read_json_body(
        request
    )

    if body is None:
        raise validation_error(
            "Body must be a JSON object"
        )

    full_name = string_field(
        body,
        "fullName",
    )

    email = string_field(
        body,
        "email",
    )

    group_id = _int_or_none(
        body.get(
            "groupId"
        )
    )

    admission_year = (
        _validate_admission_year(
            body.get(
                "admissionYear"
            )
        )
    )

    if full_name is None:
        raise validation_error(
            "fullName is required"
        )

    _validate_email(
        email
    )

    if group_id is None:
        raise validation_error(
            "groupId is required"
        )

    group = _validate_group(
        group_id
    )

    _ensure_unique_email(
        email,
        ignore_user_id=student_id,
    )

    faculty = (
        string_field(
            body,
            "faculty",
        )
        or group["faculty"]
    )

    department = (
        string_field(
            body,
            "department",
        )
        or group["department"]
    )

    password = string_field(
        body,
        "password",
    )

    if password is None:
        conn.execute(
            """
            UPDATE users
            SET
              email = ?,
              name = ?,
              group_id = ?,
              faculty = ?,
              department = ?,
              admission_year = ?
            WHERE id = ?
            """,
            (
                email,
                full_name,
                group_id,
                faculty,
                department,
                admission_year,
                student_id,
            ),
        )

    else:
        conn.execute(
            """
            UPDATE users
            SET
              email = ?,
              password_hash = ?,
              name = ?,
              group_id = ?,
              faculty = ?,
              department = ?,
              admission_year = ?
            WHERE id = ?
            """,
            (
                email,
                hash_password(
                    password
                ),
                full_name,
                group_id,
                faculty,
                department,
                admission_year,
                student_id,
            ),
        )

    updated = _find_user(
        student_id,
        "student",
    )

    return json_response(
        user_to_json(
            updated
        )
    )


# ---------------------------------------------------------
# Create teacher
# ---------------------------------------------------------


@router.post(
    "/admin/teachers"
)
async def create_teacher(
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

    full_name = string_field(
        body,
        "fullName",
    )

    email = string_field(
        body,
        "email",
    )

    password = string_field(
        body,
        "password",
    )

    faculty = string_field(
        body,
        "faculty",
    )

    department = string_field(
        body,
        "department",
    )

    if full_name is None:
        raise validation_error(
            "fullName is required"
        )

    _validate_email(
        email
    )

    if password is None:
        raise validation_error(
            "password is required"
        )

    if faculty is None:
        raise validation_error(
            "faculty is required"
        )

    if department is None:
        raise validation_error(
            "department is required"
        )

    _ensure_unique_email(
        email
    )

    cursor = conn.execute(
        """
        INSERT INTO users (
          email,
          password_hash,
          name,
          role,
          group_id,
          faculty,
          department,
          admission_year,
          created_at
        )
        VALUES (?, ?, ?, ?, NULL, ?, ?, NULL, ?)
        """,
        (
            email,
            hash_password(
                password
            ),
            full_name,
            "teacher",
            faculty,
            department,
            now_iso(),
        ),
    )

    teacher = _find_user(
        cursor.lastrowid,
        "teacher",
    )

    return json_response(
        user_to_json(
            teacher
        ),
        status=201,
    )


# ---------------------------------------------------------
# Update teacher
# ---------------------------------------------------------


@router.put(
    "/admin/teachers/{teacher_id}"
)
async def update_teacher(
    teacher_id: int,
    request: Request,
    admin_id: int = Depends(
        require_admin
    ),
):
    teacher = _find_user(
        teacher_id,
        "teacher",
    )

    if teacher is None:
        raise not_found(
            "Teacher not found"
        )

    body = await read_json_body(
        request
    )

    if body is None:
        raise validation_error(
            "Body must be a JSON object"
        )

    full_name = string_field(
        body,
        "fullName",
    )

    email = string_field(
        body,
        "email",
    )

    faculty = string_field(
        body,
        "faculty",
    )

    department = string_field(
        body,
        "department",
    )

    if full_name is None:
        raise validation_error(
            "fullName is required"
        )

    _validate_email(
        email
    )

    if faculty is None:
        raise validation_error(
            "faculty is required"
        )

    if department is None:
        raise validation_error(
            "department is required"
        )

    _ensure_unique_email(
        email,
        ignore_user_id=teacher_id,
    )

    password = string_field(
        body,
        "password",
    )

    if password is None:
        conn.execute(
            """
            UPDATE users
            SET
              email = ?,
              name = ?,
              faculty = ?,
              department = ?
            WHERE id = ?
            """,
            (
                email,
                full_name,
                faculty,
                department,
                teacher_id,
            ),
        )

    else:
        conn.execute(
            """
            UPDATE users
            SET
              email = ?,
              password_hash = ?,
              name = ?,
              faculty = ?,
              department = ?
            WHERE id = ?
            """,
            (
                email,
                hash_password(
                    password
                ),
                full_name,
                faculty,
                department,
                teacher_id,
            ),
        )

    updated = _find_user(
        teacher_id,
        "teacher",
    )

    return json_response(
        user_to_json(
            updated
        )
    )


# ---------------------------------------------------------
# Delete student
# ---------------------------------------------------------


@router.delete(
    "/admin/students/{student_id}"
)
async def delete_student(
    student_id: int,
    admin_id: int = Depends(
        require_admin
    ),
):
    student = _find_user(
        student_id,
        "student",
    )

    if student is None:
        raise not_found(
            "Student not found"
        )

    conn.execute(
        "BEGIN"
    )

    try:
        conn.execute(
            """
            DELETE FROM assignment_recipients
            WHERE student_id = ?
            """,
            (
                student_id,
            ),
        )

        conn.execute(
            """
            DELETE FROM notes
            WHERE user_id = ?
            """,
            (
                student_id,
            ),
        )

        conn.execute(
            """
            DELETE FROM files
            WHERE user_id = ?
            """,
            (
                student_id,
            ),
        )

        # Legacy Lab 5 assignments.
        conn.execute(
            """
            DELETE FROM assignments
            WHERE user_id = ?
              AND teacher_id IS NULL
            """,
            (
                student_id,
            ),
        )

        # Legacy Lab 5 courses.
        conn.execute(
            """
            DELETE FROM courses
            WHERE user_id = ?
              AND teacher_id IS NULL
            """,
            (
                student_id,
            ),
        )

        conn.execute(
            """
            DELETE FROM users
            WHERE id = ?
              AND role = 'student'
            """,
            (
                student_id,
            ),
        )

        conn.execute(
            "COMMIT"
        )

    except Exception:
        conn.execute(
            "ROLLBACK"
        )

        raise

    return Response(
        status_code=204
    )


# ---------------------------------------------------------
# Delete teacher
# ---------------------------------------------------------


@router.delete(
    "/admin/teachers/{teacher_id}"
)
async def delete_teacher(
    teacher_id: int,
    admin_id: int = Depends(
        require_admin
    ),
):
    teacher = _find_user(
        teacher_id,
        "teacher",
    )

    if teacher is None:
        raise not_found(
            "Teacher not found"
        )

    course_count = conn.execute(
        """
        SELECT COUNT(*) AS total
        FROM courses
        WHERE teacher_id = ?
        """,
        (
            teacher_id,
        ),
    ).fetchone()["total"]

    assignment_count = conn.execute(
        """
        SELECT COUNT(*) AS total
        FROM assignments
        WHERE teacher_id = ?
        """,
        (
            teacher_id,
        ),
    ).fetchone()["total"]

    if (
        course_count > 0
        or assignment_count > 0
    ):
        raise conflict(
            "TEACHER_IN_USE",
            "The teacher cannot be deleted while "
            "courses or assignments use this account",
        )

    conn.execute(
        """
        DELETE FROM notes
        WHERE user_id = ?
        """,
        (
            teacher_id,
        ),
    )

    conn.execute(
        """
        DELETE FROM files
        WHERE user_id = ?
        """,
        (
            teacher_id,
        ),
    )

    conn.execute(
        """
        DELETE FROM users
        WHERE id = ?
          AND role = 'teacher'
        """,
        (
            teacher_id,
        ),
    )

    return Response(
        status_code=204
    )