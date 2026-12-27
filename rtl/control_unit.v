`timescale 1ns / 1ps
// A8-RISC24 v1.3 (binary-compatible with v1.2)
// Multicycle control; synchronous IR/ER/PC, combinational instruction/data reads.
// IMPORTANT: connect branch_addr to decoded immediate_data at CPU top.
module control_unit (
    input wire clk, reset,
    input wire [5:0] opcode,
    input wire [3:0] instr_class,
    input wire [2:0] rd, rn, rm,
    input wire [3:0] source4, special_addr,
    input wire [7:0] immediate_data,
    input wire [2:0] decoded_shift_type, decoded_length,
    input wire S, needs_extension, illegal, decode_valid, condition_pass,
    input wire [7:0] PC, A,
    input wire stack_busy, stack_done, stack_fault,
    input wire sp_fault, invalid_access, invalid_special_addr,
    output reg ir_write, er_write, extension_valid,
    output reg [2:0] read_addr_A, read_addr_B, write_addr,
    output reg reg_write, operand_sel,
    output reg [3:0] alu_sel,
    output reg [2:0] shift_type, length,
    output reg write_NZ, write_C, write_V, carry_sel, cpsr_load,
    output reg [2:0] writeback_sel,
    output reg [1:0] pc_sel, pc_data_sel,
    output reg lr_write, lr_sel, special_write,
    output reg [1:0] sp_sel,
    output reg mem_read, mem_write,
    output reg [1:0] mem_addr_sel,
    output reg stack_start, push_pop, stack_lr,
    output wire halted, faulted,
    output wire [4:0] state_debug
);
    localparam FETCH=5'd0, DECODE=5'd1, FETCH_EXT=5'd2,
               DECODE_EXT=5'd3, EXECUTE=5'd4, MEM_RD=5'd5,
               MEM_WB=5'd6, MEM_WR=5'd7, STACK_REQ=5'd8,
               STACK_WAIT=5'd9, STACK_RELEASE=5'd10,
               HALTED=5'd11, FAULT=5'd12;
    localparam CLS_R=4'd0, CLS_U=4'd1, CLS_I=4'd2,
               CLS_K=4'd3, CLS_SH=4'd4, CLS_M=4'd5,
               CLS_D=4'd6, CLS_B=4'd7, CLS_BR=4'd8,
               CLS_CZ=4'd9, CLS_SYS=4'd10, CLS_SR=4'd11,
               CLS_SW=4'd12, CLS_X=4'd13, CLS_STACK=4'd14;

    reg [4:0] state, next_state;
    reg [7:0] fetch_pc;
    assign state_debug=state;
    assign halted=(state==HALTED);
    assign faulted=(state==FAULT);

    always @(posedge clk) begin
        if (reset) begin
            state <= FETCH;
            fetch_pc <= 8'h00;
        end else begin
            state <= next_state;
            if (state==FETCH) fetch_pc <= PC;
        end
    end

    // Classify flag effects independently from the datapath ALU selector.
    wire is_compare = (opcode==6'h08 || opcode==6'h09 ||
                       opcode==6'h0F || opcode==6'h10);
    wire is_logical = (opcode==6'h0A || opcode==6'h0B ||
                       opcode==6'h0C || opcode==6'h0D ||
                       opcode==6'h0E || opcode==6'h0F ||
                       opcode==6'h10 || opcode==6'h17 ||
                       opcode==6'h1B || opcode==6'h1C ||
                       opcode==6'h1D || opcode==6'h2E ||
                       opcode==6'h2F);
    wire is_shift = (instr_class==CLS_SH);
    wire x_logic = (opcode==6'h2E || opcode==6'h2F);
    wire flag_request = S || is_compare;

    // Shared memory addressing. In M format B read port supplies store data
    // while operand_sel routes immediate offset to ALU B.
    task memory_controls;
    begin
        read_addr_A=rn;
        read_addr_B=rd;
        operand_sel=1'b1;
        alu_sel=4'h0;
        shift_type=3'd0;
        length=3'd0;
        mem_addr_sel=(instr_class==CLS_D) ? 2'b11 : 2'b00;
    end
    endtask

    always @(*) begin
        next_state=state;
        ir_write=0; er_write=0;
        extension_valid=(state==DECODE_EXT ||
                         (state==EXECUTE && instr_class==CLS_X));
        read_addr_A=0; read_addr_B=0; write_addr=0; reg_write=0;
        operand_sel=0; alu_sel=0; shift_type=0; length=0;
        write_NZ=0; write_C=0; write_V=0; carry_sel=0; cpsr_load=0;
        writeback_sel=0; pc_sel=0; pc_data_sel=0;
        lr_write=0; lr_sel=0; special_write=0; sp_sel=0;
        mem_read=0; mem_write=0; mem_addr_sel=0;
        stack_start=0; push_pop=0; stack_lr=0;

        case (state)
            FETCH: begin
                ir_write=1;
                pc_sel=2'b01;
                next_state=DECODE;
            end
            DECODE: begin
                // Check primary encoding before condition evaluation.
                if (illegal) next_state=FAULT;
                else if (needs_extension) begin
                    if (fetch_pc==8'hFF) next_state=FAULT;
                    else next_state=FETCH_EXT;
                end else if (!decode_valid) next_state=FAULT;
                else if (!condition_pass) next_state=FETCH;
                else if (opcode==6'h29) next_state=HALTED;
                else if (instr_class==CLS_STACK) next_state=STACK_REQ;
                else next_state=EXECUTE;
            end
            FETCH_EXT: begin
                er_write=1;
                pc_sel=2'b01;
                next_state=DECODE_EXT;
            end
            DECODE_EXT: begin
                if (illegal || !decode_valid) next_state=FAULT;
                else if (!condition_pass) next_state=FETCH;
                else next_state=EXECUTE;
            end
            EXECUTE: begin
                read_addr_A=rn;
                read_addr_B=rm;
                write_addr=rd;
                shift_type=(instr_class==CLS_SH || instr_class==CLS_X)
                           ? decoded_shift_type : 3'd0;
                length=(instr_class==CLS_SH || instr_class==CLS_X)
                       ? decoded_length : 3'd0;
                operand_sel=(instr_class==CLS_I);
                case (opcode)
                    6'h00,6'h09,6'h19,6'h2C: alu_sel=4'h0;
                    6'h01: alu_sel=4'h1;
                    6'h02,6'h08,6'h1A,6'h2D: alu_sel=4'h2;
                    6'h03: alu_sel=4'h3;
                    6'h04: alu_sel=4'h4;
                    6'h05: alu_sel=4'hB;
                    6'h06: alu_sel=4'hC;
                    6'h07: alu_sel=4'hD;
                    6'h0A,6'h0F,6'h1B,6'h2E: alu_sel=4'h5;
                    6'h0B,6'h1C,6'h2F: alu_sel=4'h6;
                    6'h0C,6'h10,6'h1D: alu_sel=4'h7;
                    6'h0D: alu_sel=4'h8;
                    6'h0E: alu_sel=4'hA;
                    6'h11,6'h12,6'h13,6'h14,6'h15,6'h16,6'h17:
                        alu_sel=4'h9;
                    default: alu_sel=4'h0;
                endcase
                if (instr_class==CLS_U || instr_class==CLS_SH)
                    read_addr_B=rm;

                if (instr_class==CLS_M || instr_class==CLS_D) begin
                    memory_controls();
                    next_state=(opcode==6'h1E || opcode==6'h20) ? MEM_RD : MEM_WR;
                end else if (opcode==6'h18) begin
                    writeback_sel=3'b001;
                    reg_write=1;
                    next_state=FETCH;
                end else if (instr_class==CLS_B) begin
                    pc_sel=2'b10;
                    if (opcode==6'h23) begin
                        lr_write=1;
                        lr_sel=0; // LR gets next-word PC
                    end
                    next_state=FETCH;
                end else if (opcode==6'h24) begin
                    pc_sel=2'b11;
                    if (source4==4'h9) pc_data_sel=2'b01;
                    else begin
                        read_addr_A=source4[2:0];
                        pc_data_sel=2'b00;
                    end
                    next_state=FETCH;
                end else if (opcode==6'h25) begin
                    pc_sel=2'b11;
                    pc_data_sel=2'b01;
                    next_state=FETCH;
                end else if (instr_class==CLS_CZ) begin
                    read_addr_A=rn;
                    if ((opcode==6'h26 && A==8'h00) ||
                        (opcode==6'h27 && A!=8'h00)) pc_sel=2'b10;
                    next_state=FETCH;
                end else if (opcode==6'h28) begin
                    next_state=FETCH;
                end else if (instr_class==CLS_SR) begin
                    writeback_sel=3'b011;
                    if (special_addr < 4'h8 || special_addr > 4'hB) next_state=FAULT;
                    else begin reg_write=1; next_state=FETCH; end
                end else if (instr_class==CLS_SW) begin
                    read_addr_A=rm;
                    // SP faults are combinational and depend on sp_sel,
                    // so assert the request before testing sp_fault.
                    special_write=1;
                    if (special_addr < 4'h8 || special_addr > 4'hB ||
                        (special_addr==4'hB && sp_fault))
                        next_state=FAULT;
                    else next_state=FETCH;
                end else if (instr_class==CLS_R || instr_class==CLS_U ||
                             instr_class==CLS_I || instr_class==CLS_SH ||
                             instr_class==CLS_X) begin
                    if (!is_compare) reg_write=1;
                    if (flag_request) begin
                        write_NZ=1;
                        if (is_shift || x_logic) begin
                            write_C=1;
                            carry_sel=1;
                        end else if (!is_logical) begin
                            write_C=1;
                            write_V=1;
                        end
                    end
                    next_state=FETCH;
                end else next_state=FAULT;
            end
            MEM_RD: begin
                memory_controls();
                mem_read=1;
                if (invalid_access) next_state=FAULT;
                else next_state=MEM_WB;
            end
            MEM_WB: begin
                memory_controls();
                mem_read=1;
                write_addr=rd;
                writeback_sel=3'b010;
                if (invalid_access) next_state=FAULT;
                else begin reg_write=1; next_state=FETCH; end
            end
            MEM_WR: begin
                memory_controls();
                // Data memory itself must inhibit invalid writes.
                mem_write=1;
                if (invalid_access) next_state=FAULT;
                else next_state=FETCH;
            end
            STACK_REQ: begin
                stack_start=1;
                push_pop=(opcode==6'h31);
                stack_lr=(source4==4'h9);
                read_addr_B=source4[2:0];
                write_addr=source4[2:0];
                next_state=STACK_WAIT;
            end
            STACK_WAIT: begin
                push_pop=(opcode==6'h31);
                stack_lr=(source4==4'h9);
                read_addr_B=source4[2:0];
                write_addr=source4[2:0];
                if (stack_fault) next_state=FAULT;
                else if (stack_done) next_state=STACK_RELEASE;
            end
            STACK_RELEASE: next_state=FETCH;
            HALTED: next_state=HALTED;
            FAULT: next_state=FAULT;
            default: next_state=FAULT;
        endcase
    end
endmodule
