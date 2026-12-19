from __future__ import annotations

import pathlib


def u_type(opcode: int, rd: int, imm20: int) -> int:
    return ((imm20 & 0xFFFFF) << 12) | ((rd & 0x1F) << 7) | (opcode & 0x7F)


def i_type(opcode: int, rd: int, funct3: int, rs1: int, imm12: int) -> int:
    return ((imm12 & 0xFFF) << 20) | ((rs1 & 0x1F) << 15) | ((funct3 & 0x7) << 12) | ((rd & 0x1F) << 7) | (opcode & 0x7F)


def r_type(funct7: int, rs2: int, rs1: int, funct3: int, rd: int, opcode: int = 0x33) -> int:
    return ((funct7 & 0x7F) << 25) | ((rs2 & 0x1F) << 20) | ((rs1 & 0x1F) << 15) | ((funct3 & 0x7) << 12) | ((rd & 0x1F) << 7) | (opcode & 0x7F)


def s_type(funct3: int, rs2: int, rs1: int, imm12: int) -> int:
    hi = (imm12 >> 5) & 0x7F
    lo = imm12 & 0x1F
    return (hi << 25) | ((rs2 & 0x1F) << 20) | ((rs1 & 0x1F) << 15) | ((funct3 & 0x7) << 12) | (lo << 7) | 0x23


def b_type(funct3: int, rs1: int, rs2: int, offset: int) -> int:
    imm12 = (offset >> 12) & 0x1
    imm11 = (offset >> 11) & 0x1
    imm10_5 = (offset >> 5) & 0x3F
    imm4_1 = (offset >> 1) & 0xF
    return (imm12 << 31) | (imm10_5 << 25) | ((rs2 & 0x1F) << 20) | ((rs1 & 0x1F) << 15) | ((funct3 & 0x7) << 12) | (imm4_1 << 8) | (imm11 << 7) | 0x63


def j_type(rd: int, offset: int) -> int:
    imm20 = (offset >> 20) & 0x1
    imm10_1 = (offset >> 1) & 0x3FF
    imm11 = (offset >> 11) & 0x1
    imm19_12 = (offset >> 12) & 0xFF
    return (imm20 << 31) | (imm10_1 << 21) | (imm11 << 20) | (imm19_12 << 12) | ((rd & 0x1F) << 7) | 0x6F


# Instruction constructors
addi  = lambda rd, rs1, imm: i_type(0x13, rd, 0, rs1, imm)
slti  = lambda rd, rs1, imm: i_type(0x13, rd, 2, rs1, imm)
sltiu = lambda rd, rs1, imm: i_type(0x13, rd, 3, rs1, imm)
xori  = lambda rd, rs1, imm: i_type(0x13, rd, 4, rs1, imm)
ori   = lambda rd, rs1, imm: i_type(0x13, rd, 6, rs1, imm)
andi  = lambda rd, rs1, imm: i_type(0x13, rd, 7, rs1, imm)
slli  = lambda rd, rs1, sh:  i_type(0x13, rd, 1, rs1, sh & 0x1F)
srli  = lambda rd, rs1, sh:  i_type(0x13, rd, 5, rs1, sh & 0x1F)
srai  = lambda rd, rs1, sh:  i_type(0x13, rd, 5, rs1, (0x20 << 5) | (sh & 0x1F))

add   = lambda rd, rs1, rs2: r_type(0x00, rs2, rs1, 0, rd)
sub   = lambda rd, rs1, rs2: r_type(0x20, rs2, rs1, 0, rd)
sll   = lambda rd, rs1, rs2: r_type(0x00, rs2, rs1, 1, rd)
slt   = lambda rd, rs1, rs2: r_type(0x00, rs2, rs1, 2, rd)
sltu  = lambda rd, rs1, rs2: r_type(0x00, rs2, rs1, 3, rd)
xor   = lambda rd, rs1, rs2: r_type(0x00, rs2, rs1, 4, rd)
srl   = lambda rd, rs1, rs2: r_type(0x00, rs2, rs1, 5, rd)
sra   = lambda rd, rs1, rs2: r_type(0x20, rs2, rs1, 5, rd)
or_   = lambda rd, rs1, rs2: r_type(0x00, rs2, rs1, 6, rd)
and_  = lambda rd, rs1, rs2: r_type(0x00, rs2, rs1, 7, rd)

