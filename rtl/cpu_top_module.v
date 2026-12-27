`timescale 1ns / 1ps

// A8-RISC24 v1.3: structural integration of existing RTL.
module cpu_top (
    input wire clk,
    input wire reset,
    input wire [7:0] io_input,
    output wire [7:0] io_output,
    output wire halted,
    output wire faulted,
    output wire [7:0] PC,
    output wire [7:0] LR,
    output wire [7:0] SP,
    output wire [3:0] cpsr_out,
    output wire [4:0] state_debug,
    output wire [23:0] IR,
    output wire [23:0] ER
);

    wire [23:0] instruction;
    wire ir_write;
    wire er_write;
    wire extension_valid;
    wire [3:0] cond;
    wire [5:0] opcode;
    wire [2:0] rd;
    wire [2:0] rn;
    wire [2:0] rm;
    wire [7:0] immediate_data;
    wire [2:0] decoded_shift_type;
    wire [2:0] decoded_length;
    wire S;
    wire [3:0] special_addr;
    wire [3:0] source4;
    wire [3:0] instr_class;
    wire needs_extension;
    wire illegal;
    wire decode_valid;
    wire N;
    wire Z;
    wire C;
    wire V;
    wire condition_pass;
    wire invalid_condition;
    wire instruction_illegal;
    wire [7:0] A;
    wire stack_busy;
    wire stack_done;
    wire stack_fault;
    wire sp_fault;
    wire invalid_access;
    wire invalid_special_addr;
    wire [2:0] read_addr_A;
    wire [2:0] read_addr_B;
    wire [2:0] write_addr;
    wire reg_write;
    wire operand_sel;
    wire [3:0] alu_sel;
    wire [2:0] shift_type;
    wire [2:0] length;
    wire write_NZ;
    wire write_C;
    wire write_V;
    wire carry_sel;
    wire cpsr_load;
    wire [2:0] writeback_sel;
    wire [1:0] pc_sel;
    wire [1:0] pc_data_sel;
    wire lr_write;
    wire lr_sel;
    wire special_write;
    wire [1:0] sp_sel;
    wire mem_read;
    wire mem_write;
    wire [1:0] mem_addr_sel;
    wire stack_start;
    wire push_pop;
    wire stack_lr;
    wire [7:0] B;
    wire [7:0] B_sh;
    wire [7:0] alu_res;
    wire [7:0] writeback_data;
    wire [7:0] special_data;
    wire [7:0] mem_addr;
    wire [7:0] memory_read_data;
    wire alu_carry;
    wire shifter_carry;
    wire stack_overflow;
    wire stack_underflow;

    assign instruction_illegal = illegal | invalid_condition;

    instruction_memory IMEM (
        .PC(PC),
        .instruction(instruction)
    );

    instruction_register IR_UNIT (
        .clk(clk),
        .reset(reset),
        .ir_write(ir_write),
        .instruction(instruction),
        .IR(IR)
    );

    extension_register ER_UNIT (
        .clk(clk),
        .reset(reset),
        .er_write(er_write),
        .instruction(instruction),
        .ER(ER)
    );

    instruction_decoder DECODER (
        .IR(IR),
        .ER(ER),
        .extension_valid(extension_valid),
        .cond(cond),
        .opcode(opcode),
        .rd(rd),
        .rn(rn),
        .rm(rm),
        .immediate_data(immediate_data),
        .shift_type(decoded_shift_type),
        .length(decoded_length),
        .S(S),
        .special_addr(special_addr),
        .source4(source4),
        .instr_class(instr_class),
        .needs_extension(needs_extension),
        .illegal(illegal),
        .decode_valid(decode_valid)
    );

    condition_unit COND_UNIT (
        .cond(cond),
        .N(N),
        .Z(Z),
        .C(C),
        .V(V),
        .condition_pass(condition_pass),
        .invalid_condition(invalid_condition)
    );

    control_unit CTRL (
        .clk(clk),
        .reset(reset),
        .opcode(opcode),
        .instr_class(instr_class),
        .rd(rd),
        .rn(rn),
        .rm(rm),
        .source4(source4),
        .special_addr(special_addr),
        .immediate_data(immediate_data),
        .decoded_shift_type(decoded_shift_type),
        .decoded_length(decoded_length),
        .S(S),
        .needs_extension(needs_extension),
        .illegal(instruction_illegal),
        .decode_valid(decode_valid),
        .condition_pass(condition_pass),
        .PC(PC),
        .A(A),
        .stack_busy(stack_busy),
        .stack_done(stack_done),
        .stack_fault(stack_fault),
        .sp_fault(sp_fault),
        .invalid_access(invalid_access),
        .invalid_special_addr(invalid_special_addr),
        .ir_write(ir_write),
        .er_write(er_write),
        .extension_valid(extension_valid),
        .read_addr_A(read_addr_A),
        .read_addr_B(read_addr_B),
        .write_addr(write_addr),
        .reg_write(reg_write),
        .operand_sel(operand_sel),
        .alu_sel(alu_sel),
        .shift_type(shift_type),
        .length(length),
        .write_NZ(write_NZ),
        .write_C(write_C),
        .write_V(write_V),
        .carry_sel(carry_sel),
        .cpsr_load(cpsr_load),
        .writeback_sel(writeback_sel),
        .pc_sel(pc_sel),
        .pc_data_sel(pc_data_sel),
        .lr_write(lr_write),
        .lr_sel(lr_sel),
        .special_write(special_write),
        .sp_sel(sp_sel),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .mem_addr_sel(mem_addr_sel),
        .stack_start(stack_start),
        .push_pop(push_pop),
        .stack_lr(stack_lr),
        .halted(halted),
        .faulted(faulted),
        .state_debug(state_debug)
    );

    execution_datapath DATAPATH (
        .clk(clk),
        .reset(reset),
        .read_addr_A(read_addr_A),
        .read_addr_B(read_addr_B),
        .write_addr(write_addr),
        .reg_write(reg_write),
        .operand_sel(operand_sel),
        .immediate_data(immediate_data),
        .length(length),
        .shift_type(shift_type),
        .alu_sel(alu_sel),
        .write_NZ(write_NZ),
        .write_C(write_C),
        .write_V(write_V),
        .carry_sel(carry_sel),
        .cpsr_load(cpsr_load),
        .writeback_sel(writeback_sel),
        .external_data(8'h00),
        .special_addr(special_addr),
        .special_write(special_write),
        .pc_sel(pc_sel),
        .pc_data_sel(pc_data_sel),
        .lr_write(lr_write),
        .lr_sel(lr_sel),
        .sp_sel(sp_sel),
        .branch_addr(immediate_data),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .mem_addr_sel(mem_addr_sel),
        .stack_start(stack_start),
        .push_pop(push_pop),
        .stack_lr(stack_lr),
        .io_input(io_input),
        .io_output(io_output),
        .A(A),
        .B(B),
        .B_sh(B_sh),
        .alu_res(alu_res),
        .writeback_data(writeback_data),
        .PC(PC),
        .LR(LR),
        .SP(SP),
        .special_data(special_data),
        .mem_addr(mem_addr),
        .memory_read_data(memory_read_data),
        .cpsr_out(cpsr_out),
        .N(N),
        .Z(Z),
        .C(C),
        .V(V),
        .alu_carry(alu_carry),
        .shifter_carry(shifter_carry),
        .stack_busy(stack_busy),
        .stack_done(stack_done),
        .stack_fault(stack_fault),
        .stack_overflow(stack_overflow),
        .stack_underflow(stack_underflow),
        .sp_fault(sp_fault),
        .invalid_access(invalid_access),
        .invalid_special_addr(invalid_special_addr)
    );
endmodule
