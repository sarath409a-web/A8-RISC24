`timescale 1ns / 1ps

module instruction_register_tb;

reg clk;
    reg reset;
    reg ir_write;

    reg [23:0] instruction;

    wire [23:0] IR;

integer tests;
    integer errors;

// Design Under Test
    instruction_register DUT (
        .clk(clk),
        .reset(reset),
        .ir_write(ir_write),
        .instruction(instruction),
        .IR(IR)
    );

// Clock period = 10 ns
    always #5 clk = ~clk;

// Self-checking task
    task check;
        input [23:0] expected;
        begin
            tests = tests + 1;

if (IR !== expected) begin
                errors = errors + 1;

$display(
                    "FAIL Test %0d: Expected=%h Got=%h",
                    tests, expected, IR
                );
            end
            else begin
                $display(
                    "PASS Test %0d: IR=%h",
                    tests, IR
                );
            end
        end
    endtask

    initial begin

clk = 0;
        reset = 1;
        ir_write = 0;
        instruction = 24'h000000;

tests = 0;
        errors = 0;

// Test 1: Reset
        @(posedge clk);
        #1;
        check(24'h000000);

// Test 2: Load first instruction
        @(negedge clk);
        reset = 0;
        ir_write = 1;
        instruction = 24'hE6000A;

@(posedge clk);
        #1;
        check(24'hE6000A);

// Test 3: Hold previous instruction
        @(negedge clk);
        ir_write = 0;
        instruction = 24'hE60405;

@(posedge clk);
        #1;
        check(24'hE6000A);

// Test 4: Load second instruction
        @(negedge clk);
        ir_write = 1;

@(posedge clk);
        #1;
        check(24'hE60405);

// Test 5: Hold while input changes
        @(negedge clk);
        ir_write = 0;
        instruction = 24'hEA0000;

@(posedge clk);
        #1;
        check(24'hE60405);

// Test 6: Reset priority
        @(negedge clk);
        reset = 1;
        ir_write = 1;
        instruction = 24'hFFFFFF;

@(posedge clk);
        #1;
        check(24'h000000);

// Test 7: Load all ones
        @(negedge clk);
        reset = 0;
        ir_write = 1;

@(posedge clk);
        #1;
        check(24'hFFFFFF);

// Test 8: Load zero
        @(negedge clk);
        instruction = 24'h000000;

@(posedge clk);
        #1;
        check(24'h000000);

// Test 9: Hold zero
        @(negedge clk);
        ir_write = 0;
        instruction = 24'h123456;

@(posedge clk);
        #1;
        check(24'h000000);

// Test 10: Load arbitrary instruction
        @(negedge clk);
        ir_write = 1;

@(posedge clk);
        #1;
        check(24'h123456);

// Final summary
        $display("--------------------------------");
        $display("INSTRUCTION REGISTER TEST SUMMARY");
        $display("--------------------------------");
        $display("Total Tests  = %0d", tests);
        $display("Total Errors = %0d", errors);

if (errors == 0)
            $display("ALL IR TESTS PASSED!");
        else
            $display("INSTRUCTION REGISTER TESTS FAILED!");

        $display("--------------------------------");

        $finish;

    end

endmodule