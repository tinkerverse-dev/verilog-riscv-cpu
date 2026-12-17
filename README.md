# verilog-riscv-cpu

A synthesizable Verilog-2001 RISC-V `RV32I` processor core verified with `verilator --lint-only -Wall` and simulated via Icarus Verilog (`iverilog` + `vvp`). It implements 32-bit integer arithmetic/logic instructions, load/store (`LW`/`SW`), signed/unsigned branches (`BEQ`, `BNE`, `BLT`, `BGE`, `BLTU`, `BGEU`), upper immediates (`LUI`, `AUIPC`), and jumps (`JAL`, `JALR`), driven by a custom Fibonacci, array-sum, and subroutine `.hex` firmware program.

## Modules

- `rtl/rv32i_alu.v`: 32-bit ALU (`ADD`, `SUB`, `AND`, `OR`, `XOR`, `SLT`, `SLTU`, `SLL`, `SRL`, `SRA`)
- `rtl/rv32i_regfile.v`: 32x32-bit register file with hardwired zero register `x0`
- `rtl/rv32i_decoder.v`: RV32I instruction decoder and immediate generator (`I`, `S`, `B`, `U`, `J` formats)
- `rtl/rv32i_core.v`: Top-level core with instruction/data RAM (`$readmemh("firmware/program.hex", imem)`) and branch/jump PC mux
- `tools/gen_firmware.py`: Zero-dependency RV32I assembler generating `firmware/program.hex`
- `tb/tb_rv32i.v`: Verification testbench asserting final register values and data memory contents

## Build and Simulate

```sh
make test
make clean
```

## License

MIT
