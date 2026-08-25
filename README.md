# FPGA Physical Implementation & Timing Closure

A reproducible FPGA CAD study comparing two functionally equivalent **8-lane dot-product datapaths** and measuring how RTL pipelining affects post-route timing, resource usage, and timing closure.

The project implements:

- **Baseline architecture:** eight parallel multipliers followed by a reduction tree with a long combinational path between register boundaries.
- **Pipelined architecture:** registers inserted between arithmetic stages to reduce combinational depth and improve achievable clock frequency.

Both designs are functionally verified and then taken through the open-source **VTR/VPR FPGA CAD flow** for synthesis, technology mapping, packing, placement, routing, and static timing analysis.

---

## Results

The canonical experiment uses:

- **VTR/VPR:** VTR 9.x development build
- **Architecture:** VTR `timing/EArch.xml`
- **Clock target:** 5.000 ns
- **Target frequency:** 200 MHz
- **Route channel width:** 100
- **Placement seeds:** 1, 2, 3, 4, 5
- **Implementations:** baseline and pipelined

A total of **10 VTR/VPR implementation runs completed successfully**.

### Median post-route QoR

| Metric                           |       Baseline |      Pipelined |
| -------------------------------- | -------------: | -------------: |
| Successful VTR/VPR runs          |            5/5 |            5/5 |
| Seeds meeting 200 MHz timing     |            0/5 |            3/5 |
| Median critical-path delay       |   **9.437 ns** |   **4.951 ns** |
| Median Fmax reported by VPR      | **105.97 MHz** | **201.99 MHz** |
| Median mapped blocks             |        **318** |        **358** |
| Nets                             |        **791** |       **1216** |
| Functional throughput after fill | 1 result/cycle | 1 result/cycle |
| Result latency                   |        1 cycle |       4 cycles |

Under this controlled VTR/VPR flow, pipelining:

- reduced median critical-path delay by approximately **47.5%**
- increased median reported Fmax by approximately **90.6%**
- increased mapped block usage by approximately **12.6%**

The performance improvement therefore comes with increased latency and physical resource usage.

---

## Per-seed timing results

### Baseline

| Seed | CPD (ns) | Fmax (MHz) | Setup WNS (ns) | 200 MHz timing |
| ---: | -------: | ---------: | -------------: | -------------- |
|    1 |   9.4371 |    105.965 |        -4.4371 | MISS           |
|    2 |   9.4719 |    105.575 |        -4.4719 | MISS           |
|    3 |   9.6991 |    103.102 |        -4.6991 | MISS           |
|    4 |   9.3422 |    107.041 |        -4.3422 | MISS           |
|    5 |   9.4364 |    105.973 |        -4.4364 | MISS           |

All five baseline placements miss the 5 ns clock target by more than 4 ns of worst setup slack.

### Pipelined

| Seed | CPD (ns) | Fmax (MHz) | Setup WNS (ns) | 200 MHz timing |
| ---: | -------: | ---------: | -------------: | -------------- |
|    1 |   4.9508 |    201.989 |         0.0000 | MET            |
|    2 |   4.9474 |    202.125 |         0.0000 | MET            |
|    3 |   5.0396 |    198.430 |        -0.0396 | MISS           |
|    4 |   5.0963 |    196.223 |        -0.0963 | MISS           |
|    5 |   4.9344 |    202.660 |         0.0000 | MET            |

Three of five pipelined placements meet the 200 MHz target. The remaining two miss by less than 0.10 ns.

This illustrates why physical-design results should be evaluated across multiple placement seeds rather than from a single run.

---

## Timing-Boundary Validation

A post-route Fmax close to the requested clock target does not, by itself, prove that the target represents the design's practical timing limit.

To test this, the pipelined implementation was also evaluated using tighter clock constraints.

For seed 1:

| Requested period | Requested frequency | Result |
| ---------------: | ------------------: | ------ |
|          5.00 ns |          200.00 MHz | MET    |
|          4.95 ns |          202.02 MHz | MET    |
|          4.90 ns |          204.08 MHz | MISS   |
|          4.75 ns |          210.53 MHz | MISS   |
|          4.50 ns |          222.22 MHz | MISS   |
|          4.00 ns |          250.00 MHz | MISS   |

At 4.95 ns, seed 1 achieved:

```text
CPD  = 4.94301 ns
Fmax = 202.306 MHz
```

At 4.90 ns, the same seed failed timing with:

```text
CPD  = 5.00813 ns
Fmax = 199.675 MHz
```

A separate five-seed experiment at the 4.95 ns target closed timing in **2 of 5 seeds**.

