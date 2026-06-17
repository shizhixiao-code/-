`timescale 1ns/1ps

module tb_egg_drop;
    reg clk = 1'b0;
    reg reset = 1'b1;
    wire [31:0] pc, instr, alu_result, mem_write_data, reg_write_data;
    wire mem_write, reg_write, branch_taken, jump_taken;
    wire [4:0] reg_write_addr;
    integer trace;
    integer cycle = 0;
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

    always @(posedge clk) begin
        if (!reset) begin
            #1;
            cycle = cycle + 1;
            $fwrite(trace,
                "%0d,%08x,%08x,%08x,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d\n",
                cycle, pc, instr, alu_result, mem_write, reg_write,
                dut.core.regs[3], dut.core.regs[4], dut.core.regs[5],
                dut.core.regs[6], dut.core.regs[7], dut.core.regs[8],
                dut.core.regs[11], branch_taken, jump_taken);
        end
    end

    task check_mem;
        input integer index;
        input [31:0] expected;
        begin
            if (dut.dmem[index] !== expected) begin
                $display("FAIL mem[%0d] expected=%0d actual=%0d", index, expected, dut.dmem[index]);
                failures = failures + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("egg_drop.vcd");
        $dumpvars(0, tb_egg_drop);
        trace = $fopen("egg_drop_trace.csv", "w");
        $fwrite(trace, "cycle,pc,instr,alu_result,mem_write,reg_write,low,high,drops,broken,last_broken,result,middle,branch_taken,jump_taken\n");
        $readmemh("egg_drop_cpu.hex", dut.imem, 0, 32);
        for (i = 0; i < 256; i = i + 1)
            dut.dmem[i] = 32'b0;

        repeat (2) @(posedge clk);
        reset = 1'b0;
        repeat (115) @(posedge clk);
        #2;

        check_mem(0, 32'd67);
        check_mem(1, 32'd7);
        check_mem(2, 32'd3);
        check_mem(3, 32'd2);
        check_mem(4, 32'd0);

        $display("RESULT threshold=%0d drops=%0d eggs_used=%0d broken=%0d last_broken=%0d",
            dut.dmem[0], dut.dmem[1], dut.dmem[2], dut.dmem[3], dut.dmem[4]);
        if (failures == 0)
            $display("PASS: egg-drop model matches the expected N=100, K=67 result.");
        else
            $display("FAIL: %0d checks failed.", failures);
        $fclose(trace);
        $finish;
    end
endmodule
