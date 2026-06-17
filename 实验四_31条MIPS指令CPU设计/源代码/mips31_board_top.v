`timescale 1ns/1ps

// Generic FPGA wrapper. Pin constraints are board-specific and intentionally
// kept outside this source file.
module mips31_board_top (
    input  wire        clk_100mhz,
    input  wire        reset_n,
    input  wire [2:0]  result_select,
    output reg  [15:0] led,
    output wire [7:0]  pc_debug
);
    reg [23:0] clock_divider = 24'b0;
    always @(posedge clk_100mhz)
        clock_divider <= clock_divider + 1'b1;

    wire cpu_clk = clock_divider[23];
    wire reset = ~reset_n;
    wire [31:0] pc;
    wire [31:0] result_threshold;
    wire [31:0] result_drops;
    wire [31:0] result_eggs_used;
    wire [31:0] result_broken;
    wire [31:0] result_last_broken;

    assign pc_debug = pc[9:2];

    mips31_soc #(.IMEM_FILE("egg_drop_cpu.hex")) cpu_system (
        .clk(cpu_clk),
        .reset(reset),
        .pc(pc),
        .debug_mem0(result_threshold),
        .debug_mem1(result_drops),
        .debug_mem2(result_eggs_used),
        .debug_mem3(result_broken),
        .debug_mem4(result_last_broken)
    );

    always @* begin
        case (result_select)
            3'd0: led = result_threshold[15:0];
            3'd1: led = result_drops[15:0];
            3'd2: led = result_eggs_used[15:0];
            3'd3: led = result_broken[15:0];
            3'd4: led = result_last_broken[15:0];
            default: led = 16'h0000;
        endcase
    end
endmodule
