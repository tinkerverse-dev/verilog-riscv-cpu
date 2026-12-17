IVERILOG ?= iverilog
VVP ?= vvp
VERILATOR ?= verilator
PYTHON ?= python3

RTL = rtl/rv32i_alu.v rtl/rv32i_regfile.v rtl/rv32i_decoder.v rtl/rv32i_core.v

.PHONY: firmware lint sim test clean

firmware:
	$(PYTHON) tools/gen_firmware.py

lint:
	$(VERILATOR) --lint-only -Wall --top-module rv32i_core $(RTL)

sim: firmware
	@mkdir -p build
	$(IVERILOG) -g2005 -Wall -o build/sim.vvp $(RTL) tb/tb_rv32i.v
	$(VVP) build/sim.vvp

test: firmware lint sim

clean:
	rm -rf build *.vvp *.vcd
