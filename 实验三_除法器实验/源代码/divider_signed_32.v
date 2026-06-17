`timescale 1ns/1ps

module divider_signed_32 (
    input  wire               clk,
    input  wire               rst_n,
    input  wire               start,
    input  wire signed [31:0] dividend,
    input  wire signed [31:0] divisor,
    output reg  signed [31:0] quotient,
    output reg  signed [31:0] remainder,
    output reg                busy,
    output reg                done,
    output reg                divide_by_zero
);
    reg quotient_negative;
    reg remainder_negative;
    reg signed [31:0] original_dividend;

    wire [31:0] dividend_magnitude;
    wire [31:0] divisor_magnitude;
    wire        core_start;
    wire [31:0] core_quotient;
    wire [31:0] core_remainder;
    wire        core_busy;
    wire        core_done;
    wire        core_divide_by_zero;

    assign dividend_magnitude = dividend[31] ? (~dividend + 1'b1) : dividend;
    assign divisor_magnitude  = divisor[31]  ? (~divisor  + 1'b1) : divisor;
    assign core_start = start && !busy;

    divider_unsigned_32 core (
        .clk(clk),
        .rst_n(rst_n),
        .start(core_start),
        .dividend(dividend_magnitude),
        .divisor(divisor_magnitude),
        .quotient(core_quotient),
        .remainder(core_remainder),
        .busy(core_busy),
        .done(core_done),
        .divide_by_zero(core_divide_by_zero)
    );

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            quotient            <= 32'sb0;
            remainder           <= 32'sb0;
            busy                <= 1'b0;
            done                <= 1'b0;
            divide_by_zero      <= 1'b0;
            quotient_negative   <= 1'b0;
            remainder_negative  <= 1'b0;
            original_dividend   <= 32'sb0;
        end else begin
            done <= 1'b0;

            if (core_start) begin
                quotient_negative  <= dividend[31] ^ divisor[31];
                remainder_negative <= dividend[31];
                original_dividend  <= dividend;
                divide_by_zero     <= 1'b0;
                busy               <= 1'b1;
            end

            if (core_done && busy) begin
                if (core_divide_by_zero) begin
                    quotient       <= -32'sd1;
                    remainder      <= original_dividend;
                    divide_by_zero <= 1'b1;
                end else begin
                    quotient <= quotient_negative
                              ? $signed(~core_quotient + 1'b1)
                              : $signed(core_quotient);
                    remainder <= remainder_negative
                               ? $signed(~core_remainder + 1'b1)
                               : $signed(core_remainder);
                    divide_by_zero <= 1'b0;
                end
                busy <= 1'b0;
                done <= 1'b1;
            end
        end
    end
endmodule
