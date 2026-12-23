`timescale 1ns/1ps
module neuron_tb;
    reg clk=0,reset=1,start=0;
    reg [31:0] features,weights,bias;
    wire busy,done;
    wire signed [31:0] value;
    neuron dut(clk,reset,start,features,weights,bias,busy,done,value);
    always #5 clk=~clk;
    initial #1000 $fatal(1,"timeout");
    task check;
        input [31:0] x,w,b,expected;
        begin
            @(negedge clk); reset=0; start=1; features=x; weights=w; bias=b;
            @(negedge clk); start=0;
            wait(done); #1;
            if(value!==expected || busy!==0) $fatal(1,"neuron %d",value);
        end
    endtask
    initial begin
        $dumpfile("waveforms/neuron.vcd"); $dumpvars(0,neuron_tb);
        check(32'h01020304,32'hff0201ff,-7,-5);
        check(32'h80808080,32'h80808080,1,65537);
        check(0,0,-9,-9);
        $display("PASS neuron 3"); $finish;
    end
endmodule
