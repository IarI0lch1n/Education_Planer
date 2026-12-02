import argparse

from app.auth import hash_password
from app.db import conn, now_iso


def main():
    parser = argparse.ArgumentParser(
        description=(
            "Create or update an "
            "EduPlan administrator"
        )
    )

    parser.add_argument(
        "--email",
        required=True,
    )

    parser.add_argument(
        "--password",
        required=True,
    )

    parser.add_argument(
        "--name",
        required=True,
    )

    parser.add_argument(
        "--faculty",
        default="FCIM",
    )

    parser.add_argument(
        "--department",
        default="Dean Office",
    )

    args = parser.parse_args()

    existing = conn.execute(
        """
        SELECT id
        FROM users
        WHERE email = ?
        """,
        (args.email,),
    ).fetchone()

    password_hash = hash_password(
        args.password
    )

    if existing is None:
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
              created_at
            )
            VALUES (
              ?,
              ?,
              ?,
              'admin',
              NULL,
              ?,
              ?,
              ?
            )
            """,
            (
                args.email,
                password_hash,
                args.name,
                args.faculty,
                args.department,
                now_iso(),
            ),
        )

        print(
            "Administrator created:",
            cursor.lastrowid,
            args.email,
        )

    else:
        conn.execute(
            """
            UPDATE users
            SET
              password_hash = ?,
              name = ?,
              role = 'admin',
              group_id = NULL,
              faculty = ?,
              department = ?
            WHERE id = ?
            """,
            (
                password_hash,
                args.name,
                args.faculty,
                args.department,
                existing["id"],
            ),
        )

        print(
            "Administrator updated:",
            existing["id"],
            args.email,
        )


if __name__ == "__main__":
    main()