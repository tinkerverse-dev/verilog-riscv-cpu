`timescale 1ns/1ps

module rv32i_core #(
    parameter IMEM_FILE = "firmware/program.hex"
) (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [4:0]  dbg_reg_sel,
    input  wire [7:0]  dbg_mem_sel,
    output wire [31:0] dbg_pc,
    output wire [31:0] dbg_alu_out,
    output wire [31:0] dbg_reg_val,
    output wire [31:0] dbg_mem_val,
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
        $readmemh(IMEM_FILE, imem);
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

    wire [7:0]  dmem_waddr = alu_result[9:2];
    wire [1:0]  byte_off   = alu_result[1:0];
    wire [31:0] raw_word   = dmem[dmem_waddr];

    reg [7:0]  load_byte;
    reg [15:0] load_half;
    reg [31:0] mem_rdata;

    always @(*) begin
        case (byte_off)
            2'b00: load_byte = raw_word[7:0];
            2'b01: load_byte = raw_word[15:8];
            2'b10: load_byte = raw_word[23:16];
            2'b11: load_byte = raw_word[31:24];
        endcase
        load_half = byte_off[1] ? raw_word[31:16] : raw_word[15:0];
        case (funct3)
            3'b000:  mem_rdata = {{24{load_byte[7]}}, load_byte};
            3'b001:  mem_rdata = {{16{load_half[15]}}, load_half};
            3'b010:  mem_rdata = raw_word;
            3'b100:  mem_rdata = {24'd0, load_byte};
            3'b101:  mem_rdata = {16'd0, load_half};
            default: mem_rdata = raw_word;
        endcase
    end

    reg [3:0]  store_mask;
    reg [31:0] store_data;

    always @(*) begin
        store_mask = 4'b0000;
        store_data = rdata2;
        case (funct3)
            3'b000: begin
                case (byte_off)
                    2'b00: begin store_mask = 4'b0001; store_data = {24'd0, rdata2[7:0]}; end
                    2'b01: begin store_mask = 4'b0010; store_data = {16'd0, rdata2[7:0], 8'd0}; end
                    2'b10: begin store_mask = 4'b0100; store_data = {8'd0, rdata2[7:0], 16'd0}; end
                    2'b11: begin store_mask = 4'b1000; store_data = {rdata2[7:0], 24'd0}; end
                endcase
            end
            3'b001: begin
                if (byte_off[1]) begin
                    store_mask = 4'b1100;
                    store_data = {rdata2[15:0], 16'd0};
                end else begin
                    store_mask = 4'b0011;
                    store_data = {16'd0, rdata2[15:0]};
                end
            end
            3'b010: begin
                store_mask = 4'b1111;
                store_data = rdata2;
            end
            default: begin
                store_mask = 4'b0000;
                store_data = 32'd0;
            end
        endcase
    end

    wire [31:0] pc_plus4 = pc + 32'd4;
    wire [31:0] wb_data  = jump ? pc_plus4 : (mem_read ? mem_rdata : alu_result);

    rv32i_regfile u_rf (
        .clk(clk),
        .rst_n(rst_n),
        .we(reg_write),
        .rs1(rs1),
        .rs2(rs2),
        .rd(rd),
        .wdata(wb_data),
        .dbg_reg_sel(dbg_reg_sel),
        .rdata1(rdata1),
        .rdata2(rdata2),
        .dbg_reg_val(dbg_reg_val),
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
                if (store_mask[0]) dmem[dmem_waddr][7:0]   <= store_data[7:0];
                if (store_mask[1]) dmem[dmem_waddr][15:8]  <= store_data[15:8];
                if (store_mask[2]) dmem[dmem_waddr][23:16] <= store_data[23:16];
                if (store_mask[3]) dmem[dmem_waddr][31:24] <= store_data[31:24];
            end
        end
    end

    assign dbg_pc      = pc;
    assign dbg_alu_out = alu_result;
    assign dbg_mem_val = dmem[dbg_mem_sel];
    assign dbg_mem0    = dmem[0];
    assign dbg_mem5    = dmem[5];
endmodule
