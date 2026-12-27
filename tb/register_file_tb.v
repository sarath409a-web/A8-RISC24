`timescale 1ns / 1ps

module register_file_tb;

    // DUT inputs
    reg        clk;
    reg        reset;
    reg        reg_write;
    reg  [2:0] read_addr_A;
    reg  [2:0] read_addr_B;
    reg  [2:0] write_addr;
    reg  [7:0] res;

    // DUT outputs
    wire [7:0] A;
    wire [7:0] B;

    integer i;
    integer errors;
    integer tests;

    // Instantiate the device under test
    register_file dut (
        .clk        (clk),
        .reset      (reset),
        .reg_write  (reg_write),
        .read_addr_A(read_addr_A),
        .read_addr_B(read_addr_B),
        .write_addr (write_addr),
        .res        (res),
        .A          (A),
        .B          (B)
    );

    // 10 ns clock (100 MHz)
    initial clk = 0;
    always #5 clk = ~clk;

    // ------------------------------------------------------------
    // Helper tasks
    // ------------------------------------------------------------

    // Compare a value against what we expect and count failures
    task check;
        input [7:0]       actual;
        input [7:0]       expected;
        input [8*40-1:0]  name;
        begin
            tests = tests + 1;
            if (actual !== expected) begin
                errors = errors + 1;
                $display("[FAIL] %0t ns: %0s | got 0x%02h, expected 0x%02h",
                         $time, name, actual, expected);
            end
            else begin
                $display("[PASS] %0t ns: %0s | 0x%02h", $time, name, actual);
            end
        end
    endtask

    // Write one register (inputs change on the falling edge, sampled on the rising edge)
    task write_reg;
        input [2:0] addr;
        input [7:0] data;
        begin
            @(negedge clk);
            write_addr = addr;
            res        = data;
            reg_write  = 1'b1;
            @(negedge clk);
            reg_write  = 1'b0;
        end
    endtask

    // Apply a synchronous reset for one clock cycle
    task do_reset;
        begin
            @(negedge clk);
            reset = 1'b1;
            @(negedge clk);
            reset = 1'b0;
        end
    endtask

    // Read register on port A and check it
    task read_check_A;
        input [2:0]      addr;
        input [7:0]      expected;
        input [8*40-1:0] name;
        begin
            read_addr_A = addr;
            #1;
            check(A, expected, name);
        end
    endtask

    // Read register on port B and check it
    task read_check_B;
        input [2:0]      addr;
        input [7:0]      expected;
        input [8*40-1:0] name;
        begin
            read_addr_B = addr;
            #1;
            check(B, expected, name);
        end
    endtask

    // ------------------------------------------------------------
    // Test sequence
    // ------------------------------------------------------------
    initial begin
        errors      = 0;
        tests       = 0;
        reset       = 0;
        reg_write   = 0;
        read_addr_A = 0;
        read_addr_B = 0;
        write_addr  = 0;
        res         = 0;

        $display("=== register_file testbench start ===");

        // ---- Test 1: reset clears all registers ----
        $display("--- Test 1: reset clears all registers ---");
        do_reset;
        for (i = 0; i < 8; i = i + 1) begin
            read_check_A(i[2:0], 8'h00, "reset: port A reads 0");
            read_check_B(i[2:0], 8'h00, "reset: port B reads 0");
        end

        // ---- Test 2: write every register, then read back ----
        $display("--- Test 2: write and read back all registers ---");
        for (i = 0; i < 8; i = i + 1)
            write_reg(i[2:0], 8'hA0 + i[7:0]);

        for (i = 0; i < 8; i = i + 1) begin
            read_check_A(i[2:0], 8'hA0 + i[7:0], "readback on port A");
            read_check_B(i[2:0], 8'hA0 + i[7:0], "readback on port B");
        end

        // ---- Test 3: both ports read different registers at once ----
        $display("--- Test 3: dual read of different registers ---");
        read_addr_A = 3'd2;
        read_addr_B = 3'd5;
        #1;
        check(A, 8'hA2, "dual read: A = R2");
        check(B, 8'hA5, "dual read: B = R5");

        // ---- Test 4: both ports read the same register ----
        $display("--- Test 4: both ports read the same register ---");
        read_addr_A = 3'd7;
        read_addr_B = 3'd7;
        #1;
        check(A, 8'hA7, "same register: A = R7");
        check(B, 8'hA7, "same register: B = R7");

        // ---- Test 5: reg_write = 0 must not change anything ----
        $display("--- Test 5: no write when reg_write = 0 ---");
        @(negedge clk);
        write_addr = 3'd3;
        res        = 8'hFF;
        reg_write  = 1'b0;
        @(negedge clk);
        read_check_A(3'd3, 8'hA3, "R3 unchanged without reg_write");

        // ---- Test 6: overwrite an existing value ----
        $display("--- Test 6: overwrite a register ---");
        write_reg(3'd3, 8'h5A);
        read_check_A(3'd3, 8'h5A, "R3 overwritten");
        read_check_B(3'd4, 8'hA4, "neighbor R4 untouched");

        // ---- Test 7: read is asynchronous (no clock needed) ----
        $display("--- Test 7: asynchronous read ---");
        read_addr_A = 3'd0;
        #1;
        check(A, 8'hA0, "async read: R0");
        read_addr_A = 3'd1;
        #1;
        check(A, 8'hA1, "async read: address change updates A");

        // ---- Test 8: read-during-write returns old value until the clock edge ----
        $display("--- Test 8: read during write (no bypass) ---");
        @(negedge clk);
        read_addr_A = 3'd6;
        write_addr  = 3'd6;
        res         = 8'h77;
        reg_write   = 1'b1;
        #1;
        check(A, 8'hA6, "old value before clock edge");
        @(negedge clk);
        reg_write = 1'b0;
        #1;
        check(A, 8'h77, "new value after clock edge");

        // ---- Test 9: reset has priority over write ----
        $display("--- Test 9: reset beats write ---");
        @(negedge clk);
        reset      = 1'b1;
        reg_write  = 1'b1;
        write_addr = 3'd4;
        res        = 8'hEE;
        @(negedge clk);
        reset     = 1'b0;
        reg_write = 1'b0;
        read_check_A(3'd4, 8'h00, "R4 cleared, write ignored");

        // ---- Test 10: reset clears everything after data was written ----
        $display("--- Test 10: reset after writes ---");
        for (i = 0; i < 8; i = i + 1)
            write_reg(i[2:0], 8'hC0 + i[7:0]);
        do_reset;
        for (i = 0; i < 8; i = i + 1)
            read_check_A(i[2:0], 8'h00, "all registers cleared by reset");

        // ---- Summary ----
        $display("=== Done: %0d checks, %0d failures ===", tests, errors);
        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $display("SOME TESTS FAILED");

        $finish;
    end

    // Optional waveform dump (works with Icarus Verilog / GTKWave)
    initial begin
        $dumpfile("register_file_tb.vcd");
        $dumpvars(0, register_file_tb);
    end

    // Safety timeout
    initial begin
        #100000;
        $display("[TIMEOUT] simulation took too long");
        $finish;
    end

endmodule