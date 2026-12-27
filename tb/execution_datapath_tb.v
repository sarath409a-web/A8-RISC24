`timescale 1ns / 1ps
module execution_datapath_tb;
reg clk=0, reset=1;
reg [2:0] read_addr_A=0,read_addr_B=0,write_addr=0;
reg reg_write=0,operand_sel=0;
reg [7:0] immediate_data=0;
reg [2:0] length=0,shift_type=0;
reg [3:0] alu_sel=0;
reg write_NZ=0,write_C=0,write_V=0,carry_sel=0,cpsr_load=0;
reg [2:0] writeback_sel=0;
reg [7:0] external_data=0;
reg [3:0] special_addr=0;
reg special_write=0;
reg [1:0] pc_sel=0,pc_data_sel=0;
reg lr_write=0,lr_sel=0;
reg [1:0] sp_sel=0;
reg [7:0] branch_addr=0;
reg mem_read=0,mem_write=0;
reg [1:0] mem_addr_sel=0;
reg stack_start=0,push_pop=0,stack_lr=0;
reg [7:0] io_input=8'h3C;
wire [7:0] io_output,A,B,B_sh,alu_res,writeback_data,PC,LR,SP;
wire [7:0] special_data,mem_addr,memory_read_data;
wire [3:0] cpsr_out;
wire N,Z,C,V,alu_carry,shifter_carry;
wire stack_busy,stack_done,stack_fault,stack_overflow,stack_underflow;
wire sp_fault,invalid_access,invalid_special_addr;
integer tests=0,errors=0,i;
execution_datapath DUT(
.clk(clk),.reset(reset),.read_addr_A(read_addr_A),.read_addr_B(read_addr_B),
.write_addr(write_addr),.reg_write(reg_write),.operand_sel(operand_sel),
.immediate_data(immediate_data),.length(length),.shift_type(shift_type),.alu_sel(alu_sel),
.write_NZ(write_NZ),.write_C(write_C),.write_V(write_V),.carry_sel(carry_sel),
.cpsr_load(cpsr_load),.writeback_sel(writeback_sel),.external_data(external_data),
.special_addr(special_addr),.special_write(special_write),.pc_sel(pc_sel),
.pc_data_sel(pc_data_sel),.lr_write(lr_write),.lr_sel(lr_sel),.sp_sel(sp_sel),
.branch_addr(branch_addr),.mem_read(mem_read),.mem_write(mem_write),
.mem_addr_sel(mem_addr_sel),.stack_start(stack_start),.push_pop(push_pop),
.stack_lr(stack_lr),.io_input(io_input),.io_output(io_output),.A(A),.B(B),
.B_sh(B_sh),.alu_res(alu_res),.writeback_data(writeback_data),.PC(PC),
.LR(LR),.SP(SP),.special_data(special_data),.mem_addr(mem_addr),
.memory_read_data(memory_read_data),.cpsr_out(cpsr_out),.N(N),.Z(Z),.C(C),.V(V),
.alu_carry(alu_carry),.shifter_carry(shifter_carry),.stack_busy(stack_busy),
.stack_done(stack_done),.stack_fault(stack_fault),.stack_overflow(stack_overflow),
.stack_underflow(stack_underflow),.sp_fault(sp_fault),.invalid_access(invalid_access),
.invalid_special_addr(invalid_special_addr));
always #5 clk=~clk;
task ck8; input [7:0] got,expected; input [255:0] msg; begin
 tests=tests+1;
 if(got !== expected) begin errors=errors+1; $display("FAIL %0s expected=%h got=%h",msg,expected,got); end
 else $display("PASS %0s",msg);
end endtask
task ck1; input got,expected; input [255:0] msg; begin
 tests=tests+1;
 if(got !== expected) begin errors=errors+1; $display("FAIL %0s expected=%b got=%b",msg,expected,got); end
 else $display("PASS %0s",msg);
end endtask
task idle; begin
 reg_write=0;operand_sel=0;immediate_data=0;length=0;shift_type=0;alu_sel=0;
 write_NZ=0;write_C=0;write_V=0;carry_sel=0;cpsr_load=0;
 writeback_sel=0;external_data=0;special_addr=0;special_write=0;
 pc_sel=0;pc_data_sel=0;lr_write=0;lr_sel=0;sp_sel=0;branch_addr=0;
 mem_read=0;mem_write=0;mem_addr_sel=0;stack_start=0;push_pop=0;stack_lr=0;
end endtask
task loadreg; input [2:0] addr; input [7:0] value; begin
 @(negedge clk);idle();write_addr=addr;immediate_data=value;writeback_sel=1;reg_write=1;
 @(posedge clk);#1;reg_write=0;
end endtask
task readreg; input [2:0] addr;input [7:0] value;begin
 read_addr_A=addr;#1;ck8(A,value,"register value");
end endtask
task stackop; input op,lr_target;input [2:0] addr;input expect_fault;
integer count;reg finished;begin
 @(negedge clk);idle();push_pop=op;stack_lr=lr_target;
 read_addr_B=addr;write_addr=addr;stack_start=1;
 @(negedge clk);stack_start=0;count=0;finished=0;
 while(!finished && count<15) begin
  if(stack_done || stack_fault) finished=1;
  else begin @(negedge clk);count=count+1;end
 end
 ck1(finished,1'b1,"stack finishes");
 if(finished) begin ck1(stack_fault,expect_fault,"stack fault expectation");
 if(!expect_fault) ck1(stack_done,1'b1,"stack done");end
 @(posedge clk);#1;
 @(negedge clk);idle();
end endtask
initial begin
 @(posedge clk);#1;reset=0;
 ck8(PC,0,"PC reset");ck8(LR,0,"LR reset");
 ck8(SP,8'hF0,"SP reset");ck8({4'b0,cpsr_out},0,"CPSR reset");
 ck1(invalid_special_addr,0,"idle special address not fault");
 loadreg(0,8'h0A);loadreg(1,8'h05);loadreg(2,8'hA5);loadreg(3,8'h3C);
 readreg(0,8'h0A);readreg(1,8'h05);readreg(2,8'hA5);readreg(3,8'h3C);
 @(negedge clk);idle();read_addr_A=0;read_addr_B=1;alu_sel=0;
 #1;ck8(alu_res,8'h0F,"ADD");alu_sel=2;#1;ck8(alu_res,8'h05,"SUB");
 alu_sel=8;#1;ck8(alu_res,8'h0A,"BIC");
 alu_sel=9;#1;ck8(alu_res,8'h05,"MOV/PASS B");
 alu_sel=10;#1;ck8(alu_res,8'hFA,"MVN");
 alu_sel=11;#1;ck8(alu_res,8'hFB,"NEG");
 alu_sel=12;#1;ck8(alu_res,8'h06,"INC");
 alu_sel=13;#1;ck8(alu_res,8'h04,"DEC");
 alu_sel=9;length=2;shift_type=0;#1;ck8(B_sh,8'h14,"LSL");
 ck8(alu_res,8'h14,"shift writeback source");
 // MRS / MSR LR
 @(negedge clk);idle();read_addr_A=0;special_addr=9;special_write=1;
 @(posedge clk);#1;special_write=0;ck8(LR,8'h0A,"MSR LR");
 @(negedge clk);idle();special_addr=9;writeback_sel=3;write_addr=4;reg_write=1;
 @(posedge clk);#1;reg_write=0;readreg(4,8'h0A);
 // PC register and LR source
 @(negedge clk);idle();read_addr_A=1;pc_sel=3;pc_data_sel=0;
 @(posedge clk);#1;pc_sel=0;ck8(PC,8'h05,"BX register");
 @(negedge clk);idle();pc_sel=3;pc_data_sel=1;
 @(posedge clk);#1;pc_sel=0;ck8(PC,8'h0A,"RET LR");
 @(negedge clk);idle();pc_sel=2;branch_addr=8'h40;
 @(posedge clk);#1;pc_sel=0;ck8(PC,8'h40,"branch target");
 // Direct-address STRI and LDRI: RAM[20]=A5
 @(negedge clk);idle();read_addr_B=2;mem_addr_sel=3;immediate_data=8'h20;mem_write=1;
 #1;ck8(mem_addr,8'h20,"direct address");
 @(posedge clk);#1;mem_write=0;
 mem_read=1;#1;ck8(memory_read_data,8'hA5,"direct RAM read");
 write_addr=5;writeback_sel=2;reg_write=1;
 @(posedge clk);#1;reg_write=0;readreg(5,8'hA5);
 // Base+offset address via ALU: 0A+16=20
 @(negedge clk);idle();read_addr_A=0;operand_sel=1;immediate_data=8'h16;
 mem_addr_sel=0;alu_sel=0;#1;ck8(mem_addr,8'h20,"base offset address");
 // Memory-mapped output
 @(negedge clk);idle();read_addr_B=3;mem_addr_sel=3;immediate_data=8'hF0;mem_write=1;
 @(posedge clk);#1;mem_write=0;ck8(io_output,8'h3C,"I/O output");
 // Invalid IO read must not write destination
 @(negedge clk);idle();mem_addr_sel=3;immediate_data=8'hF2;mem_read=1;
 writeback_sel=2;reg_write=1;write_addr=6;#1;
 ck1(invalid_access,1,"invalid IO detected");
 @(posedge clk);#1;reg_write=0;mem_read=0;readreg(6,0);
 // Invalid special address only on active request
 @(negedge clk);idle();special_addr=12;#1;ck1(invalid_special_addr,0,"inactive special no fault");
 special_write=1;#1;ck1(invalid_special_addr,1,"active invalid special");
 special_write=0;writeback_sel=3;reg_write=1;#1;
 ck1(invalid_special_addr,1,"invalid MRS fault");
 @(posedge clk);#1;reg_write=0;
 // SP direct load protection
 loadreg(7,8'h80);
 @(negedge clk);idle();read_addr_A=7;special_addr=11;special_write=1;
 #1;ck1(sp_fault,1,"invalid SP load fault");
 @(posedge clk);#1;special_write=0;ck8(SP,8'hF0,"invalid SP unchanged");
 // Stack PUSH R2, PUSH R3, POP R5, POP R6
 stackop(0,0,2,0);ck8(SP,8'hEF,"push R2 SP");
 stackop(0,0,3,0);ck8(SP,8'hEE,"push R3 SP");
 stackop(1,0,5,0);readreg(5,8'h3C);
 stackop(1,0,6,0);readreg(6,8'hA5);
 ck8(SP,8'hF0,"stack empty");
 stackop(1,0,7,1);ck8(SP,8'hF0,"underflow no SP change");
 // PUSH LR / overwrite LR / POP LR
 stackop(0,1,0,0);
 @(negedge clk);idle();read_addr_A=1;special_addr=9;special_write=1;
 @(posedge clk);#1;special_write=0;ck8(LR,8'h05,"overwrite LR");
 stackop(1,1,0,0);ck8(LR,8'h0A,"restore LR");
 // Full stack and overflow
 for(i=0;i<48;i=i+1) stackop(0,0,1,0);
 ck8(SP,8'hC0,"full stack");ck1(stack_overflow,1,"full boundary");
 stackop(0,0,1,1);ck8(SP,8'hC0,"overflow no SP change");
 stackop(1,0,5,0);readreg(5,8'h05);ck8(SP,8'hC1,"pop full boundary");
 // Reset
 @(negedge clk);idle();reset=1;
 @(posedge clk);#1;
 ck8(PC,0,"final PC reset");ck8(LR,0,"final LR reset");
 ck8(SP,8'hF0,"final SP reset");ck8({4'b0,cpsr_out},0,"final CPSR reset");
 $display("FINAL DATAPATH TESTS=%0d ERRORS=%0d",tests,errors);
 if(errors==0)$display("ALL DATAPATH TESTS PASSED");
 else $display("DATAPATH TESTS FAILED");
 $finish;
end
initial begin #20000;$display("FAIL timeout");$finish;end
endmodule
