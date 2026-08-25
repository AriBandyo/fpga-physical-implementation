# FPGA Physical Implementation & Timing Analysis

A reproducible FPGA CAD project comparing the post-route behavior of two functionally equivalent **8-lane dot-product datapaths**:

- **Baseline:** eight multipliers followed by the complete reduction path between register boundaries.
- **Pipelined:** registers inserted after multiplication and through the reduction tree to reduce combinational depth per stage.

Both implementations are verified for functional equivalence and then taken through the open-source **VTR/VPR FPGA CAD flow** for synthesis, technology mapping, packing, placement, routing, and post-route timing analysis.

The experiment measures how an RTL-level pipelining decision translates into real physical-design tradeoffs in **critical-path delay, Fmax, timing slack, and mapped resource usage**.

---

## Results

Physical implementation was evaluated across **5 placement seeds per design**, producing **10 successful VPR runs**.

### Experimental setup

- **Architecture:** VTR `timing/EArch.xml`
- **Route channel width:** 100
- **Clock constraint:** 5.000 ns
- **Target frequency:** 200 MHz
- **Placement seeds:** 1, 2, 3, 4, 5
- **Designs:** baseline and pipelined

### Median post-route results

| Metric                |       Baseline |      Pipelined |                   Change |
| --------------------- | -------------: | -------------: | -----------------------: |
| Passed seeds          |            5/5 |            5/5 |                        — |
| Critical-path delay   |       9.437 ns |       4.951 ns |          **47.5% lower** |
| Fmax                  |     105.97 MHz |     201.99 MHz |         **90.6% higher** |
| Mapped blocks         |            318 |            358 |         **12.6% higher** |
| Nets                  |            791 |           1216 |   Higher with pipelining |
| Functional throughput | 1 result/cycle | 1 result/cycle | Same after pipeline fill |
| Result latency        |        1 cycle |       4 cycles |   Higher with pipelining |

The pipelined implementation increased median post-route Fmax from **105.97 MHz to 201.99 MHz**, a **90.6% improvement**, while reducing median critical-path delay from **9.437 ns to 4.951 ns**.

This improvement comes with a physical cost: mapped block usage increased from **318 to 358 blocks**, reflecting the additional registers and routing introduced by pipelining.

---

## Per-seed timing results

| Design    | Seed | CPD (ns) | Fmax (MHz) | Setup WNS (ns) | Setup TNS (ns) |
| --------- | ---: | -------: | ---------: | -------------: | -------------: |
| Baseline  |    1 |   9.4371 |    105.965 |        -4.4371 |       -141.272 |
| Baseline  |    2 |   9.4719 |    105.575 |        -4.4719 |       -142.144 |
| Baseline  |    3 |   9.6991 |    103.102 |        -4.6991 |       -144.995 |
| Baseline  |    4 |   9.3422 |    107.041 |        -4.3422 |       -137.635 |
| Baseline  |    5 |   9.4364 |    105.973 |        -4.4364 |       -141.643 |
| Pipelined |    1 |   4.9508 |    201.989 |         0.0000 |          0.000 |
| Pipelined |    2 |   4.9474 |    202.125 |         0.0000 |          0.000 |
| Pipelined |    3 |   5.0396 |    198.430 |        -0.0396 |         -0.083 |
| Pipelined |    4 |   5.0963 |    196.223 |        -0.0963 |         -0.359 |
| Pipelined |    5 |   4.9344 |    202.660 |         0.0000 |          0.000 |

The baseline misses the 5 ns timing target across all five seeds.

The pipelined implementation meets the 200 MHz target in **3 of 5 placement seeds** and comes within approximately 0.10 ns of timing closure in the remaining two. Its median critical-path delay is below the 5 ns target.

This also illustrates why FPGA physical-design results should not be evaluated from a single placement seed.

---

## What is implemented

- Synthesizable Verilog RTL for baseline and pipelined datapaths
- Self-checking SystemVerilog testbench
- Python bit-accurate reference model
- Deterministic and randomized functional tests
- 5 ns SDC clock and I/O timing constraints
- Automated VTR/VPR physical-implementation flow
- Five-seed placement sweep for each design
- Fixed routing channel width for controlled comparison
- Automatic post-route metric extraction
- CSV output containing per-seed QoR measurements
- Median QoR summary generation
- GitHub Actions simulation and test workflow
- Documentation covering timing and physical-design concepts

