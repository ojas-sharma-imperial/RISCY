/*
    RISCY - Tiny RISC-V SoC for TinyTapeout
    Copyright (c) 2027 Ojas Sharma
    SPDX-License-Identifier: Apache-2.0
*/

module pipereg_decode_execute (
    input logic         clk,
    input logic [31:0]  rd1_D, // data INPUT signals
    input logic [31:0]  rd2_D,
    input logic [31:0]  pc_D,
    input logic [4:0]   rs1_D,
    input logic [4:0]   rs2_D,
    input logic [4:0]   rd_D,
    input logic [31:0]  ext_imm_D,
    input logic [31:0]  pc_plus_4_D,
    input logic [2:0]    funct3_D,
    input logic [6:0]    funct7_D, 
    input logic [1:0]   result_src_D,
    input logic [1:0]   alu_src_1_D,
    input logic         alu_src_2_D, //not sure why we have multiple ALU sources, gonna check the other modules
    input logic [2:0]   alu_control_D,
    input logic         mem_wen_D,
    input logic         reg_wen_D,
    input logic         branch_D,
    input logic         jump_D,
    input logic         jalr_D,
    input logic         stall, flush, cache_wait,
    input logic         prediction_D,
    output logic [31:0] rd1_E, // data OUTPUT signals
    output logic [31:0] rd2_E,
    output logic [31:0] pc_E,
    output logic [4:0]  rs1_E,
    output logic [4:0]  rs2_E,
    output logic [4:0]  rd_E,
    output logic [31:0] ext_imm_E,
    output logic [31:0] pc_plus_4_E,
    output logic [2:0]  funct3_E,
    output logic [6:0]  funct7_E,
    output logic [1:0]  result_src_E,
    output logic [1:0]  alu_src_1_E,
    output logic        alu_src_2_E,
    output logic [2:0]  alu_control_E,
    output logic        mem_wen_E,
    output logic        reg_wen_E,
    output logic        branch_E,
    output logic        jump_E,
    output logic        jalr_E,
    output logic        prediction_E
);

always_ff @(posedge clk) begin
    if (!cache_wait) begin
        if (stall | flush) begin
            rd1_E <= '0;
            rd2_E <= '0;
            pc_E <= '0;
            rs1_E <= '0;
            rs2_E <= '0;
            rd_E <= '0;
            ext_imm_E <= '0;
            pc_plus_4_E <= '0;
            funct3_E <= '0;
            funct7_E <= '0;
            result_src_E <= '0;
            alu_src_1_E <= '0;
            alu_src_2_E <= '0;
            alu_control_E <= '0;
            mem_wen_E <= '0;
            reg_wen_E <= '0;
            branch_E <= '0;
            jump_E <= '0;
            jalr_E <= '0;
            prediction_E <= '0;
        end
        else begin
            rd1_E <= rd1_D;
            rd2_E <= rd2_D;
            pc_E <= pc_D;
            rs1_E <= rs1_D;
            rs2_E <= rs2_D;
            rd_E <= rd_D;
            ext_imm_E <= ext_imm_D;
            pc_plus_4_E <= pc_plus_4_D;
            funct3_E <= funct3_D;
            funct7_E <= funct7_D;
            result_src_E <= result_src_D;
            alu_src_1_E <= alu_src_1_D;
            alu_src_2_E <= alu_src_2_D;
            alu_control_E <= alu_control_D;
            mem_wen_E <= mem_wen_D;
            reg_wen_E <= reg_wen_D;
            branch_E <= branch_D;
            jump_E <= jump_D;
            jalr_E <= jalr_D;
            prediction_E <= prediction_D;
        end
    end
end

endmodule

//inputs and outputs look good, just gotta check why we have two ALU sources :) update: i read the control spec 
//func3 and func7 as i/o deviate from the spec but are fully correct and necessary to step beyond the spec
