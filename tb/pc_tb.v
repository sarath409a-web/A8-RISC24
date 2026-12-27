
`timescale 1ns / 1ps

module program_counter_tb;

    reg clk;
    reg reset;
    reg [1:0] pc_sel;
    reg [7:0] branch_addr;
    reg [7:0] reg_data;

    wire [7:0] PC;

    integer tests;
    integer errors;

    // Design Under Test
    program_counter DUT (
        .clk(clk),
        .reset(reset),
        .pc_sel(pc_sel),
        .branch_addr(branch_addr),
        .reg_data(reg_data),
        .PC(PC)
    );

    // Clock period = 10 ns
    always #5 clk = ~clk;

    // Self-checking task
    task check;
        input [7:0] expected;
        begin
            tests = tests + 1;

            if (PC !== expected) begin
                errors = errors + 1;

                $display(
                    "FAIL Test %0d: Expected=%h Got=%h",
                    tests, expected, PC
                );
            end
            else begin
                $display(
                    "PASS Test %0d: PC=%h",
                    tests, PC
                );
            end
        end
    endtask

    initial begin

        clk = 0;
        reset = 1;
        pc_sel = 2'b00;
        branch_addr = 8'h00;
        reg_data = 8'h00;

        tests = 0;
        errors = 0;

        // Test 1: Synchronous Reset
        @(posedge clk);
        #1;
        check(8'h00);

        // Test 2: Hold PC
        @(negedge clk);
        reset = 0;
        pc_sel = 2'b00;

        @(posedge clk);
        #1;
        check(8'h00);

        // Test 3: Increment PC
        @(negedge clk);
        pc_sel = 2'b01;

        @(posedge clk);
        #1;
        check(8'h01);

        // Test 4: Increment again
        @(posedge clk);
        #1;
        check(8'h02);

        // Test 5: Hold after increment
        @(negedge clk);
        pc_sel = 2'b00;

        @(posedge clk);
        #1;
        check(8'h02);

        // Test 6: Branch to address 25
        @(negedge clk);
        pc_sel = 2'b10;
        branch_addr = 8'h19;

        @(posedge clk);
        #1;
        check(8'h19);

        // Test 7: Hold branch address
        @(negedge clk);
        pc_sel = 2'b00;

        @(posedge clk);
        #1;
        check(8'h19);

        // Test 8: Load PC from register
        @(negedge clk);
        pc_sel = 2'b11;
        reg_data = 8'h64;

        @(posedge clk);
        #1;
        check(8'h64);

        // Test 9: Load another register value
        @(negedge clk);
        reg_data = 8'hA5;

        @(posedge clk);
        #1;
        check(8'hA5);

        // Test 10: Increment loaded PC
        @(negedge clk);
        pc_sel = 2'b01;

        @(posedge clk);
        #1;
        check(8'hA6);

        // Test 11: Branch to FF
        @(negedge clk);
        pc_sel = 2'b10;
        branch_addr = 8'hFF;

        @(posedge clk);
        #1;
        check(8'hFF);

        // Test 12: PC wraparound
        @(negedge clk);
        pc_sel = 2'b01;

        @(posedge clk);
        #1;
        check(8'h00);

        // Test 13: Load zero from register
        @(negedge clk);
        pc_sel = 2'b11;
        reg_data = 8'h00;

        @(posedge clk);
        #1;
        check(8'h00);

        // Test 14: Branch to zero
        @(negedge clk);
        pc_sel = 2'b10;
        branch_addr = 8'h00;

        @(posedge clk);
        #1;
        check(8'h00);

        // Test 15: Reset priority over branch
        @(negedge clk);
        reset = 1;
        pc_sel = 2'b10;
        branch_addr = 8'h75;

        @(posedge clk);
        #1;
        check(8'h00);

        // Test 16: Reset priority over register load
        @(negedge clk);
        pc_sel = 2'b11;
        reg_data = 8'hCC;

        @(posedge clk);
        #1;
        check(8'h00);

        // Test 17: Reset priority over increment
        @(negedge clk);
        pc_sel = 2'b01;

        @(posedge clk);
        #1;
        check(8'h00);

        // Test 18: Release reset and increment
        @(negedge clk);
        reset = 0;
        pc_sel = 2'b01;

        @(posedge clk);
        #1;
        check(8'h01);

        // Test 19: Hold despite input changes
        @(negedge clk);
        pc_sel = 2'b00;
        branch_addr = 8'hAA;
        reg_data = 8'hBB;

        @(posedge clk);
        #1;
        check(8'h01);

        // Test 20: Register load after reset
        @(negedge clk);
        pc_sel = 2'b11;
        reg_data = 8'h4D;

        @(posedge clk);
        #1;
        check(8'h4D);

        // Test 21: Branch overrides register data
        @(negedge clk);
        pc_sel = 2'b10;
        branch_addr = 8'h32;
        reg_data = 8'h99;

        @(posedge clk);
        #1;
        check(8'h32);

        // Test 22: Register load overrides branch data
        @(negedge clk);
        pc_sel = 2'b11;
        branch_addr = 8'h77;
        reg_data = 8'hE0;

        @(posedge clk);
        #1;
        check(8'hE0);

        // Test 23: Hold final PC
        @(negedge clk);
        pc_sel = 2'b00;

        @(posedge clk);
        #1;
        check(8'hE0);

        // Final summary
        $display("================================");
        $display("PROGRAM COUNTER TEST SUMMARY");
        $display("================================");
        $display("Total Tests  = %0d", tests);
        $display("Total Errors = %0d", errors);

        if (errors == 0)
            $display("ALL PC TESTS PASSED!");
        else
            $display("PC TESTS FAILED!");

        $display("================================");

        $finish;

    end

endmodule
