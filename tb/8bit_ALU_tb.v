`timescale 1ns / 1ps


module tb_ALU_8bit;

reg [7:0] A, B;
reg [3:0] sel;
reg carry_in;

wire [7:0] res;
wire carry, zero, overflow, negative;

integer tests = 0;
integer errors = 0;

ALU_8bit DUT (
.A(A),
.B(B),
.sel(sel),
.carry_in(carry_in),
.res(res),
.carry(carry),
.zero(zero),
.overflow(overflow),
.negative(negative)
);

task automatic check(
input  [3:0] op,
input  [7:0] a_val,
input  [7:0] b_val,
input  cin,
input  [7:0] exp_res,
input  exp_c,
input  exp_v
);
begin
sel = op;
A = a_val;
B = b_val;
carry_in = cin;

#10;
tests=tests+1;

if ((res !== exp_res) ||
(carry !== exp_c) ||
(overflow !== exp_v) ||
(zero !== (exp_res == 8'b0)) ||
(negative !== exp_res[7])) begin

errors= errors+1;

$display(
"FAIL op=%b A=%h B=%h Cin=%b Got=%h C=%b V=%b Expected=%h C=%b V=%b",
op, A, B, cin,
res, carry, overflow,
exp_res, exp_c, exp_v
);

end
else begin
$display(
"PASS op=%b A=%h B=%h Result=%h",
op, A, B, res
);
end
end
endtask

initial begin

// ADD
check(4'h0, 8'd10, 8'd20, 0, 8'd30, 0, 0);
check(4'h0, 8'hFF, 8'h01, 0, 8'h00, 1, 0);
check(4'h0, 8'h7F, 8'h01, 0, 8'h80, 0, 1);

// ADC
check(4'h1, 8'hFF, 8'h00, 1, 8'h00, 1, 0);
check(4'h1, 8'h7F, 8'h00, 1, 8'h80, 0, 1);

// SUB
check(4'h2, 8'd10, 8'd3, 0, 8'd7, 1, 0);
check(4'h2, 8'd3, 8'd10, 0, 8'hF9, 0, 0);

// SBC
check(4'h3, 8'd10, 8'd3, 0, 8'd6, 1, 0);
check(4'h3, 8'd3, 8'd10, 1, 8'hF9, 0, 0);

// RSB
check(4'h4, 8'd3, 8'd10, 0, 8'd7, 1, 0);

// AND, OR, XOR, BIC
check(4'h5, 8'hF0, 8'h0F, 0, 8'h00, 0, 0);
check(4'h6, 8'hF0, 8'h0F, 0, 8'hFF, 0, 0);
check(4'h7, 8'hAA, 8'hFF, 0, 8'h55, 0, 0);
check(4'h8, 8'hF0, 8'h30, 0, 8'hC0, 0, 0);

// PASS B, NOT B
check(4'h9, 8'h00, 8'h55, 0, 8'h55, 0, 0);
check(4'hA, 8'h00, 8'h55, 0, 8'hAA, 0, 0);

// NEG
check(4'hB, 8'h00, 8'd5, 0, 8'hFB, 0, 0);
check(4'hB, 8'h00, 8'h80, 0, 8'h80, 0, 1);

// INC
check(4'hC, 8'h00, 8'h7F, 0, 8'h80, 0, 1);
check(4'hC, 8'h00, 8'hFF, 0, 8'h00, 1, 0);

// DEC
check(4'hD, 8'h00, 8'h00, 0, 8'hFF, 0, 0);
check(4'hD, 8'h00, 8'h80, 0, 8'h7F, 1, 1);

// Reserved
check(4'hE, 8'hFF, 8'hFF, 0, 8'h00, 0, 0);
check(4'hF, 8'hFF, 8'hFF, 0, 8'h00, 0, 0);

$display("--------------------------------");
$display("Total Tests  = %0d", tests);
$display("Total Errors = %0d", errors);

if (errors == 0)
$display("ALL ALU TESTS PASSED!");
else
$display("ALU TESTS FAILED!");

$finish;

end

endmodule