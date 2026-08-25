#!/usr/bin/env python3
"""Run VTR/VPR seed sweeps for baseline and pipelined RTL and collect QoR.

Requires VTR 9.x. VTR_ROOT can be supplied by --vtr-root or environment.
The default architecture is VTR's timing/EArch.xml reference architecture.
"""

from __future__ import annotations

import argparse
import csv
import json
import os
import re
import shutil
import statistics
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

DESIGNS = {
    "baseline": ROOT / "rtl" / "dot_product_baseline.v",
    "pipelined": ROOT / "rtl" / "dot_product_pipelined.v",
}


def parse_args() -> argparse.Namespace:
    p = argparse.ArgumentParser()
    p.add_argument("--vtr-root", type=Path, default=os.environ.get("VTR_ROOT"))
    p.add_argument("--architecture", type=Path)
    p.add_argument("--seeds", type=int, nargs="+", default=[1, 2, 3, 4, 5])
    p.add_argument("--route-chan-width", type=int, default=100)
    p.add_argument("--results-dir", type=Path, default=ROOT / "results")
    p.add_argument("--keep-temp", action="store_true")
    return p.parse_args()


def ensure_file(path: Path, label: str) -> Path:
    path = path.expanduser().resolve()
    if not path.is_file():
        raise SystemExit(f"{label} not found: {path}")
    return path


def read_clock_period_ns(sdc: Path) -> float | None:
    """Extract the first create_clock period from the active SDC file."""
    text = sdc.read_text(encoding="utf-8")

    match = re.search(
        r"create_clock\b[^\n]*?-period\s+([0-9]*\.?[0-9]+)",
        text,
    )

    if not match:
        return None

    return float(match.group(1))


def run_one(
    run_script: Path,
    arch: Path,
    design_name: str,
    rtl: Path,
    seed: int,
    route_chan_width: int,
    run_dir: Path,
) -> dict:

    run_dir.mkdir(parents=True, exist_ok=True)

    timing_json = (run_dir / "timing_summary.json").resolve()
    block_json = (run_dir / "block_usage.json").resolve()
    sdc = (ROOT / "constraints" / "clock.sdc").resolve()
    temp_dir = (run_dir / "temp").resolve()
    stdout_file = run_dir / "run_stdout.txt"

    period_ns = read_clock_period_ns(sdc)

    cmd = [
        sys.executable,
        str(run_script),
        str(rtl),
        str(arch),
        "-temp_dir",
        str(temp_dir),
        "--route_chan_width",
        str(route_chan_width),
        "--seed",
        str(seed),
        "--sdc_file",
        str(sdc),
        "--write_timing_summary",
        str(timing_json),
        "--write_block_usage",
        str(block_json),
    ]

    started = time.perf_counter()

    with stdout_file.open("w", encoding="utf-8") as out:
        proc = subprocess.run(
            cmd,
            stdout=out,
            stderr=subprocess.STDOUT,
        )

    elapsed = time.perf_counter() - started

    row = {
        "design": design_name,
        "seed": seed,
        "run_status": "RUN_OK" if proc.returncode == 0 else "FAIL",
        "timing_met": "N/A",
        "target_period_ns": (
            round(period_ns, 6) if period_ns is not None else ""
        ),
        "target_mhz": (
            round(1000.0 / period_ns, 3)
            if period_ns not in (None, 0)
            else ""
        ),
        "runtime_s": round(elapsed, 3),
        "cpd_ns": "",
        "fmax_mhz": "",
        "swns_ns": "",
        "stns_ns": "",
        "num_nets": "",
        "num_blocks": "",
        "input_pins": "",
        "output_pins": "",
    }

    if timing_json.exists():
        data = json.loads(timing_json.read_text())

        row.update(
            {
                "cpd_ns": data.get("cpd", ""),
                "fmax_mhz": data.get("fmax", ""),
                "swns_ns": data.get("swns", ""),
                "stns_ns": data.get("stns", ""),
            }
        )

        swns = row["swns_ns"]

        if (
            proc.returncode == 0
            and swns not in ("", None)
        ):
            row["timing_met"] = (
                "YES" if float(swns) >= 0.0 else "NO"
            )

    if block_json.exists():
        data = json.loads(block_json.read_text())

        row.update(
            {
                "num_nets": data.get("num_nets", ""),
                "num_blocks": data.get("num_blocks", ""),
                "input_pins": data.get("input_pins", ""),
                "output_pins": data.get("output_pins", ""),
            }
        )

        # Preserve architecture-specific block breakdown for analysis.
        (run_dir / "block_breakdown.json").write_text(
            json.dumps(data.get("blocks", {}), indent=2) + "\n"
        )

    return row


