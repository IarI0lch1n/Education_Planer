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


def _group_to_json(
    row,
) -> dict:
    return {
        "id": row["id"],
        "name": row["name"],
        "faculty": row["faculty"],
        "department": row[
            "department"
        ],
        "studyYear": row[
            "study_year"
        ],
        "admissionYear": row[
            "admission_year"
        ],
    }


def _study_year_field(
    body,
) -> int:
    value = body.get(
        "studyYear"
    )

    if (
        not isinstance(value, int)
        or isinstance(value, bool)
        or value < 1
        or value > 6
    ):
        raise validation_error(
            "studyYear must be between 1 and 6"
        )

    return value


def _admission_year_field(
    body,
):
    value = body.get(
        "admissionYear"
    )

    if value is None:
        return None

    if (
        not isinstance(value, int)
        or isinstance(value, bool)
        or value < 2000
        or value > 2100
    ):
        raise validation_error(
            "admissionYear must be between 2000 and 2100"
        )

    return value


def _read_group_fields(
    body,
):
    name = string_field(
        body,
        "name",
    )

    faculty = string_field(
        body,
        "faculty",
    )

    department = string_field(
        body,
        "department",
    )

    study_year = (
        _study_year_field(body)
    )

    admission_year = (
        _admission_year_field(
            body
        )
    )

    if name is None:
        raise validation_error(
            "name is required"
        )

    if faculty is None:
        raise validation_error(
            "faculty is required"
        )

    if department is None:
        raise validation_error(
            "department is required"
        )

    return (
        name,
        faculty,
        department,
        study_year,
        admission_year,
    )


@router.get(
    "/groups"
)
async def list_groups(
    user_id: int = Depends(
        require_auth
    ),
):
    rows = conn.execute(
        """
        SELECT *
        FROM groups
        ORDER BY name
        """
    ).fetchall()

    return json_response(
        {
            "items": [
                _group_to_json(row)
                for row in rows
            ],
            "total": len(rows),
        }
    )


@router.get(
    "/groups/{group_id}"
)
async def get_group(
    group_id: int,
    user_id: int = Depends(
        require_auth
    ),
):
    row = conn.execute(
        """
        SELECT *
        FROM groups
        WHERE id = ?
        """,
        (
            group_id,
        ),
    ).fetchone()

    if row is None:
        raise not_found(
            "Group not found"
        )

    return json_response(
        _group_to_json(row)
    )


@router.post(
    "/admin/groups"
)
async def create_group(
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
        name,
        faculty,
        department,
        study_year,
        admission_year,
    ) = _read_group_fields(
        body
    )

    existing = conn.execute(
        """
        SELECT id
        FROM groups
        WHERE name = ?
        """,
        (
            name,
        ),
    ).fetchone()

    if existing is not None:
        raise conflict(
            "GROUP_EXISTS",
            "A group with this name already exists",
        )

    cursor = conn.execute(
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
            name,
            faculty,
            department,
            study_year,
            admission_year,
            now_iso(),
        ),
    )

    row = conn.execute(
        """
        SELECT *
        FROM groups
        WHERE id = ?
        """,
        (
            cursor.lastrowid,
        ),
    ).fetchone()

    return json_response(
        _group_to_json(row),
        status=201,
    )


@router.put(
    "/admin/groups/{group_id}"
)
async def update_group(
    group_id: int,
    request: Request,
    admin_id: int = Depends(
        require_admin
    ),
):
    current = conn.execute(
        """
        SELECT *
        FROM groups
        WHERE id = ?
        """,
        (
            group_id,
        ),
    ).fetchone()

    if current is None:
        raise not_found(
            "Group not found"
        )

    body = await read_json_body(
        request
    )

    if body is None:
        raise validation_error(
            "Body must be a JSON object"
        )

    (
        name,
        faculty,
        department,
        study_year,
        admission_year,
    ) = _read_group_fields(
        body
    )

    duplicate = conn.execute(
        """
        SELECT id
        FROM groups
        WHERE name = ?
          AND id != ?
        """,
        (
            name,
            group_id,
        ),
    ).fetchone()

    if duplicate is not None:
        raise conflict(
            "GROUP_EXISTS",
            "A group with this name already exists",
        )

    conn.execute(
        """
        UPDATE groups
        SET
          name = ?,
          faculty = ?,
          department = ?,
          study_year = ?,
          admission_year = ?
        WHERE id = ?
        """,
        (
            name,
            faculty,
            department,
            study_year,
            admission_year,
            group_id,
        ),
    )

    updated = conn.execute(
        """
        SELECT *
        FROM groups
        WHERE id = ?
        """,
        (
            group_id,
        ),
    ).fetchone()

    return json_response(
        _group_to_json(updated)
    )


@router.delete(
    "/admin/groups/{group_id}"
)
async def delete_group(
    group_id: int,
    admin_id: int = Depends(
        require_admin
    ),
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
        raise not_found(
            "Group not found"
        )

    student_count = conn.execute(
        """
        SELECT COUNT(*) AS total
        FROM users
        WHERE role = 'student'
          AND group_id = ?
        """,
        (
            group_id,
        ),
    ).fetchone()["total"]

    if student_count > 0:
        raise conflict(
            "GROUP_IN_USE",
            "The group cannot be deleted while students belong to it",
        )

    course_count = conn.execute(
        """
        SELECT COUNT(*) AS total
        FROM course_groups
        WHERE group_id = ?
        """,
        (
            group_id,
        ),
    ).fetchone()["total"]

    if course_count > 0:
        raise conflict(
            "GROUP_IN_USE",
            "The group cannot be deleted while courses use it",
        )

    conn.execute(
        """
        DELETE FROM groups
        WHERE id = ?
        """,
        (
            group_id,
        ),
    )

    return Response(
        status_code=204
    )