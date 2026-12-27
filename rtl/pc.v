
`timescale 1ns / 1ps

module program_counter (
    input wire clk,
    input wire reset,

    // Program Counter control
    input wire [1:0] pc_sel,

    // Branch target address
    input wire [7:0] branch_addr,

    // Register-based PC loading
    input wire [7:0] reg_data,

    // Current Program Counter
    output reg [7:0] PC
);

    always @(posedge clk) begin

        if (reset)
            PC <= 8'h00;

        else begin
            case (pc_sel)

                // Hold current PC
                2'b00: begin
                    PC <= PC;
                end

                // Increment PC
                2'b01: begin
                    PC <= PC + 8'd1;
                end

                // Branch to target address
                2'b10: begin
                    PC <= branch_addr;
                end

                // Load PC from register
                2'b11: begin
                    PC <= reg_data;
                end

                default: begin
                    PC <= PC;
                end

            endcase
        end
    end

endmodule
