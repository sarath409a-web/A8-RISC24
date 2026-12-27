
`timescale 1ns / 1ps

module stack_pointer (
    input wire clk,
    input wire reset,
    input wire [1:0] sp_sel,
    input wire [7:0] reg_data,

    output reg [7:0] SP,
    output wire sp_fault
);

    // Valid stack pointer range
    wire sp_valid;
    wire load_valid;

    assign sp_valid =
        (SP >= 8'hC0) && (SP <= 8'hF0);

    assign load_valid =
        (reg_data >= 8'hC0) &&
        (reg_data <= 8'hF0);

    // Fault detection
    assign sp_fault =
        (!reset) &&
        (
            (!sp_valid) ||
            ((sp_sel == 2'b01) && (SP == 8'hF0)) ||
            ((sp_sel == 2'b10) && (SP == 8'hC0)) ||
            ((sp_sel == 2'b11) && !load_valid)
        );

    // Stack Pointer register
    always @(posedge clk) begin

        if (reset)
            SP <= 8'hF0;

        else begin
            case (sp_sel)

                // Hold
                2'b00: begin
                    SP <= SP;
                end

                // Increment (POP)
                2'b01: begin
                    if (sp_valid && SP < 8'hF0)
                        SP <= SP + 8'd1;
                end

                // Decrement (PUSH)
                2'b10: begin
                    if (sp_valid && SP > 8'hC0)
                        SP <= SP - 8'd1;
                end

                // Direct load (MSR SP, Rm)
                2'b11: begin
                    if (load_valid)
                        SP <= reg_data;
                end

                default: begin
                    SP <= SP;
                end

            endcase
        end
    end

endmodule
