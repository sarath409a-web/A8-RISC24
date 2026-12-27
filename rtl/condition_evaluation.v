
`timescale 1ns / 1ps

module condition_unit (
    input wire [3:0] cond,

    // CPSR flags
    input wire N,
    input wire Z,
    input wire C,
    input wire V,

    // Condition evaluation outputs
    output reg condition_pass,
    output reg invalid_condition
);

    always @(*) begin

        // Default outputs
        condition_pass = 1'b0;
        invalid_condition = 1'b0;

        case (cond)

            // EQ: Equal
            // Execute if Z = 1
            4'h0:
                condition_pass = Z;

            // NE: Not Equal
            // Execute if Z = 0
            4'h1:
                condition_pass = ~Z;

            // CS/HS: Carry Set
            4'h2:
                condition_pass = C;

            // CC/LO: Carry Clear
            4'h3:
                condition_pass = ~C;

            // MI: Minus / Negative
            4'h4:
                condition_pass = N;

            // PL: Plus / Positive
            4'h5:
                condition_pass = ~N;

            // VS: Overflow Set
            4'h6:
                condition_pass = V;

            // VC: Overflow Clear
            4'h7:
                condition_pass = ~V;

            // HI: Unsigned Higher
            4'h8:
                condition_pass = C & ~Z;

            // LS: Unsigned Lower or Same
            4'h9:
                condition_pass = ~C | Z;

            // GE: Signed Greater or Equal
            4'hA:
                condition_pass = ~(N ^ V);

            // LT: Signed Less Than
            4'hB:
                condition_pass = N ^ V;

            // GT: Signed Greater Than
            4'hC:
                condition_pass = ~Z & ~(N ^ V);

            // LE: Signed Less or Equal
            4'hD:
                condition_pass = Z | (N ^ V);

            // AL: Always
            4'hE:
                condition_pass = 1'b1;

            // Reserved / Illegal
            4'hF: begin
                condition_pass = 1'b0;
                invalid_condition = 1'b1;
            end

            default: begin
                condition_pass = 1'b0;
                invalid_condition = 1'b1;
            end

        endcase
    end

endmodule
