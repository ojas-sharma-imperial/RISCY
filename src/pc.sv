/*
    RISCY - Tiny RISC-V SoC for TinyTapeout
    Copyright (c) 2027 Ojas Sharma
    SPDX-License-Identifier: Apache-2.0
*/

module pc(
    input logic clk,
    input logic rst,
    input logic flush,
    input logic [31:0] instruction_F,
    input logic prediction,
    input logic stall,
    input logic [31:0] pc_target,
    output logic [31:0] pc_plus_4,
    output logic [31:0] pc_output,
    output logic prediction_F
    );

    localparam logic [6:0] BRANCH = 7'h63;
    localparam logic [6:0] JAL = 7'h6F;
    logic [31:0] pc_next;

    localparam [31:0] BOOT_VECTOR = 32'hBFC00000;

    assign pc_plus_4 = pc_output + 32'd4;

    

    // changed mux to an if statement for readability
    //if statements to prioritise an actual branch from execute
    always_comb begin
        if (flush) pc_next = pc_target;
        else if (instruction_F[6:0] == BRANCH) pc_next = (prediction) 
            ? ({{{20{instruction_F[31]}}, instruction_F[7], instruction_F[30:25], instruction_F[11:8], 1'b0}} + pc_output)
            : pc_plus_4;
        else if (instruction_F[6:0] == JAL) pc_next = ({{12{instruction_F[31]}}, instruction_F[19:12], instruction_F[20], instruction_F[30:21], 1'b0} + pc_output);
        else pc_next = pc_plus_4;

    end

    assign prediction_F = (instruction_F[6:0] == BRANCH) && prediction;

    always_ff @(posedge clk) begin
        if (rst == 1) pc_output <= BOOT_VECTOR;
        else if (!stall) pc_output <= pc_next;
    end
endmodule
