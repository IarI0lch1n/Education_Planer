# EduPlan monolithic backend.
#
# One application process.
# One SQLite database.
# Multiple internal modules.
#
# Start:
#
#   python -m app.main

import os

from fastapi import (
    FastAPI,
    Request,
)

from fastapi.exceptions import (
    RequestValidationError,
)

from fastapi.middleware.cors import (
    CORSMiddleware,
)

from starlette.exceptions import (
    HTTPException as StarletteHTTPException,
)

from . import (
    assignments,
    auth,
    courses,
    files,
    groups,
    notes,
    users,
)

from .errors import (
    ApiError,
    json_response,
)


app = FastAPI(
    title="EduPlan Monolith",
    docs_url=None,
    redoc_url=None,
)


@app.get(
    "/health"
)
async def health():
    return json_response(
        {
            "status": "ok",
            "application": (
                "EduPlan Monolith"
            ),
        }
    )


# --------------------------------------------------
# Routers
# --------------------------------------------------

# Authentication
app.include_router(
    auth.router
)

# University users
app.include_router(
    users.router
)

# Student groups
app.include_router(
    groups.router
)

# EduPlan domain
app.include_router(
    courses.router
)

app.include_router(
    assignments.router
)

# Previous template modules
app.include_router(
    notes.router
)

app.include_router(
    files.router
)


# --------------------------------------------------
# CORS
# --------------------------------------------------

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=[
        "GET",
        "POST",
        "PUT",
        "DELETE",
        "OPTIONS",
    ],
    allow_headers=[
        "Origin",
        "Content-Type",
        "Authorization",
    ],
)


# --------------------------------------------------
# Error handling
# --------------------------------------------------


@app.exception_handler(
    ApiError
)
async def api_error_handler(
    request: Request,
    exc: ApiError,
):
    return exc.to_response()


@app.exception_handler(
    StarletteHTTPException
)
async def http_exception_handler(
    request: Request,
    exc: StarletteHTTPException,
):
    code = {
        401: "UNAUTHORIZED",
        403: "FORBIDDEN",
        404: "NOT_FOUND",
        409: "CONFLICT",
    }.get(
        exc.status_code,
        "VALIDATION_ERROR",
    )

    message = (
        "Route not found"
        if exc.status_code == 404
        else str(exc.detail)
    )

    return json_response(
        {
            "error": {
                "code": code,
                "message": message,
            }
        },
        status=exc.status_code,
    )


@app.exception_handler(
    RequestValidationError
)
async def request_validation_handler(
    request: Request,
    exc: RequestValidationError,
):
    return json_response(
        {
            "error": {
                "code": (
                    "VALIDATION_ERROR"
                ),
                "message": (
                    "Invalid request"
                ),
            }
        },
        status=400,
    )


# --------------------------------------------------
# Start
# --------------------------------------------------


if __name__ == "__main__":
    import uvicorn

    port = int(
        os.environ.get(
            "PORT",
            "8080",
        )
    )

    print(
        "EduPlan monolith listening on "
        f"http://localhost:{port}"
    )

    uvicorn.run(
        app,
        host="0.0.0.0",
        port=port,
    )