# Interview Notes

## What this project demonstrates

The project is a controlled physical-implementation experiment. Both RTL variants compute the same eight-lane unsigned dot product. The baseline performs eight multiplies and the entire adder reduction between register boundaries. The optimized version inserts pipeline registers after multiplication and after each adder-tree level.

That makes the tradeoff observable rather than theoretical: the pipelined version should shorten the longest combinational path and usually improve Fmax, while consuming more sequential resources and adding three cycles of latency relative to the baseline.

## Flow you should be able to explain

1. **RTL elaboration and synthesis** convert Verilog into a technology-independent/partially mapped netlist.
2. **ABC** performs logic optimization and technology mapping.
3. **VPR packing** groups primitives into FPGA logic blocks.
4. **Placement** chooses physical block locations while balancing wirelength, congestion, and timing.
5. **Routing** assigns nets to available routing resources.
6. **Static timing analysis** reports critical-path delay, Fmax, setup slack, and timing paths.

With VTR 9, `run_vtr_flow.py` uses Parmys/Yosys as the default synthesis front end. VPR handles packing, placement, routing, and analysis.

## Why run several placement seeds?

Placement contains randomized decisions. A single seed can look unusually good or bad. The project runs five seeds by default and reports medians, making the comparison more robust.

## Why a fixed route channel width?

Using the same channel width for both variants removes one source of variability. The default experiment uses width 100. You can additionally run minimum-channel-width experiments later to study routability.

## Timing closure discussion

The target clock is 5 ns. If a design has negative setup slack, first inspect the critical path. In the baseline, the likely long path is multiplier plus adder-tree logic. Pipelining changes the register boundaries so each stage contains much less combinational work. Physical timing can still be affected by placement and routing delay, so RTL depth is not the only factor.

## What not to claim

Do not say this targets a commercial AMD FPGA unless you actually run the project with an appropriate architecture capture and confirm compatibility. Do not quote an Fmax improvement, block count, or timing-closure percentage until `results/results.csv` exists from a successful VTR run.