---

## Repository layout

```text
rtl/
├── dot_product_baseline.v
└── dot_product_pipelined.v

tb/
└── tb_dot_product.sv

constraints/
└── clock.sdc

scripts/
├── bootstrap_vtr.sh
├── check_project.py
├── reference_model.py
└── run_vtr_experiments.py

tests/
└── test_reference_model.py

results/
├── results.csv
└── SUMMARY.md

docs/
├── interview_notes.md
└── resume_bullets.md

.github/workflows/
```

Generated VPR run directories, the local VTR checkout, and simulation build artifacts are excluded from version control.

---

## Functional verification

Both RTL implementations are tested against the same expected dot-product result.

Run:

```bash
make sim
```

Example successful output:

```text
PASS: 23 transactions matched in baseline and pipelined designs
```

The self-checking SystemVerilog testbench accounts for the different pipeline latencies before comparing output values.

Python reference-model tests can be run with:

```bash
make test
```

Repository sanity checks are available through:

```bash
make check
```

---

## Design architecture

### Baseline

The baseline implementation performs the multiplication and reduction work with a long combinational path between register boundaries.

Conceptually:

```text
Inputs
  │
  ▼
8 parallel multipliers
  │
  ▼
Reduction tree
  │
  ▼
Output register
```

This minimizes pipeline depth but leaves more arithmetic logic on the critical path.

### Pipelined

The optimized implementation inserts registers between arithmetic stages:

```text
Inputs
  │
  ▼
8 parallel multipliers
  │
Register
  ▼
Reduction level 1
  │
Register
  ▼
Reduction level 2
  │
Register
  ▼
Final reduction
  │
Register
  ▼
Output
```

The arithmetic operation is unchanged, but the maximum amount of combinational logic between sequential boundaries is reduced.

After pipeline fill, both implementations can accept and produce a transaction every cycle.

---

## Why pipelining improves timing

The maximum clock frequency of a synchronous datapath is constrained by its longest register-to-register timing path.

Conceptually:

```text
Tclk >= Tcq + Tlogic + Trouting + Tsetup
```

The baseline places substantially more multiplication, addition, and routing delay between sequential boundaries.

Pipelining introduces additional register boundaries, dividing the combinational path into shorter stages.

The experiment demonstrates the physical consequence:

```text
Baseline median CPD
9.437 ns
      │
      │  pipeline arithmetic stages
      ▼
Pipelined median CPD
4.951 ns
```

This corresponds to the measured Fmax increase:

```text
105.97 MHz  →  201.99 MHz
```

The tradeoff is increased latency and resource usage.

---

## Timing closure behavior

A 5 ns period corresponds to:

```text
1 / 5 ns = 200 MHz
```

For the baseline implementation, all placement seeds have substantial negative setup slack.

Example:

```text
Seed 1 WNS = -4.4371 ns
```

This means the implementation cannot satisfy the requested 5 ns clock period.

For the pipelined implementation:

```text
Seed 1 WNS = 0
Seed 2 WNS = 0
Seed 3 WNS = -0.0396 ns
Seed 4 WNS = -0.0963 ns
Seed 5 WNS = 0
```

Three implementations meet the timing constraint directly, while the remaining two are close to closure.

This demonstrates both the benefit of pipelining and the physical variability introduced by placement and routing.

---

## Why multiple placement seeds?

Placement is heuristic.

Different seeds can produce different physical locations for logic blocks, which changes routing distance and therefore timing.

For example, the pipelined implementation ranged from:

```text
196.223 MHz
```

to:

```text
202.660 MHz
```

across the five tested seeds.

Using the **median across several seeds** provides a more defensible comparison than selecting the best individual result.

---

## Physical-design tradeoff

| Property                | Baseline       | Pipelined           |
| ----------------------- | -------------- | ------------------- |
| Arithmetic function     | Same           | Same                |
| Functional throughput   | 1 result/cycle | 1 result/cycle      |
| Result latency          | 1 cycle        | 4 cycles            |
| Median CPD              | 9.437 ns       | 4.951 ns            |
| Median Fmax             | 105.97 MHz     | 201.99 MHz          |
| Mapped blocks           | 318            | 358                 |
| Nets                    | 791            | 1216                |
| 200 MHz timing behavior | Misses target  | Median meets target |

