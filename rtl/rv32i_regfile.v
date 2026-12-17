`timescale 1ns/1ps

module rv32i_regfile (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        we,
    input  wire [4:0]  rs1,
    input  wire [4:0]  rs2,
    input  wire [4:0]  rd,
    input  wire [31:0] wdata,
    input  wire [4:0]  dbg_reg_sel,
    output wire [31:0] rdata1,
    output wire [31:0] rdata2,
    output wire [31:0] dbg_reg_val,
    output wire [31:0] dbg_x10,
    output wire [31:0] dbg_x11,
    output wire [31:0] dbg_x12,
    output wire [31:0] dbg_x13
);
    reg [31:0] regs [0:31];
    integer idx;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (idx = 0; idx < 32; idx = idx + 1) begin
                regs[idx] <= 32'd0;
            end
        end else if (we && (rd != 5'd0)) begin
            regs[rd] <= wdata;
        end
    end

    assign rdata1      = (rs1 == 5'd0) ? 32'd0 : regs[rs1];
    assign rdata2      = (rs2 == 5'd0) ? 32'd0 : regs[rs2];
    assign dbg_reg_val = (dbg_reg_sel == 5'd0) ? 32'd0 : regs[dbg_reg_sel];
    assign dbg_x10     = regs[10];
    assign dbg_x11     = regs[11];
    assign dbg_x12     = regs[12];
    assign dbg_x13     = regs[13];
endmodule
