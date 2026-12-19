#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

exec python3 - "$@" <<'PY'
import argparse
import json
import os
import re
import statistics
import subprocess
import sys
import time
from datetime import datetime, timezone

BENCHMARKS = [
    ("compile-500-lines", "Benchmarks/compile-500-lines.swift", 5),
    ("vm-loop-and-recursion", "Benchmarks/vm-loop-and-recursion.swift", 5),
    ("vm-object-properties", "Benchmarks/vm-object-properties.swift", 5),
    ("vm-state-writes", "Benchmarks/vm-state-writes.swift", 5),
    ("vm-animation-scopes", "Benchmarks/vm-animation-scopes.swift", 5),
    ("view-tree", "Benchmarks/view-tree.swift", 3),
    ("ui-rows", "Benchmarks/ui-rows.swift", 3),
    ("ui-dashboard", "Benchmarks/ui-dashboard.swift", 3),
    ("ui-settings-form", "Benchmarks/ui-settings-form.swift", 3),
    ("ui-editable-rows", "Benchmarks/ui-editable-rows.swift", 3),
    ("ui-ring", "Benchmarks/ui-ring.swift", 3),
    ("ui-text-rows", "Benchmarks/ui-text-rows.swift", 3),
    ("ui-animated-toggle", "Benchmarks/ui-animated-toggle.swift", 3),
    ("ui-long-action", "Benchmarks/ui-long-action.swift", 3),
    ("ui-lazy-simple-rows-10000", "Benchmarks/ui-lazy-simple-rows-10000.swift", 3),
    ("ui-lazy-toggle-rows-10000", "Benchmarks/ui-lazy-toggle-rows-10000.swift", 3),
    ("ui-lazy-string-keys-100000", "Benchmarks/ui-lazy-string-keys-100000.swift", 3),
    ("ui-list-rows-1000", "Benchmarks/ui-list-rows-1000.swift", 3),
]

COLD_START_PROGRAMS = [
    ("cold-check-empty", "Scripts/perf/programs/empty.swift", 5),
    ("cold-check-500-lines", "Benchmarks/compile-500-lines.swift", 5),
]

LINE_RE = re.compile(
    r"compile median (?P<compile>[0-9.]+) ms "
    r"\(parse (?P<parse>[0-9.]+), resolve (?P<resolve>[0-9.]+), emit (?P<emit>[0-9.]+)\), "
    r"run median (?P<run>[0-9.]+) ms"
    r"(?:, view median (?P<view>[0-9.]+) ms)?"
    r"(?:, rebuild median (?P<rebuild>[0-9.]+) ms)?"
    r"(?:, first frame median (?P<first_frame>[0-9.]+) ms)?"
    r"(?:, press to frame median (?P<press>[0-9.]+) ms, longest stall (?P<stall>[0-9.]+) ms)?"
)

def parse_bench_line(text: str) -> dict:
    for line in text.splitlines():
        m = LINE_RE.search(line)
        if m:
            return {k: float(v) for k, v in m.groupdict().items() if v is not None}
    raise RuntimeError(f"Unrecognized paperplane bench output:\n{text}")

def run_cmd(args: list[str]) -> str:
    proc = subprocess.run(args, capture_output=True, text=True)
    if proc.returncode != 0:
        raise RuntimeError(f"Command failed ({proc.returncode}): {' '.join(args)}\n{proc.stderr}\n{proc.stdout}")
    return proc.stdout

def git_commit() -> str:
    return subprocess.check_output(["git", "rev-parse", "--short", "HEAD"], text=True).strip()

def swift_version() -> str:
    return subprocess.check_output(["swift", "--version"], text=True).splitlines()[0].strip()

def machine_model() -> str:
    try:
        brand = subprocess.check_output(["sysctl", "-n", "machdep.cpu.brand_string"], text=True).strip()
        return brand
    except Exception:
        return "unknown"

def load_avg() -> list[float]:
    return [round(x, 2) for x in os.getloadavg()]

def measure_cold_start(paperplane: str, path: str, runs: int) -> dict:
    samples = []
    for _ in range(runs):
        t0 = time.perf_counter()
        run_cmd([paperplane, "check", path])
        samples.append((time.perf_counter() - t0) * 1000.0)
    return {
        "wall_ms": round(statistics.median(samples), 3),
        "samples_ms": [round(s, 3) for s in samples],
    }

