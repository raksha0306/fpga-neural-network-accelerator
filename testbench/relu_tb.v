`timescale 1ns/1ps
module relu_tb;
    reg signed [31:0] x;
    wire signed [31:0] y;
    reg [4:0] shift;
    wire [7:0] q;
    relu dut(x,y);
    requant scale(y,shift,q);
    task check;
        input signed [31:0] v,expected;
        input [4:0] s;
        input [7:0] result;
        begin
            x=v; shift=s; #1;
            if(y!==expected || q!==result) $fatal(1,"relu/scale x=%d",x);
        end
    endtask
    initial begin
        $dumpfile("waveforms/relu.vcd"); $dumpvars(0,relu_tb);
        check(-1,0,0,0); check(0,0,0,0);
        check(32'h80000000,0,1,0);
        check(5,5,2,1); check(6,6,2,2);
        check(128,128,0,127); check(127,127,0,127);
        check(2147483647,2147483647,1,127);
        $display("PASS relu 8"); $finish;
    end
endmodule
