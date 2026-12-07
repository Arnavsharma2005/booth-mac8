// Signed 8x8 multiplier, radix-4 Booth encoding, combinational.
//
// b is scanned in overlapping 3-bit groups. Each group selects one multiple
// of a from {-2a, -a, 0, +a, +2a}, so 8 bits of b need only 4 partial products.
module booth_mult8 (
    input  wire signed [7:0]  a,
    input  wire signed [7:0]  b,
    output wire signed [15:0] p
);
    // Implicit 0 to the right of b[0], needed by the first Booth group.
    wire [8:0] b_ext = {b, 1'b0};

    // Sign-extend a to 16 bits so every partial product is already full width.
    wire signed [15:0] a_ext = {{8{a[7]}}, a};

    wire signed [15:0] pp [0:3];

    genvar i;
    generate
        for (i = 0; i < 4; i = i + 1) begin : g_pp
            wire [2:0] grp = b_ext[2*i+2 : 2*i];

            wire one = grp[1] ^ grp[0];                       // +-a
            wire two = (grp == 3'b011) || (grp == 3'b100);    // +-2a
            wire neg = grp[2] & ~(grp[1] & grp[0]);           // negative multiple

            wire signed [15:0] mag = two ? (a_ext <<< 1) :
                                     one ? a_ext         : 16'sd0;

            // Two's complement negate, then weight by 4^i.
            wire signed [15:0] val = neg ? -mag : mag;
            assign pp[i] = val <<< (2*i);
        end
    endgenerate

    assign p = (pp[0] + pp[1]) + (pp[2] + pp[3]);
endmodule
