`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 16.10.2026 17:23:24
// Design Name: 
// Module Name: register_file
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

module register_file(
input [7:0] res,
input clk,
input reset,
input reg_write,
input [2:0] read_addr_A,
input [2:0] read_addr_B,
input [2:0] write_addr,
output reg[7:0] A,
output reg [7:0] B
);
reg [7:0] R [0:7];
integer i;
always @(posedge clk)
begin
if (reset) 
begin
for (i=0;i<8;i=i +1)
R[i] <= 8'b0;
end
else if (reg_write)
begin
R[write_addr] <= res;
end
end
always @(*)
begin
A = R[read_addr_A];
B = R[read_addr_B];
end
endmodule




