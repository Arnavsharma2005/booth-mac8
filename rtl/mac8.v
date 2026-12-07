// Pipelined signed 8-bit multiply-accumulate unit with saturation.
//
// Stage 1: register operands and control
// Stage 2: register the Booth product
// Stage 3: accumulate, clamping on signed overflow
//
// One operation can be accepted every cycle. Counting the edge that samples the
// operands as the first, the result appears on the third clock edge.
//
// clear is sampled with in_valid and starts a new sum: acc = a*b instead of
// acc + a*b. It has no effect when in_valid is low.
module mac8 #(
    parameter ACC_W = 20            // must be at least 17
) (
    input  wire                    clk,
    input  wire                    rst_n,      // asynchronous, active low
    input  wire                    in_valid,
    input  wire                    clear,
    input  wire signed [7:0]       a,
    input  wire signed [7:0]       b,
    output reg                     out_valid,
    output reg  signed [ACC_W-1:0] acc,
    output reg                     sat         // sticky until the next clear
);
    localparam signed [ACC_W-1:0] ACC_MAX = {1'b0, {(ACC_W-1){1'b1}}};
    localparam signed [ACC_W-1:0] ACC_MIN = {1'b1, {(ACC_W-1){1'b0}}};

    // Stage 1
    reg signed [7:0] a_q, b_q;
    reg              v1, clr1;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            a_q  <= 8'sd0;
            b_q  <= 8'sd0;
            v1   <= 1'b0;
            clr1 <= 1'b0;
        end else begin
            v1 <= in_valid;
            if (in_valid) begin         // hold operands when idle: less switching
                a_q  <= a;
                b_q  <= b;
                clr1 <= clear;
            end
        end
    end

    // Stage 2
    wire signed [15:0] prod;
    reg  signed [15:0] prod_q;
    reg                v2, clr2;

    booth_mult8 u_mult (.a(a_q), .b(b_q), .p(prod));

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            prod_q <= 16'sd0;
            v2     <= 1'b0;
            clr2   <= 1'b0;
        end else begin
            v2 <= v1;
            if (v1) begin
                prod_q <= prod;
                clr2   <= clr1;
            end
        end
    end

    // Stage 3: one guard bit makes overflow visible as a sign mismatch.
    wire signed [ACC_W-1:0] base = clr2 ? {ACC_W{1'b0}} : acc;
    wire signed [ACC_W:0]   sum  = {base[ACC_W-1], base}
                                 + {{(ACC_W-15){prod_q[15]}}, prod_q};
    wire                    ovf  = sum[ACC_W] ^ sum[ACC_W-1];

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            acc       <= {ACC_W{1'b0}};
            sat       <= 1'b0;
            out_valid <= 1'b0;
        end else begin
            out_valid <= v2;
            if (v2) begin
                acc <= !ovf ? sum[ACC_W-1:0] : (sum[ACC_W] ? ACC_MIN : ACC_MAX);
                sat <= (clr2 ? 1'b0 : sat) | ovf;
            end
        end
    end
endmodule