lb    = lambda rd, rs1, imm: i_type(0x03, rd, 0, rs1, imm)
lh    = lambda rd, rs1, imm: i_type(0x03, rd, 1, rs1, imm)
lw    = lambda rd, rs1, imm: i_type(0x03, rd, 2, rs1, imm)
lbu   = lambda rd, rs1, imm: i_type(0x03, rd, 4, rs1, imm)
lhu   = lambda rd, rs1, imm: i_type(0x03, rd, 5, rs1, imm)

sb    = lambda rs2, rs1, imm: s_type(0, rs2, rs1, imm)
sh    = lambda rs2, rs1, imm: s_type(1, rs2, rs1, imm)
sw    = lambda rs2, rs1, imm: s_type(2, rs2, rs1, imm)

beq   = lambda rs1, rs2, off: b_type(0, rs1, rs2, off)
bne   = lambda rs1, rs2, off: b_type(1, rs1, rs2, off)
blt   = lambda rs1, rs2, off: b_type(4, rs1, rs2, off)
bge   = lambda rs1, rs2, off: b_type(5, rs1, rs2, off)
bltu  = lambda rs1, rs2, off: b_type(6, rs1, rs2, off)
bgeu  = lambda rs1, rs2, off: b_type(7, rs1, rs2, off)

lui   = lambda rd, imm20: u_type(0x37, rd, imm20)
auipc = lambda rd, imm20: u_type(0x17, rd, imm20)
jal   = lambda rd, off: j_type(rd, off)
jalr  = lambda rd, rs1, imm: i_type(0x67, rd, 0, rs1, imm)


def load_imm32(rd: int, val: int) -> list[int]:
    val &= 0xFFFFFFFF
    lo = val & 0xFFF
    hi = (val >> 12) & 0xFFFFF
    if lo >= 0x800:
        hi = (hi + 1) & 0xFFFFF
        lo -= 0x1000
    return [lui(rd, hi), addi(rd, rd, lo)]


def pad_program(prog: list[int]) -> list[int]:
    assert len(prog) <= 256, f"Program too large: {len(prog)} instructions"
    return prog + [0x00000013] * (256 - len(prog))


def build_main_program() -> list[int]:
    prog: list[int] = [
        # 0x00: Fibonacci F(10) = 55 -> x10 and dmem[0]
        addi(2, 0, 0),
        addi(3, 0, 1),
        addi(4, 0, 10),
        addi(5, 0, 0),
        # fib_loop (PC=16):
        add(6, 2, 3),
        addi(2, 3, 0),
        addi(3, 6, 0),
        addi(5, 5, 1),
        bne(5, 4, -16),
        addi(10, 2, 0),
        sw(10, 0, 0),

        # Array store & sum: dmem[1..4] = {10, 20, 30, 40}, sum -> x11 and dmem[5]
        addi(7, 0, 10),
        sw(7, 0, 4),
        addi(7, 0, 20),
        sw(7, 0, 8),
        addi(7, 0, 30),
        sw(7, 0, 12),
        addi(7, 0, 40),
        sw(7, 0, 16),

        addi(11, 0, 0),
        addi(5, 0, 4),
        addi(4, 0, 20),
        # sum_loop (PC=88):
        lw(8, 5, 0),
        add(11, 11, 8),
        addi(5, 5, 4),
        bne(5, 4, -12),
        sw(11, 0, 20),

        # Signed branch BLT test: -5 < 3 sets x13 = 1
        addi(14, 0, -5),
        addi(15, 0, 3),
        blt(14, 15, 8),
        addi(13, 0, 0),
        addi(13, 0, 1),

        # AUIPC test at PC=128 -> x16 = 128 + (1 << 12) = 0x00001080
        auipc(16, 1),

        # JAL subroutine call at PC=132 -> target PC=144 (+12 bytes)
        jal(1, 12),
        # x0 immutability check (PC=136), halt_loop (PC=140):
        addi(0, 0, 99),
        jal(0, 0),

        # subroutine (PC=144): x12 = 0x12345, return via JALR
        lui(12, 0x12),
        addi(12, 12, 0x345),
        jalr(0, 1, 0),
    ]
    return pad_program(prog)


