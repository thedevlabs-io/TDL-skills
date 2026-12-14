# Python Development Standards

## Tooling

- **Package management: `uv`.** Not pip/poetry/conda for project deps.
  - `uv init` to start, `uv venv` for a project-local `.venv`, `uv add <pkg>` to add deps,
    `uv run <cmd>` to run inside the environment.
  - Never install into a global/system Python.
- **Lint + format: `ruff`** (`ruff check`, `ruff format`). It replaces flake8 + black +
  isort. Run the repo's configured settings.
- **Type check: `mypy`** (or `pyright`) in strict-ish mode. Type annotations on all
  public function signatures.

## Style

- Follow PEP 8; let `ruff format` handle layout.
- Type hints everywhere in signatures. Prefer `pathlib.Path` over `os.path`.
- f-strings over `.format()`/`%`.
- Data structures: `@dataclass` (stdlib) or Pydantic for validated/external data.
- Specific exceptions, never bare `except:`. Use context managers for resources.
- Import order: stdlib, third-party, local - separated by blank lines (ruff/isort).

## Testing

- **`pytest`.** Tests in `tests/`, files named `test_*.py`, fixtures for shared setup.
- `pytest-asyncio` for async tests. Never `time.sleep` to coordinate async - use the
  event loop / async primitives.
- Aim for meaningful coverage (>80%) of behavior, not lines for their own sake.

## Async

- `asyncio` with async/await for I/O concurrency. `httpx` for async HTTP, `asyncpg` for
  async Postgres. Avoid threads for I/O-bound work.

## Preferences

- Web: FastAPI (preferred) or Flask. ORM: SQLAlchemy (async) per repo.
- HTTP client: `httpx` (sync or async); `requests` only in legacy code.
- Data: pandas / polars / numpy as the repo dictates.

## Project Layout (src layout)

```
project_name/
├── src/project_name/
│   ├── __init__.py
│   ├── main.py
│   ├── models/  services/  utils/
├── tests/
├── pyproject.toml
└── README.md
```
