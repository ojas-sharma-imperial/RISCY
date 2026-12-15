/*
    RISCY - Tiny RISC-V SoC for TinyTapeout
    Copyright (c) 2027 Ojas Sharma
    SPDX-License-Identifier: Apache-2.0
*/

module multiply (
    input logic [31:0]      mult_op1,
    input logic [31:0]      mult_op2,
    input logic [2:0]       funct3,
    output logic [31:0]     mult_out
);

logic [63:0] multiply_result;
logic [31:0] divide_result;

always_comb begin
    multiply_result = 64'b0;
    divide_result = 32'b0;
    mult_out = 32'b0;

    case (funct3)
        3'h0: begin // MUL (note that signedness doesn't matter as sign bit only carries forward to more significant bits)
            multiply_result = ((mult_op1) * (mult_op2));
            mult_out = multiply_result[31:0];
        end
        3'h1: begin // MULH
            multiply_result = ($signed(mult_op1) * $signed(mult_op2));
            mult_out = multiply_result[63:32];
        end
        3'h2: begin // MULHSU
            multiply_result = $signed({{32{mult_op1[31]}}, mult_op1}) * $signed({32'b0, mult_op2});
            mult_out = multiply_result[63:32];
        end
        3'h3: begin // MULHU
            multiply_result = ($unsigned(mult_op1) * $unsigned(mult_op2));
            mult_out = multiply_result[63:32];
        end
        3'h4: begin // DIV
            if (mult_op2 == 32'b0) begin
                mult_out = 32'hFFFF_FFFF; // predefined edge case - div by zero
            end else if ((mult_op1 == 32'h8000_0000) && (mult_op2 == 32'hFFFF_FFFF)) begin
                mult_out = 32'h8000_0000; // predefined edge case - signed overflow
            end else begin
                divide_result = ($signed(mult_op1) / $signed(mult_op2));
                mult_out = divide_result;
            end
        end
        3'h5: begin // DIVU
            if (mult_op2 == 32'b0) begin
                mult_out = 32'hFFFF_FFFF; // predefined edge case - div by zero
            end else begin
                divide_result = ($unsigned(mult_op1) / $unsigned(mult_op2));
                mult_out = divide_result;
            end
        end
        3'h6: begin // REM
            if (mult_op2 == 32'b0) begin
                mult_out = mult_op1; // predefined edge case - rem of div by zero
            end else if ((mult_op1 == 32'h8000_0000) && (mult_op2 == 32'hFFFF_FFFF)) begin
                mult_out = 32'h0; // predefined edge case - signed overflow
            end else begin
                divide_result = ($signed(mult_op1) % $signed(mult_op2));
                mult_out = divide_result;
            end
        end
        3'h7: begin // REMU
            if (mult_op2 == 32'b0) begin
                mult_out = mult_op1; // predefined edge case - rem of div by zero
            end else begin
                divide_result = ($unsigned(mult_op1) % $unsigned(mult_op2));
                mult_out = divide_result;
            end
        end
        default: mult_out = 32'b0;
    endcase
end

endmodule