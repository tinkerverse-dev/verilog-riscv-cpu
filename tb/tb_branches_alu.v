`timescale 1ns/1ps

module tb_branches_alu;
    reg clk = 1'b0;
    reg rst_n = 1'b0;
    reg [4:0] dbg_reg_sel = 5'd0;
    reg [7:0] dbg_mem_sel = 8'd0;

    wire [31:0] dbg_pc, dbg_alu_out, dbg_reg_val, dbg_mem_val;
    wire [31:0] dbg_x10, dbg_x11, dbg_x12, dbg_x13, dbg_mem0, dbg_mem5;

    rv32i_core #(
        .IMEM_FILE("firmware/test_branches_alu.hex")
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
                $display("[tb_branches_alu] FAIL x%0d: got=0x%08x expected=0x%08x", r, dbg_reg_val, expected);
                $fatal(1);
            end
        end
    endtask

    integer cycle;
    initial begin
        rst_n = 1'b0;
        #12;
        rst_n = 1'b1;

        for (cycle = 0; cycle < 150; cycle = cycle + 1) begin
            @(posedge clk);
        end

        check_reg(5'd10, 32'h00000FFF); // All 12 signed/unsigned branch cases
        check_reg(5'd11, 32'hF8000000); // SRA sign extension
        check_reg(5'd12, 32'h08000000); // SRL zero fill
        check_reg(5'd13, 32'h80000000); // SLL
        check_reg(5'd14, 32'h0000000D); // SLT, SLTU, SLTIU, SUB
        check_reg(5'd15, 32'h000000FF); // ANDI, ORI, XORI
        check_reg(5'd16, 32'h00000001); // SLTI signed immediate
        check_reg(5'd17, 32'hF8000000); // R-type SRA (rs2 upper bits ignored)
        check_reg(5'd18, 32'h08000000); // R-type SRL (rs2 upper bits ignored)
        check_reg(5'd19, 32'h00000010); // R-type SLL (rs2 upper bits ignored)
        check_reg(5'd20, 32'h000000FF); // R-type AND + XOR

        $display("[tb_branches_alu] 12 branch paths + R/I-type shifts/SLT/SLTI/SUB/logic verified - PASS");
        $finish;
    end
endmodule
