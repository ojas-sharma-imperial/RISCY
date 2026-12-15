/*
    RISCY - Tiny RISC-V SoC for TinyTapeout
    Copyright (c) 2027 Ojas Sharma
    SPDX-License-Identifier: Apache-2.0
*/

module hazard_unit(
    //data hazard forwarding
    input  logic [4:0] rs1_E, //connect to a1
    input  logic [4:0] rs2_E, //connect to a2
    input  logic [4:0] rd_M, //connect to a3
    input  logic [4:0] rd_W, //connect to a3
    input  logic       reg_wen_M,
    input  logic       reg_wen_W,
    output logic [1:0] forward1_E,
    output logic [1:0] forward2_E,
    //data hazard stalling
    input logic [4:0] rs1_D, rs2_D, rd_E,
    input logic [1:0] result_src_E,
    output logic stall, //stall should freeze PC, and the two first pipeline registers, and send no-op into ALU.
    //control hazard flushing
    input logic pc_src_E,
    input logic prediction_E,
    input logic branch_E,
    input logic jalr_E,
    output logic flush
);

always_comb begin : data_hazard_forwarding
    forward1_E = 2'b00;
    forward2_E = 2'b00;
    if (reg_wen_M) begin
        if ((rd_M == rs1_E) && (rs1_E != '0))
            forward1_E = 2'b10;
        if ((rd_M == rs2_E) && (rs2_E != '0))
            forward2_E = 2'b10;
    end
    if (reg_wen_W) begin
        if ((rd_W == rs1_E) && (forward1_E != 2'b10) && (rs1_E != '0))
            forward1_E = 2'b01;
        if ((rd_W == rs2_E) && (forward2_E != 2'b10) && (rs2_E != '0))
            forward2_E = 2'b01;
    end
    
end

always_comb begin : data_hazard_stalling
    stall = 0;
    if (result_src_E == 2'b01) begin
        if ((rs1_D == rd_E) | (rs2_D == rd_E))
            stall = 1;
    end
end

always_comb begin : control_hazard_flushing
    if ((!(pc_src_E == prediction_E) && branch_E) || jalr_E)
        flush = 1;
    else
        flush = 0; 
end

endmodule