def build_subword_program() -> list[int]:
    prog: list[int] = []
    # dmem[0] = 0x89ABCDEF (all bytes have MSB=1 -> tests sign vs zero extension)
    prog += load_imm32(5, 0x89ABCDEF)
    prog.append(sw(5, 0, 0))
    # LB at offsets 0..3 -> x10..x13
    prog += [lb(10, 0, 0), lb(11, 0, 1), lb(12, 0, 2), lb(13, 0, 3)]
    # LBU at offsets 0..3 -> x14..x17
    prog += [lbu(14, 0, 0), lbu(15, 0, 1), lbu(16, 0, 2), lbu(17, 0, 3)]
    # LH / LHU at offsets 0 and 2 -> x18..x21
    prog += [lh(18, 0, 0), lh(19, 0, 2), lhu(20, 0, 0), lhu(21, 0, 2)]

    # dmem[1] (addr 4) = 0x12345678 (positive bytes/halfwords)
    prog += load_imm32(6, 0x12345678)
    prog.append(sw(6, 0, 4))
    prog += [lb(22, 0, 4), lh(23, 0, 6)]

    # SB lane isolation on dmem[2] (addr 8): start 0x11223344 -> set byte1=0xAA, byte3=0xFF => 0xFF22AA44
    prog += load_imm32(6, 0x11223344)
    prog.append(sw(6, 0, 8))
    prog += [addi(7, 0, 0xAA), sb(7, 0, 9), addi(7, 0, -1), sb(7, 0, 11), lw(24, 0, 8)]

    # SB lane 0 & lane 2 isolation on dmem[5] (addr 20): start 0x11223344 -> byte0=0x77, byte2=0x99 => 0x11993377
    prog += load_imm32(6, 0x11223344)
    prog.append(sw(6, 0, 20))
    prog += [addi(7, 0, 0x77), sb(7, 0, 20), addi(7, 0, 0x99), sb(7, 0, 22), lw(27, 0, 20)]

    # Negative S-type and I-type immediates relative to base x8 = 24 (dmem[5] = addr 20..23)
    prog += [addi(8, 0, 24), addi(7, 0, 0xFE), sb(7, 8, -1), lb(28, 8, -1), lh(29, 8, -4)]

    # SH lane isolation on dmem[3] (addr 12) & dmem[4] (addr 16): start 0xAABBCCDD
    prog += load_imm32(6, 0xAABBCCDD)
    prog += [sw(6, 0, 12), sw(6, 0, 16)]
    prog += load_imm32(7, 0x00001234)
    prog += [sh(7, 0, 12), lw(25, 0, 12)]  # expect 0xAABB1234
    prog += load_imm32(7, 0x00005678)
    prog += [sh(7, 0, 18), lw(26, 0, 16)]  # expect 0x5678CCDD

    prog.append(jal(0, 0))
    return pad_program(prog)


