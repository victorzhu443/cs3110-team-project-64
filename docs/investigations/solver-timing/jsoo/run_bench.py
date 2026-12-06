#!/usr/bin/env python3
"""VIC-3: run the native half one case per process, with a wall-clock cap.

Solver.count_solutions has no trace budget and cannot be interrupted from
inside OCaml, so the only honest way to bound it is to kill the process that
is running it and report that it did not finish. Everything else here is just
a loop over the case ids.

    python3 bench/run_bench.py [--cap SECONDS] [--seed N] [case-id ...]

Run from the repository root, after `dune build bench/native/bench_native.exe`.
"""

import argparse
import os
import subprocess
import sys
import time

EXE = "_build/default/bench/native/bench_native.exe"

ALL = [
    f"{d}/{c}"
    for d in ("easy", "medium", "hard")
    for c in (
        "hint",
        "dead_end",
        "dead_end_1",
        "dead_end_stuck",
        "hint_stuck",
        "stuck_1",
        "stuck_2",
        "count2",
    )
]


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--cap", type=float, default=120.0)
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("cases", nargs="*", default=None)
    args = ap.parse_args()
    cases = args.cases or ALL

    env = dict(os.environ, BENCH_SEED=str(args.seed))
    print("| preset | board | call | answer | first call ms | mean ms | reps |")
    print("|---|---|---|---|---|---|---|")
    for case in cases:
        start = time.monotonic()
        try:
            out = subprocess.run(
                [EXE, case],
                env=env,
                capture_output=True,
                text=True,
                timeout=args.cap,
            )
            line = out.stdout.strip()
            print(line if line else f"| {case} | no output: {out.stderr.strip()} |")
        except subprocess.TimeoutExpired:
            waited = time.monotonic() - start
            print(f"| {case} | - | - | **did not finish** | > {waited * 1000:.0f} | - | - |")
        sys.stdout.flush()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
