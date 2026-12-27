`timescale 1ns / 1ps
module control_unit_tb;
reg clk,reset;
reg [5:0] opcode;
reg [3:0] instr_class;
reg [2:0] rd,rn,rm;
reg [3:0] source4,special_addr;
reg [7:0] immediate_data;
reg [2:0] decoded_shift_type,decoded_length;
reg S,needs_extension,illegal,decode_valid,condition_pass;
reg [7:0] PC,A;
reg stack_busy,stack_done,stack_fault,sp_fault,invalid_access,invalid_special_addr;
wire ir_write,er_write,extension_valid;
wire [2:0] read_addr_A,read_addr_B,write_addr;
wire reg_write,operand_sel;
wire [3:0] alu_sel;
wire [2:0] shift_type,length;
wire write_NZ,write_C,write_V,carry_sel,cpsr_load;
wire [2:0] writeback_sel;
wire [1:0] pc_sel,pc_data_sel;
wire lr_write,lr_sel,special_write;
wire [1:0] sp_sel;
wire mem_read,mem_write;
wire [1:0] mem_addr_sel;
wire stack_start,push_pop,stack_lr,halted,faulted;
wire [4:0] state_debug;
integer tests,errors,i;
localparam FETCH=0,DECODE=1,FETCH_EXT=2,DECODE_EXT=3,EXECUTE=4,
           MEM_RD=5,MEM_WB=6,MEM_WR=7,STACK_REQ=8,STACK_WAIT=9,
           STACK_RELEASE=10,HALTED=11,FAULT=12;
control_unit DUT (
.clk(clk),.reset(reset),.opcode(opcode),.instr_class(instr_class),
.rd(rd),.rn(rn),.rm(rm),.source4(source4),.special_addr(special_addr),
.immediate_data(immediate_data),.decoded_shift_type(decoded_shift_type),
.decoded_length(decoded_length),.S(S),.needs_extension(needs_extension),
.illegal(illegal),.decode_valid(decode_valid),.condition_pass(condition_pass),
.PC(PC),.A(A),.stack_busy(stack_busy),.stack_done(stack_done),
.stack_fault(stack_fault),.sp_fault(sp_fault),.invalid_access(invalid_access),
.invalid_special_addr(invalid_special_addr),.ir_write(ir_write),
.er_write(er_write),.extension_valid(extension_valid),
.read_addr_A(read_addr_A),.read_addr_B(read_addr_B),.write_addr(write_addr),
.reg_write(reg_write),.operand_sel(operand_sel),.alu_sel(alu_sel),
.shift_type(shift_type),.length(length),.write_NZ(write_NZ),.write_C(write_C),
.write_V(write_V),.carry_sel(carry_sel),.cpsr_load(cpsr_load),
.writeback_sel(writeback_sel),.pc_sel(pc_sel),.pc_data_sel(pc_data_sel),
.lr_write(lr_write),.lr_sel(lr_sel),.special_write(special_write),
.sp_sel(sp_sel),.mem_read(mem_read),.mem_write(mem_write),
.mem_addr_sel(mem_addr_sel),.stack_start(stack_start),.push_pop(push_pop),
.stack_lr(stack_lr),.halted(halted),.faulted(faulted),.state_debug(state_debug));
always #5 clk=~clk;
task defaults;
begin
opcode=6'h28;instr_class=10;rd=0;rn=0;rm=0;source4=0;special_addr=0;
immediate_data=0;decoded_shift_type=0;decoded_length=0;S=0;
needs_extension=0;illegal=0;decode_valid=1;condition_pass=1;
PC=8'h10;A=0;stack_busy=0;stack_done=0;stack_fault=0;
sp_fault=0;invalid_access=0;invalid_special_addr=0;
end endtask
task check;
input condition;
input [255:0] label;
begin
 tests=tests+1;
 if(condition !== 1'b1) begin
  errors=errors+1;
  $display("FAIL %0d: %0s (state=%0d op=%02h time=%0t)",tests,label,state_debug,opcode,$time);
 end
end endtask
task step;
begin @(posedge clk);#1; end endtask
task restart;
begin
 @(negedge clk);reset=1;defaults();
 step;
 check(state_debug==FETCH,"Reset enters FETCH");
 @(negedge clk);reset=0;#1;
end endtask
task to_execute;
begin
 check(state_debug==FETCH && ir_write && pc_sel==1,"FETCH IR/PC");
 step;check(state_debug==DECODE,"DECODE");
 step;check(state_debug==EXECUTE,"EXECUTE");
end endtask
task opcode_class;
input [5:0] op;
input [3:0] cls;
begin
 @(negedge clk);defaults();opcode=op;instr_class=cls;
end endtask
function [3:0] class_for;
input [5:0] op;
begin
 case(op)
 6'h00,6'h01,6'h02,6'h03,6'h04,6'h08,6'h09,
 6'h0A,6'h0B,6'h0C,6'h0D,6'h0F,6'h10:class_for=0;
 6'h05,6'h06,6'h07,6'h0E,6'h17:class_for=1;
 6'h19,6'h1A,6'h1B,6'h1C,6'h1D:class_for=2;
 6'h18:class_for=3;
 6'h11,6'h12,6'h13,6'h14,6'h15,6'h16:class_for=4;
 6'h1E,6'h1F:class_for=5;
 6'h20,6'h21:class_for=6;
 6'h22,6'h23:class_for=7;
 6'h24:class_for=8;
 6'h26,6'h27:class_for=9;
 6'h25,6'h28,6'h29:class_for=10;
 6'h2A:class_for=11;
 6'h2B:class_for=12;
 6'h2C,6'h2D,6'h2E,6'h2F:class_for=13;
 6'h30,6'h31:class_for=14;
 default:class_for=15;
 endcase
end endfunction
function [3:0] expected_alu;
input [5:0] op;
begin
case(op)
6'h00,6'h09,6'h19,6'h2C:expected_alu=0;
6'h01:expected_alu=1;
6'h02,6'h08,6'h1A,6'h2D:expected_alu=2;
6'h03:expected_alu=3;
6'h04:expected_alu=4;
6'h05:expected_alu=11;
6'h06:expected_alu=12;
6'h07:expected_alu=13;
6'h0A,6'h0F,6'h1B,6'h2E:expected_alu=5;
6'h0B,6'h1C,6'h2F:expected_alu=6;
6'h0C,6'h10,6'h1D:expected_alu=7;
6'h0D:expected_alu=8;
6'h0E:expected_alu=10;
6'h11,6'h12,6'h13,6'h14,6'h15,6'h16,6'h17:expected_alu=9;
default:expected_alu=0;
endcase
end endfunction
task complete_stack;
begin
 step;check(state_debug==STACK_WAIT,"STACK_WAIT");
 @(negedge clk);stack_busy=1;
 step;check(state_debug==STACK_WAIT,"Stack stays busy");
 @(negedge clk);stack_busy=0;stack_done=1;
 step;check(state_debug==STACK_RELEASE,"Stack completion release");
 @(negedge clk);stack_done=0;
 step;check(state_debug==FETCH,"Stack returns FETCH");
end endtask
initial begin
clk=0;reset=0;tests=0;errors=0;defaults();
restart();
// 50 defined opcodes: every primary path, selector and state transition.
for(i=0;i<50;i=i+1) begin
 restart();
 opcode=i[5:0];instr_class=class_for(i[5:0]);
 rd=3;rn=1;rm=2;source4=3;special_addr=4'hA;
 S=1;
 if(i==8 || i==9 || i==15 || i==16) S=1;
 if(i>=44 && i<=47) begin needs_extension=1;decode_valid=0;end
 check(state_debug==FETCH && ir_write,"Opcode FETCH");
 step;check(state_debug==DECODE,"Opcode DECODE");
 if(i>=44 && i<=47) begin
  step;check(state_debug==FETCH_EXT && er_write && pc_sel==1,"X fetch extension");
  step;decode_valid=1;#1;
  check(state_debug==DECODE_EXT && extension_valid,"X decode extension");
 end
 step;
 if(i==41) begin
  check(state_debug==HALTED && halted,"HALT opcode");
 end else if(i==48 || i==49) begin
  check(state_debug==STACK_REQ && stack_start,"Stack opcode request");
  check(push_pop==(i==49),"Stack push/pop direction");
  complete_stack();
 end else begin
  check(state_debug==EXECUTE,"Opcode enters execute");
  if(instr_class==0 || instr_class==1 || instr_class==2 ||
     instr_class==4 || instr_class==13)
    check(alu_sel==expected_alu(i[5:0]),"ALU opcode mapping");
  if(instr_class==2) check(operand_sel,"Immediate operand selected");
  if(instr_class==4 || instr_class==13) begin
    decoded_shift_type=3'd3;decoded_length=3'd2;#1;
    check(shift_type==3 && length==2,"Shift controls");
  end
  if(i==24) check(reg_write && writeback_sel==1,"MOVI writeback");
  if(i==34 || i==35) check(pc_sel==2 && lr_write==(i==35),"B/BL controls");
  if(i==36) check(pc_sel==3 && pc_data_sel==0,"BX register");
  if(i==37) check(pc_sel==3 && pc_data_sel==1,"RET LR");
  if(i==42) check(reg_write && writeback_sel==3,"MRS writeback");
  if(i==43) check(special_write,"MSR write");
  if(instr_class==5 || instr_class==6) begin
    step;
    if(i==30 || i==32) begin
      check(state_debug==MEM_RD && mem_read,"LDR read state");
      check(mem_addr_sel==(instr_class==6 ? 3:0),"LDR address selection");
      step;check(state_debug==MEM_WB && reg_write && writeback_sel==2,"LDR writeback");
    end else begin
      check(state_debug==MEM_WR && mem_write,"STR write state");
      check(mem_addr_sel==(instr_class==6 ? 3:0),"STR address selection");
    end
  end
 end
end
// Conditions: a false condition must skip with no side effects.
restart();opcode=6'h00;instr_class=0;condition_pass=0;
step;step;check(state_debug==FETCH && !reg_write && !mem_write,"Condition false skips");
// Invalid primary encoding.
restart();illegal=1;decode_valid=0;
step;step;check(faulted,"Illegal opcode FAULT");
step;check(faulted && !ir_write && !reg_write && !mem_write,"FAULT sticky and quiet");
// X instruction at last ROM address.
restart();PC=8'hFF;opcode=6'h2C;instr_class=13;needs_extension=1;decode_valid=0;
step;step;check(faulted && !er_write,"X at FF faults without extension fetch");
// X condition false: extension still consumed.
restart();opcode=6'h2C;instr_class=13;needs_extension=1;decode_valid=0;condition_pass=0;
step;step;check(state_debug==FETCH_EXT,"Failed X still fetches extension");
step;decode_valid=1;step;check(state_debug==FETCH,"Failed X skips execute");
// Bad extension.
restart();opcode=6'h2C;instr_class=13;needs_extension=1;decode_valid=0;
step;step;step;illegal=1;step;check(faulted,"Bad extension faults");
// Normal memory read fault.
restart();opcode=6'h1E;instr_class=5;
step;step;step;check(state_debug==MEM_RD,"Memory read fault setup");
@(negedge clk);invalid_access=1;#1;
check(!reg_write,"Faulting memory read no register write");
step;check(faulted,"Invalid LDR faults");
// Normal memory write fault.
restart();opcode=6'h1F;instr_class=5;
step;step;step;check(state_debug==MEM_WR,"Memory write fault setup");
@(negedge clk);invalid_access=1;
step;check(faulted,"Invalid STR faults");
// Stack fault handshake.
restart();opcode=6'h30;instr_class=14;source4=3;
step;step;step;check(state_debug==STACK_WAIT,"Stack fault setup");
@(negedge clk);stack_fault=1;
step;check(faulted,"Stack fault enters FAULT");
// Invalid SP write.
restart();opcode=6'h2B;instr_class=12;special_addr=4'hB;
step;step;check(state_debug==EXECUTE && special_write,"MSR SP request");
sp_fault=1;#1;
check(DUT.next_state==FAULT,"MSR SP invalid next state");
step;check(faulted,"MSR SP invalid enters FAULT");
// MRS reserved special register.
restart();opcode=6'h2A;instr_class=11;special_addr=4'hC;
step;step;step;check(faulted,"Reserved MRS faults");
// Halt stays halted until reset.
restart();opcode=6'h29;instr_class=10;
step;step;check(halted && !ir_write && !reg_write,"HALT entered");
step;check(halted,"HALT sticky");
restart();check(!halted && !faulted,"Reset releases HALT");
$display("========================================");
$display("A8-RISC24 v1.3 CONTROL UNIT TEST");
$display("Total checks = %0d",tests);
$display("Total errors = %0d",errors);
if(errors==0) $display("ALL CONTROL UNIT TESTS PASSED!");
else $display("CONTROL UNIT TESTS FAILED!");
$display("========================================");
$finish;
end
initial begin #20000;$display("FAIL: global timeout");$finish;end
endmodule
