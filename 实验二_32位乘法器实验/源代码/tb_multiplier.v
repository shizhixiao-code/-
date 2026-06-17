`timescale 1ns/1ps

module tb_multiplier;
    reg clk;
    reg rst_n;

    reg         u_start;
    reg [31:0]  u_a;
    reg [31:0]  u_b;
    wire        u_busy;
    wire        u_done;
    wire [63:0] u_product;

    reg                s_start;
    reg signed [31:0]  s_a;
    reg signed [31:0]  s_b;
    wire               s_busy;
    wire               s_done;
    wire signed [63:0] s_product;

    integer errors;
    integer tests;
    integer i;
    integer trace_u;
    integer trace_s;
    reg [31:0] random_a;
    reg [31:0] random_b;

    multiplier_unsigned_32 dut_unsigned (
        .clk(clk), .rst_n(rst_n), .start(u_start),
        .multiplicand(u_a), .multiplier(u_b),
        .busy(u_busy), .done(u_done), .product(u_product)
    );

    multiplier_signed_32 dut_signed (
        .clk(clk), .rst_n(rst_n), .start(s_start),
        .multiplicand(s_a), .multiplier(s_b),
        .busy(s_busy), .done(s_done), .product(s_product)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task run_unsigned;
        input [31:0] a;
        input [31:0] b;
        input trace_enable;
        reg [63:0] expected;
        integer cycle;
        begin
            expected = a * b;
            @(negedge clk);
            u_a = a;
            u_b = b;
            u_start = 1'b1;
            @(negedge clk);
            u_start = 1'b0;
            cycle = 0;
            if (trace_enable)
                $fwrite(trace_u, "%0d,%016h,%08h,%016h,%b\n",
                        cycle, dut_unsigned.accumulator,
                        dut_unsigned.multiplier_shift,
                        dut_unsigned.multiplicand_shift,
                        dut_unsigned.multiplier_shift[0]);
            while (!u_done) begin
                @(negedge clk);
                cycle = cycle + 1;
                if (trace_enable)
                    $fwrite(trace_u, "%0d,%016h,%08h,%016h,%b\n",
                            cycle, dut_unsigned.accumulator,
                            dut_unsigned.multiplier_shift,
                            dut_unsigned.multiplicand_shift,
                            dut_unsigned.multiplier_shift[0]);
            end
            tests = tests + 1;
            if (u_product !== expected) begin
                errors = errors + 1;
                $display("UNSIGNED FAIL a=%h b=%h got=%h expected=%h",
                         a, b, u_product, expected);
            end else begin
                $display("UNSIGNED PASS a=%h b=%h product=%h cycles=%0d",
                         a, b, u_product, cycle);
            end
        end
    endtask

    task run_signed;
        input signed [31:0] a;
        input signed [31:0] b;
        input trace_enable;
        reg signed [63:0] expected;
        integer cycle;
        begin
            expected = a * b;
            @(negedge clk);
            s_a = a;
            s_b = b;
            s_start = 1'b1;
            @(negedge clk);
            s_start = 1'b0;
            cycle = 0;
            if (trace_enable)
                $fwrite(trace_s, "%0d,%017h,%b,%09h\n",
                        cycle, dut_signed.booth_reg,
                        dut_signed.booth_reg[1:0],
                        dut_signed.booth_reg[65:33]);
            while (!s_done) begin
                @(negedge clk);
                cycle = cycle + 1;
                if (trace_enable)
                    $fwrite(trace_s, "%0d,%017h,%b,%09h\n",
                            cycle, dut_signed.booth_reg,
                            dut_signed.booth_reg[1:0],
                            dut_signed.booth_reg[65:33]);
            end
            tests = tests + 1;
            if (s_product !== expected) begin
                errors = errors + 1;
                $display("SIGNED FAIL a=%0d b=%0d got=%0d expected=%0d",
                         a, b, s_product, expected);
            end else begin
                $display("SIGNED PASS a=%0d b=%0d product=%0d cycles=%0d",
                         a, b, s_product, cycle);
            end
        end
    endtask

    initial begin
        $dumpfile("multiplier_wave.vcd");
        $dumpvars(0, tb_multiplier);
        trace_u = $fopen("unsigned_trace.csv", "w");
        trace_s = $fopen("signed_trace.csv", "w");
        $fwrite(trace_u, "cycle,accumulator,multiplier_shift,multiplicand_shift,q0\n");
        $fwrite(trace_s, "cycle,booth_reg,booth_bits,accumulator\n");

        rst_n = 1'b0;
        u_start = 1'b0;
        s_start = 1'b0;
        u_a = 32'd0;
        u_b = 32'd0;
        s_a = 32'sd0;
        s_b = 32'sd0;
        errors = 0;
        tests = 0;

        repeat (3) @(negedge clk);
        rst_n = 1'b1;

        run_unsigned(32'd13, 32'd11, 1'b1);
        run_unsigned(32'd0, 32'hffffffff, 1'b0);
        run_unsigned(32'hffffffff, 32'hffffffff, 1'b0);
        run_unsigned(32'h80000000, 32'd2, 1'b0);

        run_signed(-32'sd13, 32'sd11, 1'b1);
        run_signed(32'sd13, -32'sd11, 1'b0);
        run_signed(-32'sd13, -32'sd11, 1'b0);
        run_signed(32'sh7fffffff, 32'sh7fffffff, 1'b0);
        run_signed(32'sh80000000, 32'sd1, 1'b0);
        run_signed(32'sh80000000, -32'sd1, 1'b0);

        random_a = 32'h13579bdf;
        random_b = 32'h2468ace1;
        for (i = 0; i < 200; i = i + 1) begin
            random_a = random_a * 32'd1664525 + 32'd1013904223;
            random_b = random_b * 32'd22695477 + 32'd1;
            run_unsigned(random_a, random_b, 1'b0);
            run_signed($signed(random_a), $signed(random_b), 1'b0);
        end

        $fclose(trace_u);
        $fclose(trace_s);
        if (errors == 0)
            $display("ALL TESTS PASSED: %0d cases", tests);
        else
            $display("TESTS FAILED: %0d errors in %0d cases", errors, tests);
        #20;
        $finish;
    end
endmodule
