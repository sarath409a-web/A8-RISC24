
`timescale 1ns / 1ps

module instruction_memory (
    input  wire [7:0] PC,
    output wire [23:0] instruction
);

    // 256 locations, each 24 bits wide
    reg [23:0] memory [0:255];

    integer i;

    // Initialize instruction memory
    initial begin

        // Fill unused locations with NOP
        // COND = 1110 (Always)
        // OPCODE = 101000 (NOP)
        // Payload = 0
        for (i = 0; i < 256; i = i + 1)
            memory[i] = 24'hEA0000;

        // Load program from hexadecimal file
        $readmemh("program.mem", memory);

    end

    // Combinational instruction read
    assign instruction = memory[PC];

endmodule
