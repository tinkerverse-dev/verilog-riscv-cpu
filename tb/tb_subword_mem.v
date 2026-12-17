`timescale 1ns/1ps

module tb_subword_mem;
    reg clk = 1'b0;
    reg rst_n = 1'b0;
    reg [4:0] dbg_reg_sel = 5'd0;
    reg [7:0] dbg_mem_sel = 8'd0;

    wire [31:0] dbg_pc, dbg_alu_out, dbg_reg_val, dbg_mem_val;
    wire [31:0] dbg_x10, dbg_x11, dbg_x12, dbg_x13, dbg_mem0, dbg_mem5;

    rv32i_core #(
        .IMEM_FILE("firmware/test_subword.hex")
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

    task check_reg;
        input [4:0]  r;
        input [31:0] expected;
        begin
            dbg_reg_sel = r;
            #1;
            if (dbg_reg_val !== expected) begin
                $display("[tb_subword_mem] FAIL x%0d: got=0x%08x expected=0x%08x", r, dbg_reg_val, expected);
                $fatal(1);
            end
        end
    endtask

    integer cycle;
    initial begin
        rst_n = 1'b0;
        #12;
        rst_n = 1'b1;

        for (cycle = 0; cycle < 120; cycle = cycle + 1) begin
            @(posedge clk);
        end

        // Sign-extended LB from 0x89ABCDEF
        check_reg(5'd10, 32'hFFFFFFEF);
        check_reg(5'd11, 32'hFFFFFFCD);
        check_reg(5'd12, 32'hFFFFFFAB);
        check_reg(5'd13, 32'hFFFFFF89);
        // Zero-extended LBU from 0x89ABCDEF
        check_reg(5'd14, 32'h000000EF);
        check_reg(5'd15, 32'h000000CD);
        check_reg(5'd16, 32'h000000AB);
        check_reg(5'd17, 32'h00000089);
        // Sign/zero-extended LH and LHU
        check_reg(5'd18, 32'hFFFFCDEF);
        check_reg(5'd19, 32'hFFFF89AB);
        check_reg(5'd20, 32'h0000CDEF);
        check_reg(5'd21, 32'h000089AB);
        // Positive LB and LH from 0x12345678
        check_reg(5'd22, 32'h00000078);
        check_reg(5'd23, 32'h00001234);
        // SB and SH byte/halfword lane isolation
        check_reg(5'd24, 32'hFF22AA44);
        check_reg(5'd25, 32'hAABB1234);
        check_reg(5'd26, 32'h5678CCDD);
        // SB lanes 0 & 2 + negative S/I immediate sub-word ops
        check_reg(5'd27, 32'h11993377);
        check_reg(5'd28, 32'hFFFFFFFE);
        check_reg(5'd29, 32'h00003377);

        $display("[tb_subword_mem] LB/LBU/LH/LHU/SB/SH + neg-imm verified (20 assertions) - PASS");
        $finish;
    end
endmodule
