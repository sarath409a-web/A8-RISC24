
`timescale 1ns / 1ps

module extension_register (
    input wire clk,
    input wire reset,
    input wire er_write,

    input wire [23:0] instruction,

    output reg [23:0] ER
);

    always @(posedge clk) begin

        if (reset)
            ER <= 24'b0;

        else if (er_write)
            ER <= instruction;

    end

endmodule