The central result is therefore not simply that pipelining makes the RTL “faster.”

It demonstrates a measurable **timing versus latency and resource tradeoff after physical implementation**.

---

## VTR/VPR flow

The project uses the open-source Verilog-to-Routing toolchain.

The physical implementation flow is:

```text
Verilog RTL
    │
    ▼
Parmys / Yosys
Synthesis
    │
    ▼
ABC
Logic optimization and technology mapping
    │
    ▼
VPR Packing
    │
    ▼
VPR Placement
    │
    ▼
VPR Routing
    │
    ▼
Static Timing Analysis
    │
    ▼
CPD / Fmax / WNS / TNS / Resource Metrics
```

This allows the project to compare designs using post-route physical timing rather than relying only on behavioral simulation or RTL-level expectations.

---

## Running the VTR experiments

The project expects a compatible VTR 9.x checkout.

Set:

```bash
export VTR_ROOT=/path/to/vtr-verilog-to-routing
```

Then run:

```bash
make vtr
```

By default, the Makefile evaluates both designs across seeds:

```text
1 2 3 4 5
```

with:

```text
ROUTE_CHAN_WIDTH = 100
```

Equivalent direct invocation:

```bash
python3 scripts/run_vtr_experiments.py \
  --vtr-root "$VTR_ROOT" \
  --seeds 1 2 3 4 5 \
  --route-chan-width 100
```

The runner generates:

```text
results/results.csv
results/SUMMARY.md
results/runs/<design>/seed_<N>/
```

Temporary per-run implementation artifacts under `results/runs/` are intentionally excluded from Git.

---

## Collected metrics

For every physical-implementation run, the experiment records:

- Pass/fail status
- Runtime
- Critical-path delay
- Maximum clock frequency
- Setup worst negative slack
- Setup total negative slack
- Net count
- Mapped block count
- Input pin count
- Output pin count

The raw measurements are available in:

```text
results/results.csv
```

and aggregate median results are available in:

```text
results/SUMMARY.md
```

---

## Reproducing the comparison

Run functional verification first:

```bash
make check
make test
make sim
```

Then configure VTR:

```bash
export VTR_ROOT=/path/to/vtr-verilog-to-routing
```

Run the complete physical experiment:

```bash
make vtr
```

To execute a single placement seed:

```bash
SEEDS=1 make vtr
```

To test a different route channel width:

```bash
ROUTE_CHAN_WIDTH=120 make vtr
```

---

## Key takeaways

1. **RTL functionality alone does not determine achievable clock frequency.**

2. **Pipelining reduced the measured post-route critical path from 9.437 ns to 4.951 ns.**

3. **Median Fmax increased by 90.6%, from 105.97 MHz to 201.99 MHz.**

4. **The timing improvement required additional physical resources, increasing mapped blocks from 318 to 358.**

5. **Placement seed affected post-route timing even though the RTL was unchanged.**

6. **The baseline failed the 200 MHz timing target across all evaluated seeds, while the pipelined design met it in three of five and achieved a median above 200 MHz.**

7. **Physical implementation provides information that cannot be established from behavioral simulation alone.**

---

## Interview topics

This project can be used to discuss:

- Critical paths
- Static timing analysis
- Setup slack
- Timing closure
- RTL pipelining
- Pipeline latency versus throughput
- FPGA packing
- Placement
- Routing
- Placement-seed variability
- Resource/timing tradeoffs
- Logic depth versus routing delay
- Fmax
- VTR/VPR
- Reproducible QoR benchmarking

Additional notes are available in:

```text
docs/interview_notes.md
```

---

## Status

**Complete.**

- RTL implementations complete
- Functional verification passing
- Python reference tests passing
- VTR synthesis operational
- VPR packing, placement, and routing operational
- Post-route timing analysis operational
- 5/5 baseline placement seeds passed
- 5/5 pipelined placement seeds passed
- 10/10 total implementation runs completed successfully
- Per-seed results recorded
- Median QoR comparison generated

The reported timing and resource numbers are measured results from the documented VTR/VPR experiment and are not estimated or theoretical values.
