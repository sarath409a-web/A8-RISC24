
`timescale 1ns / 1ps

module instruction_decoder (
    input  wire [23:0] IR,
    input  wire [23:0] ER,
    input  wire        extension_valid,

    output wire [3:0] cond,
    output wire [5:0] opcode,

    output reg  [2:0] rd,
    output reg  [2:0] rn,
    output reg  [2:0] rm,

    output reg  [7:0] immediate_data,
    output reg  [2:0] shift_type,
    output reg  [2:0] length,
    output reg        S,

    output reg  [3:0] special_addr,
    output reg  [3:0] source4,
    output reg  [3:0] instr_class,

    output wire       needs_extension,
    output reg        illegal,
    output wire       decode_valid
);

    // Instruction classes
    localparam CLS_R     = 4'd0;
    localparam CLS_U     = 4'd1;
    localparam CLS_I     = 4'd2;
    localparam CLS_K     = 4'd3;
    localparam CLS_SH    = 4'd4;
    localparam CLS_M     = 4'd5;
    localparam CLS_D     = 4'd6;
    localparam CLS_B     = 4'd7;
    localparam CLS_BR    = 4'd8;
    localparam CLS_CZ    = 4'd9;
    localparam CLS_SYS   = 4'd10;
    localparam CLS_SR    = 4'd11;
    localparam CLS_SW    = 4'd12;
    localparam CLS_X     = 4'd13;
    localparam CLS_STACK = 4'd14;
    localparam CLS_BAD   = 4'd15;

    assign cond   = IR[23:20];
    assign opcode = IR[19:14];

    assign needs_extension =
        (opcode >= 6'h2C) &&
        (opcode <= 6'h2F);

    assign decode_valid =
        !illegal &&
        (!needs_extension || extension_valid);

    always @(*) begin

        // Safe defaults
        rd = 3'b000;
        rn = 3'b000;
        rm = 3'b000;

        immediate_data = 8'h00;
        shift_type = 3'b000;
        length = 3'b000;
        S = 1'b0;

        special_addr = 4'h0;
        source4 = 4'h0;
        instr_class = CLS_BAD;
        illegal = 1'b0;

        // COND = F is reserved
        if (cond == 4'hF)
            illegal = 1'b1;

        case (opcode)

            // Register arithmetic / logic
            6'h00, 6'h01, 6'h02, 6'h03,
            6'h04, 6'h08, 6'h09, 6'h0A,
            6'h0B, 6'h0C, 6'h0D, 6'h0F,
            6'h10: begin

                instr_class = CLS_R;
                S  = IR[13];
                rd = IR[12:10];
                rn = IR[9:7];
                rm = IR[6:4];

                if (IR[3:0] != 4'b0000)
                    illegal = 1'b1;

                // Compare/test: S=1, Rd=0
                if (opcode == 6'h08 ||
                    opcode == 6'h09 ||
                    opcode == 6'h0F ||
                    opcode == 6'h10) begin

                    if (!S || rd != 3'b000)
                        illegal = 1'b1;
                end
            end

            // Unary instructions
            6'h05, 6'h06, 6'h07,
            6'h0E, 6'h17: begin

                instr_class = CLS_U;
                S  = IR[13];
                rd = IR[12:10];
                rm = IR[9:7];

                if (IR[6:0] != 7'b0000000)
                    illegal = 1'b1;
            end

            // Standalone shifts
            6'h11, 6'h12, 6'h13,
            6'h14, 6'h15, 6'h16: begin

                instr_class = CLS_SH;
                S = IR[13];
                rd = IR[12:10];
                rm = IR[9:7];
                shift_type = IR[6:4];
                length = IR[3:1];

                if (IR[0] != 1'b0)
                    illegal = 1'b1;

                // Opcode determines shift type
                if (shift_type != (opcode - 6'h11))
                    illegal = 1'b1;

                // RRX must have length zero
                if (opcode == 6'h16 &&
                    length != 3'b000)
                    illegal = 1'b1;
            end

            // MOVI
            6'h18: begin

                instr_class = CLS_K;
                rd = IR[10:8];
                immediate_data = IR[7:0];

                if (IR[13:11] != 3'b000)
                    illegal = 1'b1;
            end

            // Immediate arithmetic / logic
            6'h19, 6'h1A, 6'h1B,
            6'h1C, 6'h1D: begin

                instr_class = CLS_I;
                S = IR[13];
                rd = IR[12:10];
                rn = IR[9:7];

                // imm7 is zero-extended
                immediate_data = {1'b0, IR[6:0]};
            end

            // Base + signed offset memory
            6'h1E, 6'h1F: begin

                instr_class = CLS_M;
                rd = IR[13:11];
                rn = IR[10:8];

                // Offset is an 8-bit signed value
                immediate_data = IR[7:0];
            end

            // Direct-address memory
            6'h20, 6'h21: begin

                instr_class = CLS_D;
                rd = IR[13:11];
                immediate_data = IR[7:0];

                if (IR[10:8] != 3'b000)
                    illegal = 1'b1;
            end

            // B and BL
            6'h22, 6'h23: begin

                instr_class = CLS_B;
                immediate_data = IR[13:6];

                if (IR[5:0] != 6'b000000)
                    illegal = 1'b1;
            end

            // BX
            6'h24: begin

                instr_class = CLS_BR;
                source4 = IR[13:10];

                if (IR[9:0] != 10'b0)
                    illegal = 1'b1;

                // R0-R7 or LR
                if (!(source4 <= 4'h7 ||
                      source4 == 4'h9))
                    illegal = 1'b1;

                if (source4 <= 4'h7)
                    rm = source4[2:0];
            end

            // RET, NOP, HALT
            6'h25, 6'h28, 6'h29: begin

                instr_class = CLS_SYS;

                if (IR[13:0] != 14'b0)
                    illegal = 1'b1;
            end

            // CBZ / CBNZ
            6'h26, 6'h27: begin

                instr_class = CLS_CZ;
                rn = IR[13:11];
                immediate_data = IR[10:3];

                if (IR[2:0] != 3'b000)
                    illegal = 1'b1;
            end

            // MRS
            6'h2A: begin

                instr_class = CLS_SR;
                rd = IR[13:11];
                special_addr = IR[10:7];

                if (IR[6:0] != 7'b0)
                    illegal = 1'b1;

                if (special_addr < 4'h8 ||
                    special_addr > 4'hB)
                    illegal = 1'b1;
            end

            // MSR
            6'h2B: begin

                instr_class = CLS_SW;
                rm = IR[13:11];
                special_addr = IR[10:7];

                if (IR[6:0] != 7'b0)
                    illegal = 1'b1;

                if (special_addr < 4'h8 ||
                    special_addr > 4'hB)
                    illegal = 1'b1;
            end

            // Extended shifted ALU
            6'h2C, 6'h2D,
            6'h2E, 6'h2F: begin

                instr_class = CLS_X;
                S = IR[13];
                rd = IR[12:10];
                rn = IR[9:7];
                rm = IR[6:4];

                if (IR[3:0] != 4'b0000)
                    illegal = 1'b1;

                // Only validate ER once captured
                if (extension_valid) begin

                    shift_type = ER[7:5];
                    length = ER[4:2];

                    if (ER[23:8] != 16'h0000 ||
                        ER[1:0] != 2'b00)
                        illegal = 1'b1;

                    if (shift_type > 3'b101)
                        illegal = 1'b1;

                    if (shift_type == 3'b101 &&
                        length != 3'b000)
                        illegal = 1'b1;
                end
            end

            // PUSH / POP
            6'h30, 6'h31: begin

                instr_class = CLS_STACK;
                source4 = IR[13:10];

                if (IR[9:0] != 10'b0)
                    illegal = 1'b1;

                // R0-R7 and LR only
                if (!(source4 <= 4'h7 ||
                      source4 == 4'h9))
                    illegal = 1'b1;

                if (source4 <= 4'h7) begin
                    rm = source4[2:0];
                    rd = source4[2:0];
                end
            end

            // Reserved primary opcodes
            default: begin
                instr_class = CLS_BAD;
                illegal = 1'b1;
            end

        endcase
    end

endmodule
