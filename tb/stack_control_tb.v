`timescale 1ns / 1ps

module stack_control_tb;

reg clk;
    reg reset;
    reg start;
    reg push_pop;

reg [7:0] push_data;
    reg [7:0] io_input;

wire [7:0] SP;
    wire [1:0] sp_sel;
    wire sp_fault;

wire mem_read;
    wire mem_write;
    wire [7:0] mem_addr;
    wire [7:0] mem_write_data;
    wire [7:0] mem_read_data;

wire [7:0] pop_data;
    wire busy, done, fault;

wire [7:0] io_output;
    wire ram_select;
    wire stack_select;
    wire io_select;
    wire invalid_io;
    wire invalid_access;

integer tests;
    integer errors;
    integer i;
    integer cycles;

// Stack controller
    stack_control CTRL (
        .clk(clk),
        .reset(reset),
        .start(start),
        .push_pop(push_pop),
        .SP(SP),
        .push_data(push_data),
        .mem_read_data(mem_read_data),
        .sp_sel(sp_sel),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .mem_addr(mem_addr),
        .mem_write_data(mem_write_data),
        .pop_data(pop_data),
        .busy(busy),
        .done(done),
        .fault(fault)
    );

// Updated Stack Pointer
    stack_pointer SP_UNIT (
        .clk(clk),
        .reset(reset),
        .sp_sel(sp_sel),
        .reg_data(8'h00),
        .SP(SP),
        .sp_fault(sp_fault)
    );

// Updated Data Memory
    data_memory DM (
        .clk(clk),
        .reset(reset),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .address(mem_addr),
        .write_data(mem_write_data),
        .read_data(mem_read_data),
        .io_input(io_input),
        .io_output(io_output),
        .ram_select(ram_select),
        .stack_select(stack_select),
        .io_select(io_select),
        .invalid_io(invalid_io),
        .invalid_access(invalid_access)
    );

    always #5 clk = ~clk;

task check8;
        input [7:0] actual;
        input [7:0] expected;
        input [255:0] name;
        begin
            tests = tests + 1;
            if (actual !== expected) begin
                errors = errors + 1;
                $display("FAIL %0s: Expected=%h Got=%h",
                         name, expected, actual);
            end
            else
                $display("PASS %0s: %h", name, actual);
        end
    endtask

task check1;
        input actual;
        input expected;
        input [255:0] name;
        begin
            tests = tests + 1;
            if (actual !== expected) begin
                errors = errors + 1;
                $display("FAIL %0s: Expected=%b Got=%b",
                         name, expected, actual);
            end
            else
                $display("PASS %0s: %b", name, actual);
        end
    endtask

// One complete stack transaction
    task stack_op;
        input op;
        input [7:0] value;
        input expected_fault;
        reg finished;
        begin
            @(negedge clk);
            start = 1;
            push_pop = op;
            push_data = value;

@(negedge clk);
            start = 0;

cycles = 0;
            finished = 0;

            while (!finished && cycles <20) begin
                if (done || fault)
                    finished = 1;
                else begin
                    @(negedge clk);
                    cycles = cycles + 1;
                end
            end

if (!finished) begin
                tests = tests + 1;
                errors = errors + 1;
                $display("FAIL: Stack timeout");
            end
            else begin
                check1(fault, expected_fault,
                       "Stack fault");

if (!expected_fault)
                    check1(done, 1'b1,
                           "Stack done");
            end

@(negedge clk);
        end
    endtask

    initial begin

clk = 0;
        reset = 1;
        start = 0;
        push_pop = 0;
        push_data = 0;
        io_input = 0;

tests = 0;
        errors = 0;

// ---------------------------------
        // Test 1: Reset
        // ---------------------------------
        @(posedge clk);
        #1;
        reset = 0;

        check8(SP, 8'hF0, "Reset SP");

// ---------------------------------
        // Test 2: PUSH A5
        // ---------------------------------
        stack_op(0, 8'hA5, 0);
        check8(SP, 8'hEF, "PUSH A5 SP");

// ---------------------------------
        // Test 3: PUSH 3C
        // ---------------------------------
        stack_op(0, 8'h3C, 0);
        check8(SP, 8'hEE, "PUSH 3C SP");

// ---------------------------------
        // Test 4: POP 3C
        // ---------------------------------
        stack_op(1, 8'h00, 0);
        check8(pop_data, 8'h3C, "POP 3C");
        check8(SP, 8'hEF, "POP SP EF");

// ---------------------------------
        // Test 5: POP A5
        // ---------------------------------
        stack_op(1, 8'h00, 0);
        check8(pop_data, 8'hA5, "POP A5");
        check8(SP, 8'hF0, "POP SP F0");

// ---------------------------------
        // Test 6: Underflow
        // ---------------------------------
        stack_op(1, 8'h00, 1);
        check8(SP, 8'hF0,
               "Underflow preserves SP");

// ---------------------------------
        // Test 7: Latch PUSH data
        // ---------------------------------
        @(negedge clk);
        start = 1;
        push_pop = 0;
        push_data = 8'h77;

@(negedge clk);
        start = 0;
        push_data = 8'h22;
        push_pop = 1;

wait(done || fault);
        #1;

check1(done, 1'b1,
               "Latched PUSH completes");
        check8(SP, 8'hEF,
               "Latched PUSH SP");

        @(negedge clk);

stack_op(1, 8'h00, 0);
        check8(pop_data, 8'h77,
               "Original PUSH data retained");

// ---------------------------------
        // Test 8: Held-high start
        // ---------------------------------
        @(negedge clk);
        start = 1;
        push_pop = 0;
        push_data = 8'h44;

repeat (12)
            @(negedge clk);

check8(SP, 8'hEF,
               "Held start executes once");

        start = 0;

stack_op(1, 8'h00, 0);
        check8(pop_data, 8'h44,
               "Held start data");

// ---------------------------------
        // Test 9: Fill stack
        // ---------------------------------
        for (i = 0; i<48; i = i + 1)
            stack_op(0, 8'h55, 0);

check8(SP, 8'hC0,
               "Full stack boundary");

// ---------------------------------
        // Test 10: Overflow
        // ---------------------------------
        stack_op(0, 8'hAA, 1);
        check8(SP, 8'hC0,
               "Overflow preserves SP");

// ---------------------------------
        // Test 11: POP full stack
        // ---------------------------------
        stack_op(1, 8'h00, 0);
        check8(pop_data, 8'h55,
               "POP from full stack");
        check8(SP, 8'hC1,
               "SP after full POP");

// ---------------------------------
        // Test 12: Reset while busy
        // ---------------------------------
        @(negedge clk);
        start = 1;
        push_pop = 0;
        push_data = 8'h99;

@(negedge clk);
        start = 0;
        reset = 1;

@(posedge clk);
        #1;
        reset = 0;

check8(SP, 8'hF0,
               "Reset cancels stack operation");
        check1(mem_write, 1'b0,
               "No write after reset");

// ---------------------------------
        // Final summary
        // ---------------------------------
        $display("================================");
        $display("STACK CONTROL TEST SUMMARY");
        $display("================================");
        $display("Total Tests  = %0d", tests);
        $display("Total Errors = %0d", errors);

if (errors == 0)
            $display("ALL STACK CONTROL TESTS PASSED!");
        else
            $display("STACK CONTROL TESTS FAILED!");

        $display("================================");

$finish;
    end

initial begin
        #20000;
        $display("FAIL: Simulation timeout");
        $finish;
    end

endmodule