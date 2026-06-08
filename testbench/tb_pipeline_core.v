`timescale 1ns / 1ps

module tb_pipeline_core;
    reg clk;
    reg reset;
    wire [31:0] debug_pc;
    wire [31:0] debug_x3;
    wire [31:0] debug_x5;
    wire halted;

    pipeline_core dut (
        .clk(clk),
        .reset(reset),
        .debug_pc(debug_pc),
        .debug_x3(debug_x3),
        .debug_x5(debug_x5),
        .halted(halted)
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    initial begin
        reset = 1'b1;
        #25;
        reset = 1'b0;
    end

    initial begin
        wait(halted);
        #200;
        if (debug_x3 !== 32'd30) begin
            $display("FAIL: x3 expected 30, got %0d", debug_x3);
            $finish;
        end
        if (debug_x5 !== 32'd20) begin
            $display("FAIL: x5 expected 20, got %0d", debug_x5);
            $finish;
        end
        $display("PASS: 3-stage pipelined RV32I-lite program completed.");
        #1600;
        $finish;
    end

    initial begin
        #5000;
        $display("FAIL: timeout. PC=%h x3=%h x5=%h halted=%b", debug_pc, debug_x3, debug_x5, halted);
        $finish;
    end
endmodule
