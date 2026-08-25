# FPGA Physical Implementation & Timing Closure

A reproducible FPGA CAD project that compares two implementations of the same eight-lane dot-product datapath:

- **Baseline:** eight multipliers plus a complete reduction tree between register boundaries.
- **Pipelined:** registers after multiplication and between every reduction-tree level.

The goal is to make a real physical-design tradeoff measurable: timing versus latency/resource cost. The project runs the designs through the open-source **VTR 9 / VPR** flow and collects post-route timing and block-usage metrics over multiple placement seeds.

## What is actually implemented

- Synthesizable Verilog RTL for both designs.
- Self-checking SystemVerilog testbench that compares both implementations against the same reference values.
- Python bit-accurate reference model and unit tests.
- 5 ns SDC timing target.
- Automated VTR/VPR seed sweep.
- Machine-readable collection of critical-path delay, Fmax, setup WNS/TNS, net count, and block usage.
- Median QoR summary generation.
- GitHub Actions simulation/test workflow.
- Interview notes and résumé wording that distinguish implemented work from measured results.

## Repository layout

```text
rtl/                     baseline and pipelined Verilog
constraints/             SDC timing constraint
tb/                      self-checking RTL testbench
scripts/                  VTR runner, reference model, sanity checks
tests/                    Python unit tests
results/                  generated post-route QoR data
docs/                     interview notes and résumé bullets
.github/workflows/        CI
```

## 1. Local checks

These do not require VTR:

```bash
make check
make test
```

For RTL simulation, install Icarus Verilog and run:

```bash
make sim
```

The testbench drives deterministic and randomized transactions into both implementations and fails on any functional mismatch.

## 2. Install VTR 9.0.0

The helper script clones the official VTR 9.0.0 release, installs its Ubuntu/Debian dependencies, and builds it:

```bash
./scripts/bootstrap_vtr.sh
export VTR_ROOT="$PWD/tools/vtr-verilog-to-routing"
```

You may instead point `VTR_ROOT` at an existing VTR 9.x checkout.

## 3. Run physical implementation experiments

```bash
make vtr VTR_ROOT="$VTR_ROOT"
```

By default this runs **baseline and pipelined designs across seeds 1-5** using VTR's `timing/EArch.xml` reference architecture and a fixed route channel width of 100.

Equivalent direct command:

```bash
python3 scripts/run_vtr_experiments.py \
  --vtr-root "$VTR_ROOT" \
  --seeds 1 2 3 4 5 \
  --route-chan-width 100
```

To target a different VTR architecture capture:

```bash
python3 scripts/run_vtr_experiments.py \
  --vtr-root "$VTR_ROOT" \
  --architecture /path/to/architecture.xml
```

## 4. Results

Successful experiments generate:

```text
results/results.csv
results/SUMMARY.md
results/runs/<design>/seed_<N>/
```

`results.csv` contains one row per implementation/seed with:

- critical-path delay (ns)
- Fmax (MHz)
- setup worst negative slack (ns)
- setup total negative slack (ns)
- number of nets and mapped cluster-level blocks
- experiment runtime and pass/fail status

The summary reports medians rather than cherry-picking a single placement seed.

## Design tradeoff

The baseline has one-cycle result latency but a long register-to-register combinational path. The pipelined variant has four-cycle latency, but reduces logic depth between register boundaries. The expected physical-design tradeoff is:

| Property | Baseline | Pipelined |
|---|---|---|
| Functional result | Same | Same |
| Result latency | 1 cycle | 4 cycles |
| Throughput after fill | 1 result/cycle | 1 result/cycle |
| Combinational depth | High | Lower per stage |
| Sequential resources | Lower | Higher |
| Expected Fmax | Lower | Higher |

Actual Fmax and resource numbers are intentionally **not hard-coded**. They are produced by VPR on the machine and architecture used for the experiment.

## Why VTR/VPR

VTR provides the full FPGA CAD flow from Verilog through synthesis/technology mapping to implementation. In VTR 9, the default front end uses Parmys/Yosys, ABC performs logic optimization and technology mapping, and VPR performs FPGA packing, placement, routing, and timing analysis.

## Interview-ready questions

You should be able to answer:

- What creates the critical path in the baseline?
- Why does pipelining improve Fmax but not single-transaction latency?
- Why does placement seed affect timing?
- Why compare medians across seeds?
- What is the difference between packing, placement, and routing?
- What does negative setup slack mean?
- Why can two logically identical netlists have different post-route timing?
- Why use a fixed channel width for the controlled comparison?

See [`docs/interview_notes.md`](docs/interview_notes.md) for concise answers.

## Status

The repository implementation, tests, experiment harness, and documentation are complete. Post-route performance metrics require running VTR on a machine with VTR installed; no unmeasured timing numbers are claimed in this repository.
