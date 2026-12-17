`timescale 1ns/1ps

module rv32i_decoder (
    input  wire [31:0] instr,
    output wire [4:0]  rs1,
    output wire [4:0]  rs2,
    output wire [4:0]  rd,
    output wire [2:0]  funct3,
    output reg         reg_write,
    output reg         mem_read,
    output reg         mem_write,
    output reg         branch,
    output reg         jump,
    output reg         is_jalr,
    output reg         alu_src_imm,
    output reg         alu_a_pc,
    output reg  [3:0]  alu_op,
    output reg  [31:0] imm
);
    localparam [6:0] OP_R      = 7'b0110011;
    localparam [6:0] OP_I_ALU  = 7'b0010011;
    localparam [6:0] OP_LOAD   = 7'b0000011;
    localparam [6:0] OP_STORE  = 7'b0100011;
    localparam [6:0] OP_BRANCH = 7'b1100011;
    localparam [6:0] OP_LUI    = 7'b0110111;
    localparam [6:0] OP_AUIPC  = 7'b0010111;
    localparam [6:0] OP_JAL    = 7'b1101111;
    localparam [6:0] OP_JALR   = 7'b1100111;

    wire [6:0] opcode = instr[6:0];
    wire       funct7_5 = instr[30];
    assign rd     = instr[11:7];
    assign funct3 = instr[14:12];
    assign rs1    = instr[19:15];
    assign rs2    = instr[24:20];

    wire [31:0] imm_i = {{20{instr[31]}}, instr[31:20]};
    wire [31:0] imm_s = {{20{instr[31]}}, instr[31:25], instr[11:7]};
    wire [31:0] imm_b = {{19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'b0};
    wire [31:0] imm_u = {instr[31:12], 12'd0};
    wire [31:0] imm_j = {{11{instr[31]}}, instr[31], instr[19:12], instr[20], instr[30:21], 1'b0};

    always @(*) begin
        reg_write   = 1'b0;
        mem_read    = 1'b0;
        mem_write   = 1'b0;
        branch      = 1'b0;
        jump        = 1'b0;
        is_jalr     = 1'b0;
        alu_src_imm = 1'b0;
        alu_a_pc    = 1'b0;
        alu_op      = 4'd0;
        imm         = imm_i;

        case (opcode)
            OP_R: begin
                reg_write = 1'b1;
                case (funct3)
                    3'b000: alu_op = funct7_5 ? 4'd1 : 4'd0;
                    3'b111: alu_op = 4'd2;
                    3'b110: alu_op = 4'd3;
                    3'b100: alu_op = 4'd4;
                    3'b010: alu_op = 4'd5;
                    3'b011: alu_op = 4'd6;
                    3'b001: alu_op = 4'd7;
                    3'b101: alu_op = funct7_5 ? 4'd9 : 4'd8;
                    default: alu_op = 4'd0;
                endcase
            end
            OP_I_ALU: begin
                reg_write   = 1'b1;
                alu_src_imm = 1'b1;
                imm         = imm_i;
                case (funct3)
                    3'b000: alu_op = 4'd0;
                    3'b111: alu_op = 4'd2;
                    3'b110: alu_op = 4'd3;
                    3'b100: alu_op = 4'd4;
                    3'b010: alu_op = 4'd5;
                    3'b011: alu_op = 4'd6;
                    3'b001: alu_op = 4'd7;
                    3'b101: alu_op = funct7_5 ? 4'd9 : 4'd8;
                    default: alu_op = 4'd0;
                endcase
            end
            OP_LOAD: begin
                reg_write   = 1'b1;
                mem_read    = 1'b1;
                alu_src_imm = 1'b1;
                imm         = imm_i;
                alu_op      = 4'd0;
            end
            OP_STORE: begin
                mem_write   = 1'b1;
                alu_src_imm = 1'b1;
                imm         = imm_s;
                alu_op      = 4'd0;
            end
            OP_BRANCH: begin
                branch = 1'b1;
                imm    = imm_b;
                alu_op = 4'd1;
            end
            OP_LUI: begin
                reg_write   = 1'b1;
                alu_src_imm = 1'b1;
                imm         = imm_u;
                alu_op      = 4'd10;
            end
            OP_AUIPC: begin
                reg_write   = 1'b1;
                alu_src_imm = 1'b1;
                alu_a_pc    = 1'b1;
                imm         = imm_u;
                alu_op      = 4'd0;
            end
            OP_JAL: begin
                reg_write = 1'b1;
                jump      = 1'b1;
                imm       = imm_j;
            end
            OP_JALR: begin
                reg_write   = 1'b1;
                jump        = 1'b1;
                is_jalr     = 1'b1;
                alu_src_imm = 1'b1;
                imm         = imm_i;
            end
            default: begin
                reg_write = 1'b0;
            end
        endcase
    end
endmodule
