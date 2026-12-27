
`timescale 1ns / 1ps

module ALU_8bit (
    input   [7:0] A,
    input  [7:0] B,
    input   [3:0] sel,
    input  carry_in,

    output reg [7:0] res,
    output reg       carry,
    output wire        zero,
    output reg       overflow,
    output wire        negative
);

 reg [8:0] temp;
    reg [7:0] subtrahend;

    always@(*) begin

        // Default values
        res         = 8'b0;
        carry       = 1'b0;
        overflow    = 1'b0;
        temp        = 9'b0;
        subtrahend  = 8'b0;

        case (sel)

            // ADD: A + B
            4'b0000: begin
                temp = {1'b0, A} + {1'b0, B};

                res   = temp[7:0];
                carry = temp[8];

                overflow = (~(A[7] ^ B[7])) &
                            (A[7] ^ res[7]);
            end

            // ADC: A + B + Carry_in
            4'b0001: begin
                temp = {1'b0, A} +
                       {1'b0, B} +
                       {8'b0, carry_in};

                res   = temp[7:0];
                carry = temp[8];

                overflow = (~(A[7] ^ B[7])) &
                            (A[7] ^ res[7]);
            end

            // SUB: A - B
            4'b0010: begin
                temp = {1'b0, A} - {1'b0, B};

                res = temp[7:0];

                // ARM-style Carry: 1 = no borrow
                carry = ~temp[8];

                overflow = (A[7] ^ B[7]) &
                           (A[7] ^ res[7]);
            end

            // SBC: A - B - (1 - Carry_in)
            4'b0011: begin
                temp = {1'b0, A} +
                       {1'b0, ~B} +
                       {8'b0, carry_in};

                res   = temp[7:0];
                carry = temp[8];

                overflow = (A[7] ^ B[7]) &
                           (A[7] ^ res[7]);
            end

            // RSB: B - A
            4'b0100: begin
                temp = {1'b0, B} - {1'b0, A};

                res = temp[7:0];
                carry = ~temp[8];

                overflow = (B[7] ^ A[7]) &
                           (B[7] ^ res[7]);
            end

            // AND
            4'b0101: begin
                res = A & B;
            end

            // OR
            4'b0110: begin
                res = A | B;
            end

            // XOR
            4'b0111: begin
                res = A ^ B;
            end

            // BIC: Bit Clear
            4'b1000: begin
                res = A & (~B);
            end

            // PASS B
            4'b1001: begin
                res = B;
            end

            // NOT B
            4'b1010: begin
                res = ~B;
            end

            // NEG B: 0 - B
            4'b1011: begin
                temp = 9'd0 - {1'b0, B};

                res = temp[7:0];
                carry = ~temp[8];

                // NEG overflow when B = -128
                overflow = (B == 8'h80);
            end

            // INC B: B + 1
            4'b1100: begin
                temp = {1'b0, B} + 9'd1;

                res   = temp[7:0];
                carry = temp[8];

                overflow = (B == 8'h7F);
            end

            // DEC B: B - 1
            4'b1101: begin
                temp = {1'b0, B} - 9'd1;

                res = temp[7:0];
                carry = ~temp[8];

                overflow = (B == 8'h80);
            end

            // Reserved
            default: begin
                res      = 8'b0;
                carry    = 1'b0;
                overflow = 1'b0;
            end

        endcase

    end

    // Common result flags
    assign zero     = (res == 8'b0);
    assign negative = res[7];

endmodule
