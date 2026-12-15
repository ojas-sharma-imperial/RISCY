/*
    RISCY - Tiny RISC-V SoC for TinyTapeout
    Copyright (c) 2027 Ojas Sharma
    SPDX-License-Identifier: Apache-2.0
*/

module rom #(
    parameter       ADDRESS_WIDTH = 8,
    parameter       CPU_ADDRESS_WIDTH = 8,
    parameter       HIGH_MEM = 8'hFF
)(
    input logic     [CPU_ADDRESS_WIDTH-1:0] address,
    output logic    [31:0]    data
);

logic [7:0] rom_array [2**ADDRESS_WIDTH-1:0];
logic [ADDRESS_WIDTH-1:0] rom_address;

initial $readmemh("../rtl/program.hex", rom_array);

always_comb begin
    rom_address = address[ADDRESS_WIDTH-1:0];
    data = 32'b0; // avoid latches!
    if (address[CPU_ADDRESS_WIDTH-1:ADDRESS_WIDTH] == HIGH_MEM) begin
        data = {rom_array[rom_address+3], rom_array[rom_address+2], rom_array[rom_address+1], rom_array[rom_address]};
    end
end

endmodule
