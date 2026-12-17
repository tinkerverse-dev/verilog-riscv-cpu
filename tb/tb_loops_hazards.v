`timescale 1ns/1ps

module tb_loops_hazards;
    reg clk = 1'b0;
    reg rst_n = 1'b0;
    reg [4:0] dbg_reg_sel = 5'd0;
    reg [7:0] dbg_mem_sel = 8'd0;

    wire [31:0] dbg_pc, dbg_alu_out, dbg_reg_val, dbg_mem_val;
    wire [31:0] dbg_x10, dbg_x11, dbg_x12, dbg_x13, dbg_mem0, dbg_mem5;

    rv32i_core #(
        .IMEM_FILE("firmware/test_loops_hazards.hex")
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
                $display("[tb_loops_hazards] FAIL x%0d: got=0x%08x expected=0x%08x", r, dbg_reg_val, expected);
                $fatal(1);
            end
        end
    endtask

    task check_mem;
        input [7:0]  waddr;
        input [31:0] expected;
        begin
            dbg_mem_sel = waddr;
            #1;
            if (dbg_mem_val !== expected) begin
                $display("[tb_loops_hazards] FAIL dmem[%0d]: got=0x%08x expected=0x%08x", waddr, dbg_mem_val, expected);
                $fatal(1);
            end
        end
    endtask

    integer cycle;
    initial begin
        rst_n = 1'b0;
        #12;
        rst_n = 1'b1;

        for (cycle = 0; cycle < 400; cycle = cycle + 1) begin
            @(posedge clk);
        end

        check_reg(5'd0,  32'd0);          // x0 immutability
        check_reg(5'd10, 32'd40);         // RAW chain
        check_reg(5'd11, 32'd176);        // Load-use / subword chain
        check_reg(5'd12, 32'd42);         // 6x7 nested loop
        check_reg(5'd13, 32'h0000CAFE);   // Nested JAL/JALR with stack save/restore
        check_reg(5'd2,  32'd256);        // Balanced stack pointer

        // Bubble-sorted signed integers at dmem[10..13]: [-20, -5, 12, 30]
        check_mem(8'd10, 32'hFFFFFFEC);   // -20
        check_mem(8'd11, 32'hFFFFFFFB);   // -5
        check_mem(8'd12, 32'd12);
        check_mem(8'd13, 32'd30);

        $display("[tb_loops_hazards] RAW chains, nested loops, signed sort, nested JALR verified - PASS");
        $finish;
    end
endmodule
