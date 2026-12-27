`timescale 1ns / 1ps

module link_register_tb;

reg clk;
    reg reset;
    reg lr_write;
    reg lr_sel;

reg [7:0] PC;
    reg [7:0] reg_data;

    wire [7:0] LR;

integer tests;
    integer errors;

// Design Under Test
    link_register DUT (
        .clk(clk),
        .reset(reset),
        .lr_write(lr_write),
        .lr_sel(lr_sel),
        .PC(PC),
        .reg_data(reg_data),
        .LR(LR)
    );

// 10 ns clock period
    always #5 clk = ~clk;

// Self-checking task
    task check;
        input [7:0] expected;
        begin
            tests = tests + 1;

if (LR !== expected) begin
                errors = errors + 1;

$display(
                    "FAIL Test %0d: Expected=%h Got=%h",
                    tests, expected, LR
                );
            end
            else begin
                $display(
                    "PASS Test %0d: LR=%h",
                    tests, LR
                );
            end
        end
    endtask

    initial begin

clk = 0;
        reset = 1;
        lr_write = 0;
        lr_sel = 0;
        PC = 8'h00;
        reg_data = 8'h00;

tests = 0;
        errors = 0;

// Test 1: Synchronous reset
        @(posedge clk);
        #1;
        check(8'h00);

// Test 2: Hold after reset
        @(negedge clk);
        reset = 0;
        lr_write = 0;
        PC = 8'h20;
        reg_data = 8'hAA;

@(posedge clk);
        #1;
        check(8'h00);

// Test 3: Save PC for BL
        @(negedge clk);
        lr_write = 1;
        lr_sel = 0;
        PC = 8'h21;
        reg_data = 8'h99;

@(posedge clk);
        #1;
        check(8'h21);

// Test 4: Hold saved return address
        @(negedge clk);
        lr_write = 0;
        PC = 8'h50;

@(posedge clk);
        #1;
        check(8'h21);

// Test 5: Direct load from register
        @(negedge clk);
        lr_write = 1;
        lr_sel = 1;
        reg_data = 8'h64;
        PC = 8'h30;

@(posedge clk);
        #1;
        check(8'h64);

// Test 6: Another direct load
        @(negedge clk);
        reg_data = 8'hC8;

@(posedge clk);
        #1;
        check(8'hC8);

// Test 7: Save new return address
        @(negedge clk);
        lr_sel = 0;
        PC = 8'h4B;
        reg_data = 8'hFF;

@(posedge clk);
        #1;
        check(8'h4B);

// Test 8: Hold despite input changes
        @(negedge clk);
        lr_write = 0;
        PC = 8'h88;
        reg_data = 8'h11;
        lr_sel = 1;

@(posedge clk);
        #1;
        check(8'h4B);

// Test 9: Direct load zero
        @(negedge clk);
        lr_write = 1;
        lr_sel = 1;
        reg_data = 8'h00;

@(posedge clk);
        #1;
        check(8'h00);

// Test 10: Load maximum value
        @(negedge clk);
        reg_data = 8'hFF;

@(posedge clk);
        #1;
        check(8'hFF);

// Test 11: Reset priority over PC load
        @(negedge clk);
        reset = 1;
        lr_write = 1;
        lr_sel = 0;
        PC = 8'h75;

@(posedge clk);
        #1;
        check(8'h00);

// Test 12: Reset priority over reg_data
        @(negedge clk);
        lr_sel = 1;
        reg_data = 8'hBB;

@(posedge clk);
        #1;
        check(8'h00);

// Test 13: Release reset and load
        @(negedge clk);
        reset = 0;
        lr_write = 1;
        lr_sel = 1;
        reg_data = 8'hA5;

@(posedge clk);
        #1;
        check(8'hA5);

// Test 14: Hold with lr_write disabled
        @(negedge clk);
        lr_write = 0;
        reg_data = 8'h12;
        PC = 8'h34;

@(posedge clk);
        #1;
        check(8'hA5);

// Test 15: Save return address
        @(negedge clk);
        lr_write = 1;
        lr_sel = 0;
        PC = 8'hFE;

@(posedge clk);
        #1;
        check(8'hFE);

// Test 16: Save address FF
        @(negedge clk);
        PC = 8'hFF;

@(posedge clk);
        #1;
        check(8'hFF);

// Test 17: Direct load from register
        @(negedge clk);
        lr_sel = 1;
        reg_data = 8'h42;

@(posedge clk);
        #1;
        check(8'h42);

// Test 18: Hold final value
        @(negedge clk);
        lr_write = 0;
        PC = 8'h10;
        reg_data = 8'h20;

@(posedge clk);
        #1;
        check(8'h42);

// Final summary
        $display("================================");
        $display("LINK REGISTER TEST SUMMARY");
        $display("================================");
        $display("Total Tests  = %0d", tests);
        $display("Total Errors = %0d", errors);

if (errors == 0)
            $display("ALL LR TESTS PASSED!");
        else
            $display("LR TESTS FAILED!");

        $display("================================");

        $finish;

    end

endmodule