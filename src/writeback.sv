/*
    RISCY - Tiny RISC-V SoC for TinyTapeout
    Copyright (c) 2027 Ojas Sharma
    SPDX-License-Identifier: Apache-2.0
*/

module writeback (
    input logic [31:0] alu_out_W,
    input logic [31:0] mem_rd_W,
    input logic [31:0] pc_plus_4_W,
    input logic [2:0]  funct3_W,
    input logic [1:0]  result_src_W,
    output logic [31:0] result_W
);

logic [31:0] load_result;

always_comb begin
    case (funct3_W)
        3'b000: load_result = {{24{mem_rd_W[7]}}, mem_rd_W[7:0]};
        3'b001: load_result = {{16{mem_rd_W[15]}}, mem_rd_W[15:0]};
        3'b010: load_result = mem_rd_W;
        3'b100: load_result = {24'b0, mem_rd_W[7:0]};
        3'b101: load_result = {16'b0, mem_rd_W[15:0]};
        default: load_result = mem_rd_W;
    endcase

    case (result_src_W)
        2'b00: result_W = alu_out_W;
        2'b01: result_W = load_result;
        2'b10: result_W = pc_plus_4_W;
        default: result_W = 32'b0;
    endcase
end

endmodule
