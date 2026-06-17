`timescale 1ns/1ps

module tb_divider;
    reg clk = 1'b0;
    reg rst_n = 1'b0;

    reg         u_start = 1'b0;
    reg  [31:0] u_dividend = 32'b0;
    reg  [31:0] u_divisor = 32'b0;
    wire [31:0] u_quotient;
    wire [31:0] u_remainder;
    wire        u_busy;
    wire        u_done;
    wire        u_divide_by_zero;

    reg  signed [31:0] s_dividend = 32'sb0;
    reg  signed [31:0] s_divisor = 32'sb0;
    reg                s_start = 1'b0;
    wire signed [31:0] s_quotient;
    wire signed [31:0] s_remainder;
    wire               s_busy;
    wire               s_done;
    wire               s_divide_by_zero;

    integer errors = 0;
    integer tests = 0;
    integer trace_file;
    integer trace_cycle = 0;
    integer i;
    reg verbose_pass = 1'b1;
    reg trace_enabled = 1'b1;
    reg [31:0] random_a;
    reg [31:0] random_b;

    divider_unsigned_32 dut_unsigned (
        .clk(clk), .rst_n(rst_n), .start(u_start),
        .dividend(u_dividend), .divisor(u_divisor),
        .quotient(u_quotient), .remainder(u_remainder),
        .busy(u_busy), .done(u_done), .divide_by_zero(u_divide_by_zero)
    );

    divider_signed_32 dut_signed (
        .clk(clk), .rst_n(rst_n), .start(s_start),
        .dividend(s_dividend), .divisor(s_divisor),
        .quotient(s_quotient), .remainder(s_remainder),
        .busy(s_busy), .done(s_done), .divide_by_zero(s_divide_by_zero)
    );

    always #5 clk = ~clk;

    always @(negedge clk) begin
        trace_cycle = trace_cycle + 1;
        if (trace_enabled)
            $fwrite(trace_file,
                "%0d,%0d,%0d,%0d,%0d,%08x,%08x,%0d,%0d,%0d,%0d,%08x,%08x\n",
                trace_cycle, u_start, u_busy, u_done, dut_unsigned.count,
                u_quotient, u_remainder,
                s_start, s_busy, s_done, dut_signed.core.count,
                s_quotient, s_remainder);
    end

    task check_unsigned;
        input [31:0] a;
        input [31:0] b;
        reg [31:0] expected_q;
        reg [31:0] expected_r;
        reg expected_div0;
        begin
            tests = tests + 1;
            expected_div0 = (b == 0);
            expected_q = expected_div0 ? 32'hffff_ffff : a / b;
            expected_r = expected_div0 ? a : a % b;

            @(negedge clk);
            u_dividend = a;
            u_divisor = b;
            u_start = 1'b1;
            @(negedge clk);
            u_start = 1'b0;
            wait (u_done == 1'b1);
            #1;

            if (u_quotient !== expected_q || u_remainder !== expected_r ||
                u_divide_by_zero !== expected_div0) begin
                errors = errors + 1;
                $display("FAIL U a=%h b=%h q=%h/%h r=%h/%h div0=%b/%b",
                    a, b, u_quotient, expected_q, u_remainder, expected_r,
                    u_divide_by_zero, expected_div0);
            end else if (verbose_pass) begin
                $display("PASS U a=%h b=%h q=%h r=%h div0=%b",
                    a, b, u_quotient, u_remainder, u_divide_by_zero);
            end
            @(negedge clk);
        end
    endtask

    task check_signed;
        input signed [31:0] a;
        input signed [31:0] b;
        reg signed [31:0] expected_q;
        reg signed [31:0] expected_r;
        reg expected_div0;
        begin
            tests = tests + 1;
            expected_div0 = (b == 0);
            expected_q = expected_div0 ? -32'sd1 : a / b;
            expected_r = expected_div0 ? a : a % b;

            @(negedge clk);
            s_dividend = a;
            s_divisor = b;
            s_start = 1'b1;
            @(negedge clk);
            s_start = 1'b0;
            wait (s_done == 1'b1);
            #1;

            if (s_quotient !== expected_q || s_remainder !== expected_r ||
                s_divide_by_zero !== expected_div0) begin
                errors = errors + 1;
                $display("FAIL S a=%0d b=%0d q=%0d/%0d r=%0d/%0d div0=%b/%b",
                    a, b, s_quotient, expected_q, s_remainder, expected_r,
                    s_divide_by_zero, expected_div0);
            end else if (verbose_pass) begin
                $display("PASS S a=%0d b=%0d q=%0d r=%0d div0=%b",
                    a, b, s_quotient, s_remainder, s_divide_by_zero);
            end
            @(negedge clk);
        end
    endtask

    initial begin
        $dumpfile("divider_wave.vcd");
        $dumpvars(0, tb_divider);
        trace_file = $fopen("divider_trace.csv", "w");
        $fwrite(trace_file,
            "cycle,u_start,u_busy,u_done,u_count,u_q,u_r,s_start,s_busy,s_done,s_count,s_q,s_r\n");

        repeat (3) @(negedge clk);
        rst_n = 1'b1;

        check_unsigned(32'd100, 32'd7);
        check_unsigned(32'hffff_ffff, 32'h0000_ffff);
        check_unsigned(32'h8000_0000, 32'd3);
        check_unsigned(32'd1, 32'd2);
        check_unsigned(32'd0, 32'd12345);
        check_unsigned(32'hdead_beef, 32'd0);

        check_signed(32'sd100, -32'sd7);
        check_signed(-32'sd100, 32'sd7);
        check_signed(-32'sd100, -32'sd7);
        check_signed(32'sd7, 32'sd3);
        check_signed(-32'sd7, 32'sd3);
        check_signed(-32'sd2147483647 - 1, 32'sd1);
        check_signed(-32'sd2147483647 - 1, -32'sd1);
        check_signed(-32'sd123456789, 32'sd0);

        verbose_pass = 1'b0;
        for (i = 0; i < 64; i = i + 1) begin
            random_a = $random;
            random_b = $random;
            check_unsigned(random_a, random_b);
        end
        for (i = 0; i < 64; i = i + 1) begin
            random_a = $random;
            random_b = $random;
            check_signed($signed(random_a), $signed(random_b));
        end

        if (errors == 0)
            $display("ALL TESTS PASSED: %0d cases", tests);
        else
            $display("TESTS FAILED: %0d errors in %0d cases", errors, tests);

        trace_enabled = 1'b0;
        $fclose(trace_file);
        #20;
        $finish;
    end
endmodule
