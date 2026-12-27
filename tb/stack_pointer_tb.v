`timescale 1ns / 1ps

module stack_pointer_tb;

reg clk;
    reg reset;
    reg [1:0] sp_sel;
    reg [7:0] reg_data;

wire [7:0] SP;
    wire sp_fault;

integer tests;
    integer errors;

stack_pointer DUT (
        .clk(clk),
        .reset(reset),
        .sp_sel(sp_sel),
        .reg_data(reg_data),
        .SP(SP),
        .sp_fault(sp_fault)
    );

    always #5 clk = ~clk;

task check;
        input [7:0] expected_sp;
        input expected_fault;
        input [255:0] description;
        begin
            tests = tests + 1;

if ((SP !== expected_sp) ||
                (sp_fault !== expected_fault)) begin
                errors = errors + 1;
                $display(
                    "FAIL: %0s SP=%h Expected=%h Fault=%b Expected=%b",
                    description, SP, expected_sp,
                    sp_fault, expected_fault
                );
            end
            else
                $display(
                    "PASS: %0s SP=%h Fault=%b",
                    description, SP, sp_fault
                );
        end
    endtask

initial begin
        clk = 0;
        reset = 1;
        sp_sel = 2'b00;
        reg_data = 8'h00;

tests = 0;
        errors = 0;

// Test 1: Reset
        @(posedge clk);
        #1;
        check(8'hF0, 1'b0, "Reset");

// Test 2: Hold
        @(negedge clk);
        reset = 0;
        sp_sel = 2'b00;

@(posedge clk);
        #1;
        check(8'hF0, 1'b0, "Hold");

// Test 3: Decrement
        @(negedge clk);
        sp_sel = 2'b10;

@(posedge clk);
        #1;
        check(8'hEF, 1'b0, "Decrement");

// Test 4: Decrement again
        @(posedge clk);
        #1;
        check(8'hEE, 1'b0, "Decrement again");

// Test 5: Increment
        @(negedge clk);
        sp_sel = 2'b01;

@(posedge clk);
        #1;
        check(8'hEF, 1'b0, "Increment");

// Test 6: Increment to empty
        @(posedge clk);
        #1;
        // At F0, increment remains selected,
        // so sp_fault is asserted.
        check(8'hF0, 1'b1, "Increment to F0");

// Test 7: Underflow blocked
        @(posedge clk);
        #1;
        check(8'hF0, 1'b1, "Underflow blocked");

// Test 8: Direct valid load
        @(negedge clk);
        sp_sel = 2'b11;
        reg_data = 8'hD0;

@(posedge clk);
        #1;
        check(8'hD0, 1'b0, "Valid load D0");

// Test 9: Invalid load below range
        @(negedge clk);
        reg_data = 8'h80;

@(posedge clk);
        #1;
        check(8'hD0, 1'b1, "Invalid load 80");

// Test 10: Invalid load above range
        @(negedge clk);
        reg_data = 8'hFF;

@(posedge clk);
        #1;
        check(8'hD0, 1'b1, "Invalid load FF");

// Test 11: Load lower boundary
        @(negedge clk);
        reg_data = 8'hC0;

@(posedge clk);
        #1;
        check(8'hC0, 1'b0, "Load C0");

// Test 12: Overflow blocked
        @(negedge clk);
        sp_sel = 2'b10;

@(posedge clk);
        #1;
        check(8'hC0, 1'b1, "Overflow blocked");

// Test 13: Increment from full
        @(negedge clk);
        sp_sel = 2'b01;

@(posedge clk);
        #1;
        check(8'hC1, 1'b0, "Increment C0 to C1");

// Test 14: Load upper boundary
        @(negedge clk);
        sp_sel = 2'b11;
        reg_data = 8'hF0;

@(posedge clk);
        #1;
        check(8'hF0, 1'b0, "Load F0");

// Test 15: Decrement from empty
        @(negedge clk);
        sp_sel = 2'b10;

@(posedge clk);
        #1;
        check(8'hEF, 1'b0, "Decrement F0 to EF");

// Test 16: Hold at EF
        @(negedge clk);
        sp_sel = 2'b00;

@(posedge clk);
        #1;
        check(8'hEF, 1'b0, "Hold EF");

// Test 17: Reset priority
        @(negedge clk);
        reset = 1;
        sp_sel = 2'b11;
        reg_data = 8'hFF;

@(posedge clk);
        #1;
        check(8'hF0, 1'b0, "Reset priority");

// Test 18: Reset release
        @(negedge clk);
        reset = 0;
        sp_sel = 2'b00;

@(posedge clk);
        #1;
        check(8'hF0, 1'b0, "Reset release");

$display("================================");
        $display("STACK POINTER TEST SUMMARY");
        $display("================================");
        $display("Total Tests  = %0d", tests);
        $display("Total Errors = %0d", errors);

if (errors == 0)
            $display("ALL SP TESTS PASSED!");
        else
            $display("SP TESTS FAILED!");

$finish;
    end

endmodule