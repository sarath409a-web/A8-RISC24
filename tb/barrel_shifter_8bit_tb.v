`timescale 1ns / 1ps

module tbbarrel_shift_8bit;
reg [7:0] B;
reg [2:0] length;
reg [2:0] shift_type;
reg carry_in;
wire [7:0] B_sh;
wire carry_out;
barrel_shift_8bit DUT (
.B(B),
.length(length),
.shift_type(shift_type),
.carry_in(carry_in),
.B_sh(B_sh),
.carry_out(carry_out)
);
initial begin
B = 8'b10110110;
length = 3'd2;
carry_in = 1'b1;
shift_type = 3'b000;
#10;
shift_type = 3'b001;
#10;
shift_type = 3'b010;
#10;
shift_type = 3'b011;
#10;
shift_type = 3'b100;
#10;
shift_type = 3'b101;
#10;
$finish;
end
endmodule