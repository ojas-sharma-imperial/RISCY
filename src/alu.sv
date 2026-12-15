/*
    RISCY - Tiny RISC-V SoC for TinyTapeout
    Copyright (c) 2027 Ojas Sharma
    SPDX-License-Identifier: Apache-2.0
*/

module alu (
    input  logic        alu_src_2,
    input  logic [1:0]  alu_src_1,
    input  logic        branch_E,
    input  logic        jump_E,
    input  logic [31:0] rd1_E,
    input  logic [31:0] rd2_E,
    input  logic [31:0] pc_E,
    input  logic [2:0]  alu_control,
    input  logic [1:0]  forward1_E,
    input  logic [1:0]  forward2_E,
    input  logic [31:0] forward_m_op,
    input  logic [31:0] forward_w_op,
    input  logic [6:0]  funct7,
    input  logic [31:0] ext_imm_E,
    output logic [31:0] alu_out,
    output logic [31:0] mem_wd_E
);

logic [31:0] alu_op1, alu_op2;
logic [31:0] forwarded_op1;

always_comb begin
    case (forward1_E)
        2'b00: forwarded_op1 = rd1_E;
        2'b01: forwarded_op1 = forward_w_op;
        2'b10: forwarded_op1 = forward_m_op;
        default: forwarded_op1 = rd1_E;
    endcase
    case (alu_src_1)
        2'b00: alu_op1 = forwarded_op1;
        2'b01: alu_op1 = pc_E;
        2'b10: alu_op1 = 32'b0;
        default: alu_op1 = forwarded_op1;
    endcase
    case (forward2_E)
        2'b00: alu_op2 = rd2_E;
        2'b01: alu_op2 = forward_w_op;
        2'b10: alu_op2 = forward_m_op;
        default: alu_op2 = rd2_E;
    endcase

    mem_wd_E = alu_op2;

    if(alu_src_2)
        alu_op2 = ext_imm_E;

    if (!branch_E && !alu_src_2 && funct7 == 7'h1) begin // mult instructions
        alu_out = mult_out;
    end else begin
        case (alu_control)
            0:  begin // ADD/SUB
                if (branch_E) begin // branch instructions must always subtract
                    alu_out = alu_op1 - alu_op2;
                end else if (alu_src_2) begin // immediate operand
                    alu_out = alu_op1 + alu_op2;
                end else begin // register-register
                    case (funct7)
                        7'h0:    alu_out = alu_op1 + alu_op2; // ADD
                        7'h20:   alu_out = alu_op1 - alu_op2; // SUB
                        default: alu_out = 32'b0;
                    endcase
                end
            end
            1:  alu_out = alu_op1 << alu_op2[4:0]; // SLL
            2:  alu_out = ($signed(alu_op1) < $signed(alu_op2)) ? 32'b1 : 32'b0; // SLT
            3:  alu_out = (alu_op1 < alu_op2) ? 32'b1 : 32'b0; // SLTU
            4:  alu_out = alu_op1 ^ alu_op2; // XOR
            5:  begin
                case (funct7)
                    7'h0:    alu_out = alu_op1 >> alu_op2[4:0]; // SRL
                    7'h20:   alu_out = $signed(alu_op1) >>> alu_op2[4:0]; // SRA
                    default: alu_out = 32'b0;
                endcase
            end
            6:  alu_out = alu_op1 | alu_op2; // OR
            7:  alu_out = alu_op1 & alu_op2; // AND
            default: alu_out = 32'b0;
        endcase
    end
end

logic [31:0] mult_out;

multiply multiply_inst (
    .mult_op1 (alu_op1),
    .mult_op2 (alu_op2),
    .funct3 (alu_control),
    .mult_out (mult_out)
);

endmodule

//reference slide 18 of lecture 7 for ALU decoder