IVERILOG ?= iverilog
VVP ?= vvp
VERILATOR ?= verilator
PYTHON ?= python3

RTL = rtl/rv32i_alu.v rtl/rv32i_regfile.v rtl/rv32i_decoder.v rtl/rv32i_core.v
TESTBENCHES = tb_rv32i tb_subword_mem tb_branches_alu tb_loops_hazards

.PHONY: firmware lint sim test clean

firmware:
	$(PYTHON) tools/gen_firmware.py

lint:
	$(VERILATOR) --lint-only -Wall --top-module rv32i_core $(RTL)

sim: firmware
	@mkdir -p build
	@for tb in $(TESTBENCHES); do \
		echo "Running $$tb..."; \
		$(IVERILOG) -g2005 -Wall -o build/$$tb.vvp $(RTL) tb/$$tb.v && \
		$(VVP) build/$$tb.vvp || exit 1; \
	done

test: firmware lint sim

clean:
	rm -rf build *.vvp *.vcd
