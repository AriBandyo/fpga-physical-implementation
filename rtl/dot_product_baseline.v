`timescale 1ns/1ps

// Eight-lane unsigned dot-product datapath.
// Baseline implementation: multiplication + full reduction tree are
// combinational between the input and output register boundaries.
module dot_product_baseline #(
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

    wire [PROD_W-1:0] p0 = a0 * b0;
    wire [PROD_W-1:0] p1 = a1 * b1;
    wire [PROD_W-1:0] p2 = a2 * b2;
    wire [PROD_W-1:0] p3 = a3 * b3;
    wire [PROD_W-1:0] p4 = a4 * b4;
    wire [PROD_W-1:0] p5 = a5 * b5;
    wire [PROD_W-1:0] p6 = a6 * b6;
    wire [PROD_W-1:0] p7 = a7 * b7;

    wire [PROD_W:0] s01 = {1'b0, p0} + {1'b0, p1};
    wire [PROD_W:0] s23 = {1'b0, p2} + {1'b0, p3};
    wire [PROD_W:0] s45 = {1'b0, p4} + {1'b0, p5};
    wire [PROD_W:0] s67 = {1'b0, p6} + {1'b0, p7};

    wire [PROD_W+1:0] q0 = {1'b0, s01} + {1'b0, s23};
    wire [PROD_W+1:0] q1 = {1'b0, s45} + {1'b0, s67};
    wire [ACC_W-1:0] sum_all = {1'b0, q0} + {1'b0, q1};

    always @(posedge clk) begin
        if (rst) begin
            result    <= {ACC_W{1'b0}};
            out_valid <= 1'b0;
        end else begin
            out_valid <= in_valid;
            if (in_valid)
                result <= sum_all;
        end
    end
endmodule
