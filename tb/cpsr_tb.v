`timescale 1ns / 1ps


module cpsr_tb;

reg clk = 0;
reg reset;

reg write_NZ;
reg write_C;
reg write_V;

reg negative;
reg zero;
reg carry;
reg overflow;

reg carry_out;
reg carry_sel;

reg cpsr_load;
reg [3:0] cpsr_load_data;

wire N, Z, C, V;
wire [3:0] cpsr_out;

integer tests = 0;
integer errors = 0;

cpsr DUT (
.clk(clk),
.reset(reset),

.write_NZ(write_NZ),
.write_C(write_C),
.write_V(write_V),

.negative(negative),
.zero(zero),
.carry(carry),
.overflow(overflow),

.carry_out(carry_out),
.carry_sel(carry_sel),

.cpsr_load(cpsr_load),
.cpsr_load_data(cpsr_load_data),

.N(N),
.Z(Z),
.C(C),
.V(V),

.cpsr_out(cpsr_out)
);

// 10 ns clock period
always #5 clk = ~clk;

task automatic check(
input  [3:0] expected
);
begin
tests = tests + 1;
#1;

if (cpsr_out !== expected) begin

                errors = errors + 1;

$display(
                    "FAIL Test %0d: Expected=%b Got=%b",
                    tests, expected, cpsr_out
                );
            end
            else begin
                $display(
                    "PASS Test %0d: CPSR=%b",
                    tests, cpsr_out
                );
            end
        end
    endtask

    initial begin

        reset = 1;

write_NZ = 0;
        write_C = 0;
        write_V = 0;

negative = 0;
        zero = 0;
        carry = 0;
        overflow = 0;

carry_out = 0;
        carry_sel = 0;

cpsr_load = 0;
        cpsr_load_data = 0;

// Test 1: Reset
        @(negedge clk);
        reset = 0;
        check(4'b0000);

// Test 2: Update all flags from ALU
        negative = 1;
        zero = 0;
        carry = 1;
        overflow = 1;

write_NZ = 1;
        write_C = 1;
        write_V = 1;
        carry_sel = 0;

@(negedge clk);
        check(4'b1011);

// Test 3: Update N and Z only
        negative = 0;
        zero = 1;

write_NZ = 1;
        write_C = 0;
        write_V = 0;

@(negedge clk);
        check(4'b0111);

// Test 4: Update C from shifter
        write_NZ = 0;
        write_C = 1;
        write_V = 0;

carry_sel = 1;
        carry_out = 0;

@(negedge clk);
        check(4'b0101);

// Test 5: Preserve flags
        write_NZ = 0;
        write_C = 0;
        write_V = 0;

negative = 1;
        zero = 0;
        carry = 1;
        overflow = 0;

@(negedge clk);
        check(4'b0101);

// Test 6: Direct CPSR write
        cpsr_load = 1;
        cpsr_load_data = 4'b1101;

@(negedge clk);
        check(4'b1101);

// Test 7: Direct write priority
        cpsr_load_data = 4'b1010;

write_NZ = 1;
        write_C = 1;
        write_V = 1;

negative = 0;
        zero = 0;
        carry = 0;
        overflow = 0;

@(negedge clk);
        check(4'b1010);

// Test 8: Hold after direct write
        cpsr_load = 0;
        write_NZ = 0;
        write_C = 0;
        write_V = 0;

@(negedge clk);
        check(4'b1010);

// Test 9: Update C from ALU
        write_C = 1;
        carry_sel = 0;
        carry = 0;

@(negedge clk);
        check(4'b1000);

// Test 10: Update V only
        write_C = 0;
        write_V = 1;
        overflow = 1;

@(negedge clk);
        check(4'b1001);

// Test 11: Reset priority
        reset = 1;
        cpsr_load = 1;
        cpsr_load_data = 4'b1111;

@(negedge clk);
        check(4'b0000);

$display("--------------------------------");
        $display("Total Tests  = %0d", tests);
        $display("Total Errors = %0d", errors);

if (errors == 0)
            $display("ALL CPSR TESTS PASSED!");
        else
            $display("CPSR TESTS FAILED!");

        $finish;

    end

endmodule