These experiments place the practical timing-closure boundary for this implementation near **200–202 MHz under the tested VTR/VPR configuration**.

This is not presented as a universal hardware maximum. Placement, routing heuristics, architecture models, tool configuration, and optimization settings can affect the result.

---

## What is implemented

- Synthesizable Verilog for both datapaths
- Self-checking SystemVerilog verification
- Python bit-accurate reference model
- Deterministic and randomized test transactions
- SDC clock and I/O timing constraints
- Automated VTR/VPR implementation flow
- Multi-seed placement experiments
- Fixed routing channel width for controlled comparison
- Automatic extraction of post-route timing metrics
- Setup WNS and TNS analysis
- Critical-path and Fmax collection
- Net and mapped-block usage collection
- CSV output for per-seed measurements
- Automatic median QoR summary generation
- GitHub Actions simulation/test workflow

---

## Repository Layout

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

The local VTR checkout, simulation build directory, and individual VPR run directories are excluded from version control.

---

## Functional Verification

Run the self-checking RTL simulation with:

```bash
make sim
```

A successful run reports:

```text
PASS: 23 transactions matched in baseline and pipelined designs
```

The testbench compensates for the different pipeline latencies before comparing outputs.

Run the Python reference-model tests with:

```bash
make test
```

Repository sanity checks:

```bash
make check
```

---

## Architecture

### Baseline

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

The design performs substantial arithmetic work between sequential boundaries, producing a long critical path.

### Pipelined

Conceptually:

```text
Inputs
   │
   ▼
8 parallel multipliers
   │
Register
   ▼
Reduction stage
   │
Register
   ▼
Reduction stage
   │
Register
   ▼
Final reduction
   │
Register
   ▼
Output
```

Additional register boundaries reduce the amount of combinational logic and routing delay that must fit inside a single clock cycle.

---

## Why Pipelining Changes Fmax

For a synchronous register-to-register path, the clock period must accommodate approximately:

```text
Tclk >= Tcq + Tlogic + Trouting + Tsetup
```

The baseline architecture places more arithmetic and routing delay between registers.

Pipelining divides that work across several shorter stages.

Measured median critical-path delay changed from:

```text
9.437 ns
   │
   ▼
4.951 ns
```

and median VPR-reported Fmax changed from:

```text
105.97 MHz
    │
    ▼
201.99 MHz
```

The improvement is achieved at the cost of additional registers, routing, mapped blocks, and pipeline latency.

---

## Timing Closure

The canonical timing constraint is:

```text
5.000 ns = 200 MHz
```

Setup slack can be interpreted approximately as:

```text
Slack = required arrival time - actual arrival time
```

Negative setup slack indicates a timing violation.

For example, baseline seed 1 reports:

```text
CPD = 9.4371 ns
WNS = -4.4371 ns
```

The baseline therefore misses the requested clock period substantially.

Pipelined seed 1 reports:

```text
CPD = 4.95076 ns
WNS = 0
```

and meets the target.

The pipelined architecture meets timing in three of five canonical placement runs, while the baseline meets timing in none.

---

## Why Multiple Placement Seeds?

FPGA placement and routing are heuristic.

Different placement seeds can produce different physical locations for otherwise identical logic. That changes routing distance, congestion, and path delay.

For the pipelined design, the canonical five-seed experiment produced Fmax values between:

```text
196.223 MHz
```

and:

```text
202.660 MHz
```

Using multiple seeds and reporting the median reduces the risk of presenting a single unusually favorable placement as representative performance.

---

## Physical-Design Tradeoff

| Property              | Baseline       | Pipelined      |
| --------------------- | -------------- | -------------- |
| Arithmetic function   | Same           | Same           |
| Throughput after fill | 1 result/cycle | 1 result/cycle |
| Result latency        | 1 cycle        | 4 cycles       |
| Median CPD            | 9.437 ns       | 4.951 ns       |
| Median Fmax           | 105.97 MHz     | 201.99 MHz     |
| Mapped blocks         | 318            | 358            |
| Nets                  | 791            | 1216           |
| 200 MHz closure       | 0/5 seeds      | 3/5 seeds      |

The experiment therefore measures a real **timing versus latency and resource tradeoff** rather than only comparing behavioral RTL.

---

## VTR/VPR Flow

The implementation path is:

```text
Verilog RTL
    │
    ▼
Parmys / Yosys
Synthesis
    │
    ▼
ABC
Logic optimization
and technology mapping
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
CPD / Fmax / WNS / TNS
Resource metrics
```

