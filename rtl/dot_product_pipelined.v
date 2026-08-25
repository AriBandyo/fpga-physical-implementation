`timescale 1ns/1ps

// Eight-lane unsigned dot-product datapath.
// Timing-optimized implementation: registers are inserted between
// multiplication and each level of the adder-reduction tree.
// Latency from accepted input to out_valid is 4 cycles.
module dot_product_pipelined #(
    parameter DATA_W = 16
) (
    input  wire                     clk,
    input  wire                     rst,
    input  wire                     in_valid,
    input  wire [8*DATA_W-1:0]      a_bus,
    input  wire [8*DATA_W-1:0]      b_bus,
    output reg                      out_valid,
    output reg  [2*DATA_W+2:0]      result
);
    localparam PROD_W = 2*DATA_W;
    localparam ACC_W  = PROD_W + 3;

    wire [DATA_W-1:0] a0 = a_bus[0*DATA_W +: DATA_W];
    wire [DATA_W-1:0] a1 = a_bus[1*DATA_W +: DATA_W];
    wire [DATA_W-1:0] a2 = a_bus[2*DATA_W +: DATA_W];
    wire [DATA_W-1:0] a3 = a_bus[3*DATA_W +: DATA_W];
    wire [DATA_W-1:0] a4 = a_bus[4*DATA_W +: DATA_W];
    wire [DATA_W-1:0] a5 = a_bus[5*DATA_W +: DATA_W];
    wire [DATA_W-1:0] a6 = a_bus[6*DATA_W +: DATA_W];
    wire [DATA_W-1:0] a7 = a_bus[7*DATA_W +: DATA_W];

    wire [DATA_W-1:0] b0 = b_bus[0*DATA_W +: DATA_W];
    wire [DATA_W-1:0] b1 = b_bus[1*DATA_W +: DATA_W];
    wire [DATA_W-1:0] b2 = b_bus[2*DATA_W +: DATA_W];
    wire [DATA_W-1:0] b3 = b_bus[3*DATA_W +: DATA_W];
    wire [DATA_W-1:0] b4 = b_bus[4*DATA_W +: DATA_W];
    wire [DATA_W-1:0] b5 = b_bus[5*DATA_W +: DATA_W];
    wire [DATA_W-1:0] b6 = b_bus[6*DATA_W +: DATA_W];
    wire [DATA_W-1:0] b7 = b_bus[7*DATA_W +: DATA_W];

    // Stage 1: eight multipliers.
    reg [PROD_W-1:0] p0_r, p1_r, p2_r, p3_r;
    reg [PROD_W-1:0] p4_r, p5_r, p6_r, p7_r;
    reg v1;

    // Stage 2: four pairwise sums.
    reg [PROD_W:0] s01_r, s23_r, s45_r, s67_r;
    reg v2;

    // Stage 3: two partial sums.
    reg [PROD_W+1:0] q0_r, q1_r;
    reg v3;

    always @(posedge clk) begin
        if (rst) begin
            p0_r <= {PROD_W{1'b0}}; p1_r <= {PROD_W{1'b0}};
            p2_r <= {PROD_W{1'b0}}; p3_r <= {PROD_W{1'b0}};
            p4_r <= {PROD_W{1'b0}}; p5_r <= {PROD_W{1'b0}};
            p6_r <= {PROD_W{1'b0}}; p7_r <= {PROD_W{1'b0}};
            s01_r <= {(PROD_W+1){1'b0}};
            s23_r <= {(PROD_W+1){1'b0}};
            s45_r <= {(PROD_W+1){1'b0}};
            s67_r <= {(PROD_W+1){1'b0}};
            q0_r <= {(PROD_W+2){1'b0}};
            q1_r <= {(PROD_W+2){1'b0}};
            result <= {ACC_W{1'b0}};
            v1 <= 1'b0;
            v2 <= 1'b0;
            v3 <= 1'b0;
            out_valid <= 1'b0;
        end else begin
            v1 <= in_valid;
            v2 <= v1;
            v3 <= v2;
            out_valid <= v3;

            if (in_valid) begin
                p0_r <= a0 * b0; p1_r <= a1 * b1;
                p2_r <= a2 * b2; p3_r <= a3 * b3;
                p4_r <= a4 * b4; p5_r <= a5 * b5;
                p6_r <= a6 * b6; p7_r <= a7 * b7;
            end

            if (v1) begin
                s01_r <= {1'b0, p0_r} + {1'b0, p1_r};
                s23_r <= {1'b0, p2_r} + {1'b0, p3_r};
                s45_r <= {1'b0, p4_r} + {1'b0, p5_r};
                s67_r <= {1'b0, p6_r} + {1'b0, p7_r};
            end

            if (v2) begin
                q0_r <= {1'b0, s01_r} + {1'b0, s23_r};
                q1_r <= {1'b0, s45_r} + {1'b0, s67_r};
            end

            if (v3)
                result <= {1'b0, q0_r} + {1'b0, q1_r};
        end
    end
endmodule
