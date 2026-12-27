`timescale 1ns / 1ps


module instruction_memory_tb;

reg [7:0] PC;
wire [23:0] instruction;

integer tests;
integer errors;

instruction_memory DUT (
.PC(PC),
.instruction(instruction)
);

task check_instruction;
input [7:0] address;
input [23:0] expected;

begin
PC = address;
#10;

tests = tests + 1;

if (instruction !== expected) begin
errors = errors + 1;

$display(
"FAIL: PC=%h Expected=%h Got=%h",
PC, expected, instruction
);
end
else begin
$display(
"PASS: PC=%h Instruction=%h",
PC, instruction
);
end
end
endtask

initial begin

PC = 8'h00;
tests = 0;
errors = 0;

// Check loaded program words
check_instruction(8'h00, 24'hE6000A);
check_instruction(8'h01, 24'hE60105);
check_instruction(8'h02, 24'hE000A0);
check_instruction(8'h03, 24'hEB00A0);
check_instruction(8'h04, 24'h000008);
check_instruction(8'h05, 24'hEA0000);
check_instruction(8'h06, 24'hE00000);

// Check unused ROM locations
check_instruction(8'h07, 24'hEA0000);
check_instruction(8'h20, 24'hEA0000);
check_instruction(8'h80, 24'hEA0000);
check_instruction(8'hFF, 24'hEA0000);

$display("--------------------------------");
$display("INSTRUCTION MEMORY TEST SUMMARY");
$display("--------------------------------");
$display("Total Tests  = %0d", tests);
$display("Total Errors = %0d", errors);

if (errors == 0)
$display("ALL INSTRUCTION MEMORY TESTS PASSED!");
else
$display("INSTRUCTION MEMORY TESTS FAILED!");

$display("--------------------------------");

$finish;

end

endmodule