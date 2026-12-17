`timescale 1ns/1ps

module tb_rv32i;
    reg clk = 1'b0;
    reg rst_n = 1'b0;

    wire [31:0] dbg_pc;
    wire [31:0] dbg_alu_out;
    wire [31:0] dbg_x10;
    wire [31:0] dbg_x11;
    wire [31:0] dbg_x12;
    wire [31:0] dbg_x13;
    wire [31:0] dbg_mem0;
    wire [31:0] dbg_mem5;

    rv32i_core uut (
        .clk(clk),
        .rst_n(rst_n),
        .dbg_pc(dbg_pc),
        .dbg_alu_out(dbg_alu_out),
        .dbg_x10(dbg_x10),
        .dbg_x11(dbg_x11),
        .dbg_x12(dbg_x12),
        .dbg_x13(dbg_x13),
        .dbg_mem0(dbg_mem0),
        .dbg_mem5(dbg_mem5)
    );

    always #5 clk = ~clk;

    integer cycle;
    initial begin
        rst_n = 1'b0;
        #12;
        rst_n = 1'b1;

        for (cycle = 0; cycle < 260; cycle = cycle + 1) begin
            @(posedge clk);
        end

        $display("pc=0x%08x x10=%0d x11=%0d x12=0x%08x x13=%0d mem0=%0d mem5=%0d",
                 dbg_pc, dbg_x10, dbg_x11, dbg_x12, dbg_x13, dbg_mem0, dbg_mem5);

        if (dbg_x10 !== 32'd55 || dbg_x11 !== 32'd100 ||
            dbg_x12 !== 32'h00012345 || dbg_x13 !== 32'd1 ||
            dbg_mem0 !== 32'd55 || dbg_mem5 !== 32'd100) begin
            $display("RV32I_SIM_FAIL");
            $fatal(1);
        end

        $display("RV32I_SIM_PASS");
        $finish;
    end
endmodule
