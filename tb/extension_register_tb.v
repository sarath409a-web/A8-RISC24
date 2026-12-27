`timescale 1ns / 1ps

module extension_register_tb;

reg clk;
    reg reset;
    reg er_write;

    reg [23:0] instruction;

    wire [23:0] ER;

integer tests;
    integer errors;

extension_register DUT (
        .clk(clk),
        .reset(reset),
        .er_write(er_write),
        .instruction(instruction),
        .ER(ER)
    );

// Clock period = 10 ns
    always #5 clk = ~clk;

// Self-checking task
    task check;
        input [23:0] expected;
        begin
            tests = tests + 1;

if (ER !== expected) begin
                errors = errors + 1;

$display(
                    "FAIL Test %0d: Expected=%h Got=%h",
                    tests, expected, ER
                );
            end
            else begin
                $display(
                    "PASS Test %0d: ER=%h",
                    tests, ER
                );
            end
        end
    endtask

    initial begin

clk = 0;
        reset = 1;
        er_write = 0;
        instruction = 24'h000000;

tests = 0;
        errors = 0;

// Test 1: Reset
        @(posedge clk);
        #1;
        check(24'h000000);

// Test 2: Load extension word
        @(negedge clk);
        reset = 0;
        er_write = 1;
        instruction = 24'h000008;

@(posedge clk);
        #1;
        check(24'h000008);

// Test 3: Hold extension word
        @(negedge clk);
        er_write = 0;
        instruction = 24'hEA0000;

@(posedge clk);
        #1;
        check(24'h000008);

// Test 4: Load another extension
        @(negedge clk);
        er_write = 1;
        instruction = 24'h000014;

@(posedge clk);
        #1;
        check(24'h000014);

// Test 5: Hold despite input change
        @(negedge clk);
        er_write = 0;
        instruction = 24'hFFFFFF;

@(posedge clk);
        #1;
        check(24'h000014);

// Test 6: Reset priority
        @(negedge clk);
        reset = 1;
        er_write = 1;
        instruction = 24'h123456;

@(posedge clk);
        #1;
        check(24'h000000);

// Test 7: Load all ones
        @(negedge clk);
        reset = 0;
        er_write = 1;
        instruction = 24'hFFFFFF;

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
        er_write = 0;
        instruction = 24'hABCDEF;

@(posedge clk);
        #1;
        check(24'h000000);

// Test 10: Load arbitrary word
        @(negedge clk);
        er_write = 1;

@(posedge clk);
        #1;
        check(24'hABCDEF);

// Final summary
        $display("--------------------------------");
        $display("EXTENSION REGISTER TEST SUMMARY");
        $display("--------------------------------");
        $display("Total Tests  = %0d", tests);
        $display("Total Errors = %0d", errors);

if (errors == 0)
            $display("ALL ER TESTS PASSED!");
        else
            $display("EXTENSION REGISTER TESTS FAILED!");

        $display("--------------------------------");

        $finish;

    end

endmodule