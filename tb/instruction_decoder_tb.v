
`timescale 1ns / 1ps

module instruction_decoder_tb;

    reg [23:0] IR;
    reg [23:0] ER;
    reg extension_valid;

    wire [3:0] cond;
    wire [5:0] opcode;

    wire [2:0] rd;
    wire [2:0] rn;
    wire [2:0] rm;

    wire [7:0] immediate_data;
    wire [2:0] shift_type;
    wire [2:0] length;
    wire S;

    wire [3:0] special_addr;
    wire [3:0] source4;
    wire [3:0] instr_class;

    wire needs_extension;
    wire illegal;
    wire decode_valid;

    integer tests;
    integer errors;
    integer i;
    integer j;

    // =====================================
    // DUT INSTANTIATION
    // =====================================

    instruction_decoder DUT (
        .IR(IR),
        .ER(ER),
        .extension_valid(extension_valid),

        .cond(cond),
        .opcode(opcode),

        .rd(rd),
        .rn(rn),
        .rm(rm),

        .immediate_data(immediate_data),
        .shift_type(shift_type),
        .length(length),
        .S(S),

        .special_addr(special_addr),
        .source4(source4),
        .instr_class(instr_class),

        .needs_extension(needs_extension),
        .illegal(illegal),
        .decode_valid(decode_valid)
    );

    // =====================================
    // INSTRUCTION ENCODING FUNCTION
    // =====================================

    function [23:0] encode;
        input [3:0] c;
        input [5:0] op;
        input [13:0] payload;
        begin
            encode = {c, op, payload};
        end
    endfunction

    // =====================================
    // VALID PAYLOAD GENERATOR
    // =====================================

    

function [13:0] valid_payload;

    input [5:0] op;

    reg [13:0] p;

    begin

        p = 14'h0000;

        case (op)

            // CMP, CMN, TST, TEQ
            // S = 1, Rd = 0
            6'h08, 6'h09,
            6'h0F, 6'h10:
                p = 14'h2000;

            // Standalone shift instructions
            6'h11: p = 14'h0000; // LSL
            6'h12: p = 14'h0010; // LSR
            6'h13: p = 14'h0020; // ASR
            6'h14: p = 14'h0030; // ROL
            6'h15: p = 14'h0040; // ROR
            6'h16: p = 14'h0050; // RRX

            // MRS: Read CPSR
            // Rd = R0, SRcode = A
            6'h2A:
                p = {3'd0, 4'hA, 7'b0000000};

            // MSR: Write CPSR
            // Rm = R0, SRcode = A
            6'h2B:
                p = {3'd0, 4'hA, 7'b0000000};

            default:
                p = 14'h0000;

        endcase

        valid_payload = p;

    end

endfunction


    // =====================================
    // SELF-CHECKING TASKS
    // =====================================

    task check1;
        input actual;
        input expected;
        input [255:0] name;
        begin
            tests = tests + 1;

            if (actual !== expected) begin
                errors = errors + 1;
                $display(
                    "FAIL: %0s Expected=%b Got=%b",
                    name, expected, actual
                );
            end
        end
    endtask

    task check3;
        input [2:0] actual;
        input [2:0] expected;
        input [255:0] name;
        begin
            tests = tests + 1;

            if (actual !== expected) begin
                errors = errors + 1;
                $display(
                    "FAIL: %0s Expected=%h Got=%h",
                    name, expected, actual
                );
            end
        end
    endtask

    task check4;
        input [3:0] actual;
        input [3:0] expected;
        input [255:0] name;
        begin
            tests = tests + 1;

            if (actual !== expected) begin
                errors = errors + 1;
                $display(
                    "FAIL: %0s Expected=%h Got=%h",
                    name, expected, actual
                );
            end
        end
    endtask

    task check6;
        input [5:0] actual;
        input [5:0] expected;
        input [255:0] name;
        begin
            tests = tests + 1;

            if (actual !== expected) begin
                errors = errors + 1;
                $display(
                    "FAIL: %0s Expected=%h Got=%h",
                    name, expected, actual
                );
            end
        end
    endtask

    task check8;
        input [7:0] actual;
        input [7:0] expected;
        input [255:0] name;
        begin
            tests = tests + 1;

            if (actual !== expected) begin
                errors = errors + 1;
                $display(
                    "FAIL: %0s Expected=%h Got=%h",
                    name, expected, actual
                );
            end
        end
    endtask

    // =====================================
    // APPLY INSTRUCTION
    // =====================================

    task apply_instruction;
        input [23:0] instruction;
        input [23:0] extension_word;
        input ext_ready;
        begin
            IR = instruction;
            ER = extension_word;
            extension_valid = ext_ready;
            #2;
        end
    endtask

    // =====================================
    // MAIN TEST SEQUENCE
    // =====================================

    initial begin

        IR = 24'h000000;
        ER = 24'h000000;
        extension_valid = 0;

        tests = 0;
        errors = 0;

        // ---------------------------------
        // TEST 1: ALL 50 VALID OPCODES
        // ---------------------------------

        for (i = 0; i < 50; i = i + 1) begin

            apply_instruction(
                encode(
                    4'hE,
                    i[5:0],
                    valid_payload(i[5:0])
                ),
                24'h000000,
                1'b1
            );
            if (illegal !== 1'b0 || decode_valid !== 1'b1) begin
    $display("================================");
    $display("FAILED OPCODE = %02h", opcode);
    $display("IR            = %06h", IR);
    $display("PAYLOAD       = %04h", IR[13:0]);
    $display("CLASS         = %h", instr_class);
    $display("S             = %b", S);
    $display("SHIFT TYPE    = %b", shift_type);
    $display("LENGTH        = %d", length);
    $display("ILLEGAL       = %b", illegal);
    $display("DECODE VALID  = %b", decode_valid);
    $display("================================");
end

            check1(illegal, 1'b0,
                   "Valid opcode legal");

            check1(decode_valid, 1'b1,
                   "Valid opcode decoded");

            check6(opcode, i[5:0],
                   "Opcode extraction");

            if (i >= 44 && i <= 47)
                check1(needs_extension, 1'b1,
                       "X-format extension");
            else
                check1(needs_extension, 1'b0,
                       "Single-word instruction");

        end

        // ---------------------------------
        // TEST 2: RESERVED OPCODES
        // ---------------------------------

        for (i = 50; i < 64; i = i + 1) begin

            apply_instruction(
                encode(4'hE, i[5:0], 14'h0000),
                24'h000000,
                1'b1
            );

            check1(illegal, 1'b1,
                   "Reserved opcode rejected");

            check1(decode_valid, 1'b0,
                   "Reserved opcode invalid");

        end

        // ---------------------------------
        // TEST 3: CONDITION CODES
        // ---------------------------------

        for (i = 0; i < 15; i = i + 1) begin

            apply_instruction(
                encode(i[3:0], 6'h28, 14'h0000),
                0, 0
            );

            check4(cond, i[3:0],
                   "Condition extraction");

            check1(illegal, 1'b0,
                   "Valid condition code");

        end

        apply_instruction(
            encode(4'hF, 6'h28, 14'h0000),
            0, 0
        );

        check1(illegal, 1'b1,
               "Reserved condition F");

        // ---------------------------------
        // TEST 4: MOVI
        // ---------------------------------

        apply_instruction(24'hE6000A, 0, 0);

        check1(decode_valid, 1'b1,
               "MOVI R0 valid");

        check3(rd, 3'd0, "MOVI R0 destination");
        check8(immediate_data, 8'h0A,
               "MOVI immediate 10");

        apply_instruction(24'hE60105, 0, 0);

        check3(rd, 3'd1, "MOVI R1 destination");
        check8(immediate_data, 8'h05,
               "MOVI immediate 5");

        // ---------------------------------
        // TEST 5: REGISTER ALU
        // ---------------------------------

        apply_instruction(24'hE000A0, 0, 0);

        check4(instr_class, 4'd0, "ADD class");
        check3(rd, 3'd0, "ADD Rd");
        check3(rn, 3'd1, "ADD Rn");
        check3(rm, 3'd2, "ADD Rm");
        check1(S, 1'b0, "ADD S flag");

        // Register ALU with S set
        apply_instruction(
            encode(
                4'hE,
                6'h00,
                {1'b1, 3'd3, 3'd4, 3'd5, 4'b0000}
            ),
            0, 0
        );

        check3(rd, 3'd3, "ADDS Rd");
        check3(rn, 3'd4, "ADDS Rn");
        check3(rm, 3'd5, "ADDS Rm");
        check1(S, 1'b1, "ADDS S flag");

        // ---------------------------------
        // TEST 6: UNARY INSTRUCTIONS
        // ---------------------------------

        apply_instruction(
            encode(
                4'hE,
                6'h05,
                {1'b1, 3'd2, 3'd6, 7'b0000000}
            ),
            0, 0
        );

        check4(instr_class, 4'd1, "NEG class");
        check3(rd, 3'd2, "NEG Rd");
        check3(rm, 3'd6, "NEG Rm");
        check1(S, 1'b1, "NEG S");

        // ---------------------------------
        // TEST 7: IMMEDIATE ALU
        // ---------------------------------

        apply_instruction(
            encode(
                4'hE,
                6'h19,
                {1'b1, 3'd2, 3'd1, 7'd25}
            ),
            0, 0
        );

        check4(instr_class, 4'd2, "ADDI class");
        check3(rd, 3'd2, "ADDI Rd");
        check3(rn, 3'd1, "ADDI Rn");
        check8(immediate_data, 8'd25,
               "ADDI immediate");
        check1(S, 1'b1, "ADDI S");

        // ---------------------------------
        // TEST 8: STANDALONE SHIFTS
        // ---------------------------------

        for (i = 0; i < 6; i = i + 1) begin

            apply_instruction(
                encode(
                    4'hE,
                    6'h11 + i,
                    {1'b1, 3'd2, 3'd3,
                     i[2:0], 3'b000, 1'b0}
                ),
                0, 0
            );

            check1(illegal, 1'b0,
                   "Shift encoding valid");

            check3(shift_type, i[2:0],
                   "Shift type");

            check3(length, 3'b000,
                   "Zero shift length");

        end

        // LSL by 3
        apply_instruction(
            encode(
                4'hE,
                6'h11,
                {1'b1, 3'd1, 3'd2,
                 3'b000, 3'd3, 1'b0}
            ),
            0, 0
        );

        check3(length, 3'd3, "LSL length 3");

        // ---------------------------------
        // TEST 9: RRX LENGTH RESTRICTION
        // ---------------------------------

        apply_instruction(
            encode(
                4'hE,
                6'h16,
                {1'b0, 3'd0, 3'd1,
                 3'b101, 3'd1, 1'b0}
            ),
            0, 0
        );

        check1(illegal, 1'b1,
               "RRX nonzero length rejected");

        // ---------------------------------
        // TEST 10: CMP/CMN/TST/TEQ
        // ---------------------------------

        for (i = 0; i < 4; i = i + 1) begin

            case (i)
                0: j = 8;
                1: j = 9;
                2: j = 15;
                3: j = 16;
            endcase

            // Missing S
            apply_instruction(
                encode(4'hE, j[5:0], 14'h0000),
                0, 0
            );

            check1(illegal, 1'b1,
                   "Compare requires S");

            // Valid S, Rd=0
            apply_instruction(
                encode(4'hE, j[5:0], 14'h2000),
                0, 0
            );

            check1(illegal, 1'b0,
                   "Compare valid");

            // Invalid Rd
            apply_instruction(
                encode(4'hE, j[5:0], 14'h2400),
                0, 0
            );

            check1(illegal, 1'b1,
                   "Compare Rd must zero");

        end

        // ---------------------------------
        // TEST 11: MEMORY FORMAT M
        // ---------------------------------

        apply_instruction(
            encode(
                4'hE,
                6'h1E,
                {3'd3, 3'd1, 8'hFE}
            ),
            0, 0
        );

        check4(instr_class, 4'd5, "LDR class");
        check3(rd, 3'd3, "LDR Rd");
        check3(rn, 3'd1, "LDR Rn");
        check8(immediate_data, 8'hFE,
               "Signed offset bits");

        // ---------------------------------
        // TEST 12: DIRECT MEMORY
        // ---------------------------------

        apply_instruction(
            encode(
                4'hE,
                6'h20,
                {3'd4, 3'b000, 8'hA0}
            ),
            0, 0
        );

        check4(instr_class, 4'd6, "LDRI class");
        check3(rd, 3'd4, "LDRI Rd");
        check8(immediate_data, 8'hA0,
               "LDRI address");

        // ---------------------------------
        // TEST 13: BRANCH
        // ---------------------------------

        apply_instruction(
            encode(
                4'hE,
                6'h22,
                {8'h40, 6'b000000}
            ),
            0, 0
        );

        check4(instr_class, 4'd7, "B class");
        check8(immediate_data, 8'h40,
               "Branch target");

        // ---------------------------------
        // TEST 14: BX
        // ---------------------------------

        apply_instruction(
            encode(
                4'hE,
                6'h24,
                {4'h3, 10'b0}
            ),
            0, 0
        );

        check4(instr_class, 4'd8, "BX class");
        check4(source4, 4'h3, "BX R3");
        check3(rm, 3'd3, "BX register");

        // BX LR
        apply_instruction(
            encode(
                4'hE,
                6'h24,
                {4'h9, 10'b0}
            ),
            0, 0
        );

        check1(illegal, 1'b0, "BX LR valid");

        // Invalid BX PC
        apply_instruction(
            encode(
                4'hE,
                6'h24,
                {4'h8, 10'b0}
            ),
            0, 0
        );

        check1(illegal, 1'b1, "BX PC illegal");

        // ---------------------------------
        // TEST 15: CBZ / CBNZ
        // ---------------------------------

        apply_instruction(
            encode(
                4'hE,
                6'h26,
                {3'd5, 8'h70, 3'b000}
            ),
            0, 0
        );

        check4(instr_class, 4'd9, "CBZ class");
        check3(rn, 3'd5, "CBZ Rn");
        check8(immediate_data, 8'h70,
               "CBZ target");

        // ---------------------------------
        // TEST 16: SYSTEM INSTRUCTIONS
        // ---------------------------------

        apply_instruction(24'hEA0000, 0, 0);
        check4(instr_class, 4'd10, "NOP class");

        apply_instruction(24'hEA4000, 0, 0);
        check1(illegal, 1'b0, "HALT valid");

        // Invalid NOP reserved bit
        apply_instruction(
            encode(4'hE, 6'h28, 14'h0001),
            0, 0
        );

        check1(illegal, 1'b1,
               "NOP reserved bit");

        // ---------------------------------
        // TEST 17: SPECIAL REGISTERS
        // ---------------------------------

        for (i = 8; i <= 11; i = i + 1) begin

            apply_instruction(
                encode(
                    4'hE,
                    6'h2A,
                    {3'd2, i[3:0], 7'b0}
                ),
                0, 0
            );

            check1(illegal, 1'b0, "MRS legal");
            check4(special_addr, i[3:0],
                   "MRS special code");

            apply_instruction(
                encode(
                    4'hE,
                    6'h2B,
                    {3'd3, i[3:0], 7'b0}
                ),
                0, 0
            );

            check1(illegal, 1'b0, "MSR legal");
            check4(special_addr, i[3:0],
                   "MSR special code");

        end

        // Invalid special register
        apply_instruction(
            encode(
                4'hE,
                6'h2A,
                {3'd2, 4'hC, 7'b0}
            ),
            0, 0
        );

        check1(illegal, 1'b1,
               "Invalid special register");

        // ---------------------------------
        // TEST 18: X FORMAT
        // ---------------------------------

        apply_instruction(
            24'hEB00A0,
            24'h000008,
            1'b0
        );

        check1(needs_extension, 1'b1,
               "ADDX needs extension");

        check1(decode_valid, 1'b0,
               "ADDX waits for extension");

        check1(illegal, 1'b0,
               "ADDX pending not illegal");

        extension_valid = 1;
        #2;

        check1(decode_valid, 1'b1,
               "ADDX extension valid");

        check3(shift_type, 3'd0,
               "ADDX LSL");

        check3(length, 3'd2,
               "ADDX shift by 2");

        check3(rn, 3'd1, "ADDX Rn");
        check3(rm, 3'd2, "ADDX Rm");

        // ---------------------------------
        // TEST 19: INVALID EXTENSION
        // ---------------------------------

        ER = 24'h010008;
        #2;
        check1(illegal, 1'b1,
               "Extension high bits invalid");

        ER = 24'h00000B;
        #2;
        check1(illegal, 1'b1,
               "Extension low bits invalid");

        ER = 24'h0000C0;
        #2;
        check1(illegal, 1'b1,
               "Extension ST=110 invalid");

        ER = 24'h0000E0;
        #2;
        check1(illegal, 1'b1,
               "Extension ST=111 invalid");

        ER = 24'h0000A4;
        #2;
        check1(illegal, 1'b1,
               "RRX nonzero length");

        ER = 24'h0000A0;
        #2;
        check1(illegal, 1'b0,
               "Valid RRX extension");

        // ---------------------------------
        // TEST 20: STACK OPERATIONS
        // ---------------------------------

        apply_instruction(24'hEC2400, 0, 0);

        check4(instr_class, 4'd14,
               "PUSH class");

        check4(source4, 4'h9,
               "PUSH LR");

        check1(illegal, 1'b0,
               "PUSH LR valid");

        apply_instruction(24'hEC6400, 0, 0);

        check4(source4, 4'h9,
               "POP LR");

        check1(illegal, 1'b0,
               "POP LR valid");

        // All R0-R7 stack operands
        for (i = 0; i < 8; i = i + 1) begin

            apply_instruction(
                encode(
                    4'hE,
                    6'h30,
                    {i[3:0], 10'b0}
                ),
                0, 0
            );

            check1(illegal, 1'b0,
                   "PUSH register valid");

            check3(rm, i[2:0],
                   "PUSH source");

            apply_instruction(
                encode(
                    4'hE,
                    6'h31,
                    {i[3:0], 10'b0}
                ),
                0, 0
            );

            check1(illegal, 1'b0,
                   "POP register valid");

            check3(rd, i[2:0],
                   "POP destination");

        end

        // Invalid stack operands
        for (i = 8; i < 16; i = i + 1) begin

            if (i != 9) begin

                apply_instruction(
                    encode(
                        4'hE,
                        6'h30,
                        {i[3:0], 10'b0}
                    ),
                    0, 0
                );

                check1(illegal, 1'b1,
                       "Invalid PUSH operand");

                apply_instruction(
                    encode(
                        4'hE,
                        6'h31,
                        {i[3:0], 10'b0}
                    ),
                    0, 0
                );

                check1(illegal, 1'b1,
                       "Invalid POP operand");

            end
        end

        // ---------------------------------
        // TEST 21: RESERVED FIELD CHECKS
        // ---------------------------------

        apply_instruction(
            encode(4'hE, 6'h00, 14'h0001),
            0, 0
        );
        check1(illegal, 1'b1,
               "R reserved field");

        apply_instruction(
            encode(4'hE, 6'h05, 14'h0001),
            0, 0
        );
        check1(illegal, 1'b1,
               "U reserved field");

        apply_instruction(
            encode(4'hE, 6'h18, 14'h0800),
            0, 0
        );
        check1(illegal, 1'b1,
               "MOVI reserved field");

        apply_instruction(
            encode(4'hE, 6'h20, 14'h0100),
            0, 0
        );
        check1(illegal, 1'b1,
               "D reserved field");

        apply_instruction(
            encode(4'hE, 6'h22, 14'h0001),
            0, 0
        );
        check1(illegal, 1'b1,
               "B reserved field");

        apply_instruction(
            encode(4'hE, 6'h24, 14'h0001),
            0, 0
        );
        check1(illegal, 1'b1,
               "BX reserved field");

        apply_instruction(
            encode(4'hE, 6'h26, 14'h0001),
            0, 0
        );
        check1(illegal, 1'b1,
               "CZ reserved field");

        apply_instruction(
            encode(4'hE, 6'h2A, 14'h0001),
            0, 0
        );
        check1(illegal, 1'b1,
               "MRS reserved field");

        apply_instruction(
            encode(4'hE, 6'h2B, 14'h0001),
            0, 0
        );
        check1(illegal, 1'b1,
               "MSR reserved field");

        apply_instruction(
            encode(4'hE, 6'h30, 14'h0001),
            0, 0
        );
        check1(illegal, 1'b1,
               "PUSH reserved field");

        // ---------------------------------
        // TEST 22: X FORMAT WITHOUT ER
        // ---------------------------------

        for (i = 44; i <= 47; i = i + 1) begin

            apply_instruction(
                encode(
                    4'hE,
                    i[5:0],
                    14'h0000
                ),
                24'h000000,
                1'b0
            );

            check1(needs_extension, 1'b1,
                   "X requires ER");

            check1(decode_valid, 1'b0,
                   "X pending");

            check1(illegal, 1'b0,
                   "X pending legal");

        end

        // ---------------------------------
        // TEST 23: EXTENSION READY
        // ---------------------------------

        extension_valid = 1;
        #2;

        check1(decode_valid, 1'b1,
               "X valid after ER");

        // ---------------------------------
        // FINAL SUMMARY
        // ---------------------------------

        $display("================================");
        $display("A8-RISC24 V1.2 DECODER TEST");
        $display("================================");
        $display("Total Tests  = %0d", tests);
        $display("Total Errors = %0d", errors);

        if (errors == 0)
            $display("ALL DECODER TESTS PASSED!");
        else
            $display("DECODER TESTS FAILED!");

        $display("================================");

        $finish;

    end

endmodule
