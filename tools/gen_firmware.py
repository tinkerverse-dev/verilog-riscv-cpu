import pathlib


def u_type(opcode: int, rd: int, imm20: int) -> int:
    return ((imm20 & 0xFFFFF) << 12) | ((rd & 0x1F) << 7) | (opcode & 0x7F)


def i_type(opcode: int, rd: int, funct3: int, rs1: int, imm12: int) -> int:
    return ((imm12 & 0xFFF) << 20) | ((rs1 & 0x1F) << 15) | ((funct3 & 0x7) << 12) | ((rd & 0x1F) << 7) | (opcode & 0x7F)


def r_type(funct7: int, rs2: int, rs1: int, funct3: int, rd: int, opcode: int = 0x33) -> int:
    return ((funct7 & 0x7F) << 25) | ((rs2 & 0x1F) << 20) | ((rs1 & 0x1F) << 15) | ((funct3 & 0x7) << 12) | ((rd & 0x1F) << 7) | (opcode & 0x7F)


def s_type(rs2: int, rs1: int, imm12: int) -> int:
    hi = (imm12 >> 5) & 0x7F
    lo = imm12 & 0x1F
    return (hi << 25) | ((rs2 & 0x1F) << 20) | ((rs1 & 0x1F) << 15) | (0x2 << 12) | (lo << 7) | 0x23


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


def build_program() -> list[int]:
    addi = lambda rd, rs1, imm: i_type(0x13, rd, 0, rs1, imm)
    lw = lambda rd, rs1, imm: i_type(0x03, rd, 2, rs1, imm)
    sw = lambda rs2, rs1, imm: s_type(rs2, rs1, imm)
    add = lambda rd, rs1, rs2: r_type(0, rs2, rs1, 0, rd)
    lui = lambda rd, imm20: u_type(0x37, rd, imm20)
    jal = lambda rd, off: j_type(rd, off)
    jalr = lambda rd, rs1, imm: i_type(0x67, rd, 0, rs1, imm)
    bne = lambda rs1, rs2, off: b_type(1, rs1, rs2, off)
    blt = lambda rs1, rs2, off: b_type(4, rs1, rs2, off)

    prog: list[int] = [
        # 0x00: Fibonacci F(10) = 55 -> x10 and dmem[0]
        addi(2, 0, 0),      # 0: x2 = a = 0
        addi(3, 0, 1),      # 4: x3 = b = 1
        addi(4, 0, 10),     # 8: x4 = count = 10
        addi(5, 0, 0),      # 12: x5 = i = 0
        # fib_loop (PC=16):
        add(6, 2, 3),       # 16: x6 = a + b
        addi(2, 3, 0),      # 20: a = b
        addi(3, 6, 0),      # 24: b = next
        addi(5, 5, 1),      # 28: i++
        bne(5, 4, -16),     # 32: if i != 10 goto PC=16
        addi(10, 2, 0),     # 36: x10 = fib(10) = 55
        sw(10, 0, 0),       # 40: dmem[0] = 55

        # Array store & sum: dmem[1..4] = {10, 20, 30, 40}, sum -> x11 and dmem[5]
        addi(7, 0, 10),     # 44
        sw(7, 0, 4),        # 48: dmem[1] = 10
        addi(7, 0, 20),     # 52
        sw(7, 0, 8),        # 56: dmem[2] = 20
        addi(7, 0, 30),     # 60
        sw(7, 0, 12),       # 64: dmem[3] = 30
        addi(7, 0, 40),     # 68
        sw(7, 0, 16),       # 72: dmem[4] = 40

        addi(11, 0, 0),     # 76: sum = 0
        addi(5, 0, 4),      # 80: ptr = byte offset 4
        addi(4, 0, 20),     # 84: end = byte offset 20
        # sum_loop (PC=88):
        lw(8, 5, 0),        # 88: load word
        add(11, 11, 8),     # 92: sum += val
        addi(5, 5, 4),      # 96: ptr += 4
        bne(5, 4, -12),     # 100: if ptr != 20 goto PC=88
        sw(11, 0, 20),      # 104: dmem[5] = 100

        # Signed branch BLT test: -5 < 3 sets x13 = 1
        addi(14, 0, -5),    # 108
        addi(15, 0, 3),     # 112
        blt(14, 15, 8),     # 116 -> jump to PC=124
        addi(13, 0, 0),     # 120 (skipped)
        addi(13, 0, 1),     # 124: x13 = 1

        # JAL subroutine call at PC=140 (+12 bytes)
        jal(1, 12),         # 128 -> call PC=140, return x1=132
        # halt_loop (PC=132):
        addi(0, 0, 99),     # 132: x0 write test (must remain 0)
        jal(0, 0),          # 136: spin at PC=136

        # subroutine (PC=140): x12 = 0x12345, return via JALR
        lui(12, 0x12),      # 140
        addi(12, 12, 0x345),# 144
        jalr(0, 1, 0),      # 148: return to x1 (132)
    ]
    while len(prog) < 256:
        prog.append(0x00000013)
    return prog


def main() -> None:
    words = build_program()
    out_path = pathlib.Path(__file__).resolve().parent.parent / "firmware" / "program.hex"
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text("\n".join(f"{w:08x}" for w in words) + "\n", encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()
