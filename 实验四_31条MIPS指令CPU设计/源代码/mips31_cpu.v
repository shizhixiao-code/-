`timescale 1ns/1ps

module mips31_cpu (
    input  wire        clk,
    input  wire        reset,
    input  wire [31:0] instr,
    input  wire [31:0] mem_read_data,
    output reg  [31:0] pc,
    output reg  [31:0] alu_result,
    output wire [31:0] mem_write_data,
    output reg         mem_write,
    output reg         reg_write,
    output reg  [4:0]  reg_write_addr,
    output reg  [31:0] reg_write_data,
    output reg         branch_taken,
    output reg         jump_taken
);
    reg [31:0] regs [0:31];
    integer i;

    wire [5:0] op    = instr[31:26];
    wire [4:0] rs    = instr[25:21];
    wire [4:0] rt    = instr[20:16];
    wire [4:0] rd    = instr[15:11];
    wire [4:0] shamt = instr[10:6];
    wire [5:0] funct = instr[5:0];

    wire [31:0] rs_data = (rs == 0) ? 32'b0 : regs[rs];
    wire [31:0] rt_data = (rt == 0) ? 32'b0 : regs[rt];
    wire [31:0] sign_imm = {{16{instr[15]}}, instr[15:0]};
    wire [31:0] zero_imm = {16'b0, instr[15:0]};
    wire [31:0] pc_plus4 = pc + 32'd4;
    wire [31:0] branch_target = pc_plus4 + (sign_imm << 2);
    wire [31:0] jump_target = {pc_plus4[31:28], instr[25:0], 2'b00};

    reg [31:0] next_pc;
    reg        load_from_mem;

    assign mem_write_data = rt_data;

    always @* begin
        alu_result    = 32'b0;
        mem_write     = 1'b0;
        reg_write     = 1'b0;
        reg_write_addr = 5'b0;
        reg_write_data = 32'b0;
        branch_taken  = 1'b0;
        jump_taken    = 1'b0;
        load_from_mem = 1'b0;
        next_pc       = pc_plus4;

        case (op)
            6'h00: begin
                reg_write_addr = rd;
                case (funct)
                    6'h20, 6'h21: begin // add, addu
                        alu_result = rs_data + rt_data;
                        reg_write = 1'b1;
                    end
                    6'h22, 6'h23: begin // sub, subu
                        alu_result = rs_data - rt_data;
                        reg_write = 1'b1;
                    end
                    6'h24: begin alu_result = rs_data & rt_data; reg_write = 1'b1; end
                    6'h25: begin alu_result = rs_data | rt_data; reg_write = 1'b1; end
                    6'h26: begin alu_result = rs_data ^ rt_data; reg_write = 1'b1; end
                    6'h27: begin alu_result = ~(rs_data | rt_data); reg_write = 1'b1; end
                    6'h2a: begin
                        alu_result = ($signed(rs_data) < $signed(rt_data)) ? 32'd1 : 32'd0;
                        reg_write = 1'b1;
                    end
                    6'h2b: begin
                        alu_result = (rs_data < rt_data) ? 32'd1 : 32'd0;
                        reg_write = 1'b1;
                    end
                    6'h00: begin alu_result = rt_data << shamt; reg_write = 1'b1; end
                    6'h02: begin alu_result = rt_data >> shamt; reg_write = 1'b1; end
                    6'h03: begin alu_result = $signed(rt_data) >>> shamt; reg_write = 1'b1; end
                    6'h04: begin alu_result = rt_data << rs_data[4:0]; reg_write = 1'b1; end
                    6'h06: begin alu_result = rt_data >> rs_data[4:0]; reg_write = 1'b1; end
                    6'h07: begin alu_result = $signed(rt_data) >>> rs_data[4:0]; reg_write = 1'b1; end
                    6'h08: begin // jr
                        reg_write = 1'b0;
                        jump_taken = 1'b1;
                        next_pc = rs_data;
                    end
                    default: reg_write = 1'b0;
                endcase
            end
            6'h08, 6'h09: begin // addi, addiu
                alu_result = rs_data + sign_imm;
                reg_write = 1'b1;
                reg_write_addr = rt;
            end
            6'h0c: begin // andi
                alu_result = rs_data & zero_imm;
                reg_write = 1'b1;
                reg_write_addr = rt;
            end
            6'h0d: begin // ori
                alu_result = rs_data | zero_imm;
                reg_write = 1'b1;
                reg_write_addr = rt;
            end
            6'h0e: begin // xori
                alu_result = rs_data ^ zero_imm;
                reg_write = 1'b1;
                reg_write_addr = rt;
            end
            6'h0f: begin // lui
                alu_result = {instr[15:0], 16'b0};
                reg_write = 1'b1;
                reg_write_addr = rt;
            end
            6'h0a: begin // slti
                alu_result = ($signed(rs_data) < $signed(sign_imm)) ? 32'd1 : 32'd0;
                reg_write = 1'b1;
                reg_write_addr = rt;
            end
            6'h0b: begin // sltiu; the immediate is sign-extended by MIPS
                alu_result = (rs_data < sign_imm) ? 32'd1 : 32'd0;
                reg_write = 1'b1;
                reg_write_addr = rt;
            end
            6'h23: begin // lw
                alu_result = rs_data + sign_imm;
                reg_write = 1'b1;
                reg_write_addr = rt;
                load_from_mem = 1'b1;
            end
            6'h2b: begin // sw
                alu_result = rs_data + sign_imm;
                mem_write = 1'b1;
            end
            6'h04: begin // beq
                branch_taken = (rs_data == rt_data);
                if (branch_taken)
                    next_pc = branch_target;
            end
            6'h05: begin // bne
                branch_taken = (rs_data != rt_data);
                if (branch_taken)
                    next_pc = branch_target;
            end
            6'h02: begin // j
                jump_taken = 1'b1;
                next_pc = jump_target;
            end
            6'h03: begin // jal
                jump_taken = 1'b1;
                next_pc = jump_target;
                alu_result = pc_plus4;
                reg_write = 1'b1;
                reg_write_addr = 5'd31;
            end
            default: begin end
        endcase

        reg_write_data = load_from_mem ? mem_read_data : alu_result;
    end

    always @(posedge clk) begin
        if (reset) begin
            pc <= 32'b0;
            for (i = 0; i < 32; i = i + 1)
                regs[i] <= 32'b0;
        end else begin
            pc <= next_pc;
            if (reg_write && (reg_write_addr != 0))
                regs[reg_write_addr] <= reg_write_data;
            regs[0] <= 32'b0;
        end
    end
endmodule


module mips31_soc #(
    parameter IMEM_FILE = ""
) (
    input  wire        clk,
    input  wire        reset,
    output wire [31:0] pc,
    output wire [31:0] instr,
    output wire [31:0] alu_result,
    output wire [31:0] mem_write_data,
    output wire        mem_write,
    output wire        reg_write,
    output wire [4:0]  reg_write_addr,
    output wire [31:0] reg_write_data,
    output wire        branch_taken,
    output wire        jump_taken,
    output wire [31:0] debug_mem0,
    output wire [31:0] debug_mem1,
    output wire [31:0] debug_mem2,
    output wire [31:0] debug_mem3,
    output wire [31:0] debug_mem4
);
    reg [31:0] imem [0:255];
    reg [31:0] dmem [0:255];
    integer k;

    wire [31:0] mem_read_data;
    assign instr = imem[pc[9:2]];
    assign mem_read_data = dmem[alu_result[9:2]];
    assign debug_mem0 = dmem[0];
    assign debug_mem1 = dmem[1];
    assign debug_mem2 = dmem[2];
    assign debug_mem3 = dmem[3];
    assign debug_mem4 = dmem[4];

    initial begin
        for (k = 0; k < 256; k = k + 1) begin
            imem[k] = 32'b0;
            dmem[k] = 32'b0;
        end
        if (IMEM_FILE != "")
            $readmemh(IMEM_FILE, imem);
    end

    always @(posedge clk) begin
        if (mem_write)
            dmem[alu_result[9:2]] <= mem_write_data;
    end

    mips31_cpu core (
        .clk(clk),
        .reset(reset),
        .instr(instr),
        .mem_read_data(mem_read_data),
        .pc(pc),
        .alu_result(alu_result),
        .mem_write_data(mem_write_data),
        .mem_write(mem_write),
        .reg_write(reg_write),
        .reg_write_addr(reg_write_addr),
        .reg_write_data(reg_write_data),
        .branch_taken(branch_taken),
        .jump_taken(jump_taken)
    );
endmodule
