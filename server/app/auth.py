# EduPlan authentication and role authorization.
#
# Roles:
# - student
# - teacher
# - admin

import os
import time
from typing import Optional

import bcrypt
import jwt

from fastapi import (
    APIRouter,
    Depends,
    Request,
)

from .db import conn, now_iso

from .errors import (
    email_taken,
    forbidden,
    json_response,
    read_json_body,
    string_field,
    unauthorized,
    validation_error,
)


JWT_SECRET = os.environ.get(
    "JWT_SECRET",
    "dev-secret-change-me",
)

TOKEN_LIFETIME_SECONDS = (
    7 * 24 * 60 * 60
)

router = APIRouter()


# ---------------------------------------------------------
# JWT
# ---------------------------------------------------------


def issue_token(
    user_id: int,
) -> str:
    now = int(time.time())

    return jwt.encode(
        {
            "sub": str(user_id),
            "iat": now,
            "exp": (
                now
                + TOKEN_LIFETIME_SECONDS
            ),
        },
        JWT_SECRET,
        algorithm="HS256",
    )


def verify_token(
    token: str,
) -> Optional[int]:
    try:
        payload = jwt.decode(
            token,
            JWT_SECRET,
            algorithms=["HS256"],
        )

        return int(
            payload["sub"]
        )

    except (
        jwt.PyJWTError,
        KeyError,
        TypeError,
        ValueError,
    ):
        return None


async def require_auth(
    request: Request,
) -> int:
    header = request.headers.get(
        "authorization",
        "",
    )

    if not header.startswith(
        "Bearer "
    ):
        raise unauthorized()

    token = header[
        len("Bearer "):
    ]

    user_id = verify_token(token)

    if user_id is None:
        raise unauthorized()

    user = conn.execute(
        """
        SELECT id
        FROM users
        WHERE id = ?
        """,
        (user_id,),
    ).fetchone()

    if user is None:
        raise unauthorized()

    return user_id


# ---------------------------------------------------------
# Role authorization
# ---------------------------------------------------------


def require_role(
    *allowed_roles: str,
):
    async def dependency(
        user_id: int = Depends(
            require_auth
        ),
    ) -> int:
        user = conn.execute(
            """
            SELECT role
            FROM users
            WHERE id = ?
            """,
            (user_id,),
        ).fetchone()

        if user is None:
            raise unauthorized()

        if (
            user["role"]
            not in allowed_roles
        ):
            raise forbidden(
                "This operation is not allowed "
                "for your account role"
            )

        return user_id

    return dependency


require_admin = require_role(
    "admin"
)

require_teacher_or_admin = require_role(
    "teacher",
    "admin",
)


# ---------------------------------------------------------
# Passwords
# ---------------------------------------------------------


def hash_password(
    password: str,
) -> str:
    return bcrypt.hashpw(
        password.encode("utf-8"),
        bcrypt.gensalt(),
    ).decode("ascii")


def verify_password(
    password: str,
    stored_hash: str,
) -> bool:
    try:
        return bcrypt.checkpw(
            password.encode("utf-8"),
            stored_hash.encode("ascii"),
        )

    except ValueError:
        return False


# ---------------------------------------------------------
# User serialization
# ---------------------------------------------------------


def user_to_json(
    user,
) -> dict:
    group_data = None

    group_id = user["group_id"]

    if group_id is not None:
        group = conn.execute(
            """
            SELECT
              id,
              name,
              faculty,
              department,
              study_year,
              admission_year
            FROM groups
            WHERE id = ?
            """,
            (group_id,),
        ).fetchone()

        if group is not None:
            group_data = {
                "id": group["id"],
                "name": group["name"],
                "faculty": (
                    group["faculty"]
                ),
                "department": (
                    group["department"]
                ),
                "studyYear": (
                    group["study_year"]
                ),
                "admissionYear": (
                    group["admission_year"]
                ),
            }

    return {
        "id": user["id"],

        # Keep "name" for compatibility
        # with the Lab 5 conformance suite.
        "name": user["name"],

        "fullName": user["name"],
        "email": user["email"],
        "role": user["role"],
        "group": group_data,
        "faculty": (
            user["faculty"] or ""
        ),
        "department": (
            user["department"] or ""
        ),
    }


# ---------------------------------------------------------
# Authentication routes
# ---------------------------------------------------------


@router.post(
    "/auth/register"
)
async def register(
    request: Request,
):
    """
    Legacy registration endpoint.

    It is temporarily preserved so the Lab 5
    conformance contract remains valid.

    The final mobile application will not expose
    self-registration in the UI.
    """
    body = await read_json_body(
        request
    )

    if body is None:
        raise validation_error(
            "Body must be a JSON object"
        )

    email = string_field(
        body,
        "email",
    )

    password = string_field(
        body,
        "password",
    )

    name = string_field(
        body,
        "name",
    )

    if (
        email is None
        or "@" not in email
    ):
        raise validation_error(
            "A valid email is required"
        )

    if password is None:
        raise validation_error(
            "password is required"
        )

    if name is None:
        raise validation_error(
            "name is required"
        )

    existing = conn.execute(
        """
        SELECT id
        FROM users
        WHERE email = ?
        """,
        (email,),
    ).fetchone()

    if existing is not None:
        raise email_taken()

    cursor = conn.execute(
        """
        INSERT INTO users (
          email,
          password_hash,
          name,
          role,
          faculty,
          department,
          created_at
        )
        VALUES (?, ?, ?, ?, ?, ?, ?)
        """,
        (
            email,
            hash_password(
                password
            ),
            name,
            "student",
            "",
            "",
            now_iso(),
        ),
    )

    user_id = cursor.lastrowid

    user = conn.execute(
        """
        SELECT *
        FROM users
        WHERE id = ?
        """,
        (user_id,),
    ).fetchone()

    return json_response(
        {
            "token": issue_token(
                user_id
            ),
            "user": user_to_json(
                user
            ),
        },
        status=201,
    )


@router.post(
    "/auth/login"
)
async def login(
    request: Request,
):
    body = await read_json_body(
        request
    )

    email = (
        None
        if body is None
        else string_field(
            body,
            "email",
        )
    )

    password = (
        None
        if body is None
        else string_field(
            body,
            "password",
        )
    )

    if (
        email is None
        or password is None
    ):
        raise unauthorized(
            "Invalid email or password"
        )

    user = conn.execute(
        """
        SELECT *
        FROM users
        WHERE email = ?
        """,
        (email,),
    ).fetchone()

    if user is None:
        raise unauthorized(
            "Invalid email or password"
        )

    if not verify_password(
        password,
        user["password_hash"],
    ):
        raise unauthorized(
            "Invalid email or password"
        )

    return json_response(
        {
            "token": issue_token(
                user["id"]
            ),
            "user": user_to_json(
                user
            ),
        }
    )


@router.get(
    "/me"
)
async def me(
    user_id: int = Depends(
        require_auth
    ),
):
    user = conn.execute(
        """
        SELECT *
        FROM users
        WHERE id = ?
        """,
        (user_id,),
    ).fetchone()

    if user is None:
        raise unauthorized()

    return json_response(
        user_to_json(user)
    )