#!/usr/bin/env python3
"""Run every repo check. CI runs this; so can you.

Names, references, the Dart rules, the release guards around "Sign in as",
send-push's copy of the push words, the built boards with their goldens, and
the tour's stops.

Usage: python3 scripts/check_all.py
"""
import sys

import check_board_shots
import check_dart
import check_names
import check_push_words
import check_refs
import check_release_guards
import check_tour


def main():
    results = [check_names.main(), check_refs.main(), check_dart.main(["--all"]),
               check_release_guards.main(), check_push_words.main(), check_board_shots.main(),
               check_tour.main()]
    return 1 if any(results) else 0


if __name__ == "__main__":
    sys.exit(main())
