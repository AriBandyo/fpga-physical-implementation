# Critical Path Analysis

## Baseline

The baseline seed-1 post-route timing report shows the worst setup path starting at an input, passing through a multiplier and then through multiple levels of the reduction network before reaching the result register.

Representative path:

input -> multiplier -> adder chain -> adder chain -> adder chain -> LUT -> result register

The path reaches approximately 9.414 ns data arrival time under the 5 ns timing constraint.

This confirms that the unpipelined arithmetic reduction network contributes directly to the baseline timing bottleneck.

## Pipelined

After inserting pipeline registers through the reduction network, the dominant timing structure changes.

For pipelined seed 1, all 100 worst setup paths start at external a_bus or b_bus inputs. None of the top 100 setup paths starts at an internal pipeline register.

The worst path is approximately:

input -> routing -> multiplier -> routing -> LUT -> first pipeline register

Representative delay components:

- External input delay: 0.500 ns
- Routing into multiplier: 0.977 ns
- Multiplier delay: 1.523 ns
- Post-multiplier routing: 1.692 ns
- LUT delay: 0.235 ns

The data arrival time is approximately 4.927 ns.

## Finding

Pipelining changes the physical timing bottleneck rather than simply shortening the same path.

In the baseline, the critical path traverses the multiplier and multiple reduction stages.

After pipelining, the reduction network disappears from the dominant timing paths. Timing becomes dominated by the input-to-first-pipeline-stage path, including the multiplier and associated routing.

Routing delay around the multiplier is comparable to, and on the worst path greater than, the multiplier's intrinsic delay.

Therefore the post-route improvement comes from breaking the deep arithmetic reduction path into registered stages, after which the input/multiplier stage becomes the dominant timing limitation under this VTR/VPR configuration.
