`timescale 1ns/1ps

module tb_instruction_set;
    reg clk = 1'b0;
    reg reset = 1'b1;
    wire [31:0] pc, instr, alu_result, mem_write_data, reg_write_data;
    wire mem_write, reg_write, branch_taken, jump_taken;
    wire [4:0] reg_write_addr;
    integer failures = 0;
    integer i;

    mips31_soc dut (
        .clk(clk), .reset(reset), .pc(pc), .instr(instr),
        .alu_result(alu_result), .mem_write_data(mem_write_data),
        .mem_write(mem_write), .reg_write(reg_write),
        .reg_write_addr(reg_write_addr), .reg_write_data(reg_write_data),
        .branch_taken(branch_taken), .jump_taken(jump_taken)
    );

    always #5 clk = ~clk;

    task check_reg;
        input [4:0] index;
        input [31:0] expected;
        begin
            if (dut.core.regs[index] !== expected) begin
                $display("FAIL r%0d expected=%08x actual=%08x", index, expected, dut.core.regs[index]);
                failures = failures + 1;
            end
        end
    endtask

    task check_mem;
        input integer index;
        input [31:0] expected;
        begin
            if (dut.dmem[index] !== expected) begin
                $display("FAIL mem[%0d] expected=%08x actual=%08x", index, expected, dut.dmem[index]);
                failures = failures + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("instruction_set.vcd");
        $dumpvars(0, tb_instruction_set);
        $readmemh("instruction_test.hex", dut.imem, 0, 38);
        for (i = 0; i < 256; i = i + 1)
            dut.dmem[i] = 32'b0;

        repeat (2) @(posedge clk);
        reset = 1'b0;
        repeat (65) @(posedge clk);
        #1;

        check_reg(1,  32'h00000005);
        check_reg(2,  32'hfffffffd);
        check_reg(3,  32'h0000000a);
        check_reg(4,  32'h00000002);
        check_reg(5,  32'h00000008);
        check_reg(6,  32'hfffffff8);
        check_reg(7,  32'h00000000);
        check_reg(8,  32'h0000000f);
        check_reg(9,  32'h0000000f);
        check_reg(10, 32'hfffffff0);
        check_reg(11, 32'h00000001);
        check_reg(12, 32'h00000000);
        check_reg(13, 32'h00000014);
        check_reg(14, 32'h0fffffff);
        check_reg(15, 32'hffffffff);
        check_reg(16, 32'h000000a0);
        check_reg(17, 32'h00000000);
        check_reg(18, 32'hffffffff);
        check_reg(19, 32'h000000f0);
        check_reg(20, 32'h00001234);
        check_reg(21, 32'h000012cb);
        check_reg(22, 32'h12340000);
        check_reg(23, 32'h00000001);
        check_reg(24, 32'h00000001);
        check_reg(25, 32'h00001234);
        check_reg(26, 32'h00000000);
        check_reg(27, 32'h00000055);
        check_mem(0, 32'h00001234);
        check_mem(1, 32'h00000055);
        check_mem(2, 32'h00000000);
        check_mem(3, 32'h00001234);

        if (failures == 0)
            $display("PASS: all 31 MIPS instructions completed the directed test.");
        else
            $display("FAIL: %0d checks failed.", failures);
        $finish;
    end
endmodule
