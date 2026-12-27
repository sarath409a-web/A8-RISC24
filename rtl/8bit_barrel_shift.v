
`timescale 1ns / 1ps

module barrel_shift_8bit (
    input   [7:0] B,
    input   [2:0] length,
    input   [2:0] shift_type,
    input        carry_in,

    output reg [7:0] B_sh,
    output reg       carry_out
);

    always@(*) begin

        B_sh = B;
        carry_out = carry_in;

        case (shift_type)

            // Logical Shift Left
            3'b000: begin
                B_sh = B << length;

                if (length != 3'd0)
                    carry_out = B[8-length];
            end

            // Logical Shift Right
            3'b001: begin
                B_sh = B >> length;

                if (length != 3'd0)
                    carry_out = B[length-1];
            end

            // Arithmetic Shift Right
            3'b010: begin
                B_sh = $signed(B) >>> length;

                if (length != 3'd0)
                    carry_out = B[length-1];
            end

            // Rotate Left
            3'b011: begin
                if (length != 3'd0) begin
                    B_sh = (B << length) |
                           (B >> (8-length));

                    carry_out = B[8-length];
                end
            end

            // Rotate Right
            3'b100: begin
                if (length != 3'd0) begin
                    B_sh = (B >> length) |
                           (B << (8-length));

                    carry_out = B[length-1];
                end
            end

            // Rotate Right Extended
            3'b101: begin
                B_sh = {carry_in, B[7:1]};
                carry_out = B[0];
            end

            // Reserved operations
            default: begin
                B_sh = B;
                carry_out = carry_in;
            end

        endcase

    end

endmodule