def build_branches_alu_program() -> list[int]:
    prog: list[int] = [
        addi(10, 0, 0),     # bitmask accumulator (expect 0x0FFF)
        addi(2, 0, -1),     # x2 = 0xFFFFFFFF (-1 signed, max unsigned)
        addi(3, 0, 1),      # x3 = 1
        addi(4, 0, 5),      # x4 = 5
        addi(5, 0, 5),      # x5 = 5
    ]

    # 12 branch checks: each sets one bit in x10 if branch behavior is exact
    # bit 0: BEQ taken (5 == 5)
    prog += [beq(4, 5, 8), jal(0, 8), ori(10, 10, 1 << 0)]
    # bit 1: BEQ not taken (-1 != 1)
    prog += [beq(2, 3, 8), ori(10, 10, 1 << 1)]
    # bit 2: BNE taken (-1 != 1)
    prog += [bne(2, 3, 8), jal(0, 8), ori(10, 10, 1 << 2)]
    # bit 3: BNE not taken (5 == 5)
    prog += [bne(4, 5, 8), ori(10, 10, 1 << 3)]
    # bit 4: BLT taken (-1 < 1 signed)
    prog += [blt(2, 3, 8), jal(0, 8), ori(10, 10, 1 << 4)]
    # bit 5: BLT not taken (1 < -1 signed is false)
    prog += [blt(3, 2, 8), ori(10, 10, 1 << 5)]
    # bit 6: BGE taken (1 >= -1 signed)
    prog += [bge(3, 2, 8), jal(0, 8), ori(10, 10, 1 << 6)]
    # bit 7: BGE not taken (-1 >= 1 signed is false)
    prog += [bge(2, 3, 8), ori(10, 10, 1 << 7)]
    # bit 8: BLTU taken (1 < 0xFFFFFFFF unsigned)
    prog += [bltu(3, 2, 8), jal(0, 8), ori(10, 10, 1 << 8)]
    # bit 9: BLTU not taken (0xFFFFFFFF < 1 unsigned is false)
    prog += [bltu(2, 3, 8), ori(10, 10, 1 << 9)]
    # bit 10: BGEU taken (0xFFFFFFFF >= 1 unsigned)
    prog += [bgeu(2, 3, 8), jal(0, 8), ori(10, 10, 1 << 10)]
    # bit 11: BGEU not taken (1 >= 0xFFFFFFFF unsigned is false); avoid 12-bit sign-ext on 0x800
    prog += [bgeu(3, 2, 12), slli(1, 3, 11), or_(10, 10, 1)]

    # ALU tests: SLL, SRA, SRL, SLT, SLTU, SLTIU, SUB, AND, OR, XOR
    prog += [
        addi(6, 0, 1),
        slli(13, 6, 31),        # x13 = 0x80000000
        srai(11, 13, 4),        # x11 = 0xF8000000 (arithmetic right shift)
        srli(12, 13, 4),        # x12 = 0x08000000 (logical right shift)

        addi(6, 0, -5),
        addi(7, 0, 3),
        slt(14, 6, 7),          # 1 (-5 < 3 signed)
        sltu(8, 6, 7),          # 0 (0xFFFFFFFB < 3 unsigned is false)
        slli(8, 8, 1),
        or_(14, 14, 8),
        sltiu(8, 7, -1),        # 1 (3 < 0xFFFFFFFF unsigned)
        slli(8, 8, 2),
        or_(14, 14, 8),
        addi(8, 0, 10),
        addi(9, 0, 25),
        sub(8, 8, 9),           # -15
        addi(9, 0, -15),
        bne(8, 9, 8),
        ori(14, 14, 8),         # x14 = 0x0D

        lui(8, 0x0000F),
        srli(8, 8, 4),          # 0x00000F00
        ori(8, 8, 0x0F0),       # 0x00000FF0
        andi(15, 8, 0x0FF),     # 0x000000F0
        xori(15, 15, 0x00F),    # 0x000000FF

        # SLTI signed immediate check: (-5 < -1) -> 1, (3 < -1) -> 0 => x16 = 1
        slti(16, 6, -1),
        slti(8, 7, -1),
        slli(8, 8, 1),
        or_(16, 16, 8),

        # Register-register SLL/SRL/SRA with upper bits set in rs2 (0xFFFFFFE4 -> shamt=4)
        addi(9, 0, -28),        # 0xFFFFFFE4 (low 5 bits = 4)
        sra(17, 13, 9),         # 0x80000000 >>> 4 = 0xF8000000
        srl(18, 13, 9),         # 0x80000000 >> 4  = 0x08000000
        sll(19, 3, 9),          # 1 << 4           = 0x00000010

        # Register-register XOR and AND: (0xFF & 0xF0) ^ 0x0F = 0xFF -> x20
        andi(8, 15, 0x0F0),
        and_(20, 15, 8),        # 0xF0
        addi(9, 0, 0x00F),
        xor(20, 20, 9),         # 0xFF
        jal(0, 0),
    ]
    return pad_program(prog)


