
`timescale 1ns / 1ps

module stack_control (
    input wire clk,
    input wire reset,

    input wire start,
    input wire push_pop,

    input wire [7:0] SP,
    input wire [7:0] push_data,
    input wire [7:0] mem_read_data,

    output reg [1:0] sp_sel,

    output reg mem_read,
    output reg mem_write,
    output reg [7:0] mem_addr,
    output reg [7:0] mem_write_data,

    output reg [7:0] pop_data,

    output reg busy,
    output reg done,
    output reg fault
);

    // FSM states
    localparam IDLE       = 3'd0;
    localparam CHECK      = 3'd1;
    localparam PUSH_WRITE = 3'd2;
    localparam POP_READ   = 3'd3;
    localparam COMPLETE   = 3'd4;
    localparam FAULT_ST   = 3'd5;

    reg [2:0] state;
    reg [2:0] next_state;

    reg operation;
    reg [7:0] saved_push_data;
    reg [7:0] saved_addr;
    reg [7:0] saved_sp;

    reg start_previous;

    wire start_edge;
    wire sp_valid;

    assign start_edge = start && !start_previous;

    assign sp_valid =
        (saved_sp >= 8'hC0) &&
        (saved_sp <= 8'hF0);

    // ----------------------------------
    // Sequential logic
    // ----------------------------------
    always @(posedge clk) begin

        if (reset) begin
            state <= IDLE;
            operation <= 1'b0;

            saved_push_data <= 8'h00;
            saved_addr <= 8'h00;
            saved_sp <= 8'hF0;

            pop_data <= 8'h00;
            start_previous <= 1'b0;
        end

        else begin
            state <= next_state;
            start_previous <= start;

            // Capture new transaction
            if (state == IDLE && start_edge) begin
                operation <= push_pop;
                saved_push_data <= push_data;
                saved_sp <= SP;

                if (push_pop == 1'b0)
                    saved_addr <= SP - 8'd1;
                else
                    saved_addr <= SP;
            end

            // Capture POP result
            if (state == POP_READ)
                pop_data <= mem_read_data;
        end
    end

    // ----------------------------------
    // Combinational FSM
    // ----------------------------------
    always @(*) begin

        next_state = state;

        sp_sel = 2'b00;

        mem_read = 1'b0;
        mem_write = 1'b0;

        mem_addr = saved_addr;
        mem_write_data = saved_push_data;

        busy = 1'b0;
        done = 1'b0;
        fault = 1'b0;

        case (state)

            IDLE: begin
                if (start_edge)
                    next_state = CHECK;
            end

            CHECK: begin
                busy = 1'b1;

                if (!sp_valid)
                    next_state = FAULT_ST;

                else if (SP != saved_sp)
                    next_state = FAULT_ST;

                else if (operation == 1'b0) begin

                    // PUSH
                    if (saved_sp == 8'hC0)
                        next_state = FAULT_ST;
                    else
                        next_state = PUSH_WRITE;

                end

                else begin

                    // POP
                    if (saved_sp == 8'hF0)
                        next_state = FAULT_ST;
                    else
                        next_state = POP_READ;

                end
            end

            PUSH_WRITE: begin
                busy = 1'b1;

                mem_write = 1'b1;
                sp_sel = 2'b10;

                next_state = COMPLETE;
            end

            POP_READ: begin
                busy = 1'b1;

                mem_read = 1'b1;
                sp_sel = 2'b01;

                next_state = COMPLETE;
            end

            COMPLETE: begin
                done = 1'b1;
                next_state = IDLE;
            end

            FAULT_ST: begin
                fault = 1'b1;
                next_state = IDLE;
            end

            default:
                next_state = IDLE;

        endcase
    end

endmodule
