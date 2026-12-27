`timescale 1ns / 1ps

module condition_unit_tb;

reg [3:0] cond;
    reg N, Z, C, V;

wire condition_pass;
    wire invalid_condition;

integer tests;
    integer errors;
    integer i;
    integer j;

reg expected_pass;
    reg expected_invalid;

// =====================================
    // DUT INSTANTIATION
    // =====================================

condition_unit DUT (
        .cond(cond),
        .N(N),
        .Z(Z),
        .C(C),
        .V(V),
        .condition_pass(condition_pass),
        .invalid_condition(invalid_condition)
    );

// =====================================
    // REFERENCE CONDITION MODEL
    // =====================================

function expected_condition;
        input [3:0] condition_code;
        input n_flag;
        input z_flag;
        input c_flag;
        input v_flag;

begin
            case (condition_code)

4'h0: expected_condition = z_flag;
                4'h1: expected_condition = !z_flag;

4'h2: expected_condition = c_flag;
                4'h3: expected_condition = !c_flag;

4'h4: expected_condition = n_flag;
                4'h5: expected_condition = !n_flag;

4'h6: expected_condition = v_flag;
                4'h7: expected_condition = !v_flag;

4'h8:
                    expected_condition =
                        c_flag && !z_flag;

4'h9:
                    expected_condition =
                        !c_flag || z_flag;

4'hA:
                    expected_condition =
                        (n_flag == v_flag);

4'hB:
                    expected_condition =
                        (n_flag != v_flag);

4'hC:
                    expected_condition =
                        !z_flag &&
                        (n_flag == v_flag);

4'hD:
                    expected_condition =
                        z_flag ||
                        (n_flag != v_flag);

4'hE:
                    expected_condition = 1'b1;

4'hF:
                    expected_condition = 1'b0;

default:
                    expected_condition = 1'b0;

endcase
        end
    endfunction

// =====================================
    // SELF-CHECKING TASK
    // =====================================

task check;
        input expected_result;
        input expected_fault;

begin
            tests = tests + 1;

if ((condition_pass !== expected_result) ||
                (invalid_condition !== expected_fault)) begin

                errors = errors + 1;

$display(
                    "FAIL Test=%0d COND=%h NZCV=%b%b%b%b",
                    tests, cond, N, Z, C, V
                );

$display(
                    "Expected Pass=%b Invalid=%b",
                    expected_result, expected_fault
                );

$display(
                    "Actual   Pass=%b Invalid=%b",
                    condition_pass, invalid_condition
                );

end
        end
    endtask

// =====================================
    // APPLY ONE TEST CASE
    // =====================================

task apply_test;
        input [3:0] test_cond;
        input [3:0] flags;

begin
            cond = test_cond;

N = flags[3];
            Z = flags[2];
            C = flags[1];
            V = flags[0];

            #2;

expected_pass =
                expected_condition(cond, N, Z, C, V);

expected_invalid =
                (cond == 4'hF);

check(expected_pass, expected_invalid);
        end
    endtask

// =====================================
    // MAIN TEST SEQUENCE
    // =====================================

    initial begin

cond = 4'h0;
        N = 0;
        Z = 0;
        C = 0;
        V = 0;

expected_pass = 0;
        expected_invalid = 0;

tests = 0;
        errors = 0;

// ---------------------------------
        // TEST 1: ALL CONDITIONS AND FLAGS
        // ---------------------------------

        for (i = 0; i < 16; i = i + 1) begin

            for (j = 0; j < 16; j = j + 1) begin

                apply_test(i[3:0], j[3:0]);

end
        end

// ---------------------------------
        // TEST 2: EQUAL / NOT EQUAL
        // ---------------------------------

apply_test(4'h0, 4'b0100); // EQ true
        apply_test(4'h0, 4'b0000); // EQ false

apply_test(4'h1, 4'b0000); // NE true
        apply_test(4'h1, 4'b0100); // NE false

// ---------------------------------
        // TEST 3: UNSIGNED COMPARISONS
        // ---------------------------------

apply_test(4'h8, 4'b0010); // HI true
        apply_test(4'h8, 4'b0110); // HI false

apply_test(4'h9, 4'b0000); // LS true
        apply_test(4'h9, 4'b0010); // LS false

// ---------------------------------
        // TEST 4: SIGNED COMPARISONS
        // ---------------------------------

apply_test(4'hA, 4'b0000); // GE true
        apply_test(4'hA, 4'b1000); // GE false

apply_test(4'hB, 4'b1000); // LT true
        apply_test(4'hB, 4'b0000); // LT false

apply_test(4'hC, 4'b0000); // GT true
        apply_test(4'hC, 4'b0100); // GT false

apply_test(4'hD, 4'b0100); // LE true
        apply_test(4'hD, 4'b0000); // LE false

// ---------------------------------
        // TEST 5: ALWAYS CONDITION
        // ---------------------------------

apply_test(4'hE, 4'b0000);
        apply_test(4'hE, 4'b1111);
        apply_test(4'hE, 4'b1010);
        apply_test(4'hE, 4'b0101);

// ---------------------------------
        // TEST 6: RESERVED CONDITION
        // ---------------------------------

apply_test(4'hF, 4'b0000);
        apply_test(4'hF, 4'b1111);
        apply_test(4'hF, 4'b1010);
        apply_test(4'hF, 4'b0101);

// ---------------------------------
        // FINAL SUMMARY
        // ---------------------------------

$display("================================");
        $display("A8-RISC24 CONDITION UNIT TEST");
        $display("================================");
        $display("Total Tests  = %0d", tests);
        $display("Total Errors = %0d", errors);

if (errors == 0)
            $display("ALL CONDITION TESTS PASSED!");
        else
            $display("CONDITION TESTS FAILED!");

        $display("================================");

$finish;
    end

endmodule