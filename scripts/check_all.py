#!/usr/bin/env python3
"""Run every repo check. CI runs this; so can you.

Usage: python3 scripts/check_all.py
"""
import sys

import check_dart
import check_names
import check_refs


def main():
    results = [check_names.main(), check_refs.main(), check_dart.main(["--all"])]
    return 1 if any(results) else 0


if __name__ == "__main__":
    sys.exit(main())
