`timescale 1ns / 1ps

module data_memory_tb;

reg clk;
    reg reset;
    reg mem_read;
    reg mem_write;

reg [7:0] address;
    reg [7:0] write_data;
    reg [7:0] io_input;

wire [7:0] read_data;
    wire [7:0] io_output;

wire ram_select;
    wire stack_select;
    wire io_select;
    wire invalid_io;
    wire invalid_access;

integer tests;
    integer errors;

data_memory DUT (
        .clk(clk),
        .reset(reset),

.mem_read(mem_read),
        .mem_write(mem_write),

.address(address),
        .write_data(write_data),
        .read_data(read_data),

.io_input(io_input),
        .io_output(io_output),

.ram_select(ram_select),
        .stack_select(stack_select),
        .io_select(io_select),
        .invalid_io(invalid_io),
        .invalid_access(invalid_access)
    );

// 10 ns clock
    always #5 clk = ~clk;

// ---------------------------------
    // Self-checking tasks
    // ---------------------------------

task check8;
        input [7:0] actual;
        input [7:0] expected;
        input [255:0] description;
        begin
            tests = tests + 1;

if (actual !== expected) begin
                errors = errors + 1;
                $display("FAIL: %0s Expected=%h Got=%h",
                         description, expected, actual);
            end
            else
                $display("PASS: %0s = %h",
                         description, actual);
        end
    endtask

task check1;
        input actual;
        input expected;
        input [255:0] description;
        begin
            tests = tests + 1;

if (actual !== expected) begin
                errors = errors + 1;
                $display("FAIL: %0s Expected=%b Got=%b",
                         description, expected, actual);
            end
            else
                $display("PASS: %0s = %b",
                         description, actual);
        end
    endtask

task write_memory;
        input [7:0] addr;
        input [7:0] value;
        begin
            @(negedge clk);
            address = addr;
            write_data = value;
            mem_write = 1;
            mem_read = 0;

@(posedge clk);
            #1;
            mem_write = 0;
        end
    endtask

task read_memory;
        input [7:0] addr;
        input [7:0] expected;
        begin
            @(negedge clk);
            address = addr;
            mem_read = 1;
            mem_write = 0;

#1;
            check8(read_data, expected,
                   "Memory Read");
        end
    endtask

    initial begin

clk = 0;
        reset = 1;

mem_read = 0;
        mem_write = 0;

address = 0;
        write_data = 0;
        io_input = 8'h3C;

tests = 0;
        errors = 0;

// Test 1: Reset
        @(posedge clk);
        #1;
        reset = 0;

check8(io_output, 8'h00,
               "I/O Reset");

// Test 2: Initial RAM
        read_memory(8'h00, 8'h00);

// Test 3: General RAM
        write_memory(8'h10, 8'hA5);
        read_memory(8'h10, 8'hA5);

// Test 4: Another RAM location
        write_memory(8'h20, 8'h5A);
        read_memory(8'h20, 8'h5A);

// Test 5: RAM independence
        read_memory(8'h10, 8'hA5);

// Test 6: Last general RAM address
        write_memory(8'hBF, 8'h77);
        read_memory(8'hBF, 8'h77);

// Test 7: Stack RAM upper address
        write_memory(8'hEF, 8'h55);
        read_memory(8'hEF, 8'h55);

// Test 8: Stack RAM lower address
        write_memory(8'hC0, 8'h99);
        read_memory(8'hC0, 8'h99);

// Test 9: Stack selection
        address = 8'hEF;
        #1;
        check1(stack_select, 1'b1,
               "Stack Select");

// Test 10: General RAM selection
        address = 8'h20;
        #1;
        check1(ram_select, 1'b1,
               "RAM Select");

check1(stack_select, 1'b0,
               "Not Stack Region");

// Test 11: I/O output write
        write_memory(8'hF0, 8'hCC);
        check8(io_output, 8'hCC,
               "I/O Output Write");

        read_memory(8'hF0, 8'hCC);

// Test 12: I/O input read
        read_memory(8'hF1, 8'h3C);

// Test 13: Input change
        io_input = 8'h81;
        read_memory(8'hF1, 8'h81);

// Test 14: Invalid I/O read
        @(negedge clk);
        address = 8'hF2;
        mem_read = 1;
        mem_write = 0;
        #1;

check1(invalid_io, 1'b1,
               "Unmapped I/O");

check1(invalid_access, 1'b1,
               "Invalid Read Detected");

check8(read_data, 8'h00,
               "Invalid Read Blocked");

// Test 15: Invalid I/O write
        @(negedge clk);
        address = 8'hF3;
        write_data = 8'hFF;
        mem_read = 0;
        mem_write = 1;
        #1;

check1(invalid_access, 1'b1,
               "Invalid Write Detected");

@(posedge clk);
        #1;
        mem_write = 0;

check8(io_output, 8'hCC,
               "Invalid Write Blocked");

// Test 16: Write to read-only F1
        @(negedge clk);
        address = 8'hF1;
        write_data = 8'hAA;
        mem_read = 0;
        mem_write = 1;
        #1;

check1(invalid_access, 1'b1,
               "Read-only Write Fault");

@(posedge clk);
        #1;
        mem_write = 0;

        read_memory(8'hF1, 8'h81);

// Test 17: Valid I/O write
        write_memory(8'hF0, 8'h55);

check8(io_output, 8'h55,
               "Valid I/O Write");

// Test 18: Read disable
        @(negedge clk);
        address = 8'h10;
        mem_read = 0;
        mem_write = 0;
        #1;

check8(read_data, 8'h00,
               "Read Disabled");

check1(invalid_access, 1'b0,
               "No Active Fault");

// Test 19: Write disable
        @(negedge clk);
        address = 8'h10;
        write_data = 8'hFF;
        mem_write = 0;

@(posedge clk);
        #1;

        read_memory(8'h10, 8'hA5);

// Test 20: Reset preserves RAM
        @(negedge clk);
        reset = 1;
        mem_read = 0;
        mem_write = 0;

@(posedge clk);
        #1;
        reset = 0;

        read_memory(8'h10, 8'hA5);

check8(io_output, 8'h00,
               "I/O Reset Again");

// Test 21: Last I/O address
        @(negedge clk);
        address = 8'hFF;
        mem_read = 1;
        mem_write = 0;
        #1;

check1(io_select, 1'b1,
               "I/O Select FF");

check1(invalid_io, 1'b1,
               "Invalid I/O FF");

check1(invalid_access, 1'b1,
               "Invalid Access FF");

// Test 22: Idle invalid address
        mem_read = 0;
        mem_write = 0;
        #1;

check1(invalid_access, 1'b0,
               "Idle No Fault");

// Final summary
        $display("================================");
        $display("DATA MEMORY V1.2 TEST SUMMARY");
        $display("================================");
        $display("Total Tests  = %0d", tests);
        $display("Total Errors = %0d", errors);

if (errors == 0)
            $display("ALL DATA MEMORY TESTS PASSED!");
        else
            $display("DATA MEMORY TESTS FAILED!");

        $display("================================");

$finish;
    end

endmodule