`timescale 1ns/1ps

module rv32i_alu (
    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire [3:0]  alu_op,
    output reg  [31:0] result
);
    localparam [3:0] ALU_ADD  = 4'd0;
    localparam [3:0] ALU_SUB  = 4'd1;
    localparam [3:0] ALU_AND  = 4'd2;
    localparam [3:0] ALU_OR   = 4'd3;
    localparam [3:0] ALU_XOR  = 4'd4;
    localparam [3:0] ALU_SLT  = 4'd5;
    localparam [3:0] ALU_SLTU = 4'd6;
    localparam [3:0] ALU_SLL  = 4'd7;
    localparam [3:0] ALU_SRL  = 4'd8;
    localparam [3:0] ALU_SRA  = 4'd9;
    localparam [3:0] ALU_PASS = 4'd10;

    wire [4:0]         shamt    = b[4:0];
    wire signed [31:0] a_signed = $signed(a);
    wire signed [31:0] sra_res  = a_signed >>> shamt;

    always @(*) begin
        case (alu_op)
            ALU_ADD:  result = a + b;
            ALU_SUB:  result = a - b;
            ALU_AND:  result = a & b;
            ALU_OR:   result = a | b;
            ALU_XOR:  result = a ^ b;
            ALU_SLT:  result = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0;
            ALU_SLTU: result = (a < b) ? 32'd1 : 32'd0;
            ALU_SLL:  result = a << shamt;
            ALU_SRL:  result = a >> shamt;
            ALU_SRA:  result = sra_res;
            ALU_PASS: result = b;
            default:  result = 32'd0;
        endcase
    end
endmodule