def measure_benchmark(paperplane: str, path: str, runs: int) -> dict:
    per_metric: dict[str, list[float]] = {}
    for _ in range(runs):
        out = run_cmd([paperplane, "bench", path])
        parsed = parse_bench_line(out)
        for k, v in parsed.items():
            per_metric.setdefault(k, []).append(v)
    result = {}
    for k, vals in per_metric.items():
        result[k] = round(statistics.median(vals), 3)
    return result

def compare_results(base: dict, head: dict, threshold_pct: float) -> int:
    print(f"Comparing base ({base['metadata']['commit']}) -> head ({head['metadata']['commit']})")
    print(f"{'Benchmark':<30} {'Metric':<12} {'Base (ms)':>10} {'Head (ms)':>10} {'Delta':>10}")
    print("-" * 76)
    regressions = 0
    for section in ("cold_start", "benchmarks"):
        b_sec = base.get(section, {})
        h_sec = head.get(section, {})
        for name, h_metrics in h_sec.items():
            b_metrics = b_sec.get(name, {})
            for metric, h_val in h_metrics.items():
                if not isinstance(h_val, (int, float)) or metric not in b_metrics:
                    continue
                b_val = b_metrics[metric]
                if b_val == 0:
                    continue
                pct = ((h_val - b_val) / b_val) * 100.0
                marker = ""
                if pct > threshold_pct:
                    marker = " [SLOWER]"
                    regressions += 1
                elif pct < -5.0:
                    marker = " [FASTER]"
                print(f"{name:<30} {metric:<12} {b_val:>10.3f} {h_val:>10.3f} {pct:>+9.1f}%{marker}")
    return 1 if regressions > 0 else 0

def main() -> int:
    ap = argparse.ArgumentParser(description="Run and compare Paper Plane release benchmarks.")
    ap.add_argument("--paperplane", default=".build/release/paperplane", help="Path to release paperplane binary")
    ap.add_argument("--output", help="Write JSON results to this file")
    ap.add_argument("--compare", help="Compare against a saved baseline JSON file")
    ap.add_argument("--only", help="Comma-separated substring filter for benchmark names")
    ap.add_argument("--runs", type=int, help="Override run count for all benchmarks")
    ap.add_argument("--threshold", type=float, default=15.0, help="Regression warning threshold percent")
    ap.add_argument("--compare-only", nargs=2, metavar=("BASE", "HEAD"), help="Compare two existing JSON files")
    args = ap.parse_args()

    if args.compare_only:
        with open(args.compare_only[0]) as f:
            base = json.load(f)
        with open(args.compare_only[1]) as f:
            head = json.load(f)
        return compare_results(base, head, args.threshold)

    if not os.path.isfile(args.paperplane):
        print(f"Missing binary: {args.paperplane}. Build with `swift build -c release --product paperplane`.", file=sys.stderr)
        return 2

    only_filters = [s.strip() for s in args.only.split(",")] if args.only else None

    def selected(name: str) -> bool:
        return only_filters is None or any(f in name for f in only_filters)

    load_before = load_avg()
    cold_results = {}
    for name, path, default_runs in COLD_START_PROGRAMS:
        if not selected(name):
            continue
        runs = args.runs or default_runs
        print(f"[cold] {name} ({runs} runs)...", file=sys.stderr, flush=True)
        cold_results[name] = measure_cold_start(args.paperplane, path, runs)

    bench_results = {}
    for name, path, default_runs in BENCHMARKS:
        if not selected(name):
            continue
        runs = args.runs or default_runs
        print(f"[bench] {name} ({runs} runs)...", file=sys.stderr, flush=True)
        bench_results[name] = measure_benchmark(args.paperplane, path, runs)

    load_after = load_avg()
    payload = {
        "metadata": {
            "commit": git_commit(),
            "timestamp_utc": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
            "machine": machine_model(),
            "swift_version": swift_version(),
            "paperplane_binary": args.paperplane,
            "load_before": load_before,
            "load_after": load_after,
        },
        "cold_start": cold_results,
        "benchmarks": bench_results,
    }

    if args.output:
        os.makedirs(os.path.dirname(os.path.abspath(args.output)), exist_ok=True)
        with open(args.output, "w") as f:
            json.dump(payload, f, indent=2)
            f.write("\n")
        print(f"Saved results to {args.output}", file=sys.stderr)
    else:
        print(json.dumps(payload, indent=2))

    if args.compare:
        with open(args.compare) as f:
            base = json.load(f)
        compare_results(base, payload, args.threshold)

    return 0

if __name__ == "__main__":
    raise SystemExit(main())
PY