The goal is to evaluate the consequences of RTL architecture decisions using post-route physical-design measurements instead of relying only on simulation or theoretical logic depth.

---

## Running the Experiment

Point the project at a compatible VTR checkout:

```bash
export VTR_ROOT=/path/to/vtr-verilog-to-routing
```

Run the canonical experiment:

```bash
make vtr
```

The default configuration evaluates:

```text
Seeds: 1 2 3 4 5
Route channel width: 100
```

Equivalent direct invocation:

```bash
python3 scripts/run_vtr_experiments.py \
  --vtr-root "$VTR_ROOT" \
  --seeds 1 2 3 4 5 \
  --route-chan-width 100
```

Run a single seed with:

```bash
SEEDS=1 make vtr
```

---

## Result Semantics

The experiment runner explicitly distinguishes **tool execution** from **timing closure**.

Example:

```text
RUN_OK timing=MET
```

means:

1. the VTR/VPR implementation completed successfully
2. setup WNS is non-negative for the requested clock period

Example:

```text
RUN_OK timing=MISS
```

means:

1. the implementation completed successfully
2. the design failed the requested timing constraint

This prevents successful CAD execution from being confused with successful timing closure.

---

## Collected Metrics

Each implementation run records:

- design
- placement seed
- VTR/VPR run status
- timing-met status
- requested clock period
- requested frequency
- implementation runtime
- critical-path delay
- reported Fmax
- setup worst negative slack
- setup total negative slack
- number of nets
- mapped block count
- input pin count
- output pin count

Per-seed data is stored in:

```text
results/results.csv
```

The generated median summary is stored in:

```text
results/SUMMARY.md
```

---

## Key Findings

1. Both architectures were functionally equivalent across the self-checking verification workload.

2. All **10 canonical VTR/VPR implementation runs completed successfully**.

3. The baseline architecture met the 200 MHz timing constraint in **0 of 5 placement seeds**.

4. The pipelined architecture met the 200 MHz timing constraint in **3 of 5 placement seeds**.

5. Median post-route CPD decreased from **9.437 ns to 4.951 ns**.

6. Median VPR-reported Fmax increased from **105.97 MHz to 201.99 MHz**, approximately **90.6% under the tested flow**.

7. Mapped block usage increased from **318 to 358**, demonstrating the physical cost of pipelining.

8. Different placement seeds produced measurable timing variation even though the RTL was unchanged.

9. Additional tighter-clock experiments placed the pipelined design's practical timing-closure boundary near **200–202 MHz** for this VTR/VPR configuration.

10. Post-route physical implementation reveals timing and resource behavior that cannot be established from behavioral simulation alone.

---

## Critical-Path Analysis

Post-route timing reports were inspected to determine why pipelining improved timing.

### Baseline

The baseline worst setup path traverses:

input → multiplier → multiple adder/reduction stages → LUT → result register

The seed-1 critical path reaches approximately **9.414 ns** data arrival time. The timing report shows the multiplier followed by several levels of carry-chain and reduction logic before reaching the output register.

### Pipelined

After adding pipeline registers, the dominant timing path changes significantly.

For pipelined seed 1, **all 100 worst setup paths begin at external `a_bus` or `b_bus` inputs**, and none of the top 100 paths begins at an internal pipeline register.

The worst path is approximately:

input → routing → multiplier → routing → LUT → first pipeline register

Representative delay components are:

- External input delay: 0.500 ns
- Routing into multiplier: 0.977 ns
- Multiplier delay: 1.523 ns
- Post-multiplier routing: 1.692 ns
- LUT delay: 0.235 ns

This shows that pipelining changed the physical timing bottleneck rather than simply shortening the original path.

The baseline is limited by a multiplier followed by a deep reduction network. After pipelining, the reduction network disappears from the dominant timing paths and the bottleneck shifts to the input/multiplier pipeline stage, where routing delay is comparable to the multiplier delay.

See [`docs/critical_path_analysis.md`](docs/critical_path_analysis.md) for the detailed timing-path analysis.

## Status

**Complete.**

- Baseline RTL implemented
- Pipelined RTL implemented
- Functional simulation passing
- 23 test transactions verified
- Python reference model implemented
- VTR synthesis operational
- VPR packing operational
- VPR placement operational
- VPR routing operational
- Static timing analysis operational
- Five-seed baseline experiment complete
- Five-seed pipelined experiment complete
- Timing closure explicitly tracked
- Timing-boundary validation performed
- Per-seed QoR data recorded
- Median results generated

The reported timing results are measured outputs from the documented VTR/VPR experiments. They are presented as results of this specific tool flow and architecture model, not as universal FPGA device limits.
