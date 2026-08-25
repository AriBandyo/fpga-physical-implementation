# Résumé Bullets

Use the first version **before** you have real VTR output. Replace it with the measured version only after running the flow.

## Safe now

- Built an FPGA physical-implementation study in Verilog using the VTR/VPR CAD flow, comparing a baseline 8-lane MAC reduction datapath with a register-pipelined implementation through synthesis, packing, placement, routing, and static timing analysis.
- Automated multi-seed VPR experiments in Python to collect critical-path delay, Fmax, setup slack, and mapped block usage, enabling repeatable timing and area comparisons across implementation variants.
- Applied timing-closure techniques by inserting pipeline boundaries through the multiplier and reduction tree, with self-checking RTL verification and fixed routing constraints to isolate implementation tradeoffs.

## Measured template

Only fill these placeholders from `results/results.csv` / `results/SUMMARY.md`:

- Improved median post-route Fmax by **[X%]** from **[A MHz]** to **[B MHz]** by pipelining an 8-lane FPGA dot-product datapath, measured across **5 VPR placement seeds** under a fixed routing architecture.
- Reduced median critical-path delay from **[A ns]** to **[B ns]** while tracking the corresponding **[block/register]** resource increase through automated VTR/VPR QoR reports.