def build_loops_hazards_program() -> list[int]:
    prog: list[int] = [
        # 1. Back-to-back RAW chain -> x10 = 40
        addi(2, 0, 10),
        addi(2, 2, 5),          # 15
        add(2, 2, 2),           # 30
        addi(3, 0, 7),
        sub(2, 2, 3),           # 23
        xori(10, 2, 0x3F),      # 23 ^ 63 = 40

        # 2. Store-load-use-subword back-to-back chain -> x11 = 0xAB + 5 = 176
        addi(4, 0, 0x0AB),
        sw(4, 0, 0),
        lw(5, 0, 0),
        addi(5, 5, 5),
        sb(5, 0, 4),
        lbu(11, 0, 4),          # 176

        # 3. Nested loop 6 * 7 = 42 -> x12
        addi(12, 0, 0),
        addi(4, 0, 0),          # outer i = 0
        addi(5, 0, 6),          # outer limit = 6
        addi(6, 0, 7),          # inner limit = 7
        # outer_loop (idx=16, PC=64):
        addi(7, 0, 0),          # inner j = 0
        # inner_loop (idx=17, PC=68):
        addi(12, 12, 1),
        addi(7, 7, 1),
        bne(7, 6, -8),          # back to inner_loop
        addi(4, 4, 1),
        bne(4, 5, -20),         # back to outer_loop

        # 4. Bubble sort 4 signed ints [30, -5, 12, -20] at dmem[10..13] (addr 40..52)
        addi(4, 0, 30),  sw(4, 0, 40),
        addi(4, 0, -5),  sw(4, 0, 44),
        addi(4, 0, 12),  sw(4, 0, 48),
        addi(4, 0, -20), sw(4, 0, 52),

        addi(4, 0, 3),          # outer passes = 3
        # sort_outer (idx=31, PC=124):
        addi(5, 0, 40),         # ptr = 40
        addi(6, 0, 52),         # end = 52 (3 pairs: 40, 44, 48)
        # sort_inner (idx=33, PC=132):
        lw(7, 5, 0),            # a = mem[ptr]
        lw(8, 5, 4),            # b = mem[ptr+4]
        bge(8, 7, 12),          # if b >= a skip swap
        sw(8, 5, 0),
        sw(7, 5, 4),
        # no_swap:
        addi(5, 5, 4),
        bne(5, 6, -24),         # back to sort_inner
        addi(4, 4, -1),
        bne(4, 0, -40),         # back to sort_outer

        # 5. Nested JAL/JALR subroutine call with stack pointer x2 = 256 -> x13 = 0xCAFE
        addi(2, 0, 256),
        # idx=43 (PC=172): call outer_fn at idx=47 (PC=188), offset = +16
        jal(1, 16),
        # x0 immutability checks after return (idx=44..46):
        lui(0, 0x12345),
        lw(0, 0, 40),
        jal(0, 0),              # halt spin (idx=46, PC=184)

        # outer_fn (idx=47, PC=188): save ra, call inner_fn at idx=53 (PC=212), offset = +16 from idx=49
        addi(2, 2, -4),         # 47
        sw(1, 2, 0),            # 48
        jal(1, 16),             # 49 -> PC=196 + 16 = 212 (idx=53)
        lw(1, 2, 0),            # 50
        addi(2, 2, 4),          # 51
        jalr(0, 1, 0),          # 52

        # inner_fn (idx=53, PC=212): x13 = 0x0000CAFE; return via odd target (ra+5)-4 = ra+1 -> LSB cleared to ra
        lui(13, 0x0000D),       # 53: 0xD000
        addi(13, 13, -0x502),   # 54: 0xD000 - 0x502 = 0xCAFE
        addi(9, 1, 5),          # 55: odd address ra + 5
        jalr(0, 9, -4),         # 56: (ra + 5 - 4) & ~1 == ra
    ]
    return pad_program(prog)


def write_hex(path: pathlib.Path, words: list[int]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", encoding="utf-8", newline="\n") as fh:
        fh.write("\n".join(f"{w:08x}" for w in words) + "\n")


def main() -> None:
    fw_dir = pathlib.Path(__file__).resolve().parent.parent / "firmware"
    write_hex(fw_dir / "program.hex", build_main_program())
    write_hex(fw_dir / "test_subword.hex", build_subword_program())
    write_hex(fw_dir / "test_branches_alu.hex", build_branches_alu_program())
    write_hex(fw_dir / "test_loops_hazards.hex", build_loops_hazards_program())


if __name__ == "__main__":
    main()
