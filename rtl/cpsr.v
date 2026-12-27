
`timescale 1ns / 1ps

module cpsr (
    input  clk,
    input  reset,

    // Independent flag write enables
    input         write_NZ,
    input         write_C,
    input         write_V,

    // Inputs from ALU
    input         negative,
    input         zero,
    input         carry,
    input         overflow,

    // Carry from barrel shifter
    input         carry_out,

    // Carry source selection
    input         carry_sel,

    // Direct CPSR write (MSR instruction)
    input         cpsr_load,
    input   [3:0] cpsr_load_data,

    // Stored CPSR flags
    output reg       N,
    output reg       Z,
    output reg       C,
    output reg       V,

    // Combined CPSR output
    output wire [3:0] cpsr_out
);

    wire selected_carry;

    // Carry source selection
    // carry_sel = 0 : ALU carry
    // carry_sel = 1 : Barrel shifter carry
    assign selected_carry =
        carry_sel ? carry_out : carry;

    // CPSR sequential logic
    always @(posedge clk) begin

        if (reset) begin
            N <= 1'b0;
            Z <= 1'b0;
            C <= 1'b0;
            V <= 1'b0;
        end

        // Direct CPSR write has higher priority
        else if (cpsr_load) begin
            N <= cpsr_load_data[3];
            Z <= cpsr_load_data[2];
            C <= cpsr_load_data[1];
            V <= cpsr_load_data[0];
        end

        else begin

            // Update Negative and Zero
            if (write_NZ) begin
                N <= negative;
                Z <= zero;
            end

            // Update Carry
            if (write_C)
                C <= selected_carry;

            // Update Overflow
            if (write_V)
                V <= overflow;

        end

    end

    assign cpsr_out = {N, Z, C, V};

endmodule
