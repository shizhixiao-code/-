`timescale 1ns/1ps

module multiplier_signed_32 (
    input  wire               clk,
    input  wire               rst_n,
    input  wire               start,
    input  wire signed [31:0] multiplicand,
    input  wire signed [31:0] multiplier,
    output reg                busy,
    output reg                done,
    output reg signed [63:0]  product
);
    reg signed [65:0] booth_reg;
    reg signed [32:0] multiplicand_ext;
    reg signed [65:0] booth_after_add;
    reg signed [65:0] booth_after_shift;
    reg [5:0] count;

    always @(*) begin
        booth_after_add = booth_reg;
        case (booth_reg[1:0])
            2'b01: booth_after_add[65:33] =
                $signed(booth_reg[65:33]) + multiplicand_ext;
            2'b10: booth_after_add[65:33] =
                $signed(booth_reg[65:33]) - multiplicand_ext;
            default: booth_after_add = booth_reg;
        endcase
        booth_after_shift = $signed(booth_after_add) >>> 1;
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            booth_reg        <= 66'sd0;
            multiplicand_ext <= 33'sd0;
            count            <= 6'd0;
            busy             <= 1'b0;
            done             <= 1'b0;
            product          <= 64'sd0;
        end else begin
            done <= 1'b0;

            if (start && !busy) begin
                booth_reg        <= {33'd0, multiplier, 1'b0};
                multiplicand_ext <= {multiplicand[31], multiplicand};
                count            <= 6'd0;
                busy             <= 1'b1;
            end else if (busy) begin
                booth_reg <= booth_after_shift;

                if (count == 6'd31) begin
                    product <= booth_after_shift[64:1];
                    busy    <= 1'b0;
                    done    <= 1'b1;
                end else begin
                    count <= count + 1'b1;
                end
            end
        end
    end
endmodule
