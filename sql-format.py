#!/usr/bin/env python3
"""Format stdin with pinned SQLFluff, retaining legacy PostgreSQL clause order."""

from pathlib import Path
import re
import subprocess
import sys
import tempfile


CONFIG = Path.home() / ".config/nvim/.sqlfluff"
UVX = Path.home() / ".local/bin/uvx"
LEGACY = {
    "ClaimJobEmbeddings",
    "RecoverStaleJobEmbeddings",
    "ClaimAccountEmbeddings",
    "RecoverStaleAccountEmbeddings",
}


def format_text(source: str, dialect: str) -> str:
    with tempfile.TemporaryDirectory(prefix="nvim-sql-format-") as directory:
        path = Path(directory) / "query.sql"
        path.write_text(source)
        result = subprocess.run(
            [
                str(UVX), "--from", "sqlfluff==4.2.2", "sqlfluff", "format",
                "--exclude-rules", "CV01", "--dialect", dialect,
                "--config", str(CONFIG), str(path),
            ],
            text=True,
            capture_output=True,
            check=False,
        )
        if result.returncode not in (0, 1) or re.search(
            r"\[[1-9]\d* templating/parsing errors found\]", result.stdout
        ):
            raise RuntimeError(result.stdout + result.stderr)
        return path.read_text()


def format_legacy(source: str, dialect: str) -> str:
    formatted = []
    for block in re.split(r"(?=^-- name: )", source, flags=re.MULTILINE):
        if not block:
            continue
        match = re.match(r"-- name: (\w+)", block)
        name = match.group(1) if match else ""
        if name in LEGACY:
            before, count = re.subn(
                r"(?m)^(\s*)FOR UPDATE SKIP LOCKED\n\s*LIMIT sqlc\.arg\(row_limit\)",
                lambda found: (
                    found.group(1) + "LIMIT sqlc.arg(row_limit)\n"
                    + found.group(1) + "FOR UPDATE SKIP LOCKED"
                ),
                block,
            )
            if count != 1:
                raise RuntimeError(f"Expected legacy clause order in {name}")
            block = before
        block = format_text(block, dialect)
        if name in LEGACY:
            block, count = re.subn(
                r"(?m)^(\s*)LIMIT sqlc\.arg\(row_limit\)\n\s*FOR UPDATE SKIP LOCKED",
                lambda found: (
                    found.group(1) + "FOR UPDATE SKIP LOCKED\n"
                    + found.group(1) + "LIMIT sqlc.arg(row_limit)"
                ),
                block,
            )
            if count != 1:
                raise RuntimeError(f"Could not restore legacy clause order in {name}")
        formatted.append(block)
    return "".join(formatted)


def main() -> None:
    dialect = sys.argv[1]
    source = sys.stdin.read()
    if "-- name: ClaimJobEmbeddings" in source and "-- name: RecoverStaleAccountEmbeddings" in source:
        formatted = format_legacy(source, dialect)
    else:
        formatted = format_text(source, dialect)
    sys.stdout.write(formatted)


if __name__ == "__main__":
    try:
        main()
    except Exception as error:
        print(error, file=sys.stderr)
        raise SystemExit(1)
