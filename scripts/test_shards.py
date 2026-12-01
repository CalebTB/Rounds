#!/usr/bin/env python3
"""Split the Flutter tests into CI's parts by how long each file takes.

`flutter test --total-shards` splits by file count, but the files don't take
the same time: a phone-size test pumps every case on three phones at three
text sizes. So CI asks this script for its part's files instead, balanced by
the seconds in scripts/test_times.json (Caleb, Dec 1).

  pick   prints one part's test files, one per line. Every *_test.dart under
         test/ is in exactly one part. A file with no time yet (a new one)
         counts as the median, so it still lands somewhere sensible.
  times  reads `flutter test --file-reporter json:<file>` reports and writes
         scripts/test_times.json: each file's seconds, its compile and load
         included. Files not in the reports keep their old time; files that
         no longer exist are dropped.

Usage:
  python3 scripts/test_shards.py pick --parts 8 --part 0
  python3 scripts/test_shards.py times build/test-times*.json

To refresh the times from CI, download the "test times" files of a run
(each part uploads one) and pass them to `times`.
"""
import argparse
import json
import statistics
import sys
from pathlib import Path

from _common import ROOT

TIMES = ROOT / "scripts" / "test_times.json"
TESTS = ROOT / "test"
ABOUT = ("Seconds each test file takes, compile included, made by "
         "scripts/test_shards.py times. CI splits the tests by them.")


def test_files():
    """Every test file, as a path from the repo root, sorted."""
    return sorted(
        path.relative_to(ROOT).as_posix()
        for path in TESTS.rglob("*_test.dart")
    )


def load_times():
    if not TIMES.exists():
        return {}
    return json.loads(TIMES.read_text())["seconds"]


def split(files, times, parts):
    """[files] in [parts] lists of about equal time: the longest file first,
    each to the part with the least time so far (ties to the lower part),
    so the split is the same on every runner."""
    known = [times[f] for f in files if f in times]
    fallback = statistics.median(known) if known else 1.0
    weight = {f: times.get(f, fallback) for f in files}
    order = sorted(files, key=lambda f: (-weight[f], f))
    totals = [0.0] * parts
    chosen = [[] for _ in range(parts)]
    for f in order:
        part = min(range(parts), key=lambda i: (totals[i], i))
        totals[part] += weight[f]
        chosen[part].append(f)
    return [sorted(each) for each in chosen], totals


def pick(args):
    if not 0 <= args.part < args.parts:
        sys.exit(f"--part must be 0 to {args.parts - 1}")
    chosen, totals = split(test_files(), load_times(), args.parts)
    print("\n".join(chosen[args.part]))
    print(
        f"part {args.part} of {args.parts}: {len(chosen[args.part])} files, "
        f"about {totals[args.part]:.0f} s",
        file=sys.stderr,
    )


def file_seconds(report):
    """Each test file's seconds in one json report: the sum of its tests'
    runs, the hidden "loading" one included, which holds the compile."""
    suites, started, seconds = {}, {}, {}
    for line in Path(report).read_text().splitlines():
        if not line.startswith("{"):
            continue
        event = json.loads(line)
        kind = event.get("type")
        if kind == "suite":
            path = event["suite"].get("path")
            if path:
                suites[event["suite"]["id"]] = Path(path).resolve()
        elif kind == "testStart":
            test = event["test"]
            started[test["id"]] = (test["suiteID"], event["time"])
        elif kind == "testDone" and event["testID"] in started:
            suite, start = started.pop(event["testID"])
            path = suites.get(suite)
            if path is not None:
                seconds[path] = seconds.get(path, 0) + (event["time"] - start) / 1000
    out = {}
    for path, total in seconds.items():
        try:
            out[path.relative_to(ROOT).as_posix()] = total
        except ValueError:
            # A runner checks the repo out elsewhere: keep the part from test/.
            parts = path.as_posix().split("/test/", 1)
            if len(parts) == 2:
                out[f"test/{parts[1]}"] = total
    return out


def times(args):
    merged = load_times()
    for report in args.reports:
        merged.update(file_seconds(report))
    present = set(test_files())
    kept = {f: round(s, 1) for f, s in sorted(merged.items()) if f in present}
    TIMES.write_text(json.dumps({"about": ABOUT, "seconds": kept}, indent=2) + "\n")
    missing = sorted(present - kept.keys())
    print(f"wrote {len(kept)} files' times to {TIMES.relative_to(ROOT)}")
    if missing:
        print(f"{len(missing)} test files have no time yet (median used):")
        for f in missing:
            print(f"  {f}")


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sub = parser.add_subparsers(dest="command", required=True)
    p = sub.add_parser("pick", help="print one part's test files")
    p.add_argument("--parts", type=int, required=True)
    p.add_argument("--part", type=int, required=True, help="0-based")
    p.set_defaults(run=pick)
    t = sub.add_parser("times", help="write test_times.json from json reports")
    t.add_argument("reports", nargs="+")
    t.set_defaults(run=times)
    args = parser.parse_args()
    args.run(args)


if __name__ == "__main__":
    main()
