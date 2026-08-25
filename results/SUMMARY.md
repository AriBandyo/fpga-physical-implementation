# VTR/VPR QoR Summary

Architecture: `/home/aritro/fpga-physical-implementation/tools/vtr-verilog-to-routing/vtr_flow/arch/timing/EArch.xml`  
Fixed route channel width: `100`  
Clock target: `5.000 ns / 200.00 MHz`

| Design | Successful runs | Timing met | Median CPD (ns) | Median Fmax (MHz) | Median blocks |
|---|---:|---:|---:|---:|---:|
| baseline | 5 | 0/5 | 9.437 | 105.97 | 318 |
| pipelined | 5 | 3/5 | 4.951 | 201.99 | 358 |

Median Fmax change from pipelining: **+90.6%**.

`RUN_OK` means the VTR/VPR implementation completed successfully.
`timing_met=YES` means setup WNS is non-negative for the requested clock target.

Use `results.csv` for the complete per-seed measurements.
