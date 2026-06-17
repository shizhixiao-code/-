`timescale 1ns/1ps

module divider_unsigned_32 (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,
    input  wire [31:0] dividend,
    input  wire [31:0] divisor,
    output reg  [31:0] quotient,
    output reg  [31:0] remainder,
    output reg         busy,
    output reg         done,
    output reg         divide_by_zero
);
    reg [31:0] divisor_reg;
    reg [31:0] quotient_work;
    reg [32:0] remainder_work;
    reg [5:0]  count;

    wire [32:0] shifted_remainder;
    wire        subtract_enable;
    wire [32:0] remainder_next;
    wire [31:0] quotient_next;

    assign shifted_remainder = {remainder_work[31:0], quotient_work[31]};
    assign subtract_enable = shifted_remainder >= {1'b0, divisor_reg};
    assign remainder_next = subtract_enable
                          ? shifted_remainder - {1'b0, divisor_reg}
                          : shifted_remainder;
    assign quotient_next = {quotient_work[30:0], subtract_enable};

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            quotient       <= 32'b0;
            remainder      <= 32'b0;
            busy           <= 1'b0;
            done           <= 1'b0;
            divide_by_zero <= 1'b0;
            divisor_reg    <= 32'b0;
            quotient_work  <= 32'b0;
            remainder_work <= 33'b0;
            count          <= 6'b0;
        end else begin
            done <= 1'b0;

            if (start && !busy) begin
                divide_by_zero <= (divisor == 32'b0);
                if (divisor == 32'b0) begin
                    quotient  <= 32'hffff_ffff;
                    remainder <= dividend;
                    busy      <= 1'b0;
                    done      <= 1'b1;
                end else begin
                    divisor_reg    <= divisor;
                    quotient_work  <= dividend;
                    remainder_work <= 33'b0;
                    count          <= 6'b0;
                    busy           <= 1'b1;
                end
            end else if (busy) begin
                quotient_work  <= quotient_next;
                remainder_work <= remainder_next;

                if (count == 6'd31) begin
                    quotient  <= quotient_next;
                    remainder <= remainder_next[31:0];
                    busy      <= 1'b0;
                    done      <= 1'b1;
                end else begin
                    count <= count + 1'b1;
                end
            end
        end
    end
endmodule
