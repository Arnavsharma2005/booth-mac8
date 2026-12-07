// Exhaustive check: all 65,536 signed operand pairs.
`timescale 1ns/1ps
module tb_booth_mult8;
    reg  signed [7:0]  a, b;
    wire signed [15:0] p;
    integer i, j, errors;

    booth_mult8 dut (.a(a), .b(b), .p(p));

    initial begin
        errors = 0;
        for (i = -128; i < 128; i = i + 1)
            for (j = -128; j < 128; j = j + 1) begin
                a = i; b = j; #1;
                if (p !== i * j) begin
                    errors = errors + 1;
                    if (errors <= 10) $display("FAIL %0d * %0d = %0d, got %0d", i, j, i*j, p);
                end
            end
        if (errors == 0) $display("PASS: booth_mult8, 65536 cases");
        else             $display("FAILED: booth_mult8, %0d errors", errors);
        $finish;
    end
endmodule
