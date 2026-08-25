PYTHON ?= python3
VTR_ROOT ?=
SEEDS ?= 1 2 3 4 5
ROUTE_CHAN_WIDTH ?= 100

.PHONY: check test sim vtr clean help

help:
	@echo "make check  - dependency-free repository sanity checks"
	@echo "make test   - Python reference-model tests"
	@echo "make sim    - RTL simulation with Icarus Verilog (iverilog)"
	@echo "make vtr    - baseline/pipelined VTR seed sweep (requires VTR_ROOT)"
	@echo "make clean  - remove generated simulation/results artifacts"

check:
	$(PYTHON) scripts/check_project.py

test:
	$(PYTHON) -m unittest discover -s tests -v

sim:
	@command -v iverilog >/dev/null || { echo "iverilog not installed"; exit 2; }
	mkdir -p build
	iverilog -g2012 -Wall -s tb_dot_product -o build/tb_dot_product \
		rtl/dot_product_baseline.v rtl/dot_product_pipelined.v tb/tb_dot_product.sv
	vvp build/tb_dot_product

vtr:
	@test -n "$(VTR_ROOT)" || { echo "Set VTR_ROOT=/path/to/vtr-verilog-to-routing"; exit 2; }
	$(PYTHON) scripts/run_vtr_experiments.py --vtr-root "$(VTR_ROOT)" \
		--seeds $(SEEDS) --route-chan-width $(ROUTE_CHAN_WIDTH)

clean:
	rm -rf build results/runs results/results.csv results/SUMMARY.md
