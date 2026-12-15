/*
    RISCY - Tiny RISC-V SoC for TinyTapeout
    Copyright (c) 2027 Ojas Sharma
    SPDX-License-Identifier: Apache-2.0
*/

module pipereg_mem_wb (
    input logic         clk,
    input logic [31:0]  alu_out_M,
    input logic [31:0]  mem_rd_M,
    input logic [4:0]   rd_M,
    input logic [31:0]  pc_plus_4_M,
    input logic [2:0]   funct3_M, // allows ram to take in funct3 for the word mem instructions
    input logic         reg_wen_M,
    input logic [1:0]   result_src_M,
    input logic         cache_wait,
    output logic [31:0] alu_out_W,
    output logic [31:0] mem_rd_W,
    output logic [4:0]  rd_W,
    output logic [31:0] pc_plus_4_W,
    output logic [2:0]  funct3_W,
    output logic        reg_wen_W,
    output logic [1:0]  result_src_W
);

always_ff @(posedge clk) begin
    if (cache_wait) begin
        alu_out_W <= '0;
        mem_rd_W <= '0;
        rd_W <= '0;
        pc_plus_4_W <= '0;
        funct3_W <= '0;
        reg_wen_W <= 1'b0;
        result_src_W <= '0;
    end else begin
        alu_out_W <= alu_out_M;
        mem_rd_W <= mem_rd_M;
        rd_W <= rd_M;
        pc_plus_4_W <= pc_plus_4_M;
        funct3_W <= funct3_M;
        reg_wen_W <= reg_wen_M;
        result_src_W <= result_src_M;
    end
end

endmodule
//checked correct i/o against spec :)
