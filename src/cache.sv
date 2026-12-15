/*
    RISCY - Tiny RISC-V SoC for TinyTapeout
    Copyright (c) 2027 Ojas Sharma
    SPDX-License-Identifier: Apache-2.0
*/

module cache (
    input logic         clk,
    input logic         rst,
    input logic         wen,
    input logic         mem_req,
    input logic [2:0]   funct3,
    input logic [31:0]  address,
    input logic [31:0]  data_in,
    input logic [127:0] ram_page_read,
    output logic        hit,
    output logic        cache_wait,
    output logic [31:0] data_out,
    output logic        ram_page_wen,
    output logic [31:0] ram_address,
    output logic [127:0] ram_page_write
);

localparam SPACIAL_LOCALITY_BITS = 2;
localparam SETS_BITS = 10;

logic [1:0] byte_offset; // intraword offset
logic [SPACIAL_LOCALITY_BITS-1:0] block_offset; // number of contiguous blocks per set
logic [SETS_BITS-1:0] set; // number of sets
logic [29-SETS_BITS-SPACIAL_LOCALITY_BITS:0] tag;
logic [31:0] read_word; // allows for correct word to be taken from block_offset

logic cache_valid [2**SETS_BITS-1:0][1:0]; // valid bit per set and way
logic cache_dirty [2**SETS_BITS-1:0][1:0]; // dirty bit per set and way
logic cache_oldest [2**SETS_BITS-1:0]; // which way is oldest per set
logic [29-SETS_BITS-SPACIAL_LOCALITY_BITS:0] cache_tag [2**SETS_BITS-1:0][1:0];

logic [31:0] way_0_cache [0:2**SPACIAL_LOCALITY_BITS-1][0:2**SETS_BITS-1];
logic [31:0] way_1_cache [0:2**SPACIAL_LOCALITY_BITS-1][0:2**SETS_BITS-1];

typedef enum logic [1:0] { // state machine for writeback and refill
    IDLE = 2'b00,
    WRITEBACK = 2'b01,
    REFILL = 2'b10
} cache_state_t;

cache_state_t state;
cache_state_t next_state;

always_comb begin : signal_decomposition
    byte_offset = address[1:0];
    block_offset = address[SPACIAL_LOCALITY_BITS+1:2];
    set = address[SETS_BITS+SPACIAL_LOCALITY_BITS+1:SPACIAL_LOCALITY_BITS+2];
    tag = address[31:SETS_BITS+SPACIAL_LOCALITY_BITS+2];
end

