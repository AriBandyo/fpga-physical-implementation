`timescale 1ns/1ps

module tb_dot_product;
    localparam DATA_W = 16;
    localparam ACC_W  = 2*DATA_W + 3;

    reg clk = 0;
    reg rst = 1;
    reg in_valid = 0;
    reg [8*DATA_W-1:0] a_bus = 0;
    reg [8*DATA_W-1:0] b_bus = 0;

    wire base_valid;
    wire pipe_valid;
    wire [ACC_W-1:0] base_result;
    wire [ACC_W-1:0] pipe_result;

    integer i;
    integer errors = 0;
    integer tx_count = 0;
    reg [ACC_W-1:0] expected [0:63];
    integer base_head = 0;
    integer pipe_head = 0;

    dot_product_baseline #(.DATA_W(DATA_W)) u_base (
        .clk(clk), .rst(rst), .in_valid(in_valid),
        .a_bus(a_bus), .b_bus(b_bus),
        .out_valid(base_valid), .result(base_result)
    );

    dot_product_pipelined #(.DATA_W(DATA_W)) u_pipe (
        .clk(clk), .rst(rst), .in_valid(in_valid),
        .a_bus(a_bus), .b_bus(b_bus),
        .out_valid(pipe_valid), .result(pipe_result)
    );

    always #5 clk = ~clk;

    function automatic [ACC_W-1:0] dot_ref;
        input [8*DATA_W-1:0] aa;
        input [8*DATA_W-1:0] bb;
        integer k;
        reg [ACC_W-1:0] acc;
        reg [DATA_W-1:0] av, bv;
        reg [2*DATA_W-1:0] prod;
        begin
            acc = 0;
            for (k = 0; k < 8; k = k + 1) begin
                av = aa[k*DATA_W +: DATA_W];
                bv = bb[k*DATA_W +: DATA_W];
                prod = av * bv;
                acc = acc + prod;
            end
            dot_ref = acc;
        end
    endfunction

    task automatic drive_vector;
        input [8*DATA_W-1:0] aa;
        input [8*DATA_W-1:0] bb;
        begin
            @(negedge clk);
            a_bus = aa;
            b_bus = bb;
            in_valid = 1'b1;
            expected[tx_count] = dot_ref(aa, bb);
            tx_count = tx_count + 1;
        end
    endtask

    always @(posedge clk) begin
        if (!rst && base_valid) begin
            if (base_result !== expected[base_head]) begin
                $display("BASE mismatch tx=%0d got=%0d exp=%0d", base_head, base_result, expected[base_head]);
                errors = errors + 1;
            end
            base_head = base_head + 1;
        end

        if (!rst && pipe_valid) begin
            if (pipe_result !== expected[pipe_head]) begin
                $display("PIPE mismatch tx=%0d got=%0d exp=%0d", pipe_head, pipe_result, expected[pipe_head]);
                errors = errors + 1;
            end
            pipe_head = pipe_head + 1;
        end
    end

    initial begin
        repeat (3) @(posedge clk);
        @(negedge clk);
        rst = 0;

        drive_vector({16'd8,16'd7,16'd6,16'd5,16'd4,16'd3,16'd2,16'd1},
                     {16'd1,16'd2,16'd3,16'd4,16'd5,16'd6,16'd7,16'd8});
        drive_vector({8{16'd3}}, {8{16'd7}});
        drive_vector({8{16'hffff}}, {8{16'd1}});

        for (i = 0; i < 20; i = i + 1) begin
            drive_vector({$urandom,$urandom,$urandom,$urandom},
                         {$urandom,$urandom,$urandom,$urandom});
        end

        @(negedge clk);
        in_valid = 0;
        a_bus = 0;
        b_bus = 0;

        repeat (8) @(posedge clk);

        if (base_head != tx_count) begin
            $display("BASE count mismatch got=%0d exp=%0d", base_head, tx_count);
            errors = errors + 1;
        end
        if (pipe_head != tx_count) begin
            $display("PIPE count mismatch got=%0d exp=%0d", pipe_head, tx_count);
            errors = errors + 1;
        end

        if (errors == 0) begin
            $display("PASS: %0d transactions matched in baseline and pipelined designs", tx_count);
            $finish;
        end else begin
            $fatal(1, "FAIL: %0d errors", errors);
        end
    end
endmodule
