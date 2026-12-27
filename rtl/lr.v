
`timescale 1ns / 1ps

module link_register (
    input wire clk,
    input wire reset,

    // Link Register write enable
    input wire lr_write,

    // Link Register source selection
    // 0 = PC (return address for BL)
    // 1 = reg_data (MSR LR / POP LR)
    input wire lr_sel,

    // Input data
    input wire [7:0] PC,
    input wire [7:0] reg_data,

    // Stored Link Register
    output reg [7:0] LR
);

    always @(posedge clk) begin

        if (reset)
            LR <= 8'h00;

        else if (lr_write) begin

            case (lr_sel)

                1'b0: LR <= PC;

                1'b1: LR <= reg_data;

            endcase

        end

    end

endmodule
