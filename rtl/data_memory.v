
`timescale 1ns / 1ps

module data_memory (
    input  wire       clk,
    input  wire       reset,

    // Memory controls
    input  wire       mem_read,
    input  wire       mem_write,

    // Address and data
    input  wire [7:0] address,
    input  wire [7:0] write_data,
    output reg  [7:0] read_data,

    // Memory-mapped I/O
    input  wire [7:0] io_input,
    output reg  [7:0] io_output,

    // Address decoding
    output wire       ram_select,
    output wire       stack_select,
    output wire       io_select,
    output wire       invalid_io,

    // Invalid transaction indication
    output wire       invalid_access
);

    // 240 bytes of RAM: 00 to EF
    reg [7:0] memory [0:239];

    integer i;

    // ---------------------------------
    // Address Decoding
    // ---------------------------------

    assign ram_select =
        (address <= 8'hEF);

    assign stack_select =
        (address >= 8'hC0) &&
        (address <= 8'hEF);

    assign io_select =
        (address >= 8'hF0);

    // F0 = Read/write output register
    // F1 = Read-only input register
    // F2-FF = Reserved
    assign invalid_io =
        io_select &&
        (address != 8'hF0) &&
        (address != 8'hF1);

    // Invalid memory transactions
assign invalid_access =
    (mem_read && mem_write) ||
    ((mem_read || mem_write) &&
        (invalid_io ||
         (mem_write && address == 8'hF1)));
    // ---------------------------------
    // RAM Initialization
    // ---------------------------------

    initial begin
        for (i = 0; i < 240; i = i + 1)
            memory[i] = 8'h00;
    end

    // ---------------------------------
    // Synchronous Write
    // ---------------------------------

    always @(posedge clk) begin

        if (reset) begin
            io_output <= 8'h00;
        end

        else if (mem_write && !invalid_access) begin

            if (ram_select)
                memory[address] <= write_data;

            else if (address == 8'hF0)
                io_output <= write_data;

        end
    end

    // ---------------------------------
    // Combinational Read
    // ---------------------------------

    always @(*) begin

        read_data = 8'h00;

        if (mem_read && !invalid_access) begin

            if (ram_select)
                read_data = memory[address];

            else begin
                case (address)

                    8'hF0:
                        read_data = io_output;

                    8'hF1:
                        read_data = io_input;

                    default:
                        read_data = 8'h00;

                endcase
            end
        end
    end

endmodule
