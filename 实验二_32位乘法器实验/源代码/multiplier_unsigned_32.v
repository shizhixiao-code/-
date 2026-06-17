`timescale 1ns/1ps

module multiplier_unsigned_32 (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,
    input  wire [31:0] multiplicand,
    input  wire [31:0] multiplier,
    output reg         busy,
    output reg         done,
    output reg  [63:0] product
);
    reg [63:0] accumulator;
    reg [63:0] multiplicand_shift;
    reg [31:0] multiplier_shift;
    reg [5:0]  count;

    wire [63:0] accumulated_value = accumulator +
        (multiplier_shift[0] ? multiplicand_shift : 64'd0);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            accumulator        <= 64'd0;
            multiplicand_shift <= 64'd0;
            multiplier_shift   <= 32'd0;
            count              <= 6'd0;
            busy               <= 1'b0;
            done               <= 1'b0;
            product            <= 64'd0;
        end else begin
            done <= 1'b0;

            if (start && !busy) begin
                accumulator        <= 64'd0;
                multiplicand_shift <= {32'd0, multiplicand};
                multiplier_shift   <= multiplier;
                count              <= 6'd0;
                busy               <= 1'b1;
            end else if (busy) begin
                accumulator        <= accumulated_value;
                multiplicand_shift <= multiplicand_shift << 1;
                multiplier_shift   <= multiplier_shift >> 1;

                if (count == 6'd31) begin
                    product <= accumulated_value;
                    busy    <= 1'b0;
                    done    <= 1'b1;
                end else begin
                    count <= count + 1'b1;
                end
            end
        end
    end
endmodule
