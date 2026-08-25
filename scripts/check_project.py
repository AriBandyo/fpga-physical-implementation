#!/usr/bin/env python3
"""Dependency-free structural sanity checks for the repository."""
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
checks = []

for rel, module in [
    ("rtl/dot_product_baseline.v", "dot_product_baseline"),
    ("rtl/dot_product_pipelined.v", "dot_product_pipelined"),
]:
    text = (ROOT / rel).read_text()
    checks.append((f"{module} declaration", bool(re.search(rf"\bmodule\s+{module}\b", text))))
    checks.append((f"{module} has clocked logic", "always @(posedge clk)" in text))
    checks.append((f"{module} has 8 multipliers", text.count(" * ") >= 8))

pipe = (ROOT / "rtl/dot_product_pipelined.v").read_text()
checks.append(("pipelined valid stages", all(v in pipe for v in ["v1", "v2", "v3", "out_valid"])))
checks.append(("timing constraint exists", (ROOT / "constraints/clock.sdc").is_file()))
checks.append(("VTR runner exists", (ROOT / "scripts/run_vtr_experiments.py").is_file()))

failed = [name for name, ok in checks if not ok]
for name, ok in checks:
    print(("PASS" if ok else "FAIL") + "  " + name)
if failed:
    print(f"\n{len(failed)} checks failed", file=sys.stderr)
    raise SystemExit(1)
print(f"\nAll {len(checks)} structural checks passed")
