/*
    RISCY - Tiny RISC-V SoC for TinyTapeout
    Copyright (c) 2027 Ojas Sharma
    SPDX-License-Identifier: Apache-2.0
*/

module ram #(
    parameter       ADDRESS_WIDTH = 17,
    parameter       CPU_ADDRESS_WIDTH = 32,
    parameter       HIGH_MEM = 15'h0001
)(
    input logic                         clk,
    input logic                         wen,
    input logic [2:0]                   store_funct3,
    input logic [CPU_ADDRESS_WIDTH-1:0] address,
    input logic [31:0]                  write_data,
    output logic [31:0]                 read_data,
    input logic                         page_wen,
    input logic [127:0]                 page_write_data,
    output logic [127:0]                page_read_data
);

logic [7:0] rom_array [2**ADDRESS_WIDTH-1:0];
logic [ADDRESS_WIDTH-1:0] rom_address;
logic ram_active;

initial $readmemh("data.hex", rom_array, 17'h10000, 17'h1ffff);

always_comb begin
    ram_active = 1'b0;
    rom_address = address[ADDRESS_WIDTH-1:0];
    read_data = 32'b0; // avoid latches!
    page_read_data = 128'b0;
    if (address[CPU_ADDRESS_WIDTH-1:ADDRESS_WIDTH] <= HIGH_MEM) begin
        ram_active = 1'b1;
        read_data = {rom_array[rom_address+3], rom_array[rom_address+2], rom_array[rom_address+1], rom_array[rom_address]};
        for (int i=0; i<16; i++) begin
            page_read_data[8*i +: 8] = rom_array[int'(rom_address)+i]; // for some reason verilator not like this line
        end
    end
end

always_ff @(posedge clk) begin
    if (wen && ram_active) begin
        case (store_funct3)
            3'b000: rom_array[rom_address] <= write_data[7:0];
            3'b001: begin
                rom_array[rom_address+1] <= write_data[15:8];
                rom_array[rom_address] <= write_data[7:0];
            end
            3'b010: begin
                rom_array[rom_address+3] <= write_data[31:24];
                rom_array[rom_address+2] <= write_data[23:16];
                rom_array[rom_address+1] <= write_data[15:8];
                rom_array[rom_address] <= write_data[7:0];
            end
            default: begin
            end
        endcase
    end

    if (page_wen && ram_active) begin
        for (int i=0; i<16; i++) begin
            rom_array[int'(rom_address)+i] <= page_write_data[8*i +: 8];
        end
    end
end

endmodule
