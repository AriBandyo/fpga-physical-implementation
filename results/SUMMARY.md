# VTR/VPR QoR Summary

Architecture: `/home/aritro/fpga-physical-implementation/tools/vtr-verilog-to-routing/vtr_flow/arch/timing/EArch.xml`  
Fixed route channel width: `100`  
Clock target: `5.000 ns / 200 MHz`

| Design | Passed seeds | Median CPD (ns) | Median Fmax (MHz) | Median blocks |
|---|---:|---:|---:|---:|
| baseline | 5 | 9.437 | 105.97 | 318 |
| pipelined | 5 | 4.951 | 201.99 | 358 |

Median Fmax change from pipelining: **+90.6%**.

Use `results.csv` for per-seed values. Do not quote performance numbers on a résumé until this flow has been run successfully on the target VTR build.
