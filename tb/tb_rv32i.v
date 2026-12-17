`timescale 1ns/1ps

module tb_rv32i;
    reg clk = 1'b0;
    reg rst_n = 1'b0;
    reg [4:0] dbg_reg_sel = 5'd16;
    reg [7:0] dbg_mem_sel = 8'd0;

    wire [31:0] dbg_pc;
    wire [31:0] dbg_alu_out;
    wire [31:0] dbg_reg_val;
    wire [31:0] dbg_mem_val;
    wire [31:0] dbg_x10;
    wire [31:0] dbg_x11;
    wire [31:0] dbg_x12;
    wire [31:0] dbg_x13;
    wire [31:0] dbg_mem0;
    wire [31:0] dbg_mem5;

    rv32i_core #(
        .IMEM_FILE("firmware/program.hex")
    ) uut (
        .clk(clk),
        .rst_n(rst_n),
        .dbg_reg_sel(dbg_reg_sel),
        .dbg_mem_sel(dbg_mem_sel),
        .dbg_pc(dbg_pc),
        .dbg_alu_out(dbg_alu_out),
        .dbg_reg_val(dbg_reg_val),
        .dbg_mem_val(dbg_mem_val),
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

        dbg_reg_sel = 5'd16;
        #1;
        $display("[tb_rv32i] pc=0x%08x x10=%0d x11=%0d x12=0x%08x x13=%0d x16=0x%08x mem0=%0d mem5=%0d",
                 dbg_pc, dbg_x10, dbg_x11, dbg_x12, dbg_x13, dbg_reg_val, dbg_mem0, dbg_mem5);

        if (dbg_x10 !== 32'd55 || dbg_x11 !== 32'd100 ||
            dbg_x12 !== 32'h00012345 || dbg_x13 !== 32'd1 ||
            dbg_reg_val !== 32'h00001080 ||
            dbg_mem0 !== 32'd55 || dbg_mem5 !== 32'd100) begin
            $display("RV32I_SIM_FAIL");
            $fatal(1);
        end

        dbg_reg_sel = 5'd0;
        #1;
        if (dbg_reg_val !== 32'd0) begin
            $display("RV32I_X0_FAIL");
            $fatal(1);
        end

        $display("RV32I_SIM_PASS");
        $finish;
    end
endmodule