def write_csv(rows: list[dict], path: Path) -> None:
    fields = list(rows[0].keys())

    with path.open("w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=fields)
        writer.writeheader()
        writer.writerows(rows)


def numeric(
    rows: list[dict],
    design: str,
    field: str,
) -> list[float]:

    values = []

    for row in rows:
        if (
            row["design"] == design
            and row["run_status"] == "RUN_OK"
            and row[field] != ""
        ):
            values.append(float(row[field]))

    return values


def write_summary(
    rows: list[dict],
    path: Path,
    arch: Path,
    route_chan_width: int,
) -> None:

    sdc = ROOT / "constraints" / "clock.sdc"
    period_ns = read_clock_period_ns(sdc)

    if period_ns is not None:
        target_mhz = 1000.0 / period_ns
        target_text = (
            f"`{period_ns:.3f} ns / {target_mhz:.2f} MHz`"
        )
    else:
        target_text = "`unknown`"

    lines = [
        "# VTR/VPR QoR Summary",
        "",
        f"Architecture: `{arch}`  ",
        f"Fixed route channel width: `{route_chan_width}`  ",
        f"Clock target: {target_text}",
        "",
        "| Design | Successful runs | Timing met | Median CPD (ns) | Median Fmax (MHz) | Median blocks |",
        "|---|---:|---:|---:|---:|---:|",
    ]

    metrics = {}

    for design in DESIGNS:
        cpd = numeric(rows, design, "cpd_ns")
        fmax = numeric(rows, design, "fmax_mhz")
        blocks = numeric(rows, design, "num_blocks")

        successful_rows = [
            row
            for row in rows
            if row["design"] == design
            and row["run_status"] == "RUN_OK"
        ]

        timing_met_count = sum(
            1
            for row in successful_rows
            if row["timing_met"] == "YES"
        )

        metrics[design] = (
            cpd,
            fmax,
            blocks,
            len(successful_rows),
            timing_met_count,
        )

    for design in DESIGNS:
        (
            cpd,
            fmax,
            blocks,
            successful_runs,
            timing_met_count,
        ) = metrics[design]

        cpd_txt = (
            f"{statistics.median(cpd):.3f}"
            if cpd
            else "n/a"
        )

        fmax_txt = (
            f"{statistics.median(fmax):.2f}"
            if fmax
            else "n/a"
        )

        blocks_txt = (
            f"{statistics.median(blocks):.0f}"
            if blocks
            else "n/a"
        )

        lines.append(
            f"| {design} | "
            f"{successful_runs} | "
            f"{timing_met_count}/{successful_runs} | "
            f"{cpd_txt} | "
            f"{fmax_txt} | "
            f"{blocks_txt} |"
        )

    base_f = numeric(rows, "baseline", "fmax_mhz")
    pipe_f = numeric(rows, "pipelined", "fmax_mhz")

    if base_f and pipe_f:
        baseline_median = statistics.median(base_f)
        pipeline_median = statistics.median(pipe_f)

        gain = (
            ((pipeline_median / baseline_median) - 1.0) * 100.0
            if baseline_median
            else 0.0
        )

        lines += [
            "",
            f"Median Fmax change from pipelining: **{gain:+.1f}%**.",
        ]

    lines += [
        "",
        "`RUN_OK` means the VTR/VPR implementation completed successfully.",
        "`timing_met=YES` means setup WNS is non-negative for the requested clock target.",
        "",
        "Use `results.csv` for the complete per-seed measurements.",
    ]

    path.write_text(
        "\n".join(lines) + "\n",
        encoding="utf-8",
    )


def main() -> int:
    args = parse_args()

    if not args.vtr_root:
        raise SystemExit(
            "Set VTR_ROOT or pass "
            "--vtr-root /path/to/vtr-verilog-to-routing"
        )

    vtr_root = Path(args.vtr_root).expanduser().resolve()

    run_script = ensure_file(
        vtr_root
        / "vtr_flow"
        / "scripts"
        / "run_vtr_flow.py",
        "run_vtr_flow.py",
    )

    arch = args.architecture or (
        vtr_root
        / "vtr_flow"
        / "arch"
        / "timing"
        / "EArch.xml"
    )

    arch = ensure_file(
        Path(arch),
        "architecture",
    )

    results_dir = args.results_dir.expanduser().resolve()
    results_dir.mkdir(
        parents=True,
        exist_ok=True,
    )

    rows = []

    for design_name, rtl in DESIGNS.items():
        for seed in args.seeds:

            run_dir = (
                results_dir
                / "runs"
                / design_name
                / f"seed_{seed}"
            )

            print(
                f"[{design_name}] seed={seed}"
            )

            row = run_one(
                run_script,
                arch,
                design_name,
                rtl.resolve(),
                seed,
                args.route_chan_width,
                run_dir,
            )

            rows.append(row)

            timing_text = {
                "YES": "MET",
                "NO": "MISS",
                "N/A": "N/A",
            }[row["timing_met"]]

            print(
                f"  {row['run_status']} "
                f"timing={timing_text} "
                f"cpd={row['cpd_ns']} "
                f"fmax={row['fmax_mhz']} "
                f"wns={row['swns_ns']}"
            )

            if (
                not args.keep_temp
                and row["run_status"] == "RUN_OK"
            ):
                shutil.rmtree(
                    run_dir / "temp",
                    ignore_errors=True,
                )

    write_csv(
        rows,
        results_dir / "results.csv",
    )

    write_summary(
        rows,
        results_dir / "SUMMARY.md",
        arch,
        args.route_chan_width,
    )

    failures = [
        row
        for row in rows
        if row["run_status"] != "RUN_OK"
    ]

    print(
        f"\nWrote {results_dir / 'results.csv'}"
    )

    print(
        f"Wrote {results_dir / 'SUMMARY.md'}"
    )

    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
