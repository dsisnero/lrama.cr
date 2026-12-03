#!/usr/bin/env python3
"""Run a prebuilt trivia probe with bounded execution and preserved output."""
import subprocess
import sys


def write_output(value, stream):
    if value:
        stream.write(value.decode(errors="replace") if isinstance(value, bytes) else value)


def main():
    if len(sys.argv) < 2:
        raise SystemExit("Usage: trivia_timeout.py COMMAND [ARGS...]")
    try:
        result = subprocess.run(sys.argv[1:], capture_output=True, timeout=5, check=False)
    except subprocess.TimeoutExpired as error:
        write_output(error.stdout, sys.stdout)
        write_output(error.stderr, sys.stderr)
        print("Lexer trivia probe exceeded the five-second timeout", file=sys.stderr)
        return 124
    write_output(result.stdout, sys.stdout)
    write_output(result.stderr, sys.stderr)
    return result.returncode


if __name__ == "__main__":
    raise SystemExit(main())
