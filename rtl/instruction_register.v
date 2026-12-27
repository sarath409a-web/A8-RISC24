
`timescale 1ns / 1ps

module instruction_register (
    input wire clk,
    input wire reset,
    input wire ir_write,

    input wire [23:0] instruction,

    output reg [23:0] IR
);

    always @(posedge clk) begin

        if (reset)
            IR <= 24'b0;

        else if (ir_write)
            IR <= instruction;

    end

endmodule
