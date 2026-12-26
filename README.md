# verilog-riscv-cpu

[![CI](https://github.com/tinkerverse-dev/verilog-riscv-cpu/actions/workflows/ci.yml/badge.svg)](https://github.com/tinkerverse-dev/verilog-riscv-cpu/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

A synthesizable Verilog-2001 single-cycle RISC-V `RV32I` processor core verified with `verilator --lint-only -Wall` (zero warnings) and simulated with Icarus Verilog (`iverilog -g2005 -Wall` and `vvp`). It implements the 37 base integer arithmetic, logic, shift, branch, jump, upper-immediate, and byte/halfword/word load-store instructions (`LB`, `LBU`, `LH`, `LHU`, `LW`, `SB`, `SH`, `SW`).

## Datapath

```
                         +--------------------+
          +------------->|   PC + 4 Adder     |--------------------+
          |              +--------------------+                    |
          |                                                        v
     +----+----+       +--------------------+               +------------+
     |   PC    |------>|   IMEM (256x32b)   |               |  PC Next   |
     +----+----+       |   $readmemh(...)   |               |    Mux     |<-+
          |            +---------+----------+               +-----+------+  |
          |                      | instr                          |         |
          |                      v                                |         |
          |            +---------+----------+                     |         |
          |            |   rv32i_decoder    |                     |         |
          |            | opcode/funct3/imm  |                     |         |
          |            +---+-----+------+---+                     |         |
          |                |     |      | imm                     |         |
          |        rs1/rs2 |     |      +--------------+          |         |
          |                v     |                     v          |         |
          |        +-------+-----+----+         +------+------+   |         |
          |        |  rv32i_regfile   |         |  Branch &   |---+         |
          |        |  32x32b (x0=0)   |         |  JAL/JALR   |             |
          |        +---+----------+---+         |  Unit       |             |
          |            | rdata1   | rdata2      +-------------+             |
          |            v          v                                         |
          +------->[alu_a]    [alu_b] <--- imm (when alu_src_imm)           |
                       |          |                                         |
                       v          v                                         |
                   +---+----------+---+                                     |
                   |    rv32i_alu     |                                     |
                   | 11 ops (32-bit)  |                                     |
                   +--------+---------+                                     |
                            | alu_result (addr[9:2], byte_off[1:0])         |
                            v                                               |
                   +--------+---------+                                     |
                   | Byte-Enable DMEM | (256x32b, 4-bit store_mask)         |
                   | SB/SH/SW write   |                                     |
                   | LB/LBU/LH/LHU/LW |                                     |
                   +--------+---------+                                     |
                            | mem_rdata                                     |
                            v                                               |
                   +--------+---------+                                     |
                   |  Writeback Mux   |--- pc+4 / mem_rdata / alu_result ---+
                   +------------------+    (back to rv32i_regfile.wdata)
```

## Implemented RV32I Instruction Set

| Category | Instructions |
| --- | --- |
| Register-Register (`0x33`) | `ADD`, `SUB`, `SLL`, `SLT`, `SLTU`, `XOR`, `SRL`, `SRA`, `OR`, `AND` |
| Register-Immediate (`0x13`) | `ADDI`, `SLTI`, `SLTIU`, `XORI`, `ORI`, `ANDI`, `SLLI`, `SRLI`, `SRAI` |
| Loads (`0x03`) | `LB`, `LH`, `LW`, `LBU`, `LHU` (little-endian sign/zero extension) |
| Stores (`0x23`) | `SB`, `SH`, `SW` (4-lane byte write enables) |
| Branches (`0x63`) | `BEQ`, `BNE`, `BLT`, `BGE`, `BLTU`, `BGEU` |
| Upper Immediates | `LUI` (`0x37`), `AUIPC` (`0x17`) |
| Jumps | `JAL` (`0x6F`), `JALR` (`0x67`) |

## Modules and Testbenches

- `rtl/rv32i_alu.v`: 32-bit combinational ALU with explicit signed arithmetic right shift (`SRA`)
- `rtl/rv32i_regfile.v`: 32x32-bit dual-read, single-write register file with hardwired zero register `x0` and debug read port
- `rtl/rv32i_decoder.v`: RV32I opcode/funct3/funct7[5] control unit and immediate generator (`I`, `S`, `B`, `U`, `J`)
- `rtl/rv32i_core.v`: Top-level core with parameterized `IMEM_FILE`, byte-enabled data RAM, and branch/jump PC selector
- `tools/gen_firmware.py`: Zero-dependency RV32I encoder generating four `.hex` verification images under `firmware/`
- `tb/tb_rv32i.v`: Fibonacci `F(10)=55`, array sum `=100`, `AUIPC`, `BLT`, `JAL`/`JALR`, and `x0` immutability
- `tb/tb_subword_mem.v`: 20 assertions covering `LB`/`LBU`/`LH`/`LHU` sign/zero extension, all 4 `SB` byte lanes, `SH` halfword lanes, and negative S/I-type offsets
- `tb/tb_branches_alu.v`: All 12 taken/not-taken signed and unsigned branch paths plus `SLTI`, register and immediate `SRA`/`SRL`/`SLL` (masking upper `rs2` bits), `SLT`/`SLTU`/`SUB`, and bitwise ops
- `tb/tb_loops_hazards.v`: Back-to-back RAW chains, store-load-subword chains, nested multiplication loops, signed in-memory bubble sort, and nested `JAL`/`JALR` stack frames (including odd-target LSB clearing with negative immediates)

## Requirements

- `verilator`
- `iverilog` and `vvp`
- `python3`

## Build, Lint, and Simulate

```sh
make clean test
make clean
```

### Sample Verification Output

```text
verilator --lint-only -Wall --top-module rv32i_core rtl/rv32i_alu.v rtl/rv32i_regfile.v rtl/rv32i_decoder.v rtl/rv32i_core.v
Running tb_rv32i...
[tb_rv32i] pc=0x0000008c x10=55 x11=100 x12=0x00012345 x13=1 x16=0x00001080 mem0=55 mem5=100
RV32I_SIM_PASS
Running tb_subword_mem...
[tb_subword_mem] LB/LBU/LH/LHU/SB/SH + neg-imm verified (20 assertions) - PASS
Running tb_branches_alu...
[tb_branches_alu] 12 branch paths + R/I-type shifts/SLT/SLTI/SUB/logic verified - PASS
Running tb_loops_hazards...
[tb_loops_hazards] RAW chains, nested loops, signed sort, nested JALR verified - PASS
```

## Design Trade-offs

- **Single-cycle execution vs. pipelining**: Executing fetch, decode, ALU, memory, and writeback in one cycle gives `CPI = 1` with no forwarding or stall hardware, making the RTL easy to audit. Higher clock frequencies on an FPGA would require a multi-cycle FSM or a 5-stage pipeline with forwarding.
- **Harvard IMEM/DMEM split**: Separate 256-word instruction and data arrays allow instruction fetch and data load/store in the same cycle without structural hazards, while `$readmemh` keeps simulation self-contained.
- **Naturally aligned sub-word transfers**: `LH`/`LHU`/`SH` select the lower or upper halfword via `addr[1]`, and `LW`/`SW` index `addr[9:2]`. Supporting arbitrary unaligned cross-word transfers or trap exceptions would add multi-cycle bus state.
- **Combinational reads**: Combinational `imem`/`dmem` reads match textbook single-cycle timing; targeting FPGA block RAM (BRAM) directly would register the read address and move to a 2-cycle or pipelined fetch.

## License

MIT
