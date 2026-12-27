`timescale 1ns / 1ps

module cpu_top_tb;
    reg clk, reset;
    reg [7:0] io_input;
    wire [7:0] io_output, PC, LR, SP;
    wire halted, faulted;
    wire [3:0] cpsr_out;
    wire [4:0] state_debug;
    wire [23:0] IR, ER;
    integer tests, errors, cycles, i;

    cpu_top DUT (
        .clk(clk), .reset(reset), .io_input(io_input),
        .io_output(io_output), .halted(halted), .faulted(faulted),
        .PC(PC), .LR(LR), .SP(SP), .cpsr_out(cpsr_out),
        .state_debug(state_debug), .IR(IR), .ER(ER)
    );

    always #5 clk = ~clk;

    task check;
        input ok;
        input [511:0] name;
        begin
            tests = tests + 1;
            if (ok !== 1'b1) begin
                errors = errors + 1;
                $display("FAIL: %0s time=%0t PC=%h IR=%h state=%h", name, $time, PC, IR, state_debug);
            end else $display("PASS: %0s", name);
        end
    endtask

    task check8;
        input [7:0] actual, expected;
        input [511:0] name;
        begin
            if (actual !== expected)
                $display("Expected=%h Actual=%h", expected, actual);
            check(actual === expected, name);
        end
    endtask

    task tick;
        begin @(posedge clk); #1; end
    endtask

    task reset_cpu;
        begin
            @(negedge clk); reset = 1;
            repeat (2) tick;
            check8(PC, 8'h00, "Reset PC");
            check8(LR, 8'h00, "Reset LR");
            check8(SP, 8'hF0, "Reset SP");
            check(cpsr_out === 4'h0, "Reset CPSR");
            check(!halted && !faulted, "Reset clears terminal state");
            @(negedge clk); reset = 0;
        end
    endtask

    task run_until_stop;
        begin
            cycles = 0;
            while (halted !== 1'b1 && faulted !== 1'b1 && cycles < 1000) begin
                tick;
                cycles = cycles + 1;
            end
            check(cycles < 1000, "CPU stops before timeout");
            $display("Cycles=%0d PC=%h IR=%h halted=%b faulted=%b", cycles, PC, IR, halted, faulted);
        end
    endtask

    task clear_rom;
        integer k;
        begin
            for (k=0; k<256; k=k+1)
                DUT.IMEM.memory[k] = 24'hEA0000;
        end
    endtask

    task terminal_hold;
        input expect_fault;
        reg [7:0] saved_pc, saved_lr, saved_sp, saved_io;
        reg [3:0] saved_flags;
        reg [7:0] saved_r [0:7];
        integer k;
        begin
            saved_pc=PC; saved_lr=LR; saved_sp=SP;
            saved_io=io_output; saved_flags=cpsr_out;
            for(k=0;k<8;k=k+1) saved_r[k]=DUT.DATAPATH.RF.R[k];
            repeat(5) tick;
            check(faulted === expect_fault && halted === !expect_fault, "Terminal state persists");
            check(PC===saved_pc && LR===saved_lr && SP===saved_sp && io_output===saved_io && cpsr_out===saved_flags, "Terminal architectural outputs stable");
            for(k=0;k<8;k=k+1) check(DUT.DATAPATH.RF.R[k]===saved_r[k], "Terminal GPR stable");
            check(!DUT.reg_write && !DUT.mem_write && !DUT.ir_write && !DUT.er_write && !DUT.stack_start, "Terminal write controls inactive");
        end
    endtask

    initial begin
        clk=0; reset=1; io_input=8'h3C; tests=0; errors=0; cycles=0;
        // Wait for instruction_memory's initial $readmemh to finish.
        #1;
        $display("TEST 1: Original program.mem demonstration");
        check(DUT.IMEM.memory[0]===24'hE6000A && DUT.IMEM.memory[13]===24'hEA4000, "Expected demonstration ROM loaded");
        reset_cpu;
        run_until_stop;
        check(halted && !faulted, "Demo HALT without fault");
        check8(DUT.DATAPATH.RF.R[0],8'h0B,"R0");
        check8(DUT.DATAPATH.RF.R[1],8'h05,"R1");
        check8(DUT.DATAPATH.RF.R[2],8'h0F,"R2");
        check8(DUT.DATAPATH.RF.R[3],8'h05,"R3");
        check8(DUT.DATAPATH.RF.R[4],8'h0F,"R4");
        check8(DUT.DATAPATH.RF.R[5],8'h0F,"R5");
        check8(DUT.DATAPATH.RF.R[6],8'h0F,"R6");
        check8(DUT.DATAPATH.RF.R[7],8'h00,"R7");
        check8(DUT.DATAPATH.DM.memory[32],8'h0F,"RAM[20]");
        check8(SP,8'hF0,"Balanced stack");
        check8(LR,8'h0B,"BL return address");
        check8(PC,8'h0E,"Correct HALT address");
        check(cpsr_out===4'h6,"CMP NZCV=0110 preserved");
        check(ER===24'h000004,"Extension captured");
        terminal_hold(0);

        $display("TEST 2: Memory mapped IO");
        @(negedge clk); reset=1; clear_rom;
        DUT.IMEM.memory[0]=24'hE800F1; // LDRI R0,[F1]
        DUT.IMEM.memory[1]=24'hE840F0; // STRI R0,[F0]
        DUT.IMEM.memory[2]=24'hEA4000;
        reset_cpu; run_until_stop;
        check(halted && !faulted,"IO program HALT");
        check8(DUT.DATAPATH.RF.R[0],8'h3C,"IO input read");
        check8(io_output,8'h3C,"IO output write");

        $display("TEST 3: Illegal opcode");
        @(negedge clk); reset=1; clear_rom;
        DUT.IMEM.memory[0]=24'hEFC000;
        reset_cpu; run_until_stop;
        check(faulted && !halted,"Illegal opcode faults");
        terminal_hold(1);

        $display("TEST 4: Invalid memory read");
        @(negedge clk); reset=1; clear_rom;
        DUT.IMEM.memory[0]=24'hE60055;
        DUT.IMEM.memory[1]=24'hE800F2;
        reset_cpu; run_until_stop;
        check(faulted && !halted,"Invalid IO read faults");
        check8(DUT.DATAPATH.RF.R[0],8'h55,"Fault preserves destination");
        terminal_hold(1);

        $display("TEST 5: Empty stack POP");
        @(negedge clk); reset=1; clear_rom;
        DUT.IMEM.memory[0]=24'hEC4000;
        reset_cpu; run_until_stop;
        check(faulted && !halted,"Empty POP faults");
        check8(SP,8'hF0,"Underflow preserves SP");
        check8(DUT.DATAPATH.RF.R[0],8'h00,"Underflow preserves destination");
        terminal_hold(1);

        $display("TEST 6: X instruction at FF");
        @(negedge clk); reset=1; clear_rom;
        DUT.IMEM.memory[0]=24'hE8BFC0; // B FF
        DUT.IMEM.memory[255]=24'hEB0000;
        reset_cpu; run_until_stop;
        check(faulted && !halted,"X at FF faults");
        check(ER===24'h000000,"No extension captured across boundary");
        terminal_hold(1);

        $display("================================");
        $display("A8-RISC24 v1.3 CPU TOP TEST");
        $display("Total checks = %0d",tests);
        $display("Total errors = %0d",errors);
        if(errors==0) $display("ALL CPU TOP TESTS PASSED!");
        else $display("CPU TOP TESTS FAILED!");
        $finish;
    end

    initial begin
        #100000;
        errors=errors+1;
        $display("FAIL: Global timeout");
        $finish;
    end
endmodule
