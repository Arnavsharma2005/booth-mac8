// Self-checking testbench. A behavioural model predicts every output and is
// compared with the DUT on every cycle, including idle ones.
`timescale 1ns/1ps
module tb_mac8;
    localparam ACC_W = 20;
    localparam integer MAXV = (1 << (ACC_W-1)) - 1;
    localparam integer MINV = -(1 << (ACC_W-1));

    reg clk = 0, rst_n = 0, in_valid = 0, clear = 0;
    reg signed [7:0] a = 0, b = 0;
    wire out_valid, sat;
    wire signed [ACC_W-1:0] acc;

`ifdef GLS
    mac8 dut (                      // netlist has no parameters
`else
    mac8 #(.ACC_W(ACC_W)) dut (
`endif
        .clk(clk), .rst_n(rst_n), .in_valid(in_valid),
        .clear(clear), .a(a), .b(b), .out_valid(out_valid), .acc(acc), .sat(sat));

    always #5 clk = ~clk;

    // Reference model: a 2-entry delay line, then accumulate on the third edge.
    integer m_prod [0:1];
    reg     m_v [0:1], m_c [0:1];
    integer m_acc, m_next;
    reg     m_sat, m_ov;
    integer errors = 0, checks = 0, n_pos = 0, n_neg = 0, n_clr = 0, n_idle = 0;
    integer k, seed = 32'h1BADF00D;

    task model_reset; begin
        m_prod[0] = 0; m_prod[1] = 0; m_v[0] = 0; m_v[1] = 0;
        m_c[0] = 0; m_c[1] = 0; m_acc = 0; m_sat = 0; m_ov = 0;
    end endtask

    task check; begin
        checks = checks + 1;
        if (out_valid !== m_ov || acc !== m_acc || sat !== m_sat) begin
            errors = errors + 1;
            if (errors <= 10)
                $display("FAIL t=%0t v=%b/%b acc=%0d/%0d sat=%b/%b (dut/model)",
                         $time, out_valid, m_ov, acc, m_acc, sat, m_sat);
        end
    end endtask

    // Drive one cycle on the falling edge, step the model, check after the edge.
    task cycle(input v, input c, input signed [7:0] x, input signed [7:0] y); begin
        @(negedge clk);
        in_valid = v; clear = c; a = x; b = y;
        @(posedge clk);
        m_ov = m_v[1];
        if (m_v[1]) begin
            m_next = (m_c[1] ? 0 : m_acc) + m_prod[1];
            if (m_c[1]) begin m_sat = 0; n_clr = n_clr + 1; end
            if (m_next > MAXV) begin m_next = MAXV; m_sat = 1; n_pos = n_pos + 1; end
            if (m_next < MINV) begin m_next = MINV; m_sat = 1; n_neg = n_neg + 1; end
            m_acc = m_next;
        end
        m_prod[1] = m_prod[0]; m_v[1] = m_v[0]; m_c[1] = m_c[0];
        m_prod[0] = x * y;     m_v[0] = v;      m_c[0] = c;
        if (!v) n_idle = n_idle + 1;
        #1 check;
    end endtask

    task reset_dut; begin
        @(negedge clk); rst_n = 0; in_valid = 0; model_reset;
        #1 check;                       // asynchronous: outputs clear at once
        @(negedge clk); rst_n = 1;
    end endtask

    initial begin
        if ($test$plusargs("vcd")) begin $dumpfile("mac8.vcd"); $dumpvars(0, tb_mac8); end
        model_reset;
        reset_dut;

        // Directed: small dot product 1*2 + 3*4 + (-5)*6 = -16
        cycle(1,1,1,2); cycle(1,0,3,4); cycle(1,0,-5,6);
        repeat (3) cycle(0,0,0,0);
        if (acc !== -16) begin errors = errors + 1; $display("FAIL dot product: %0d", acc); end

        // Directed: saturate high, then low, then recover with clear
        cycle(1,1,-128,-128); repeat (40) cycle(1,0,-128,-128);
        cycle(1,1,-128,127);  repeat (40) cycle(1,0,-128,127);
        cycle(1,1,7,7);       repeat (3)  cycle(0,0,0,0);

        // clear without in_valid must be ignored
        cycle(0,1,9,9); repeat (3) cycle(0,0,0,0);

        // Random traffic with idle gaps and occasional clears
        for (k = 0; k < 100000; k = k + 1)
            cycle(($random(seed) & 3) != 0, ($random(seed) & 63) == 0,
                  $random(seed), $random(seed));

        // Biased traffic, so saturation also happens in random sequences
        for (k = 0; k < 20000; k = k + 1)
            cycle(1, ($random(seed) & 127) == 0,
                  (k & 1024) ? -100 - ($random(seed) & 15) : 100 + ($random(seed) & 15),
                  100 + ($random(seed) & 15));

        // Reset while the pipeline is full
        cycle(1,1,50,50); cycle(1,0,50,50); cycle(1,0,50,50);
        reset_dut;
        repeat (5) cycle(0,0,0,0);

        $display("checks=%0d idle=%0d clears=%0d sat_high=%0d sat_low=%0d",
                 checks, n_idle, n_clr, n_pos, n_neg);
        if (n_pos == 0 || n_neg == 0 || n_clr == 0) begin
            errors = errors + 1; $display("FAIL: a scenario was never exercised");
        end
        if (errors == 0) $display("PASS: mac8");
        else             $display("FAILED: mac8, %0d errors", errors);
        $finish;
    end
endmodule
