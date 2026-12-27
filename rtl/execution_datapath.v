    
`timescale 1ns / 1ps

module execution_datapath (
    input wire clk,
    input wire reset,

    // Register file controls
    input wire [2:0] read_addr_A,
    input wire [2:0] read_addr_B,
    input wire [2:0] write_addr,
    input wire reg_write,

    // Operand controls
    input wire operand_sel,
    input wire [7:0] immediate_data,

    // ALU and barrel shifter
    input wire [2:0] length,
    input wire [2:0] shift_type,
    input wire [3:0] alu_sel,

    // CPSR controls
    input wire write_NZ,
    input wire write_C,
    input wire write_V,
    input wire carry_sel,
    input wire cpsr_load,

    // Writeback controls
    input wire [2:0] writeback_sel,
    input wire [7:0] external_data,

    // Special registers
    input wire [3:0] special_addr,
    input wire special_write,
    input wire [1:0] pc_sel,
    input wire [1:0] pc_data_sel,
    input wire lr_write,
    input wire lr_sel,
    input wire [1:0] sp_sel,
    input wire [7:0] branch_addr,

    // Ordinary memory controls
    input wire mem_read,
    input wire mem_write,
    input wire [1:0] mem_addr_sel,
    // ISA v1.2: 11 selects absolute immediate address

    // Stack controls
    input wire stack_start,
    input wire push_pop,
    input wire stack_lr,

    // External I/O
    input wire [7:0] io_input,
    output wire [7:0] io_output,

    // Datapath outputs
    output wire [7:0] A,
    output wire [7:0] B,
    output wire [7:0] B_sh,
    output wire [7:0] alu_res,
    output reg [7:0] writeback_data,

    output wire [7:0] PC,
    output wire [7:0] LR,
    output wire [7:0] SP,

    output reg [7:0] special_data,
    output reg [7:0] mem_addr,
    output wire [7:0] memory_read_data,

    output wire [3:0] cpsr_out,
    output wire N, Z, C, V,
    output wire alu_carry,
    output wire shifter_carry,

    output wire stack_busy,
    output wire stack_done,
    output wire stack_fault,
    output wire stack_overflow,
    output wire stack_underflow,

    output wire sp_fault,
    output wire invalid_access,
    output wire invalid_special_addr
);

    // =====================================
    // INTERNAL SIGNALS
    // =====================================

    wire [7:0] operand_B;
    wire alu_zero;
    wire alu_negative;
    wire alu_overflow;

    wire [1:0] pc_control;
    wire [1:0] sp_control;
    wire lr_control;
    wire lr_source_sel;
    wire cpsr_control;

    reg [7:0] pc_load_data;
    wire [7:0] lr_reg_data;

    wire [1:0] stack_sp_sel;
    wire stack_mem_read;
    wire stack_mem_write;
    wire [7:0] stack_mem_addr;
    wire [7:0] stack_write_data;
    wire [7:0] stack_pop_data;
    wire [7:0] push_source;

    wire actual_mem_read;
    wire actual_mem_write;
    wire [7:0] actual_mem_addr;
    wire [7:0] actual_mem_write_data;

    wire ram_select;
    wire stack_select;
    wire io_select;
    wire invalid_io;

    reg stack_start_previous;
    reg stack_owner;
    reg stack_is_pop;
    reg stack_dest_lr;
    reg [2:0] stack_dest_reg;

    wire stack_request;
    wire stack_active;
    wire stack_pop_commit;

    // =====================================
    // STACK OWNERSHIP
    // =====================================

    assign stack_request =
        stack_start && !stack_start_previous && !stack_owner &&
        !stack_busy && !stack_done &&
        !stack_fault && !reset;

    assign stack_active =
        stack_owner || stack_request;

    always @(posedge clk) begin
        if (reset) begin
            stack_start_previous <= 1'b0;
            stack_owner <= 1'b0;
            stack_is_pop <= 1'b0;
            stack_dest_lr <= 1'b0;
            stack_dest_reg <= 3'b000;
        end
        else begin
            stack_start_previous <= stack_start;
            if (stack_request) begin
                stack_owner <= 1'b1;
                stack_is_pop <= push_pop;
                stack_dest_lr <= stack_lr;
                stack_dest_reg <= write_addr;
            end
            else if (stack_done || stack_fault) begin
                stack_owner <= 1'b0;
            end
        end
    end

    assign stack_pop_commit =
        stack_owner &&
        stack_done &&
        !stack_fault &&
        stack_is_pop;

    // =====================================
    // REGISTER FILE
    // =====================================

    register_file RF (
        .clk(clk),
        .reset(reset),

        .reg_write(
            !reset &&
            ((reg_write && !stack_active && !invalid_access &&
              !(writeback_sel == 3'b011 && invalid_special_addr)) ||
            (stack_pop_commit && !stack_dest_lr))
        ),

        .read_addr_A(read_addr_A),
        .read_addr_B(read_addr_B),

        .write_addr(
            stack_pop_commit && !stack_dest_lr
            ? stack_dest_reg : write_addr
        ),

        .res(
            stack_pop_commit && !stack_dest_lr
            ? stack_pop_data : writeback_data
        ),

        .A(A),
        .B(B)
    );

    // =====================================
    // OPERAND B SELECTION
    // =====================================

    assign operand_B =
        operand_sel ? immediate_data : B;

    // =====================================
    // BARREL SHIFTER
    // =====================================

    barrel_shift_8bit SHIFTER (
        .B(operand_B),
        .length(length),
        .shift_type(shift_type),
        .carry_in(C),
        .B_sh(B_sh),
        .carry_out(shifter_carry)
    );

    // =====================================
    // ALU
    // =====================================

    ALU_8bit ALU (
        .A(A),
        .B(B_sh),
        .sel(alu_sel),
        .carry_in(C),
        .res(alu_res),
        .carry(alu_carry),
        .zero(alu_zero),
        .overflow(alu_overflow),
        .negative(alu_negative)
    );

    // =====================================
    // CPSR
    // =====================================

    assign cpsr_control =
        !stack_active &&
        (cpsr_load ||
        (special_write &&
         special_addr == 4'hA));

    cpsr CPSR (
        .clk(clk),
        .reset(reset),

        .write_NZ(write_NZ && !stack_active && !invalid_access),
        .write_C(write_C && !stack_active && !invalid_access),
        .write_V(write_V && !stack_active && !invalid_access),

        .negative(alu_negative),
        .zero(alu_zero),
        .carry(alu_carry),
        .overflow(alu_overflow),

        .carry_out(shifter_carry),
        .carry_sel(carry_sel),

        .cpsr_load(cpsr_control),
        .cpsr_load_data(A[3:0]),

        .N(N),
        .Z(Z),
        .C(C),
        .V(V),
        .cpsr_out(cpsr_out)
    );

    // =====================================
    // PROGRAM COUNTER SOURCE MUX
    // =====================================

    always @(*) begin
        case (pc_data_sel)
            2'b00: pc_load_data = A;
            2'b01: pc_load_data = LR;
            2'b10: pc_load_data = alu_res;
            default: pc_load_data = 8'h00;
        endcase
    end

    assign pc_control =
        (stack_active || invalid_access) ? 2'b00 :
        ((special_write &&
          special_addr == 4'h8)
         ? 2'b11 : pc_sel);

    program_counter PC_UNIT (
        .clk(clk),
        .reset(reset),
        .pc_sel(pc_control),
        .branch_addr(branch_addr),
        .reg_data(pc_load_data),
        .PC(PC)
    );

    // =====================================
    // LINK REGISTER
    // =====================================

    assign lr_control =
        (stack_pop_commit && stack_dest_lr) ||
        (!stack_active && !invalid_access &&
        (lr_write ||
        (special_write &&
         special_addr == 4'h9)));

    assign lr_source_sel =
        (stack_pop_commit && stack_dest_lr) ||
        (special_write &&
         special_addr == 4'h9);

    assign lr_reg_data =
        (stack_pop_commit && stack_dest_lr)
        ? stack_pop_data : A;

    link_register LR_UNIT (
        .clk(clk),
        .reset(reset),
        .lr_write(lr_control),
        .PC(PC),
        .reg_data(lr_reg_data),
        .lr_sel(lr_source_sel ? 1'b1 : lr_sel),
        .LR(LR)
    );

    // =====================================
    // STACK POINTER
    // =====================================

    assign sp_control =
        stack_active ? stack_sp_sel :
        ((special_write &&
          special_addr == 4'hB)
         ? 2'b11 : sp_sel);

    stack_pointer SP_UNIT (
        .clk(clk),
        .reset(reset),
        .sp_sel(sp_control),
        .reg_data(A),
        .SP(SP),
        .sp_fault(sp_fault)
    );

    // =====================================
    // SPECIAL REGISTER READ MUX
    // =====================================

    // Invalid only during a requested special-register operation.
    assign invalid_special_addr =
        (special_write || (reg_write && writeback_sel == 3'b011)) &&
        ((special_addr < 4'h8) || (special_addr > 4'hB));

    always @(*) begin
        case (special_addr)
            4'h8: special_data = PC;
            4'h9: special_data = LR;
            4'hA: special_data =
                  {4'b0000, cpsr_out};
            4'hB: special_data = SP;
            default: special_data = 8'h00;
        endcase
    end

    // =====================================
    // WRITEBACK MUX
    // =====================================

    always @(*) begin
        case (writeback_sel)
            3'b000: writeback_data = alu_res;
            3'b001: writeback_data = immediate_data;
            3'b010: writeback_data =
                      memory_read_data;
            3'b011: writeback_data = special_data;
            3'b100: writeback_data =
                      stack_pop_data;
            3'b101: writeback_data = external_data;
            default: writeback_data = 8'h00;
        endcase
    end

    // =====================================
    // ORDINARY MEMORY ADDRESS MUX
    // =====================================

    always @(*) begin
        case (mem_addr_sel)
            2'b00: mem_addr = alu_res;
            2'b01: mem_addr = SP;
            2'b10: mem_addr = SP - 8'd1;
            2'b11: mem_addr = immediate_data;
            default: mem_addr = 8'h00;
        endcase
    end

    // =====================================
    // STACK CONTROLLER
    // =====================================

    assign push_source =
        stack_lr ? LR : B;

    stack_control STACK_CTRL (
        .clk(clk),
        .reset(reset),
        .start(stack_request),
        .push_pop(push_pop),

        .SP(SP),
        .push_data(push_source),
        .mem_read_data(memory_read_data),

        .sp_sel(stack_sp_sel),

        .mem_read(stack_mem_read),
        .mem_write(stack_mem_write),
        .mem_addr(stack_mem_addr),
        .mem_write_data(stack_write_data),

        .pop_data(stack_pop_data),

        .busy(stack_busy),
        .done(stack_done),
        .fault(stack_fault)
    );

    // =====================================
    // MEMORY ARBITRATION
    // =====================================

    assign actual_mem_read =
        stack_active ? stack_mem_read : mem_read;

    assign actual_mem_write =
        stack_active ? stack_mem_write : mem_write;

    assign actual_mem_addr =
        stack_active ? stack_mem_addr : mem_addr;

    assign actual_mem_write_data =
        stack_active ? stack_write_data : B;

    // =====================================
    // DATA MEMORY
    // =====================================

    data_memory DM (
        .clk(clk),
        .reset(reset),

        .mem_read(actual_mem_read),
        .mem_write(actual_mem_write),

        .address(actual_mem_addr),
        .write_data(actual_mem_write_data),
        .read_data(memory_read_data),

        .io_input(io_input),
        .io_output(io_output),

        .ram_select(ram_select),
        .stack_select(stack_select),
        .io_select(io_select),
        .invalid_io(invalid_io),
        .invalid_access(invalid_access)
    );

    // =====================================
    // STACK BOUNDARY INDICATION
    // =====================================

    // Boundary indicators describe capacity, not a fault pulse.
    assign stack_overflow =
        (SP <= 8'hC0) || (SP > 8'hF0);

    assign stack_underflow =
        (SP >= 8'hF0) || (SP < 8'hC0);

endmodule