always_comb begin : hit_detection_and_reads
    hit = 1'b0;
    data_out = 32'b0;
    read_word = 32'b0;

    if ((tag == cache_tag[set][0]) && cache_valid[set][0]) begin // way 0 READ hit
        hit = 1'b1;
        read_word = way_0_cache[block_offset][set];
    end else if ((tag == cache_tag[set][1]) && cache_valid[set][1]) begin // way 1 READ hit
        hit = 1'b1;
        read_word = way_1_cache[block_offset][set];
    end else begin // READ miss
        hit = 1'b0;
    end

    data_out = read_word >> {byte_offset, 3'b000};
end

always_comb begin : state_transition
    next_state = IDLE; // avoid latches
    case (state)
        IDLE: begin
            if (mem_req && !hit) begin // data not in cache
                if (target_dirty) begin // must writeback before refill
                    next_state = WRITEBACK;
                end else begin // can refill without writeback
                    next_state = REFILL;
                end
            end else begin // data in cache
                next_state = IDLE;
            end
        end
        WRITEBACK: next_state = REFILL;
        REFILL: next_state = IDLE;
        default: begin end
    endcase
end

always_comb begin : state_outputs
    cache_wait = 1'b0;
    ram_address = 32'b0;
    ram_page_write = 128'b0;
    ram_page_wen = 1'b0;

    case (state)
        IDLE: begin
            cache_wait = mem_req && !hit;
        end
        WRITEBACK: begin
            cache_wait = 1'b1;
            ram_page_wen = 1'b1;
            ram_address = {cache_tag[set][target_way], set, 4'b0};
            if (target_way == 1'b0) begin
                ram_page_write = {way_0_cache[3][set], way_0_cache[2][set], way_0_cache[1][set], way_0_cache[0][set]};
            end else begin
                ram_page_write = {way_1_cache[3][set], way_1_cache[2][set], way_1_cache[1][set], way_1_cache[0][set]};
            end
        end
        REFILL: begin
            cache_wait = 1'b1;
            ram_address = {tag, set, 4'b0};
        end
        default: begin
        end
    endcase
end

logic target_way;
logic target_dirty;

always_comb begin : target_way_and_dirty_detection
    target_way = 1'b0;

    if (!cache_valid[set][0]) begin
        target_way = 1'b0;
    end else if (!cache_valid[set][1]) begin
        target_way = 1'b1;
    end else begin
        target_way = cache_oldest[set];
    end

    target_dirty = cache_valid[set][target_way] && cache_dirty[set][target_way];
end

always_ff @(posedge clk) begin
    if (rst) begin
        state <= IDLE;
        for (int s=0; s<2**SETS_BITS; s++) begin
            cache_oldest[s] = 1'b0;
            for (int w=0; w<2; w++) begin
                cache_valid[s][w] = 1'b0;
                cache_dirty[s][w] = 1'b0;
            end
        end
    end else begin // attempt to write to cache
        state <= next_state;
        if (state == REFILL) begin // must write data from mem into cache; separate from wen as this can occur for a read miss too!!
            if (target_way == 1'b0) begin // refill way 0
                way_0_cache[0][set] <= ram_page_read[31:0];
                way_0_cache[1][set] <= ram_page_read[63:32];
                way_0_cache[2][set] <= ram_page_read[95:64];
                way_0_cache[3][set] <= ram_page_read[127:96];
            end else begin // refill way 1
                way_1_cache[0][set] <= ram_page_read[31:0];
                way_1_cache[1][set] <= ram_page_read[63:32];
                way_1_cache[2][set] <= ram_page_read[95:64];
                way_1_cache[3][set] <= ram_page_read[127:96];
            end

            cache_tag[set][target_way] <= tag; // update metadata for written cache word
            cache_valid[set][target_way] <= 1'b1;
            cache_dirty[set][target_way] <= 1'b0;
            cache_oldest[set] <= ~target_way;
        end

        if (state == IDLE && mem_req && hit) begin // update hit written oldest
            if ((tag == cache_tag[set][0]) && cache_valid[set][0]) begin
                cache_oldest[set] <= 1'b1;
            end else if ((tag == cache_tag[set][1]) && cache_valid[set][1]) begin
                cache_oldest[set] <= 1'b0;
            end
        end

        if (state == IDLE && mem_req && wen && hit) begin // directly write to cache when hit
            if ((tag == cache_tag[set][0]) && cache_valid[set][0]) begin // way 0 WRITE hit; tag found in way 0
                cache_dirty[set][0] <= 1'b1;
                cache_oldest[set] <= 1'b1;
                case (funct3) // storing operations
                    3'b000: begin // SB
                        case (byte_offset)
                            2'b00: way_0_cache[block_offset][set][7:0] <= data_in[7:0];
                            2'b01: way_0_cache[block_offset][set][15:8] <= data_in[7:0];
                            2'b10: way_0_cache[block_offset][set][23:16] <= data_in[7:0];
                            2'b11: way_0_cache[block_offset][set][31:24] <= data_in[7:0];
                            default: begin end // all cases covered
                        endcase
                    end
                    3'b001: begin // SH
                        case (byte_offset)
                            2'b00: way_0_cache[block_offset][set][15:0] <= data_in[15:0];
                            2'b10: way_0_cache[block_offset][set][31:16] <= data_in[15:0];
                            default: begin end // misaligned store!
                        endcase
                    end
                    3'b010: begin // SW
                        way_0_cache[block_offset][set] <= data_in;
                    end
                    default: begin
                        way_0_cache[block_offset][set] <= data_in;
                    end
                endcase
            end else if ((tag == cache_tag[set][1]) && cache_valid[set][1]) begin // way 1 WRITE hit; tag found in way 1
                cache_dirty[set][1] <= 1'b1;
                cache_oldest[set] <= 1'b0;
                case (funct3) // storing operations
                    3'b000: begin // SB
                        case (byte_offset)
                            2'b00: way_1_cache[block_offset][set][7:0] <= data_in[7:0];
                            2'b01: way_1_cache[block_offset][set][15:8] <= data_in[7:0];
                            2'b10: way_1_cache[block_offset][set][23:16] <= data_in[7:0];
                            2'b11: way_1_cache[block_offset][set][31:24] <= data_in[7:0];
                            default: begin end // all cases covered
                        endcase
                    end
                    3'b001: begin // SH
                        case (byte_offset)
                            2'b00: way_1_cache[block_offset][set][15:0] <= data_in[15:0];
                            2'b10: way_1_cache[block_offset][set][31:16] <= data_in[15:0];
                            default: begin end // misaligned store!
                        endcase
                    end
                    3'b010: begin // SW
                        way_1_cache[block_offset][set] <= data_in;
                    end
                    default: begin
                        way_1_cache[block_offset][set] <= data_in;
                    end
                endcase
            end
        end
    end
end

endmodule
