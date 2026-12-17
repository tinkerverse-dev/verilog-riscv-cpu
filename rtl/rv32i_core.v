module rv32i_core (
    input  wire        clk,
    input  wire        rst_n,
    output wire [31:0] dbg_pc,
    output wire [31:0] dbg_alu_out,
    output wire [31:0] dbg_x10,
    output wire [31:0] dbg_x11,
    output wire [31:0] dbg_x12,
    output wire [31:0] dbg_x13,
    output wire [31:0] dbg_mem0,
    output wire [31:0] dbg_mem5
);
    /* verilator lint_off UNUSEDSIGNAL */
    reg  [31:0] pc;
    /* verilator lint_on UNUSEDSIGNAL */

    reg  [31:0] imem [0:255];
    reg  [31:0] dmem [0:255];

    initial begin
        $readmemh("firmware/program.hex", imem);
    end

    wire [31:0] instr = imem[pc[9:2]];
    wire [4:0]  rs1, rs2, rd;
    wire [2:0]  funct3;
    wire        reg_write, mem_read, mem_write, branch, jump, is_jalr, alu_src_imm, alu_a_pc;
    wire [3:0]  alu_op;
    wire [31:0] imm;

    rv32i_decoder u_dec (
        .instr(instr),
        .rs1(rs1),
        .rs2(rs2),
        .rd(rd),
        .funct3(funct3),
        .reg_write(reg_write),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .branch(branch),
        .jump(jump),
        .is_jalr(is_jalr),
        .alu_src_imm(alu_src_imm),
        .alu_a_pc(alu_a_pc),
        .alu_op(alu_op),
        .imm(imm)
    );

    wire [31:0] rdata1, rdata2;
    /* verilator lint_off UNUSEDSIGNAL */
    wire [31:0] alu_result;
    /* verilator lint_on UNUSEDSIGNAL */

    wire [31:0] alu_a = alu_a_pc ? pc : rdata1;
    wire [31:0] alu_b = alu_src_imm ? imm : rdata2;

    rv32i_alu u_alu (
        .a(alu_a),
        .b(alu_b),
        .alu_op(alu_op),
        .result(alu_result)
    );

    wire [31:0] mem_rdata = dmem[alu_result[9:2]];
    wire [31:0] pc_plus4  = pc + 32'd4;
    wire [31:0] wb_data   = jump ? pc_plus4 : (mem_read ? mem_rdata : alu_result);

    rv32i_regfile u_rf (
        .clk(clk),
        .rst_n(rst_n),
        .we(reg_write),
        .rs1(rs1),
        .rs2(rs2),
        .rd(rd),
        .wdata(wb_data),
        .rdata1(rdata1),
        .rdata2(rdata2),
        .dbg_x10(dbg_x10),
        .dbg_x11(dbg_x11),
        .dbg_x12(dbg_x12),
        .dbg_x13(dbg_x13)
    );

    reg branch_taken;
    always @(*) begin
        case (funct3)
            3'b000: branch_taken = (rdata1 == rdata2);
            3'b001: branch_taken = (rdata1 != rdata2);
            3'b100: branch_taken = ($signed(rdata1) < $signed(rdata2));
            3'b101: branch_taken = ($signed(rdata1) >= $signed(rdata2));
            3'b110: branch_taken = (rdata1 < rdata2);
            3'b111: branch_taken = (rdata1 >= rdata2);
            default: branch_taken = 1'b0;
        endcase
    end

    wire [31:0] pc_branch = pc + imm;
    wire [31:0] pc_jalr   = (rdata1 + imm) & 32'hFFFFFFFE;
    wire [31:0] pc_next   = jump ? (is_jalr ? pc_jalr : pc_branch)
                                 : ((branch && branch_taken) ? pc_branch : pc_plus4);

    integer mi;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pc <= 32'd0;
            for (mi = 0; mi < 256; mi = mi + 1) begin
                dmem[mi] <= 32'd0;
            end
        end else begin
            pc <= pc_next;
            if (mem_write) begin
                dmem[alu_result[9:2]] <= rdata2;
            end
        end
    end

    assign dbg_pc = pc;
    assign dbg_alu_out = alu_result;
    assign dbg_mem0 = dmem[0];
    assign dbg_mem5 = dmem[5];
endmodule
