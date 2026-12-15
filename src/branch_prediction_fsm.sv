/*
    RISCY - Tiny RISC-V SoC for TinyTapeout
    Copyright (c) 2027 Ojas Sharma
    SPDX-License-Identifier: Apache-2.0
*/

module branch_prediction_fsm(
    input logic clk,
    input logic rst,
    input logic [31:0] pc_F, // for branch cache
    input logic [31:0] pc_E, // for branch cache
    input logic branch_taken,
    input logic branch_E,
    output logic prediction
);

parameter STRONGLY_NOT_TAKEN = 2'b00;
parameter WEAKLY_NOT_TAKEN   = 2'b01;
parameter WEAKLY_TAKEN       = 2'b10;
parameter STRONGLY_TAKEN     = 2'b11;

logic [1:0] current_state, next_state, update_state;

always_comb begin
    case (update_state)
        STRONGLY_NOT_TAKEN: begin
            if (branch_taken) next_state = WEAKLY_NOT_TAKEN;
            else next_state = STRONGLY_NOT_TAKEN;
        end
        WEAKLY_NOT_TAKEN: begin
            if (branch_taken) next_state = WEAKLY_TAKEN;
            else next_state = STRONGLY_NOT_TAKEN;
        end
        WEAKLY_TAKEN: begin
            if (branch_taken) next_state = STRONGLY_TAKEN;
            else next_state = WEAKLY_NOT_TAKEN;
        end
        STRONGLY_TAKEN: begin
            if (branch_taken) next_state = STRONGLY_TAKEN;
            else next_state = WEAKLY_TAKEN;
        end
        default: begin
            next_state = STRONGLY_NOT_TAKEN;
        end
    endcase
end

/*
// this block is the old state machine when it was universal, but now set-based cached, as below in the BRANCH CACHE section
always_ff @(posedge clk or posedge rst) begin
    if (rst) current_state <= STRONGLY_NOT_TAKEN;
    else if (branch_E) current_state <= next_state;
end
*/

assign prediction = (current_state == WEAKLY_TAKEN || current_state == STRONGLY_TAKEN);

// ---- BRANCH CACHE ----

localparam BRANCH_CACHE_BITS = 8;

logic [1:0] branch_cache [0:2**BRANCH_CACHE_BITS-1]; // branch cache

logic [BRANCH_CACHE_BITS-1:0] branch_cache_set_lookup; // index for branch cache reads
assign branch_cache_set_lookup = pc_F[BRANCH_CACHE_BITS+1:2];

logic [BRANCH_CACHE_BITS-1:0] branch_cache_set_update; // index for branch cache writes
assign branch_cache_set_update = pc_E[BRANCH_CACHE_BITS+1:2];

always_comb begin
    current_state = branch_cache[branch_cache_set_lookup];
    update_state = branch_cache[branch_cache_set_update];
end

always_ff @(posedge clk) begin
    if (rst) begin
        for (int i=0; i<2**BRANCH_CACHE_BITS; i++) begin
            branch_cache[i] = STRONGLY_NOT_TAKEN;
        end
    end else if (branch_E) begin
        branch_cache[branch_cache_set_update] <= next_state;
    end
end

endmodule
